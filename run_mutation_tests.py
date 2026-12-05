"""Mutation testing for the GDScript core (PLAN.md Q103).

Each mutant changes one spot of one core file. The unit tests are run against it:
  killed   = the tests failed (good: the tests notice the change)
  survived = the tests still passed (the tests miss this change)
  invalid  = the mutant does not parse (ignored)

The repository files are never modified: the Godot project is copied to work
directories (one per worker) and mutants are written there. Each copy gets its own
user:// directory so save tests running in parallel do not touch each other.

Usage:
  python run_mutation_tests.py                     # all target files
  python run_mutation_tests.py --files turn_manager.gd inventory.gd
  python run_mutation_tests.py --list              # only list the mutants
Report: .output/mutation/report.md and report.json
"""
import argparse
import concurrent.futures
import json
import os
import queue
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time

ROOT = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.join(ROOT, "実装コード")
CORE_DIR = "src/core"
# stage_repository.gd (map data) is left out until the real stages are made (PLAN.md A103).
DEFAULT_TARGETS = [
    "turn_manager.gd", "grid_board.gd", "inventory.gd", "cell_data.gd",
    "character_data.gd", "enemy_data.gd", "stage_data.gd",
    "save_data.gd", "save_manager.gd", "suspend_data.gd", "scene_manager.gd",
]
GODOT_CANDIDATES = [
    r"C:\Users\mkf11\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe",
]
TIMEOUT_SEC = 30

# Lines that only log or declare things are not mutated.
SKIP_LINE = re.compile(
    r"^\s*(#|func\b|static func\b|signal\b|class_name\b|extends\b|@|enum\b)"
    r"|DebugLogger\.|print\(|push_error\(|push_warning\(")

# (name, regex on the masked code, replacement or function)
OPERATORS = [
    ("eq->ne", r"==", "!="),
    ("ne->eq", r"!=", "=="),
    ("le->lt", r"(?<![<>=!])<=", "<"),
    ("ge->gt", r"(?<![<>=!])>=", ">"),
    ("lt->le", r"(?<![<>=!])<(?![<=])", "<="),
    ("gt->ge", r"(?<![<>=!-])>(?![>=])", ">="),
    ("and->or", r"\band\b", "or"),
    ("or->and", r"\bor\b", "and"),
    ("drop-not", r"\bnot\s+", ""),
    ("drop-!", r"!(?!=)", ""),
    ("true->false", r"\btrue\b", "false"),
    ("false->true", r"\bfalse\b", "true"),
    ("plus->minus", r"(?<=\s)\+(?=\s)", "-"),
    ("minus->plus", r"(?<=\s)-(?=\s)", "+"),
    ("+=->-=", r"\+=", "-="),
    ("-=->+=", r"-=", "+="),
]
NUMBER = re.compile(r"(?<![\w.])\d+(?![\w.])")
STATEMENT_SKIP = re.compile(r"^\s*(var|const|return|pass|elif|else|break|continue|match)\b")


def mask(line):
    """Return the line with string contents replaced by '_' and the comment removed,
    keeping the same column positions."""
    out = []
    quote = None
    i = 0
    while i < len(line):
        ch = line[i]
        if quote:
            if ch == "\\":
                out.append("__")
                i += 2
                continue
            out.append(ch if ch == quote else "_")
            if ch == quote:
                quote = None
        elif ch in "\"'":
            quote = ch
            out.append(ch)
        elif ch == "#":
            break
        else:
            out.append(ch)
        i += 1
    return "".join(out)[: len(line)]


def bracket_delta(code):
    return sum(code.count(c) for c in "([{") - sum(code.count(c) for c in ")]}")


def make_mutants(rel_path, text):
    mutants = []
    lines = text.split("\n")
    depth = 0
    for idx, raw in enumerate(lines):
        line = raw.rstrip("\r")
        code = mask(line)
        start_depth = depth
        depth += bracket_delta(code)
        if not code.strip() or SKIP_LINE.search(line):
            continue

        def add(op, col, length, repl):
            new_line = line[:col] + repl + line[col + length:]
            mutants.append({
                "file": rel_path, "line": idx + 1, "op": op,
                "original": line.strip(), "mutated": new_line.strip(),
                "_line_index": idx, "_new_line": new_line,
            })

        for op, pattern, repl in OPERATORS:
            for m in re.finditer(pattern, code):
                add(op, m.start(), m.end() - m.start(), repl)
        for m in NUMBER.finditer(code):
            n = int(m.group())
            add("num+1", m.start(), len(m.group()), str(n + 1))
            if n > 0:
                add("num-1", m.start(), len(m.group()), str(n - 1))
        # Statement deletion: a whole single-line statement becomes `pass`.
        stripped = code.strip()
        if (start_depth == 0 and bracket_delta(code) == 0 and not stripped.endswith(":")
                and not STATEMENT_SKIP.match(code) and re.match(r"^[A-Za-z_]", stripped)):
            indent = line[: len(line) - len(line.lstrip())]
            mutants.append({
                "file": rel_path, "line": idx + 1, "op": "stmt->pass",
                "original": line.strip(), "mutated": "pass",
                "_line_index": idx, "_new_line": indent + "pass",
            })
    return mutants


def find_godot():
    for c in GODOT_CANDIDATES:
        if os.path.exists(c):
            return c
    found = shutil.which("godot")
    if not found:
        sys.exit("Godot not found")
    return found


def run_tests(godot, project_dir):
    try:
        proc = subprocess.run(
            [godot, "--headless", "--path", project_dir, "-s", "tests/test_runner.gd"],
            capture_output=True, timeout=TIMEOUT_SEC)
    except subprocess.TimeoutExpired:
        return "timeout", ""
    out = (proc.stdout + proc.stderr).decode("utf-8", errors="replace")
    if "Parse Error" in out or "Failed to load script" in out:
        return "invalid", out
    if "SCRIPT ERROR" in out:
        return "script_error", out
    if proc.returncode != 0 or "TOTAL FAILED: 0" not in out:
        return "failed", out
    return "passed", out


def failed_tests(out):
    return [l.strip() for l in out.splitlines() if l.strip().startswith("[FAIL]") or "[ERROR]" in l][:5]


def prepare_workers(n, base):
    dirs = []
    for i in range(n):
        d = os.path.join(base, "w%d" % i)
        if os.path.exists(d):
            shutil.rmtree(d)
        shutil.copytree(PROJECT, d)
        pg = os.path.join(d, "project.godot")
        with open(pg, "rb") as f:
            data = f.read().decode("utf-8")
        data = data.replace(
            "[application]\n",
            "[application]\n\nconfig/use_custom_user_dir=true\n"
            "config/custom_user_dir_name=\"sugoroku_mutation_w%d\"\n" % i, 1)
        with open(pg, "wb") as f:
            f.write(data.encode("utf-8"))
        dirs.append(d)
    return dirs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--files", nargs="*", default=DEFAULT_TARGETS)
    ap.add_argument("--workers", type=int, default=max(1, min(8, (os.cpu_count() or 2) // 2)))
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--workdir", default=os.path.join(tempfile.gettempdir(), "sugoroku_mutation"))
    ap.add_argument("--out", default=os.path.join(ROOT, ".output", "mutation"))
    args = ap.parse_args()

    sources = {}
    mutants = []
    for name in args.files:
        rel = CORE_DIR + "/" + name
        with open(os.path.join(PROJECT, rel), "rb") as f:
            text = f.read().decode("utf-8")
        sources[rel] = text
        mutants += make_mutants(rel, text)
    print("mutants: %d" % len(mutants))
    if args.list:
        for m in mutants:
            print("%s:%d [%s] %s  =>  %s" % (m["file"], m["line"], m["op"], m["original"], m["mutated"]))
        return

    godot = find_godot()
    workers = prepare_workers(args.workers, args.workdir)
    status, out = run_tests(godot, workers[0])
    if status != "passed":
        print(out[-3000:])
        sys.exit("baseline tests do not pass in the work copy: " + status)

    free = queue.Queue()
    for d in workers:
        free.put(d)
    lock = threading.Lock()
    done = [0]
    started = time.time()

    def run_one(m):
        d = free.get()
        path = os.path.join(d, m["file"])
        try:
            lines = sources[m["file"]].split("\n")
            ending = "\r" if lines[m["_line_index"]].endswith("\r") else ""
            lines[m["_line_index"]] = m["_new_line"] + ending
            with open(path, "wb") as f:
                f.write("\n".join(lines).encode("utf-8"))
            st, out = run_tests(godot, d)
            m["status"] = st
            m["result"] = "survived" if st == "passed" else ("invalid" if st == "invalid" else "killed")
            if m["result"] == "killed":
                m["killed_by"] = failed_tests(out)
        finally:
            with open(path, "wb") as f:
                f.write(sources[m["file"]].encode("utf-8"))
            free.put(d)
        with lock:
            done[0] += 1
            if done[0] % 50 == 0 or done[0] == len(mutants):
                print("  %d/%d (%.0fs)" % (done[0], len(mutants), time.time() - started), flush=True)

    with concurrent.futures.ThreadPoolExecutor(args.workers) as ex:
        list(ex.map(run_one, mutants))

    write_report(mutants, args.out, time.time() - started)


def write_report(mutants, out_dir, elapsed):
    os.makedirs(out_dir, exist_ok=True)
    clean = [{k: v for k, v in m.items() if not k.startswith("_")} for m in mutants]
    with open(os.path.join(out_dir, "report.json"), "w", encoding="utf-8") as f:
        json.dump(clean, f, ensure_ascii=False, indent=1)

    files = sorted(set(m["file"] for m in clean), key=lambda p: [x["file"] for x in clean].index(p))
    lines = ["# Mutation test report", "",
             "elapsed: %.0f sec" % elapsed, "",
             "| file | mutants | killed | survived | invalid | score |",
             "|---|---|---|---|---|---|"]
    total = {"killed": 0, "survived": 0, "invalid": 0}
    for fpath in files:
        ms = [m for m in clean if m["file"] == fpath]
        c = {k: sum(1 for m in ms if m["result"] == k) for k in total}
        for k in total:
            total[k] += c[k]
        valid = c["killed"] + c["survived"]
        score = 100.0 * c["killed"] / valid if valid else 100.0
        lines.append("| %s | %d | %d | %d | %d | %.1f%% |" % (fpath, len(ms), c["killed"], c["survived"], c["invalid"], score))
    valid = total["killed"] + total["survived"]
    lines.append("| **total** | %d | %d | %d | %d | %.1f%% |" % (
        len(clean), total["killed"], total["survived"], total["invalid"],
        100.0 * total["killed"] / valid if valid else 100.0))
    lines += ["", "## Survived", ""]
    for fpath in files:
        ms = [m for m in clean if m["file"] == fpath and m["result"] == "survived"]
        if not ms:
            continue
        lines += ["### " + fpath, ""]
        for m in ms:
            lines.append("- L%d [%s] `%s` => `%s`" % (m["line"], m["op"], m["original"], m["mutated"]))
        lines.append("")
    with open(os.path.join(out_dir, "report.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print("\n".join(lines[:len(files) + 7]))


if __name__ == "__main__":
    main()

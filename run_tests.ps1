$godot = "C:\Users\mkf11\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
if (-not (Test-Path $godot)) {
    $godot = (Get-Command godot -ErrorAction SilentlyContinue).Source
    if (-not $godot) { $godot = "godot" }
}
$targetDir = (Get-ChildItem -Directory -Path $PSScriptRoot | Where-Object { Test-Path (Join-Path $_.FullName "project.godot") }).FullName

# NOTE: Keep this file ASCII only (PowerShell 5.1 reads BOM-less scripts as ANSI).
# Godot may never exit on a parse error, so the run is killed after this many seconds.
$timeoutSec = 120

$outFile = [System.IO.Path]::GetTempFileName()
$errFile = [System.IO.Path]::GetTempFileName()
try {
    $proc = Start-Process -FilePath $godot `
        -ArgumentList @("--headless", "--path", "`"$targetDir`"", "-s", "tests/test_runner.gd") `
        -NoNewWindow -PassThru `
        -RedirectStandardOutput $outFile -RedirectStandardError $errFile

    $finished = $proc.WaitForExit($timeoutSec * 1000)
    if (-not $finished) {
        $proc.Kill()
    }
    $proc.WaitForExit()

    $stdout = Get-Content -Path $outFile -Encoding UTF8 -Raw
    $stderr = Get-Content -Path $errFile -Encoding UTF8 -Raw
    if ($stdout) { Write-Host $stdout }
    if ($stderr) { Write-Host $stderr }

    if (-not $finished) {
        Write-Host "[run_tests] FAILED: timed out after $timeoutSec sec and was killed (parse error?)"
        exit 1
    }

    # A runtime/parse error stops a test function midway without counting as a failure,
    # so any SCRIPT ERROR in the output fails the run.
    $all = "$stdout`n$stderr"
    $scriptErrors = ([regex]::Matches($all, "SCRIPT ERROR")).Count
    if ($scriptErrors -gt 0) {
        Write-Host "[run_tests] FAILED: $scriptErrors SCRIPT ERROR(s) found (a test stopped midway)"
        exit 1
    }
    if ($all -notmatch "TOTAL FAILED: 0") {
        Write-Host "[run_tests] FAILED: 'TOTAL FAILED: 0' not found in output"
        exit 1
    }
    exit $proc.ExitCode
}
finally {
    Remove-Item -Path $outFile, $errFile -ErrorAction SilentlyContinue
}

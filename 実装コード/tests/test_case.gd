class_name TestCase
extends RefCounted

var test_name: String = ""
var passed_count: int = 0
var failed_count: int = 0
var failures: Array[String] = []

func assert_true(condition: bool, message: String = "") -> void:
    if condition:
        passed_count += 1
    else:
        failed_count += 1
        var msg = "FAIL: %s (Expected true, got false)" % message
        failures.append(msg)
        printerr(msg)

func assert_false(condition: bool, message: String = "") -> void:
    if not condition:
        passed_count += 1
    else:
        failed_count += 1
        var msg = "FAIL: %s (Expected false, got true)" % message
        failures.append(msg)
        printerr(msg)

func assert_eq(actual, expected, message: String = "") -> void:
    if actual == expected:
        passed_count += 1
    else:
        failed_count += 1
        var msg = "FAIL: %s (Expected %s, got %s)" % [message, str(expected), str(actual)]
        failures.append(msg)
        printerr(msg)

func assert_ne(actual, expected, message: String = "") -> void:
    if actual != expected:
        passed_count += 1
    else:
        failed_count += 1
        var msg = "FAIL: %s (Expected NOT %s, got %s)" % [message, str(expected), str(actual)]
        failures.append(msg)
        printerr(msg)

func assert_null(actual, message: String = "") -> void:
    if actual == null:
        passed_count += 1
    else:
        failed_count += 1
        var msg = "FAIL: %s (Expected null, got %s)" % [message, str(actual)]
        failures.append(msg)
        printerr(msg)

func assert_not_null(actual, message: String = "") -> void:
    if actual != null:
        passed_count += 1
    else:
        failed_count += 1
        var msg = "FAIL: %s (Expected NOT null, got null)" % message
        failures.append(msg)
        printerr(msg)

## テスト用の一直線の盤面 (0,0)〜(n-1,0) を作る（すべて NORMAL、隣どうしを接続）
func make_line_board(n: int) -> GridBoard:
    var types: Array = []
    for i in range(n):
        types.append(Enums.CellType.NORMAL)
    return make_typed_line_board(types)

## テスト用の一直線の盤面を、types の順のマス種別で作る（x 座標 = 配列の添字）
func make_typed_line_board(types: Array) -> GridBoard:
    var board = GridBoard.new()
    for x in range(types.size()):
        board.add_cell(CellData.new(Vector2i(x, 0), types[x]))
        if x > 0:
            board.connect_cells(Vector2i(x - 1, 0), Vector2i(x, 0))
    return board

## シグナルを記録する。戻り値の配列に [シグナル名, 引数1, ..., 引数5]（足りない引数は null）が順に追加される
func record_signals(obj: Object, names: Array) -> Array:
    var log: Array = []
    for n in names:
        var sig: String = n
        obj.connect(sig, func(a = null, b = null, c = null, d = null, e = null): log.append([sig, a, b, c, d, e]))
    return log

## 記録したシグナルのうち、指定した名前のものだけを返す
func signals_named(log: Array, sig: String) -> Array:
    return log.filter(func(x): return x[0] == sig)

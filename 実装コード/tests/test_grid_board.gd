class_name TestGridBoard
extends TestCase

func run_all() -> void:
    test_find_shortest_path_simple_line()
    test_reachable_cells_with_steps_allowing_turnaround()
    test_find_shortest_path_unreachable()
    test_find_path_goal_is_obstacle()
    test_reachable_cells_min_step_one()
    test_reachable_cells_odd_vs_even_turnaround()
    test_reachable_cells_blocked_by_obstacles()
    test_find_path_detours_obstacles()
    test_reachable_cells_and_path_to_exit_with_excess_steps()
    test_cell_data_round_trip()
    test_find_path_with_steps_turnaround()
    test_find_path_with_steps_zero_and_one()
    test_find_path_with_steps_exit_prefers_shortest()
    test_find_path_with_steps_no_exact_path()
    test_connect_cells_missing_cell()
    test_reachable_cells_zero_steps_and_values()
    test_cell_data_defaults_and_partial_dict()
    test_cell_data_round_trip_down_left()


## UT-BOARD-N01: 2点間最短経路探索
func test_find_shortest_path_simple_line() -> void:
    var board = GridBoard.new()
    var c0 = CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL)
    var c1 = CellData.new(Vector2i(1, 0), Enums.CellType.NORMAL)
    var c2 = CellData.new(Vector2i(2, 0), Enums.CellType.NORMAL)
    board.add_cell(c0)
    board.add_cell(c1)
    board.add_cell(c2)
    board.connect_cells(Vector2i(0, 0), Vector2i(1, 0))
    board.connect_cells(Vector2i(1, 0), Vector2i(2, 0))
    
    var path = board.find_shortest_path(Vector2i(0, 0), Vector2i(2, 0))
    assert_eq(path.size(), 3, "UT-BOARD-N01: 経路長は3")
    if path.size() == 3:
        assert_eq(path[0], Vector2i(0, 0), "UT-BOARD-N01: 始点は(0,0)")
        assert_eq(path[1], Vector2i(1, 0), "UT-BOARD-N01: 中継は(1,0)")
        assert_eq(path[2], Vector2i(2, 0), "UT-BOARD-N01: 終点は(2,0)")

## UT-BOARD-N02: 出目通りの到達マス集合（折り返し含む）
func test_reachable_cells_with_steps_allowing_turnaround() -> void:
    var board = make_line_board(3)
    var reachables = board.get_reachable_cells_with_steps(Vector2i(0, 0), 2)
    assert_true(reachables.has(Vector2i(2, 0)), "UT-BOARD-N02: 直進(2,0)へ到達可能")
    assert_true(reachables.has(Vector2i(0, 0)), "UT-BOARD-N02: 折り返し(0,0)へ到達可能")
    assert_false(reachables.has(Vector2i(1, 0)), "UT-BOARD-N02: (1,0)は出目2では停止不可")

## UT-BOARD-E01: 未接続・孤立マスへの探索
func test_find_shortest_path_unreachable() -> void:
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    board.add_cell(CellData.new(Vector2i(1, 0), Enums.CellType.NORMAL))
    # 接続しない
    var path = board.find_shortest_path(Vector2i(0, 0), Vector2i(1, 0))
    assert_true(path.is_empty(), "UT-BOARD-E01: 未接続時は空配列が返却されること")

## UT-BOARD-E02: 障害物マスへの直接進入拒否
func test_find_path_goal_is_obstacle() -> void:
    var board = make_line_board(3)
    var obstacles: Array[Vector2i] = [Vector2i(2, 0)]
    var path = board.find_path_with_steps(Vector2i(0, 0), Vector2i(2, 0), 2, obstacles)
    assert_true(path.is_empty(), "UT-BOARD-E02: 目的地自体が障害物の場合は到達不可")

## UT-BOARD-B01: 最小出目（出目1）の移動
func test_reachable_cells_min_step_one() -> void:
    var board = make_line_board(3)
    var reachables = board.get_reachable_cells_with_steps(Vector2i(1, 0), 1)
    assert_eq(reachables.size(), 2, "UT-BOARD-B01: 出目1では左右2マスのみ到達可能")
    assert_true(reachables.has(Vector2i(0, 0)), "UT-BOARD-B01: 左マス到達可能")
    assert_true(reachables.has(Vector2i(2, 0)), "UT-BOARD-B01: 右マス到達可能")
    assert_false(reachables.has(Vector2i(1, 0)), "UT-BOARD-B01: 現在地へは戻れない")

## UT-BOARD-B02: 偶数出目 vs 奇数出目での現在地停止判定
func test_reachable_cells_odd_vs_even_turnaround() -> void:
    var board = make_line_board(3)
    var odd_reachables = board.get_reachable_cells_with_steps(Vector2i(0, 0), 3)
    var even_reachables = board.get_reachable_cells_with_steps(Vector2i(0, 0), 2)
    assert_false(odd_reachables.has(Vector2i(0, 0)), "UT-BOARD-B02: 奇数出目(3)では現在地へ停止不可")
    assert_true(even_reachables.has(Vector2i(0, 0)), "UT-BOARD-B02: 偶数出目(2)では現在地へ停止可能")

## UT-BOARD-B03: 障害物による完全封鎖
func test_reachable_cells_blocked_by_obstacles() -> void:
    var board = make_line_board(4)
    var obstacles: Array[Vector2i] = [Vector2i(1, 0)]
    var reachables = board.get_reachable_cells_with_steps(Vector2i(0, 0), 2, obstacles)
    assert_true(reachables.is_empty(), "UT-BOARD-B03: 通路が障害物で封鎖された場合、到達可能マスは0件")

## UT-BOARD-D01: 障害物マスを回避する迂回経路探索
func test_find_path_detours_obstacles() -> void:
    var board = GridBoard.new()
    for y in range(2):
        for x in range(3):
            board.add_cell(CellData.new(Vector2i(x, y), Enums.CellType.NORMAL))
            if x > 0:
                board.connect_cells(Vector2i(x - 1, y), Vector2i(x, y))
    board.connect_cells(Vector2i(0, 0), Vector2i(0, 1))
    board.connect_cells(Vector2i(2, 0), Vector2i(2, 1))

    var obstacles: Array[Vector2i] = [Vector2i(1, 0)]
    var path = board.find_shortest_path(Vector2i(0, 0), Vector2i(2, 0), obstacles)
    assert_false(path.is_empty(), "UT-BOARD-D01: 迂回路経由で到達できること")
    assert_false(path.has(Vector2i(1, 0)), "UT-BOARD-D01: 障害物マスを含まないこと")
    assert_eq(path.size(), 5, "UT-BOARD-D01: 迂回経路長は5")

## UT-BOARD-N05: EXITマスへの出目余り到達（ぴったりでなくても到達可能）
func test_reachable_cells_and_path_to_exit_with_excess_steps() -> void:
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    board.add_cell(CellData.new(Vector2i(1, 0), Enums.CellType.NORMAL))
    board.add_cell(CellData.new(Vector2i(2, 0), Enums.CellType.EXIT))
    board.connect_cells(Vector2i(0, 0), Vector2i(1, 0))
    board.connect_cells(Vector2i(1, 0), Vector2i(2, 0))
    
    # 距離は2マスだが、出目5（余り3）で振った場合
    var reachables = board.get_reachable_cells_with_steps(Vector2i(0, 0), 5)
    assert_true(reachables.has(Vector2i(2, 0)), "UT-BOARD-N05: 出目が余っていてもEXITマスは到達可能に含まれること")
    
    var path = board.find_path_with_steps(Vector2i(0, 0), Vector2i(2, 0), 5)
    assert_eq(path.size(), 3, "UT-BOARD-N05: EXITマスへの経路は最短2歩で返却されること")
    assert_eq(path[-1], Vector2i(2, 0), "UT-BOARD-N05: 経路の終点がEXITマスであること")

## UT-BOARD-N06: マス情報の辞書変換（JSON経由）で内容が保たれる
func test_cell_data_round_trip() -> void:
    var c = CellData.new(Vector2i(3, 4), Enums.CellType.EVENT)
    c.cell_id = 7
    c.connections[Vector2i.UP] = true
    c.connections[Vector2i.RIGHT] = true
    c.event_id = "CHEST_A"
    c.is_consumed = true
    c.event_params = {"steps": 2}
    var r = CellData.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
    assert_eq(r.coord, Vector2i(3, 4), "UT-BOARD-N06: 座標")
    assert_eq(r.cell_type, Enums.CellType.EVENT, "UT-BOARD-N06: マス種別")
    assert_eq(r.cell_id, 7, "UT-BOARD-N06: マスID")
    assert_true(r.connections[Vector2i.UP] and r.connections[Vector2i.RIGHT], "UT-BOARD-N06: 接続あり")
    assert_false(r.connections[Vector2i.DOWN] or r.connections[Vector2i.LEFT], "UT-BOARD-N06: 接続なし")
    assert_eq(r.event_id, "CHEST_A", "UT-BOARD-N06: イベントID")
    assert_true(r.is_consumed, "UT-BOARD-N06: 消費済み")
    assert_eq(int(r.event_params.get("steps", 0)), 2, "UT-BOARD-N06: イベント引数")

## 経路が start から goal まで steps 歩で、隣どうしが通路でつながっているか確かめる
func _assert_walk(board: GridBoard, path: Array, start: Vector2i, goal: Vector2i, steps: int, label: String) -> void:
    assert_eq(path.size(), steps + 1, "%s: 経路の長さは出目+1" % label)
    if path.size() != steps + 1:
        return
    assert_eq(path[0], start, "%s: 始点" % label)
    assert_eq(path[-1], goal, "%s: 終点" % label)
    for i in range(path.size() - 1):
        assert_true(board.get_accessible_neighbors(path[i]).has(path[i + 1]), "%s: %d歩目は通路でつながっている" % [label, i + 1])

## UT-BOARD-N07: 折り返しを含む、出目ちょうどの経路
func test_find_path_with_steps_turnaround() -> void:
    var board = make_line_board(4)
    var back = board.find_path_with_steps(Vector2i(0, 0), Vector2i(0, 0), 2)
    assert_eq(back, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 0)] as Array[Vector2i], "UT-BOARD-N07: 出目2で元のマスへ折り返す")
    var three = board.find_path_with_steps(Vector2i(0, 0), Vector2i(1, 0), 3)
    _assert_walk(board, three, Vector2i(0, 0), Vector2i(1, 0), 3, "UT-BOARD-N07: 出目3で隣のマスへ")
    var obstacles: Array[Vector2i] = [Vector2i(0, 0)]
    var around = board.find_path_with_steps(Vector2i(1, 0), Vector2i(1, 0), 2, obstacles)
    assert_eq(around, [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 0)] as Array[Vector2i], "UT-BOARD-N07: 障害物の側には折り返さない")

## UT-BOARD-B04: 出目0・1の経路
func test_find_path_with_steps_zero_and_one() -> void:
    var board = make_line_board(3)
    assert_eq(board.find_path_with_steps(Vector2i(0, 0), Vector2i(0, 0), 0), [Vector2i(0, 0)] as Array[Vector2i], "UT-BOARD-B04: 出目0で同じマスはそのマスだけ")
    assert_true(board.find_path_with_steps(Vector2i(0, 0), Vector2i(1, 0), 0).is_empty(), "UT-BOARD-B04: 出目0で別のマスへは行けない")
    assert_eq(board.find_path_with_steps(Vector2i(0, 0), Vector2i(1, 0), 1), [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i], "UT-BOARD-B04: 出目1で隣のマス")

## UT-BOARD-N08: 出口マスへは、出目が余っていても折り返さず最短経路で行く
func test_find_path_with_steps_exit_prefers_shortest() -> void:
    var board = make_typed_line_board([Enums.CellType.NORMAL, Enums.CellType.NORMAL, Enums.CellType.EXIT])
    var path = board.find_path_with_steps(Vector2i(0, 0), Vector2i(2, 0), 4)
    assert_eq(path, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i], "UT-BOARD-N08: 出目4でも出口へは2歩")
    var normal = make_line_board(3)
    _assert_walk(normal, normal.find_path_with_steps(Vector2i(0, 0), Vector2i(2, 0), 4), Vector2i(0, 0), Vector2i(2, 0), 4, "UT-BOARD-N08: 通常マスへは出目ちょうど")

## UT-BOARD-E05: 出目ちょうどの経路がないときは最短経路を返す（現状の動き。画面側は到達可能マスしか選ばせない）
func test_find_path_with_steps_no_exact_path() -> void:
    var board = make_line_board(3)
    assert_eq(board.find_path_with_steps(Vector2i(0, 0), Vector2i(0, 0), 1), [Vector2i(0, 0)] as Array[Vector2i], "UT-BOARD-E05: 出目1で同じマスには戻れないので最短経路")
    var cut = GridBoard.new()
    cut.add_cell(CellData.new(Vector2i(0, 0)))
    cut.add_cell(CellData.new(Vector2i(1, 0)))
    assert_true(cut.find_path_with_steps(Vector2i(0, 0), Vector2i(1, 0), 1).is_empty(), "UT-BOARD-E05: つながっていなければ空")

## UT-BOARD-E06: 片方のマスがない接続は無視される
func test_connect_cells_missing_cell() -> void:
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0)))
    board.connect_cells(Vector2i(0, 0), Vector2i(1, 0))
    board.connect_cells(Vector2i(-1, 0), Vector2i(0, 0))
    assert_false(board.get_cell(Vector2i(0, 0)).connections[Vector2i.RIGHT], "UT-BOARD-E06: ない側への接続は作られない")
    assert_false(board.get_cell(Vector2i(0, 0)).connections[Vector2i.LEFT], "UT-BOARD-E06: ない側からの接続も作られない")
    assert_true(board.get_accessible_neighbors(Vector2i(0, 0)).is_empty(), "UT-BOARD-E06: 隣のマスはない")

## UT-BOARD-B05: 出目0の到達マスと、到達マスの値
func test_reachable_cells_zero_steps_and_values() -> void:
    var board = make_line_board(3)
    assert_eq(board.get_reachable_cells_with_steps(Vector2i(1, 0), 0), {Vector2i(1, 0): true}, "UT-BOARD-B05: 出目0は今のマスだけ")
    var exit_board = make_typed_line_board([Enums.CellType.NORMAL, Enums.CellType.EXIT, Enums.CellType.NORMAL])
    var r = exit_board.get_reachable_cells_with_steps(Vector2i(0, 0), 2)
    assert_eq(r, {Vector2i(0, 0): true, Vector2i(2, 0): true, Vector2i(1, 0): true}, "UT-BOARD-B05: 値はすべて true（途中の出口マスも含む）")

## UT-BOARD-N09: マス情報の初期値と、項目が欠けた辞書からの復元
func test_cell_data_defaults_and_partial_dict() -> void:
    var c = CellData.new(Vector2i(1, 2))
    assert_eq([c.cell_id, c.cell_type, c.event_id, c.element_type, c.is_consumed], [0, Enums.CellType.NORMAL, "", Enums.ElementType.NONE, false], "UT-BOARD-N09: マスの初期値")
    assert_eq(c.connections, {Vector2i.UP: false, Vector2i.DOWN: false, Vector2i.LEFT: false, Vector2i.RIGHT: false}, "UT-BOARD-N09: 接続は上下左右すべてなし")
    var r = CellData.from_dict({"coord": [1, 2], "cell_type": Enums.CellType.EXIT, "cell_id": 5, "connections": {"up": true}, "element_type": Enums.ElementType.FIRE, "is_consumed": true})
    var p = CellData.from_dict({"coord": [1, 2], "cell_type": Enums.CellType.EXIT})
    assert_eq([p.cell_id, p.event_id, p.element_type, p.is_consumed, p.event_params], [0, "", Enums.ElementType.NONE, false, {}], "UT-BOARD-N09: 欠けた項目は初期値")
    assert_eq(p.connections, {Vector2i.UP: false, Vector2i.DOWN: false, Vector2i.LEFT: false, Vector2i.RIGHT: false}, "UT-BOARD-N09: 欠けた接続はなし")
    assert_eq([r.cell_id, r.element_type, r.is_consumed], [5, Enums.ElementType.FIRE, true], "UT-BOARD-N09: ある項目は復元される")
    assert_eq(r.connections, {Vector2i.UP: true, Vector2i.DOWN: false, Vector2i.LEFT: false, Vector2i.RIGHT: false}, "UT-BOARD-N09: 一部の接続だけでも復元される")

## UT-BOARD-N10: 下・左の接続と属性も辞書変換で保たれる。接続の辞書が空でも「なし」として書き出す
func test_cell_data_round_trip_down_left() -> void:
    var c = CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL)
    c.connections[Vector2i.DOWN] = true
    c.connections[Vector2i.LEFT] = true
    c.element_type = Enums.ElementType.WATER
    var r = CellData.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
    assert_eq(r.connections, {Vector2i.UP: false, Vector2i.DOWN: true, Vector2i.LEFT: true, Vector2i.RIGHT: false}, "UT-BOARD-N10: 下・左の接続")
    assert_eq(r.element_type, Enums.ElementType.WATER, "UT-BOARD-N10: 属性")
    c.connections = {}
    assert_eq(c.to_dict()["connections"], {"up": false, "down": false, "left": false, "right": false}, "UT-BOARD-N10: 接続の辞書が空ならすべてなし")

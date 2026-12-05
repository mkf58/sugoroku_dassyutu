class_name TestEnemyAI
extends TestCase

func run_all() -> void:
    test_witch_targets_nearest_unburrowed_unit()
    test_witch_targets_hero_on_equal_distance()
    test_witch_returns_to_initial_when_all_burrowed()
    test_witch_stops_immediately_on_water_trap()
    test_active_enemies_exclude_stunned()
    test_witch_target_no_survivors()
    test_witch_target_zero_distance()
    test_witch_path_step_limit()
    test_witch_target_selection_decision_table()
    test_witch_path_returns_to_initial()
    test_witch_move_invalid_input()
    test_witch_step_contact_decision()
    test_witch_target_priority_independent_of_order()
    test_witch_ignores_unreachable_units()
    test_witch_move_partial_input()
    test_witch_step_signals()

## UT-ENEMY-N01: 最短距離ユニット選定
func test_witch_targets_nearest_unburrowed_unit() -> void:
    var tm = TurnManager.new()
    var board = make_line_board(6)
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0)) # 距離5
    var fire_girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(3, 0)) # 距離2
    var witch = EnemyData.new("WITCH", Enums.EnemyType.TRACKING, Vector2i(5, 0))
    tm.setup_stage(board, [hero, fire_girl], [witch], "STAGE_TEST")
    
    var target = tm.select_witch_target(witch)
    assert_ne(target, null, "UT-ENEMY-N01: ターゲットが存在すること")
    if target:
        assert_eq(target.character_id, "GIRL_FIRE", "UT-ENEMY-N01: 最短距離の炎の少女が選定されること")

## UT-ENEMY-N02: 同距離時のタイブレーク優先順位（主人公最優先）
func test_witch_targets_hero_on_equal_distance() -> void:
    var tm = TurnManager.new()
    var board = make_line_board(5)
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0)) # 距離2
    var fire_girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(4, 0)) # 距離2
    var witch = EnemyData.new("WITCH", Enums.EnemyType.TRACKING, Vector2i(2, 0))
    tm.setup_stage(board, [hero, fire_girl], [witch], "STAGE_TEST")
    
    var target = tm.select_witch_target(witch)
    assert_ne(target, null, "UT-ENEMY-N02: ターゲットが存在すること")
    if target:
        assert_eq(target.character_id, "HERO", "UT-ENEMY-N02: 同距離時は主人公が最優先で選定されること")

## UT-ENEMY-N03: 全員潜行時の初期位置移動
func test_witch_returns_to_initial_when_all_burrowed() -> void:
    var tm = TurnManager.new()
    var board = make_line_board(6)
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    hero.is_burrowed = true
    var witch = EnemyData.new("WITCH", Enums.EnemyType.TRACKING, Vector2i(2, 0))
    witch.initial_coord = Vector2i(5, 0)
    tm.setup_stage(board, [hero], [witch], "STAGE_TEST")
    
    var target = tm.select_witch_target(witch)
    assert_eq(target, null, "UT-ENEMY-N03: 全員潜行時はターゲットがnullとなること")

## UT-ENEMY-N04: 魔女は水トラップを踏んだ瞬間に停止し、残り歩数を捨てる
func test_witch_stops_immediately_on_water_trap() -> void:
    var board = make_line_board(5)
    board.get_cell(Vector2i(3, 0)).cell_type = Enums.CellType.WATER_TRAP
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(4, 0))
    var tm = TurnManager.new()
    tm.setup_stage(board, [hero], [witch], "STAGE_TEST")

    var path = tm.plan_enemy_path(witch)
    assert_eq(path, [Vector2i(4, 0), Vector2i(3, 0), Vector2i(2, 0)], "UT-ENEMY-N04: 経路は主人公へ向かう2歩")
    var res = tm.step_enemy(witch, path[1])
    assert_eq(res.get("result"), "WATER_TRAP_STOP", "UT-ENEMY-N04: 水トラップでWATER_TRAP_STOP")
    assert_eq(witch.current_coord, Vector2i(3, 0), "UT-ENEMY-N04: 魔女は水トラップのマスで止まる")
    assert_eq(tm.current_phase, Enums.TurnPhase.PLAYER_UNIT_SELECT, "UT-ENEMY-N04: フェーズは変わらない")

## UT-ENEMY-N05: 魔女ターンに行動できるのは、生存中でスタンしていない魔女だけ
func test_active_enemies_exclude_stunned() -> void:
    var tm = TurnManager.new()
    var w_active = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    var w_stunned = EnemyData.new("WITCH_2", Enums.EnemyType.TRACKING, Vector2i(1, 0))
    w_stunned.stun_turns = 1
    var w_defeated = EnemyData.new("WITCH_3", Enums.EnemyType.TRACKING, Vector2i(2, 0))
    w_defeated.defeat()
    tm.setup_stage(make_line_board(3), [], [w_active, w_stunned, w_defeated], "STAGE_TEST")

    var active = tm.get_active_enemies()
    assert_eq(active.size(), 1, "UT-ENEMY-N05: 行動できる魔女は1体")
    assert_true(active.has(w_active), "UT-ENEMY-N05: 通常の魔女は行動する")
    assert_false(active.has(w_stunned), "UT-ENEMY-N05: スタン中の魔女は行動しない")
    assert_false(active.has(w_defeated), "UT-ENEMY-N05: 撃破中の魔女は行動しない")

## UT-ENEMY-E01: 生存味方不在時の防御
func test_witch_target_no_survivors() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    hero.is_alive = false # 死亡中
    var witch = EnemyData.new("WITCH", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    tm.setup_stage(board, [hero], [witch], "STAGE_TEST")
    
    var target = tm.select_witch_target(witch)
    assert_eq(target, null, "UT-ENEMY-E01: 生存味方がいない場合nullが安全に返ること")

## UT-ENEMY-B01: ターゲットとの距離が0
func test_witch_target_zero_distance() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    var witch = EnemyData.new("WITCH", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    tm.setup_stage(board, [hero], [witch], "STAGE_TEST")
    
    var target = tm.select_witch_target(witch)
    assert_ne(target, null, "UT-ENEMY-B01: 距離0でも正しく選定されること")
    if target:
        assert_eq(target.character_id, "HERO", "UT-ENEMY-B01: 主人公がターゲット")

## UT-ENEMY-B02: 魔女の移動歩数の境界（最大 ENEMY_STEPS 歩。近ければその手前まで）
func test_witch_path_step_limit() -> void:
    assert_eq(TurnManager.ENEMY_STEPS, 2, "UT-ENEMY-B02: 魔女の歩数は2")
    var cases = [
        # [主人公のx, 期待する経路の要素数（出発点を含む）]
        [0, 3],  # 距離5 -> 2歩
        [2, 3],  # 距離3 -> 2歩
        [3, 3],  # 距離2 -> ちょうど2歩
        [4, 2],  # 距離1 -> 1歩
        [5, 1],  # 距離0 -> 動かない
    ]
    for c in cases:
        var tm = TurnManager.new()
        var hero = CharacterData.new("HERO", "主人公", Vector2i(c[0], 0))
        var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(5, 0))
        tm.setup_stage(make_line_board(6), [hero], [witch], "STAGE_TEST")
        var path = tm.plan_enemy_path(witch)
        assert_eq(path.size(), c[1], "UT-ENEMY-B02: 主人公x=%d のとき経路の要素数は%d" % [c[0], c[1]])
        assert_eq(path[0], Vector2i(5, 0), "UT-ENEMY-B02: 経路は出発点から始まる (x=%d)" % c[0])

## UT-ENEMY-D01: デシジョンテーブル：ターゲット選定優先順位
func test_witch_target_selection_decision_table() -> void:
    var tm = TurnManager.new()
    var board = make_line_board(10)
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))       # 距離5
    var fire = CharacterData.new("GIRL_FIRE", "炎", Vector2i(3, 0))      # 距離2
    var wind = CharacterData.new("GIRL_WIND", "風", Vector2i(4, 0))      # 距離1だが死亡中
    wind.is_alive = false
    var water = CharacterData.new("GIRL_WATER", "水", Vector2i(4, 0))    # 距離1だが潜行中
    water.is_burrowed = true
    var witch = EnemyData.new("WITCH", Enums.EnemyType.TRACKING, Vector2i(5, 0))
    
    tm.setup_stage(board, [hero, fire, wind, water], [witch], "STAGE_TEST")
    
    # 風（死亡）と水（潜行）は除外され、距離2の炎が選ばれる
    var target = tm.select_witch_target(witch)
    assert_ne(target, null, "UT-ENEMY-D01: 有効なターゲットが選定されること")
    if target:
        assert_eq(target.character_id, "GIRL_FIRE", "UT-ENEMY-D01: 最短の未潜行生存ユニット(炎)が選定")

## UT-ENEMY-N06: ターゲットがいなければ初期位置へ戻る経路をとる
func test_witch_path_returns_to_initial() -> void:
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    hero.is_burrowed = true
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(5, 0))
    witch.current_coord = Vector2i(1, 0)
    tm.setup_stage(make_line_board(6), [hero], [witch], "STAGE_TEST")
    var path = tm.plan_enemy_path(witch)
    assert_eq(path, [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], "UT-ENEMY-N06: 初期位置(5,0)へ向かって2歩")
    for i in range(1, path.size()):
        assert_eq(tm.step_enemy(witch, path[i]).get("result"), "CONTINUE", "UT-ENEMY-N06: 途中は何もなくCONTINUE")
    assert_eq(witch.current_coord, Vector2i(3, 0), "UT-ENEMY-N06: 2歩進んだ位置にいる")

## UT-ENEMY-E02: 不正な入力への防御（魔女null・盤面なし・経路なし）
func test_witch_move_invalid_input() -> void:
    var tm = TurnManager.new()
    assert_eq(tm.step_enemy(null, Vector2i(0, 0)).get("result"), "ERROR", "UT-ENEMY-E02: 魔女nullはERROR")
    assert_true(tm.plan_enemy_path(null).is_empty(), "UT-ENEMY-E02: 魔女nullの経路は空")
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    assert_eq(tm.step_enemy(witch, Vector2i(1, 0)).get("result"), "ERROR", "UT-ENEMY-E02: 盤面なしはERROR")
    assert_eq(witch.current_coord, Vector2i(0, 0), "UT-ENEMY-E02: ERRORのとき魔女は動かない")

    # 主人公までの通路がない -> 出発点だけを返す（その場にとどまる）
    var tm2 = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    board.add_cell(CellData.new(Vector2i(5, 0), Enums.CellType.NORMAL))
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    var w2 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(5, 0))
    tm2.setup_stage(board, [hero], [w2], "STAGE_TEST")
    assert_eq(tm2.plan_enemy_path(w2), [Vector2i(5, 0)], "UT-ENEMY-E02: 通路がなければ出発点だけ")

## UT-ENEMY-D02: デシジョンテーブル：魔女の1歩の接触判定（キャラ種別×潜行×水罠）
func test_witch_step_contact_decision() -> void:
    # [説明, キャラID, 潜行中, 移動先が水罠, 期待するresult, キャラは生存, ゲームオーバー]
    var cases = [
        ["主人公・地上", "HERO", false, false, "GAME_OVER", true, true],
        ["主人公・潜行", "HERO", true, false, "CONTINUE", true, false],
        ["少女・地上", "GIRL_FIRE", false, false, "GIRL_DIED", false, false],
        ["少女・潜行", "GIRL_FIRE", true, false, "CONTINUE", true, false],
        ["誰もいない", "", false, false, "CONTINUE", true, false],
        ["水罠の上の少女（接触が先に判定される。PLAN.md A102）", "GIRL_FIRE", false, true, "GIRL_DIED", false, false],
        ["水罠の上の主人公", "HERO", false, true, "GAME_OVER", true, true],
        ["水罠の上の潜行中の少女（やり過ごし、魔女は水罠で止まる）", "GIRL_FIRE", true, true, "WATER_TRAP_STOP", true, false],
    ]
    for c in cases:
        var tm = TurnManager.new()
        var board = make_line_board(3)
        if c[3]:
            board.get_cell(Vector2i(1, 0)).cell_type = Enums.CellType.WATER_TRAP
        var chars: Array[CharacterData] = []
        var unit: CharacterData = null
        if c[1] == "HERO":
            unit = CharacterData.new("HERO", "主人公", Vector2i(1, 0))
            chars.append(unit)
        else:
            chars.append(CharacterData.new("HERO", "主人公", Vector2i(2, 0)))
            if c[1] != "":
                unit = CharacterData.new(c[1], "少女", Vector2i(1, 0))
                chars.append(unit)
        if unit:
            unit.is_burrowed = c[2]
        var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
        var enemies: Array[EnemyData] = [witch]
        tm.setup_stage(board, chars, enemies, "STAGE_TEST")
        var passed: Array = []
        tm.burrow_pass_succeeded.connect(func(uid, eid): passed.append(uid))

        var res = tm.step_enemy(witch, Vector2i(1, 0))
        assert_eq(res.get("result"), c[4], "UT-ENEMY-D02: %s の結果" % c[0])
        assert_eq(witch.current_coord, Vector2i(1, 0), "UT-ENEMY-D02: %s 魔女は移動する" % c[0])
        if unit:
            assert_eq(unit.is_alive, c[5], "UT-ENEMY-D02: %s キャラの生死" % c[0])
        assert_eq(tm.current_phase == Enums.TurnPhase.GAME_OVER, c[6], "UT-ENEMY-D02: %s ゲームオーバーかどうか" % c[0])
        if unit and c[2]:
            assert_eq(passed, [unit.character_id], "UT-ENEMY-D02: %s やり過ごしシグナル" % c[0])

## UT-ENEMY-N07: 同じ距離のときの優先順位は、登録順によらず 主人公＞炎＞風＞水＞土
func test_witch_target_priority_independent_of_order() -> void:
    var tm = TurnManager.new()
    var board = make_line_board(3)
    var ids = ["GIRL_EARTH", "GIRL_WATER", "GIRL_WIND", "GIRL_FIRE", "HERO"]  # 優先度の低い順に登録する
    var chars: Array[CharacterData] = []
    for id in ids:
        chars.append(CharacterData.new(id, id, Vector2i(0, 0)))  # 全員が距離2の同じマス
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(2, 0))
    tm.setup_stage(board, chars, [witch], "STAGE_TEST")
    for expected in ["HERO", "GIRL_FIRE", "GIRL_WIND", "GIRL_WATER", "GIRL_EARTH"]:
        var target = tm.select_witch_target(witch)
        assert_eq(target.character_id if target else "", expected, "UT-ENEMY-N07: 同じ距離なら %s を狙う" % expected)
        tm.characters[expected].is_burrowed = true  # 狙われたキャラを潜行させて次の候補を見る
    assert_null(tm.select_witch_target(witch), "UT-ENEMY-N07: 全員潜行したらターゲットなし")

## UT-ENEMY-B03: 通路でたどり着けないキャラは狙わない。たどり着けるキャラがいなければ初期位置へ戻る
func test_witch_ignores_unreachable_units() -> void:
    var board = make_line_board(4)
    board.add_cell(CellData.new(Vector2i(9, 9)))  # どこにもつながっていない孤立マス
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(9, 9))
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(3, 0))
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    tm.setup_stage(board, [hero, girl], [witch], "STAGE_TEST")
    var target = tm.select_witch_target(witch)
    assert_eq(target.character_id if target else "", "GIRL_FIRE", "UT-ENEMY-B03: 遠くてもたどり着ける少女を狙う")

    var tm2 = TurnManager.new()
    var hero2 = CharacterData.new("HERO", "主人公", Vector2i(9, 9))
    var w2 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    tm2.setup_stage(board, [hero2], [w2], "STAGE_TEST")
    assert_null(tm2.select_witch_target(w2), "UT-ENEMY-B03: たどり着けるキャラがいなければターゲットなし")
    w2.current_coord = Vector2i(3, 0)
    assert_eq(tm2.plan_enemy_path(w2), [Vector2i(3, 0), Vector2i(2, 0), Vector2i(1, 0)] as Array[Vector2i], "UT-ENEMY-B03: ターゲットがいなければ初期位置へ2歩戻る")
    w2.initial_coord = Vector2i(9, 9)
    assert_eq(tm2.plan_enemy_path(w2), [Vector2i(3, 0)] as Array[Vector2i], "UT-ENEMY-B03: 初期位置にもたどり着けなければその場にとどまる")

## UT-ENEMY-E03: 魔女だけ・盤面だけが未設定
func test_witch_move_partial_input() -> void:
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(1, 0))
    tm.setup_stage(make_line_board(3), [hero], [witch], "STAGE_TEST")
    assert_eq(tm.step_enemy(null, Vector2i(0, 0)).get("result"), "ERROR", "UT-ENEMY-E03: 盤面ありでも魔女nullはERROR")
    assert_true(tm.plan_enemy_path(null).is_empty(), "UT-ENEMY-E03: 盤面ありでも魔女nullの経路は空")
    tm.board = null
    assert_true(tm.plan_enemy_path(witch).is_empty(), "UT-ENEMY-E03: 魔女ありでも盤面なしの経路は空")

## UT-ENEMY-N08: 魔女の1歩で出るシグナル（移動・捕縛・ゲームオーバー・やり過ごし）
func test_witch_step_signals() -> void:
    var board = make_line_board(4)
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(3, 0))
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(1, 0))
    var earth = CharacterData.new("GIRL_EARTH", "土の少女", Vector2i(2, 0))
    earth.is_burrowed = true
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    tm.setup_stage(board, [hero, girl, earth], [witch], "STAGE_TEST")
    var log = record_signals(tm, ["enemy_step_moved", "unit_killed", "burrow_pass_succeeded", "game_over_triggered"])

    tm.step_enemy(witch, Vector2i(1, 0))
    assert_eq(log[0], ["enemy_step_moved", "WITCH_1", Vector2i(0, 0), Vector2i(1, 0), null, null], "UT-ENEMY-N08: 移動のシグナル（魔女ID・移動元・移動先）")
    assert_eq(signals_named(log, "unit_killed"), [["unit_killed", "GIRL_FIRE", null, null, null, null]], "UT-ENEMY-N08: 少女が倒されたシグナル")
    tm.step_enemy(witch, Vector2i(2, 0))
    assert_eq(signals_named(log, "burrow_pass_succeeded"), [["burrow_pass_succeeded", "GIRL_EARTH", "WITCH_1", null, null, null]], "UT-ENEMY-N08: 潜行中はやり過ごしのシグナル")
    assert_ne(tm.current_phase, Enums.TurnPhase.GAME_OVER, "UT-ENEMY-N08: まだゲームオーバーではない")
    tm.step_enemy(witch, Vector2i(3, 0))
    assert_eq(signals_named(log, "game_over_triggered").size(), 1, "UT-ENEMY-N08: 主人公を捕まえるとゲームオーバーのシグナル")
    assert_eq(tm.current_phase, Enums.TurnPhase.GAME_OVER, "UT-ENEMY-N08: ゲームオーバー状態になる")

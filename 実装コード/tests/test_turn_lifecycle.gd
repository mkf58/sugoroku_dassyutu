class_name TestTurnLifecycle
extends TestCase

func run_all() -> void:
    test_turn_advance_and_reselection()
    test_girl_revives_after_three_turns()
    test_witch_revives_after_two_turns()
    test_select_character_fails_when_dead()
    test_select_character_fails_when_acted()
    test_select_character_fails_when_skipped()
    test_select_character_fails_not_found()
    test_revive_exact_turn_boundary()
    test_multiple_allies_sequential_action()
    test_girl_death_during_step_movement()
    test_revived_witch_captures_girl()
    test_revived_witch_captures_hero_game_over()
    test_revive_capture_decision()
    test_stun_decrements_on_turn_end()
    test_stun_end_captures_unit_on_same_cell()
    test_earth_stun_lasts_two_enemy_turns()
    test_girl_revive_onto_witch_decision()
    test_skipped_unit_consumes_turn()
    test_setup_select_and_start_turn()
    test_revive_returns_to_initial_coord()
    test_unit_data_state_changes()
    test_tick_revive_invalid_state()

## UT-TURN-N01: ターン進行と行動リセット
func test_turn_advance_and_reselection() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    hero.has_acted = true
    tm.setup_stage(board, [hero], [], "STAGE_TEST")
    
    tm.end_turn_and_advance()
    assert_eq(tm.current_turn, 2, "UT-TURN-N01: ターン数が2へ増加")
    assert_false(hero.has_acted, "UT-TURN-N01: has_actedがfalseへリセット")
    assert_true(tm.select_character("HERO"), "UT-TURN-N01: 主人公が再選択可能")
    assert_eq(tm.current_phase, Enums.TurnPhase.PLAYER_ACTION_SELECT, "UT-TURN-N01: PLAYER_ACTION_SELECTへ遷移")

## UT-TURN-N02: 少女の3ターン復活
func test_girl_revives_after_three_turns() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    girl.kill() # revive_turn_count = 3
    tm.setup_stage(board, [girl], [], "STAGE_TEST")
    
    # 1ターン経過
    tm.end_turn_and_advance()
    assert_false(girl.is_alive, "UT-TURN-N02: 1ターン目は死亡中")
    assert_eq(girl.revive_turn_count, 2, "UT-TURN-N02: カウント2")
    
    # 2ターン経過
    tm.end_turn_and_advance()
    assert_false(girl.is_alive, "UT-TURN-N02: 2ターン目は死亡中")
    assert_eq(girl.revive_turn_count, 1, "UT-TURN-N02: カウント1")
    
    # 3ターン経過
    tm.end_turn_and_advance()
    assert_true(girl.is_alive, "UT-TURN-N02: 3ターン目で復活")
    assert_eq(girl.revive_turn_count, 0, "UT-TURN-N02: カウント0")
    assert_eq(girl.current_coord, Vector2i(0, 0), "UT-TURN-N02: 初期位置復帰")

## UT-TURN-N03: 魔女の2ターン復活
func test_witch_revives_after_two_turns() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    var witch = EnemyData.new("WITCH", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    witch.defeat() # is_alive = false, revive_turn_count = 2
    tm.setup_stage(board, [], [witch], "STAGE_TEST")
    
    # 1ターン経過
    tm.end_turn_and_advance()
    assert_false(witch.is_alive, "UT-TURN-N03: 1ターン目は撃破中")
    assert_eq(witch.revive_turn_count, 1, "UT-TURN-N03: カウント1")
    
    # 2ターン経過
    tm.end_turn_and_advance()
    assert_true(witch.is_alive, "UT-TURN-N03: 2ターン目で復活")
    assert_eq(witch.revive_turn_count, 0, "UT-TURN-N03: カウント0")

## UT-TURN-E01: 死亡中ユニットの選択拒否
func test_select_character_fails_when_dead() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    girl.is_alive = false
    tm.setup_stage(board, [girl], [], "STAGE_TEST")
    
    assert_false(tm.select_character("GIRL_FIRE"), "UT-TURN-E01: 死亡中のユニットは選択不可")

## UT-TURN-E02: 行動済みユニットの選択拒否
func test_select_character_fails_when_acted() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    hero.has_acted = true
    tm.setup_stage(board, [hero], [], "STAGE_TEST")
    
    assert_false(tm.select_character("HERO"), "UT-TURN-E02: 行動済みのユニットは選択不可")

## UT-TURN-E03: 1回休みユニットの選択拒否
func test_select_character_fails_when_skipped() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    hero.is_skipped = true
    tm.setup_stage(board, [hero], [], "STAGE_TEST")
    
    assert_false(tm.select_character("HERO"), "UT-TURN-E03: 1回休みのユニットは選択不可")

## UT-TURN-E04: 未登録キャラクターIDの選択拒否
func test_select_character_fails_not_found() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    tm.setup_stage(board, [], [], "STAGE_TEST")
    
    assert_false(tm.select_character("NON_EXISTENT_HERO"), "UT-TURN-E04: 未登録ユニットは選択不可")

## UT-TURN-B01: 復活境界値の検証
func test_revive_exact_turn_boundary() -> void:
    var girl = CharacterData.new("GIRL_1", "少女", Vector2i(0, 0))
    girl.kill() # revive_turn_count = 3
    
    girl.tick_revive() # 3 -> 2
    assert_false(girl.is_alive, "UT-TURN-B01: カウント2では依然死亡")
    girl.tick_revive() # 2 -> 1
    assert_false(girl.is_alive, "UT-TURN-B01: カウント1でも依然死亡")
    girl.tick_revive() # 1 -> 0
    assert_true(girl.is_alive, "UT-TURN-B01: カウント0で即座に復活")

## UT-TURN-N04: 複数味方ユニットの順次行動制御
func test_multiple_allies_sequential_action() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    board.add_cell(CellData.new(Vector2i(1, 0), Enums.CellType.NORMAL))
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(1, 0))
    tm.setup_stage(board, [hero, girl], [], "STAGE_TEST")

    # 主人公の選択・行動
    assert_true(tm.select_character("HERO"), "UT-TURN-N04: 最初は主人公が選択可能")
    hero.has_acted = true
    assert_false(tm.select_character("HERO"), "UT-TURN-N04: 主人公は行動後選択不可")

    # 少女の選択・行動
    assert_true(tm.select_character("GIRL_FIRE"), "UT-TURN-N04: 主人公行動後、少女が選択可能")
    girl.has_acted = true
    assert_false(tm.select_character("GIRL_FIRE"), "UT-TURN-N04: 少女も行動後選択不可")

    # ターン終了と次ターンのリセット
    tm.end_turn_and_advance()
    assert_false(hero.has_acted, "UT-TURN-N04: ターン経過で主人公行動リセット")
    assert_false(girl.has_acted, "UT-TURN-N04: ターン経過で少女行動リセット")
    assert_true(tm.select_character("HERO"), "UT-TURN-N04: 次ターンで再び主人公選択可能")

## UT-TURN-N05: 少女が魔女マスへ侵入した際の殺害判定（ゲームオーバーにならず少女のみ死亡）
func test_girl_death_during_step_movement() -> void:
    var tm = TurnManager.new()
    var board = GridBoard.new()
    board.add_cell(CellData.new(Vector2i(0, 0), Enums.CellType.NORMAL))
    board.add_cell(CellData.new(Vector2i(1, 0), Enums.CellType.NORMAL))
    board.connect_cells(Vector2i(0, 0), Vector2i(1, 0))
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    var witch = EnemyData.new("WITCH", Enums.EnemyType.TRACKING, Vector2i(1, 0))
    tm.setup_stage(board, [hero, girl], [witch], "STAGE_TEST")

    var step_res = tm.step_unit(girl, Vector2i(1, 0), 0)
    assert_eq(step_res.get("result"), "GIRL_DIED", "UT-TURN-N05: 少女が魔女マスに到達するとGIRL_DIEDを返す")
    assert_false(girl.is_alive, "UT-TURN-N05: 少女の生存フラグがfalseになる")
    assert_eq(girl.revive_turn_count, 3, "UT-TURN-N05: 復活カウントが3にセットされる")
    assert_true(hero.is_alive, "UT-TURN-N05: 主人公は生存のまま")
    assert_ne(tm.current_phase, Enums.TurnPhase.GAME_OVER, "UT-TURN-N05: 少女死亡時はゲームオーバーにならない")


## UT-TURN-N06: 復活した魔女が復活位置にいる少女を捕縛する
func test_revived_witch_captures_girl() -> void:
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(2, 0))
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(1, 0))
    girl.current_coord = Vector2i(0, 0) # 魔女の初期位置に停止中
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    witch.defeat()
    witch.revive_turn_count = 1 # このターン終了で復活
    tm.setup_stage(make_line_board(3), [hero, girl], [witch], "STAGE_TEST")
    var killed: Array = []
    tm.unit_killed.connect(func(uid): killed.append(uid))

    tm.end_turn_and_advance()
    assert_true(witch.is_alive, "UT-TURN-N06: 魔女が復活する")
    assert_false(girl.is_alive, "UT-TURN-N06: 復活位置の少女が捕縛される")
    assert_eq(girl.revive_turn_count, 3, "UT-TURN-N06: 少女の復活カウントが3")
    assert_eq(killed, ["GIRL_FIRE"], "UT-TURN-N06: unit_killedが少女IDで発行される")
    assert_true(hero.is_alive, "UT-TURN-N06: 別マスの主人公は無事")
    assert_eq(tm.current_phase, Enums.TurnPhase.PLAYER_UNIT_SELECT, "UT-TURN-N06: 少女捕縛ではゲームオーバーにならず次ターンへ")
    assert_eq(tm.current_turn, 2, "UT-TURN-N06: ターン数が進む")

## UT-TURN-N07: 復活した魔女が復活位置にいる主人公を捕縛するとゲームオーバー
func test_revived_witch_captures_hero_game_over() -> void:
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(2, 0))
    hero.current_coord = Vector2i(0, 0)
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    witch.defeat()
    witch.revive_turn_count = 1
    tm.setup_stage(make_line_board(3), [hero], [witch], "STAGE_TEST")
    var reasons: Array = []
    tm.game_over_triggered.connect(func(r): reasons.append(r))

    tm.end_turn_and_advance()
    assert_true(witch.is_alive, "UT-TURN-N07: 魔女が復活する")
    assert_eq(tm.current_phase, Enums.TurnPhase.GAME_OVER, "UT-TURN-N07: ゲームオーバーになる")
    assert_eq(reasons.size(), 1, "UT-TURN-N07: game_over_triggeredが1回発行される")
    assert_eq(tm.current_turn, 1, "UT-TURN-N07: 次のプレイヤーターンを始めない")

## UT-TURN-D01: デシジョンテーブル：魔女復活時の捕縛判定
func test_revive_capture_decision() -> void:
    # Case 1: 復活位置にいるが潜行中 -> やり過ごし
    var tm1 = TurnManager.new()
    var girl1 = CharacterData.new("GIRL_EARTH", "土の少女", Vector2i(1, 0))
    girl1.current_coord = Vector2i(0, 0)
    girl1.is_burrowed = true
    var w1 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    w1.defeat()
    w1.revive_turn_count = 1
    tm1.setup_stage(make_line_board(3), [girl1], [w1], "STAGE_TEST")
    var passed: Array = []
    tm1.burrow_pass_succeeded.connect(func(uid, eid): passed.append([uid, eid]))
    tm1.end_turn_and_advance()
    assert_true(w1.is_alive, "UT-TURN-D01: Case1 魔女は復活")
    assert_true(girl1.is_alive, "UT-TURN-D01: Case1 潜行中の少女は捕縛されない")
    assert_eq(passed, [["GIRL_EARTH", "WITCH_1"]], "UT-TURN-D01: Case1 やり過ごしシグナルが発行される")

    # Case 2: 復活位置以外にいる -> 捕縛されない
    var tm2 = TurnManager.new()
    var girl2 = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(1, 0))
    var w2 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    w2.defeat()
    w2.revive_turn_count = 1
    tm2.setup_stage(make_line_board(3), [girl2], [w2], "STAGE_TEST")
    tm2.end_turn_and_advance()
    assert_true(w2.is_alive, "UT-TURN-D01: Case2 魔女は復活")
    assert_true(girl2.is_alive, "UT-TURN-D01: Case2 別マスの少女は無事")

    # Case 3: 復活位置にいるが、まだ復活しない（カウント2→1） -> 捕縛されない
    var tm3 = TurnManager.new()
    var girl3 = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(1, 0))
    girl3.current_coord = Vector2i(0, 0)
    var w3 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    w3.defeat() # カウント2
    tm3.setup_stage(make_line_board(3), [girl3], [w3], "STAGE_TEST")
    tm3.end_turn_and_advance()
    assert_false(w3.is_alive, "UT-TURN-D01: Case3 魔女はまだ復活しない")
    assert_true(girl3.is_alive, "UT-TURN-D01: Case3 復活前なので少女は無事")

    # Case 4: もともと生存中の魔女と同じマスにいる（復活ではない） -> ターン終了処理では捕縛しない
    var tm4 = TurnManager.new()
    var girl4 = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    var w4 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    tm4.setup_stage(make_line_board(3), [girl4], [w4], "STAGE_TEST")
    tm4.end_turn_and_advance()
    assert_true(girl4.is_alive, "UT-TURN-D01: Case4 復活でない魔女はターン終了時に捕縛しない")

## UT-TURN-N08: スタンはターン終了で1減り、魔女は次のターンから行動できる
func test_stun_decrements_on_turn_end() -> void:
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(2, 0))
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    witch.stun_turns = 1
    tm.setup_stage(make_line_board(3), [hero], [witch], "STAGE_TEST")
    tm.end_turn_and_advance()
    assert_eq(witch.stun_turns, 0, "UT-TURN-N08: ターン終了でスタンが0になる")
    tm.end_turn_and_advance()
    assert_eq(witch.stun_turns, 0, "UT-TURN-N08: 0より小さくならない")

## UT-TURN-N09: スタンが解けた瞬間、同じマスにいる地上のキャラを捕縛する（潜行中はやり過ごし）
func test_stun_end_captures_unit_on_same_cell() -> void:
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(2, 0))
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    var earth = CharacterData.new("GIRL_EARTH", "土の少女", Vector2i(1, 0))
    earth.is_burrowed = true
    var w1 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    w1.stun_turns = 1
    var w2 = EnemyData.new("WITCH_2", Enums.EnemyType.TRACKING, Vector2i(1, 0))
    w2.stun_turns = 1
    tm.setup_stage(make_line_board(3), [hero, girl, earth], [w1, w2], "STAGE_TEST")
    tm.end_turn_and_advance()
    assert_false(girl.is_alive, "UT-TURN-N09: スタンが解けた魔女と同じマスの少女は捕縛される")
    assert_true(earth.is_alive, "UT-TURN-N09: 潜行中の少女はやり過ごす")
    assert_eq(tm.current_phase, Enums.TurnPhase.PLAYER_UNIT_SELECT, "UT-TURN-N09: 少女の捕縛では次ターンへ進む")

    var tm2 = TurnManager.new()
    var hero2 = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    var w3 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    w3.stun_turns = 1
    tm2.setup_stage(make_line_board(3), [hero2], [w3], "STAGE_TEST")
    tm2.end_turn_and_advance()
    assert_eq(tm2.current_phase, Enums.TurnPhase.GAME_OVER, "UT-TURN-N09: スタンが解けた魔女と同じマスの主人公はゲームオーバー")

    # スタンがまだ残る（2→1）なら捕縛しない
    var tm3 = TurnManager.new()
    var girl3 = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    var w4 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    w4.stun_turns = 2
    tm3.setup_stage(make_line_board(3), [girl3], [w4], "STAGE_TEST")
    tm3.end_turn_and_advance()
    assert_true(girl3.is_alive, "UT-TURN-N09: スタンが残っている間は捕縛しない")

## UT-TURN-N10: 土魔術のスタンは魔女ターン2回分続き、その間のプレイヤーターンも無害
func test_earth_stun_lasts_two_enemy_turns() -> void:
    var tm = TurnManager.new()
    var earth_girl = CharacterData.new("GIRL_EARTH", "土の少女", Vector2i(2, 0))
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    tm.setup_stage(make_line_board(3), [earth_girl], [witch], "STAGE_TEST")

    assert_true(tm.execute_earth("GIRL_EARTH", "WITCH_1"), "UT-TURN-N10: スタン成功")
    assert_eq(witch.stun_turns, TurnManager.EARTH_STUN_TURNS, "UT-TURN-N10: スタンは2")
    assert_false(witch.is_dangerous(), "UT-TURN-N10: 詠唱したターン（1回目の魔女ターン前）は無害")
    tm.end_turn_and_advance()
    assert_eq(witch.stun_turns, 1, "UT-TURN-N10: 1回目のターン終了で1")
    assert_false(witch.is_dangerous(), "UT-TURN-N10: 次のプレイヤーターンも無害（2回目の魔女ターンも休み）")
    tm.end_turn_and_advance()
    assert_eq(witch.stun_turns, 0, "UT-TURN-N10: 2回目のターン終了で解除")
    assert_true(witch.is_dangerous(), "UT-TURN-N10: 解除後は捕縛判定あり")

## UT-TURN-D02: デシジョンテーブル：少女が復活する初期位置に魔女がいる場合（PLAN.md A101）
func test_girl_revive_onto_witch_decision() -> void:
    # Case 1: 通常の魔女がいる -> 復活した瞬間に再び捕まり、復活カウントは3から
    var tm1 = TurnManager.new()
    var hero1 = CharacterData.new("HERO", "主人公", Vector2i(2, 0))
    var girl1 = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    girl1.kill()
    girl1.revive_turn_count = 1
    var w1 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(1, 0))
    w1.current_coord = Vector2i(0, 0)
    tm1.setup_stage(make_line_board(3), [hero1, girl1], [w1], "STAGE_TEST")
    var killed: Array = []
    tm1.unit_killed.connect(func(uid): killed.append(uid))
    tm1.end_turn_and_advance()
    assert_false(girl1.is_alive, "UT-TURN-D02: Case1 復活した瞬間に再び捕まる")
    assert_eq(girl1.revive_turn_count, 3, "UT-TURN-D02: Case1 復活カウントは3から")
    assert_eq(killed, ["GIRL_FIRE"], "UT-TURN-D02: Case1 unit_killedが発行される")
    assert_eq(tm1.current_phase, Enums.TurnPhase.PLAYER_UNIT_SELECT, "UT-TURN-D02: Case1 ゲームオーバーにならず次ターンへ")
    assert_eq(tm1.current_turn, 2, "UT-TURN-D02: Case1 ターンは進む")

    # Case 2: スタン中（このターンでは解けない）の魔女がいる -> 無事に復活
    var tm2 = TurnManager.new()
    var girl2 = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    girl2.kill()
    girl2.revive_turn_count = 1
    var w2 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(1, 0))
    w2.current_coord = Vector2i(0, 0)
    w2.stun_turns = 2
    tm2.setup_stage(make_line_board(3), [girl2], [w2], "STAGE_TEST")
    tm2.end_turn_and_advance()
    assert_true(girl2.is_alive, "UT-TURN-D02: Case2 スタン中の魔女なら無事に復活")

    # Case 3: 魔女が別のマスにいる -> 無事に復活
    var tm3 = TurnManager.new()
    var girl3 = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    girl3.kill()
    girl3.revive_turn_count = 1
    var w3 = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(2, 0))
    tm3.setup_stage(make_line_board(3), [girl3], [w3], "STAGE_TEST")
    tm3.end_turn_and_advance()
    assert_true(girl3.is_alive, "UT-TURN-D02: Case3 魔女がいなければ無事に復活")
    assert_eq(girl3.current_coord, Vector2i(0, 0), "UT-TURN-D02: Case3 初期位置に復活")

## UT-TURN-N11: 1回休みのユニットは次のターン開始時に自動で行動済みになり、その次のターンから動ける
func test_skipped_unit_consumes_turn() -> void:
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    tm.setup_stage(make_line_board(2), [hero], [], "STAGE_TEST")
    hero.is_skipped = true
    hero.has_acted = true
    tm.end_turn_and_advance()
    assert_false(hero.is_skipped, "UT-TURN-N11: 休みは1回で消化される")
    assert_true(hero.has_acted, "UT-TURN-N11: 休みのターンは行動済み")
    assert_false(tm.select_character("HERO"), "UT-TURN-N11: 休みのターンは選択できない")
    tm.end_turn_and_advance()
    assert_false(hero.has_acted, "UT-TURN-N11: 次のターンは行動できる")
    assert_true(tm.select_character("HERO"), "UT-TURN-N11: 次のターンは選択できる")

## UT-TURN-N12: ステージ開始・ユニット選択・プレイヤーターン開始の状態とシグナル
func test_setup_select_and_start_turn() -> void:
    var tm = TurnManager.new()
    assert_eq(tm.current_turn, 1, "UT-TURN-N12: 作った直後は1ターン目")
    var board = make_line_board(3)
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(2, 0))
    tm.setup_stage(board, [hero], [witch], "STAGE_1")
    tm.current_turn = 5
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(1, 0))
    tm.setup_stage(board, [girl], [], "STAGE_2")
    assert_eq(tm.characters.keys(), ["GIRL_FIRE"], "UT-TURN-N12: 別ステージを始めると前のキャラは消える")
    assert_true(tm.enemies.is_empty(), "UT-TURN-N12: 別ステージを始めると前の魔女は消える")
    assert_eq(tm.current_turn, 1, "UT-TURN-N12: ターン数は1に戻る")

    var log = record_signals(tm, ["unit_selected", "turn_changed"])
    assert_true(tm.select_character("GIRL_FIRE"), "UT-TURN-N12: 選択成功")
    assert_eq(tm.active_character_id, "GIRL_FIRE", "UT-TURN-N12: 選択中のキャラが記録される")
    assert_eq(tm.current_phase, Enums.TurnPhase.PLAYER_ACTION_SELECT, "UT-TURN-N12: 行動選択へ進む")
    assert_eq(log, [["unit_selected", "GIRL_FIRE", null, null, null, null]], "UT-TURN-N12: 選択のシグナル")
    tm.current_phase = Enums.TurnPhase.ENEMY_THINKING
    tm.start_player_turn()
    assert_eq(tm.active_character_id, "", "UT-TURN-N12: ターン開始で選択が解除される")
    assert_eq(tm.current_phase, Enums.TurnPhase.PLAYER_UNIT_SELECT, "UT-TURN-N12: ターン開始でユニット選択へ")
    assert_eq(signals_named(log, "turn_changed"), [["turn_changed", 1, Enums.TurnPhase.PLAYER_UNIT_SELECT, null, null, null]], "UT-TURN-N12: ターン開始のシグナル（ターン数・状態）")

## UT-TURN-N13: 復活したキャラ・魔女は初期位置に戻り、ターンは進む
func test_revive_returns_to_initial_coord() -> void:
    var board = make_line_board(5)
    var tm = TurnManager.new()
    var hero = CharacterData.new("HERO", "主人公", Vector2i(0, 0))
    var girl = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(1, 0))
    var witch = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(4, 0))
    tm.setup_stage(board, [hero, girl], [witch], "STAGE_TEST")
    girl.current_coord = Vector2i(3, 0)
    girl.kill()
    witch.current_coord = Vector2i(2, 0)
    witch.defeat()
    tm.end_turn_and_advance()
    tm.end_turn_and_advance()
    assert_true(witch.is_alive, "UT-TURN-N13: 魔女は2ターンで復活")
    assert_eq(witch.current_coord, Vector2i(4, 0), "UT-TURN-N13: 魔女は初期位置で復活")
    tm.end_turn_and_advance()
    assert_true(girl.is_alive, "UT-TURN-N13: 少女は3ターンで復活")
    assert_eq(girl.current_coord, Vector2i(1, 0), "UT-TURN-N13: 少女は初期位置で復活")
    assert_eq(tm.current_turn, 4, "UT-TURN-N13: 魔女のいない初期位置で復活したときはターンが進む")

## UT-TURN-N14: キャラ・魔女のデータの初期状態と状態変化
func test_unit_data_state_changes() -> void:
    var c = CharacterData.new("GIRL_EARTH", "土の少女", Vector2i(2, 3))
    assert_eq([c.name, c.initial_coord, c.current_coord], ["土の少女", Vector2i(2, 3), Vector2i(2, 3)], "UT-TURN-N14: 名前・初期位置")
    assert_eq([c.is_alive, c.has_acted, c.revive_turn_count, c.is_burrowed, c.is_skipped], [true, false, 0, false, false], "UT-TURN-N14: キャラの初期状態")
    c.is_skipped = true
    c.reset_turn_state()
    assert_eq([c.is_skipped, c.has_acted], [false, true], "UT-TURN-N14: 1回休みはターン開始で行動済みになり、休みは解ける")
    c.reset_turn_state()
    assert_false(c.has_acted, "UT-TURN-N14: 次のターンは行動できる")
    c.is_burrowed = true
    c.kill()
    assert_eq([c.is_alive, c.is_burrowed, c.revive_turn_count], [false, false, 3], "UT-TURN-N14: 倒されると潜行は解け、復活まで3")
    c.has_acted = true
    c.revive_turn_count = 1
    assert_true(c.tick_revive(), "UT-TURN-N14: 復活")
    assert_false(c.has_acted, "UT-TURN-N14: 復活したキャラは未行動")

    var e = EnemyData.new("WITCH_1", Enums.EnemyType.PATROL, Vector2i(4, 5))
    assert_eq([e.enemy_type, e.initial_coord, e.current_coord], [Enums.EnemyType.PATROL, Vector2i(4, 5), Vector2i(4, 5)], "UT-TURN-N14: 魔女の種類・初期位置")
    assert_eq([e.is_alive, e.revive_turn_count, e.patrol_index, e.stun_turns, e.stun_immune_turns], [true, 0, 0, 0, 0], "UT-TURN-N14: 魔女の初期状態")
    e.stun_turns = 1
    e.stun_immune_turns = 1
    e.defeat()
    assert_eq([e.is_alive, e.revive_turn_count, e.stun_turns, e.stun_immune_turns], [false, 2, 0, 0], "UT-TURN-N14: 倒されるとスタンと再スタン不可は消え、復活まで2")

## UT-TURN-E05: 復活カウントがおかしい状態では復活処理をしない
func test_tick_revive_invalid_state() -> void:
    var c = CharacterData.new("GIRL_FIRE", "炎の少女", Vector2i(0, 0))
    c.is_alive = false
    c.revive_turn_count = 0
    assert_false(c.tick_revive(), "UT-TURN-E05: 倒れていて復活カウント0のキャラは復活しない")
    assert_eq([c.is_alive, c.revive_turn_count], [false, 0], "UT-TURN-E05: キャラの状態は変わらない")
    var alive = CharacterData.new("GIRL_WIND", "風の少女", Vector2i(0, 0))
    alive.revive_turn_count = 2
    assert_false(alive.tick_revive(), "UT-TURN-E05: 生きているキャラは復活処理しない")
    assert_eq(alive.revive_turn_count, 2, "UT-TURN-E05: 生きているキャラのカウントは減らない")
    var e = EnemyData.new("WITCH_1", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    e.is_alive = false
    assert_false(e.tick_revive(), "UT-TURN-E05: 倒れていて復活カウント0の魔女は復活しない")
    assert_false(e.is_alive, "UT-TURN-E05: 魔女は倒れたまま")
    var e2 = EnemyData.new("WITCH_2", Enums.EnemyType.TRACKING, Vector2i(0, 0))
    e2.revive_turn_count = 2
    assert_false(e2.tick_revive(), "UT-TURN-E05: 生きている魔女は復活処理しない")
    assert_eq(e2.revive_turn_count, 2, "UT-TURN-E05: 生きている魔女のカウントは減らない")

class_name TestSceneManager
extends TestCase

const SceneManagerScript = preload("res://src/core/scene_manager.gd")

func run_all() -> void:
    test_change_scene_registers_target()
    test_scene_param_get_and_set()
    test_convenience_methods()
    test_prevent_double_transition()
    test_invalid_param_key()
    test_empty_params_dictionary()
    test_unit_piece_does_not_block_clicks()
    test_fade_overlay_setup()
    test_transition_signals()
    test_has_save_data()
    test_ready_creates_fade_overlay_by_default()

## UT-SCENE-N04: 盤面のコマ（UnitPiece）はクリックを受け取らず、下のマスへ通すこと
func test_unit_piece_does_not_block_clicks() -> void:
    var piece = load("res://scenes/unit_piece.tscn").instantiate()
    var controls: Array = []
    for child in piece.get_children():
        if child is Control:
            controls.append(child)
    assert_true(controls.size() > 0, "UT-SCENE-N04: コマにControlの子ノードがあること")
    for c in controls:
        assert_eq(c.mouse_filter, Control.MOUSE_FILTER_IGNORE, "UT-SCENE-N04: %s はマウスを無視すること" % c.name)
    piece.free()

## UT-SCENE-N01: 遷移要求時に目的シーンとパラメータが正しく記録されること
func test_change_scene_registers_target() -> void:
    var sm = SceneManagerScript.new()
    sm.is_test_mode = true
    
    sm.change_scene("res://scenes/test_target.tscn", {"stage_id": "STAGE_1", "score": 100}, false)
    assert_eq(sm.target_scene_path, "res://scenes/test_target.tscn", "UT-SCENE-N01: 遷移先パスが記録されること")
    assert_eq(sm.get_param("stage_id"), "STAGE_1", "UT-SCENE-N01: 渡したパラメータが保持されること")
    assert_eq(sm.get_param("score"), 100, "UT-SCENE-N01: 数値パラメータが保持されること")

## UT-SCENE-N02: パラメータの設定・取得・デフォルト値返却
func test_scene_param_get_and_set() -> void:
    var sm = SceneManagerScript.new()
    sm.is_test_mode = true
    
    sm.set_param("hero_alive", true)
    assert_eq(sm.get_param("hero_alive"), true, "UT-SCENE-N02: set_paramした値がget_paramで取得できること")

## UT-SCENE-N03: 定数パスへの簡易遷移メソッド
func test_convenience_methods() -> void:
    var sm = SceneManagerScript.new()
    sm.is_test_mode = true
    
    sm.change_to_title(false)
    assert_eq(sm.target_scene_path, sm.SCENE_TITLE, "UT-SCENE-N03: change_to_titleでSCENE_TITLEがターゲットになること")
    
    sm.change_to_main_game("STAGE_2", false)
    assert_eq(sm.target_scene_path, sm.SCENE_MAIN_GAME, "UT-SCENE-N03: change_to_main_gameでSCENE_MAIN_GAMEがターゲットになること")
    assert_eq(sm.get_param("stage_id"), "STAGE_2", "UT-SCENE-N03: 指定ステージIDがパラメータに保存されること")

## UT-SCENE-E01: 遷移中フラグ中の重複実行防御
func test_prevent_double_transition() -> void:
    var sm = SceneManagerScript.new()
    sm.is_test_mode = true
    sm.is_transitioning = true
    
    sm.target_scene_path = "res://scenes/original.tscn"
    sm.change_scene("res://scenes/hacked.tscn", {}, false)
    assert_eq(sm.target_scene_path, "res://scenes/original.tscn", "UT-SCENE-E01: is_transitioning中は新たな遷移要求が無視されること")

## UT-SCENE-E02: 存在しないキーのデフォルト値取得
func test_invalid_param_key() -> void:
    var sm = SceneManagerScript.new()
    sm.is_test_mode = true
    
    var val = sm.get_param("non_existing_key", "default_val")
    assert_eq(val, "default_val", "UT-SCENE-E02: 未定義キーは指定のデフォルト値を返却すること")
    var nil_val = sm.get_param("another_missing")
    assert_eq(nil_val, null, "UT-SCENE-E02: デフォルト値省略時はnullを返却すること")

## UT-SCENE-B01: 空の辞書を渡した場合の境界動作
func test_empty_params_dictionary() -> void:
    var sm = SceneManagerScript.new()
    sm.is_test_mode = true
    
    sm.set_param("old_key", "old_val")
    sm.change_scene("res://scenes/another.tscn", {}, false)
    assert_eq(sm.target_scene_path, "res://scenes/another.tscn", "UT-SCENE-B01: 空辞書でも正常に遷移先が設定されること")
    assert_eq(sm.get_param("old_key"), "old_val", "UT-SCENE-B01: 空辞書渡しで既存パラメータは破壊されないこと")

## UT-SCENE-N05: 暗転用の画面（最前面の透明な黒、クリックは通す）を作る。テストモードでは作らない
func test_fade_overlay_setup() -> void:
    var sm = SceneManagerScript.new()
    sm._setup_fade_overlay()
    assert_not_null(sm.fade_layer, "UT-SCENE-N05: 暗転用のレイヤーがある")
    assert_eq([sm.fade_layer.layer, sm.fade_layer.name], [128, &"SceneManagerFadeLayer"], "UT-SCENE-N05: 最前面のレイヤー")
    assert_true(sm.fade_layer.get_parent() == sm, "UT-SCENE-N05: レイヤーは SceneManager の子")
    assert_true(sm.fade_rect.get_parent() == sm.fade_layer, "UT-SCENE-N05: 暗転用の矩形はレイヤーの子")
    assert_eq([sm.fade_rect.name, sm.fade_rect.color, sm.fade_rect.mouse_filter], [&"FadeRect", Color(0, 0, 0, 0), Control.MOUSE_FILTER_IGNORE], "UT-SCENE-N05: 透明な黒でクリックを通す")
    assert_eq([sm.fade_rect.anchor_right, sm.fade_rect.anchor_bottom], [1.0, 1.0], "UT-SCENE-N05: 画面全体を覆う")
    sm.free()
    var tm = SceneManagerScript.new()
    tm.is_test_mode = true
    tm._ready()
    assert_null(tm.fade_layer, "UT-SCENE-N05: テストモードでは作らない")
    tm.free()

## UT-SCENE-N06: 遷移のシグナルと遷移中フラグ（開始時は遷移中、完了したら解除）
func test_transition_signals() -> void:
    var sm = SceneManagerScript.new()
    sm.is_test_mode = true
    var seen: Array = []
    sm.transition_started.connect(func(path): seen.append(["started", path, sm.is_transitioning]))
    sm.transition_finished.connect(func(path): seen.append(["finished", path, sm.is_transitioning]))
    sm.change_scene("res://scenes/test_target.tscn", {}, false)
    assert_eq(seen, [["started", "res://scenes/test_target.tscn", true], ["finished", "res://scenes/test_target.tscn", false]], "UT-SCENE-N06: 開始（遷移中）→ 完了（遷移中でない）")
    sm.free()

## UT-SCENE-N07: セーブデータの有無（どれかのスロット、または中断データがあれば「つづきから」を出す）
func test_has_save_data() -> void:
    var dir = "user://test_saves_scene"
    var sm = SceneManagerScript.new()
    for s in range(1, SaveManager.SLOT_COUNT + 1):
        SaveManager.delete_slot(s, dir)
    SaveManager.delete_suspend(dir)
    assert_false(sm.has_save_data(dir), "UT-SCENE-N07: 何もなければなし")
    SaveManager.save_slot(2, SaveData.new_game("STAGE_1"), dir)
    assert_true(sm.has_save_data(dir), "UT-SCENE-N07: スロットだけでもあり")
    SaveManager.delete_slot(2, dir)
    var s = SuspendData.new()
    s.stage_id = "STAGE_1"
    SaveManager.save_suspend(s, dir)
    assert_true(sm.has_save_data(dir), "UT-SCENE-N07: 中断データだけでもあり")
    SaveManager.delete_suspend(dir)
    sm.free()

## UT-SCENE-N08: 既定（テストモードでない）で起動すると暗転用の画面を作る
func test_ready_creates_fade_overlay_by_default() -> void:
    var sm = SceneManagerScript.new()
    assert_false(sm.is_test_mode, "UT-SCENE-N08: 既定はテストモードでない")
    sm._ready()
    assert_not_null(sm.fade_layer, "UT-SCENE-N08: 暗転用のレイヤーを作る")
    assert_not_null(sm.fade_rect, "UT-SCENE-N08: 暗転用の矩形を作る")
    sm.free()

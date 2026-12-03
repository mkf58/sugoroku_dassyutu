class_name TestInventoryItems
extends TestCase

## 所持アイテム（賽）の単体テスト（UT-ITEM-*）。対象は src/core/inventory.gd

func run_all() -> void:
    test_fixed_dice_items_model()
    test_inventory_add_and_consume()
    test_dice_value_boundaries()
    test_inventory_empty_to_populated()
    test_inventory_invalid_operations()
    test_initial_inventory_uses_fixed_dice()

## UT-ITEM-N01: 固定出目ダイス（1〜6の賽）のモデル整合性
func test_fixed_dice_items_model() -> void:
    for v in range(1, 7):
        var dice = Inventory.make_fixed_dice(v)
        assert_eq(dice.get("value"), v, "UT-ITEM-N01: %dの賽の値は%d" % [v, v])
        assert_eq(dice.get("type"), Inventory.TYPE_FIXED_DICE, "UT-ITEM-N01: 種別はFIXED_DICE")
        assert_eq(dice.get("name"), "%dの賽" % v, "UT-ITEM-N01: 名称は「%dの賽」" % v)
        assert_false(str(dice.get("id", "")).is_empty(), "UT-ITEM-N01: IDが入る")
    assert_eq(Inventory.make_fixed_dice(3, "MY_ID").get("id"), "MY_ID", "UT-ITEM-N01: IDを指定できる")
    var a = Inventory.make_fixed_dice(2)
    var b = Inventory.make_fixed_dice(2)
    assert_ne(a.get("id"), b.get("id"), "UT-ITEM-N01: 同じ値の賽でもIDは重ならない")

## UT-ITEM-N02: インベントリへのアイテム追加・使用（指定IDの賽だけが取り出される）
func test_inventory_add_and_consume() -> void:
    var inventory: Array[Dictionary] = []
    assert_true(Inventory.add_item(inventory, Inventory.make_fixed_dice(1, "A")), "UT-ITEM-N02: 追加成功")
    Inventory.add_item(inventory, Inventory.make_fixed_dice(6, "B"))
    Inventory.add_item(inventory, Inventory.make_fixed_dice(3, "C"))
    assert_eq(inventory.size(), 3, "UT-ITEM-N02: インベントリ要素数は3")

    var used = Inventory.take_item(inventory, "B")
    assert_eq(used.get("id"), "B", "UT-ITEM-N02: 指定した賽が取り出される")
    assert_eq(used.get("value"), 6, "UT-ITEM-N02: 取り出した賽の値")
    assert_eq(inventory.size(), 2, "UT-ITEM-N02: 残数2")
    assert_eq(inventory[0].get("id"), "A", "UT-ITEM-N02: 他の賽は順番どおり残る(1)")
    assert_eq(inventory[1].get("id"), "C", "UT-ITEM-N02: 他の賽は順番どおり残る(2)")

## UT-ITEM-B01: 出目の境界値（1〜6。範囲外は丸める）
func test_dice_value_boundaries() -> void:
    assert_eq(Inventory.make_fixed_dice(Inventory.DICE_MIN).get("value"), 1, "UT-ITEM-B01: 最小出目は1")
    assert_eq(Inventory.make_fixed_dice(Inventory.DICE_MAX).get("value"), 6, "UT-ITEM-B01: 最大出目は6")
    assert_eq(Inventory.make_fixed_dice(0).get("value"), 1, "UT-ITEM-B01: 0は1に丸める")
    assert_eq(Inventory.make_fixed_dice(7).get("value"), 6, "UT-ITEM-B01: 7は6に丸める")

## UT-ITEM-B02: 空のインベントリで宝箱を開けると1件になり、使うと再び空になる
func test_inventory_empty_to_populated() -> void:
    var inventory: Array[Dictionary] = []
    assert_true(inventory.is_empty(), "UT-ITEM-B02: 初期は空")
    var got = Inventory.open_chest(inventory, 4)
    assert_eq(got.get("value"), 4, "UT-ITEM-B02: 宝箱から4の賽を入手")
    assert_eq(inventory.size(), 1, "UT-ITEM-B02: 入手後1件")
    assert_eq(inventory[0].get("id"), got.get("id"), "UT-ITEM-B02: 入手した賽が所持品に入る")
    Inventory.take_item(inventory, got.get("id"))
    assert_true(inventory.is_empty(), "UT-ITEM-B02: 使った後は再び空")

## UT-ITEM-E01: 存在しない賽の使用・不正なアイテムの追加は失敗し、所持品は変わらない
func test_inventory_invalid_operations() -> void:
    var inventory: Array[Dictionary] = []
    assert_true(Inventory.take_item(inventory, "NONE").is_empty(), "UT-ITEM-E01: 空の所持品からの使用は空の辞書")
    Inventory.add_item(inventory, Inventory.make_fixed_dice(2, "A"))
    assert_true(Inventory.take_item(inventory, "NONE").is_empty(), "UT-ITEM-E01: 存在しないIDの使用は空の辞書")
    assert_eq(inventory.size(), 1, "UT-ITEM-E01: 使用に失敗しても所持品は減らない")
    assert_false(Inventory.add_item(inventory, {}), "UT-ITEM-E01: 空の辞書は追加できない")
    assert_false(Inventory.add_item(inventory, {"name": "IDなし"}), "UT-ITEM-E01: IDのない辞書は追加できない")
    assert_eq(inventory.size(), 1, "UT-ITEM-E01: 追加に失敗しても所持品は増えない")

## UT-ITEM-N03: ゲーム開始時の所持品は1の賽1個（Inventory と同じ形）
func test_initial_inventory_uses_fixed_dice() -> void:
    var inv = SaveData.initial_inventory()
    assert_eq(inv.size(), 1, "UT-ITEM-N03: 初期所持品は1件")
    assert_eq(inv[0], Inventory.make_fixed_dice(1, "DICE_1_INIT"), "UT-ITEM-N03: 1の賽（ID: DICE_1_INIT）")

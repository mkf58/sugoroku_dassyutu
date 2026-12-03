class_name Inventory
extends RefCounted

## 所持アイテム（賽）の操作をまとめたもの。
## 所持品そのものは Array[Dictionary]（セーブ・中断データと同じ形）のまま扱い、ここでは操作だけを持つ。
## アイテム辞書の形: {"id", "name", "desc", "value", "type", "icon_text"}

const TYPE_FIXED_DICE: String = "FIXED_DICE"
const DICE_MIN: int = 1
const DICE_MAX: int = 6

## 自動採番用の連番（同じ時刻に作っても ID が重ならないようにする）
static var _id_seq: int = 0

## 出目が固定の賽（1〜6の賽）を作る。uid を省略すると時刻から一意なIDを作る
static func make_fixed_dice(value: int, uid: String = "") -> Dictionary:
    var v = clampi(value, DICE_MIN, DICE_MAX)
    if value != v:
        DebugLogger.warn("Inventory.make_fixed_dice", "賽の値が範囲外のため丸めました", {"value": value, "clamped": v})
    var item_id = uid
    if item_id.is_empty():
        _id_seq += 1
        item_id = "DICE_%d_%d_%d" % [v, Time.get_ticks_usec(), _id_seq]
    return {
        "id": item_id,
        "name": "%dの賽" % v,
        "desc": "出目が必ず【%d】になる固定ダイス" % v,
        "value": v,
        "type": TYPE_FIXED_DICE,
        "icon_text": "🎲",
    }

## 所持品に追加する
static func add_item(items: Array[Dictionary], item: Dictionary) -> bool:
    if item.is_empty() or not item.has("id"):
        DebugLogger.error("Inventory.add_item", "不正なアイテムです", {"item": item})
        return false
    items.append(item)
    return true

## 指定IDのアイテムを所持品から取り出す（使用）。見つからなければ空の辞書を返し、所持品は変わらない
static func take_item(items: Array[Dictionary], item_id: String) -> Dictionary:
    for i in range(items.size()):
        if items[i].get("id", "") == item_id:
            var item = items[i]
            items.remove_at(i)
            return item
    DebugLogger.error("Inventory.take_item", "指定されたアイテムが見つかりません", {"id": item_id})
    return {}

## 宝箱を開ける：value の固定賽を入手して所持品に加え、入手した賽を返す
static func open_chest(items: Array[Dictionary], value: int) -> Dictionary:
    var dice = make_fixed_dice(value)
    add_item(items, dice)
    return dice

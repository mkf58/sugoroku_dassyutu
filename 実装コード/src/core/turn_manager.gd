class_name TurnManager
extends RefCounted

signal turn_changed(turn_num: int, phase: Enums.TurnPhase)
signal unit_selected(character_id: String)
signal unit_step_moved(unit_id: String, from_coord: Vector2i, to_coord: Vector2i, remaining_steps: int)
signal unit_killed(unit_id: String)
signal burrow_pass_succeeded(unit_id: String, enemy_id: String)
signal water_trap_triggered(unit_id: String, coord: Vector2i)
signal cell_event_triggered(cell_data: CellData)
signal enemy_target_changed(enemy_id: String, target_unit_id: String)
signal enemy_step_moved(enemy_id: String, from_coord: Vector2i, to_coord: Vector2i)
signal magic_executed(element: Enums.ElementType, user_id: String, target_coord: Vector2i)
signal stage_cleared(stage_id: String)
signal game_over_triggered(reason: String)
signal additional_move_granted(unit_id: String, steps: int)
signal roll_again_granted(unit_id: String)
signal returned_to_start_applied(unit_id: String)

## 炎魔術の射程（詠唱者から通路をたどった距離）
const FIRE_RANGE: int = 2
## 水魔術の射程（詠唱者から通路をたどった距離）。-1 は全範囲
const WATER_TRAP_RANGE: int = -1
## 風魔術の射程（詠唱者から対象ユニットまで通路をたどった距離）。-1 は全範囲
const WIND_RANGE: int = -1
const WIND_DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## 土魔術の射程（詠唱者から対象ユニットまで通路をたどった距離）。-1 は全範囲
const EARTH_RANGE: int = 6
## 土魔術のスタン時間：詠唱したターンの魔女ターンと、次の魔女ターンの2回休み（その間のプレイヤーターンも無害）
const EARTH_STUN_TURNS: int = 2
## 魔女の1ターンの歩数（現状は全魔女が追跡型・2歩固定。行動タイプ実装時に差し替える）
const ENEMY_STEPS: int = 2

var fire_range: int = FIRE_RANGE
var water_trap_range: int = WATER_TRAP_RANGE
var wind_range: int = WIND_RANGE
var earth_range: int = EARTH_RANGE
var board: GridBoard
var characters: Dictionary = {}  ## id -> CharacterData
var enemies: Dictionary = {}     ## id -> EnemyData
var current_turn: int = 1
var current_phase: Enums.TurnPhase = Enums.TurnPhase.STAGE_INIT
var active_character_id: String = ""
var stage_id: String = ""

func setup_stage(p_board: GridBoard, p_characters: Array[CharacterData], p_enemies: Array[EnemyData], p_stage_id: String) -> void:
    board = p_board
    characters.clear()
    for c in p_characters:
        characters[c.character_id] = c
    enemies.clear()
    for e in p_enemies:
        enemies[e.enemy_id] = e
    stage_id = p_stage_id
    current_turn = 1
    current_phase = Enums.TurnPhase.PLAYER_UNIT_SELECT

func start_player_turn() -> void:
    current_phase = Enums.TurnPhase.PLAYER_UNIT_SELECT
    active_character_id = ""
    for c in characters.values():
        c.reset_turn_state()
    emit_signal("turn_changed", current_turn, current_phase)

func select_character(character_id: String) -> bool:
    if not characters.has(character_id):
        DebugLogger.error("TurnManager.select_character", "指定されたキャラクターが存在しません", {"id": character_id})
        return false
    var c = characters[character_id]
    if not c.is_alive:
        DebugLogger.warn("TurnManager.select_character", "ユニットは死亡中のため選択できません", {"id": character_id, "revive_turns": c.revive_turn_count})
        return false
    if c.has_acted:
        DebugLogger.warn("TurnManager.select_character", "ユニットは既に行動済みです", {"id": character_id})
        return false
    if c.is_skipped:
        DebugLogger.warn("TurnManager.select_character", "ユニットは1回休み状態のため選択できません", {"id": character_id})
        return false
    active_character_id = character_id
    current_phase = Enums.TurnPhase.PLAYER_ACTION_SELECT
    emit_signal("unit_selected", character_id)
    return true

## 1歩ずつの進行とリアルタイム接触・水トラップ判定
func step_unit(unit: CharacterData, to_coord: Vector2i, remaining_steps: int) -> Dictionary:
    if unit == null:
        DebugLogger.error("TurnManager.step_unit", "対象ユニットがnullです")
        return {"result": "ERROR"}
    if board == null:
        DebugLogger.error("TurnManager.step_unit", "盤面 (board) が未設定です")
        return {"result": "ERROR"}
        
    var from_coord = unit.current_coord
    unit.current_coord = to_coord
    emit_signal("unit_step_moved", unit.character_id, from_coord, to_coord, remaining_steps)

    
    # 1. エネミーとのリアルタイム接触判定（スタン中の魔女は無害）
    for enemy in enemies.values():
        if enemy.is_dangerous() and enemy.current_coord == to_coord:
            if unit.is_burrowed:
                # 潜行中：やり過ごし成功
                emit_signal("burrow_pass_succeeded", unit.character_id, enemy.enemy_id)
            else:
                if unit.character_id == "HERO":
                    # 主人公捕縛：即時ゲームオーバー
                    current_phase = Enums.TurnPhase.GAME_OVER
                    emit_signal("game_over_triggered", "魔女に捕縛された")
                    return {"result": "GAME_OVER", "coord": to_coord}
                else:
                    # 少女捕縛：殺害
                    unit.kill()
                    emit_signal("unit_killed", unit.character_id)
                    return {"result": "GIRL_DIED", "coord": to_coord}

    # 2. 地形トラップ判定（水魔術トラップ）
    var cell = board.get_cell(to_coord) if board else null
    if cell and cell.cell_type == Enums.CellType.WATER_TRAP:
        unit.has_acted = true
        emit_signal("water_trap_triggered", unit.character_id, to_coord)
        return {"result": "WATER_TRAP_STOP", "coord": to_coord}

    # 3. 通常進行
    if remaining_steps > 0:
        return {"result": "CONTINUE", "coord": to_coord}
    else:
        # 到着（残り歩数0）：地上に出現し潜行解除
        unit.has_acted = true
        if unit.is_burrowed:
            unit.is_burrowed = false
        if cell:
            resolve_stop_cell(unit, cell)
        return {"result": "ARRIVED", "coord": to_coord}

## 停止マスイベント解決
func resolve_stop_cell(character: CharacterData, cell: CellData) -> void:
    if cell.cell_type == Enums.CellType.EXIT:
        current_phase = Enums.TurnPhase.STAGE_CLEAR
        emit_signal("stage_cleared", stage_id)
    elif cell.cell_type == Enums.CellType.ADDITIONAL_MOVE:
        var steps = cell.event_params.get("steps", 2)
        character.has_acted = false
        emit_signal("additional_move_granted", character.character_id, steps)
    elif cell.cell_type == Enums.CellType.RETURN_TO_START:
        character.current_coord = character.initial_coord
        emit_signal("returned_to_start_applied", character.character_id)
        # 戻った先に魔女がいれば捕まる（PLAN.md A101）
        _capture_character_if_on_enemy(character)
    elif cell.cell_type == Enums.CellType.SKIP_TURN:
        character.is_skipped = true
    elif cell.cell_type == Enums.CellType.ROLL_AGAIN:
        character.has_acted = false
        emit_signal("roll_again_granted", character.character_id)
    elif cell.cell_type == Enums.CellType.EVENT:
        if not cell.is_consumed:
            cell.is_consumed = true
            emit_signal("cell_event_triggered", cell)



## 魔法実行（移動と二者択一）
func execute_magic(character_id: String, element: Enums.ElementType, target_coord: Vector2i) -> bool:
    if not characters.has(character_id):
        DebugLogger.error("TurnManager.execute_magic", "詠唱者が存在しません", {"id": character_id})
        return false
    var caster = characters[character_id]
    if not caster.is_alive:
        DebugLogger.warn("TurnManager.execute_magic", "死亡中のため魔法を使えません", {"id": character_id})
        return false
    if caster.has_acted:
        DebugLogger.warn("TurnManager.execute_magic", "既に行動済みのため魔法を使えません", {"id": character_id})
        return false
        
    match element:
        Enums.ElementType.FIRE:
            # 射程（通路をたどった距離 fire_range）以内の魔女を撃破
            if not _get_cells_in_range(caster.current_coord, fire_range).has(target_coord):
                DebugLogger.warn("TurnManager.execute_magic", "炎魔術の射程外です", {"coord": target_coord, "range": fire_range})
                return false
            var target_enemy: EnemyData = null
            for e in enemies.values():
                if e.is_alive and e.current_coord == target_coord:
                    target_enemy = e
                    break
            if target_enemy:
                target_enemy.defeat()
                caster.is_burrowed = false
                caster.has_acted = true
                emit_signal("magic_executed", element, character_id, target_coord)
                return true
            DebugLogger.warn("TurnManager.execute_magic", "指定座標に対象の魔女が存在しません", {"coord": target_coord})
            return false
            
        Enums.ElementType.WATER:
            # 指定マスを水トラップ化（射程内のNORMALマスのみ）
            if not can_place_water_trap(character_id, target_coord):
                DebugLogger.warn("TurnManager.execute_magic", "指定されたマスには水魔術トラップを設置できません", {"coord": target_coord})
                return false
            var cell = board.get_cell(target_coord)
            cell.cell_type = Enums.CellType.WATER_TRAP
            caster.is_burrowed = false
            caster.has_acted = true
            emit_signal("magic_executed", element, character_id, target_coord)
            return true
            
        Enums.ElementType.EARTH:
            # 土魔術は対象ユニットが必要なため execute_earth を使う
            DebugLogger.error("TurnManager.execute_magic", "土魔術は execute_earth で実行してください", {"id": character_id})
            return false
            
        Enums.ElementType.WIND:
            # 風魔術は対象ユニットと方向が必要なため execute_wind を使う
            DebugLogger.error("TurnManager.execute_magic", "風魔術は execute_wind で実行してください", {"id": character_id})
            return false
            
        _:
            DebugLogger.error("TurnManager.execute_magic", "未定義の魔法属性です", {"element": element})
            return false
            
    return false


## origin から通路をたどった距離が max_range 以内のマス集合（Vector2i -> true）。max_range < 0 は全マス
func _get_cells_in_range(origin: Vector2i, max_range: int) -> Dictionary:
    var result: Dictionary = {}
    if board == null:
        return result
    if max_range < 0:
        for coord in board.cells.keys():
            result[coord] = true
        return result
    if not board.has_cell(origin):
        return result
    var dist: Dictionary = {origin: 0}
    var queue: Array[Vector2i] = [origin]
    while queue.size() > 0:
        var current: Vector2i = queue.pop_front()
        if dist[current] >= max_range:
            continue
        for n in board.get_accessible_neighbors(current):
            if not dist.has(n):
                dist[n] = dist[current] + 1
                queue.append(n)
    for coord in dist.keys():
        result[coord] = true
    return result

## 水魔術トラップの設置可能マス一覧（射程内の NORMAL マス。詠唱者の足元・ユニットのいるマスも含む）
func get_water_trap_targets(caster_id: String) -> Array[Vector2i]:
    var targets: Array[Vector2i] = []
    if board == null or not characters.has(caster_id):
        return targets
    var in_range = _get_cells_in_range(characters[caster_id].current_coord, water_trap_range)
    for coord in in_range.keys():
        var cell = board.get_cell(coord)
        if cell and cell.cell_type == Enums.CellType.NORMAL:
            targets.append(coord)
    return targets

## 指定マスに水魔術トラップを設置できるか
func can_place_water_trap(caster_id: String, target_coord: Vector2i) -> bool:
    return get_water_trap_targets(caster_id).has(target_coord)

## ID からユニット（CharacterData / EnemyData）を取得。存在しなければ null
func get_unit(unit_id: String):
    if characters.has(unit_id):
        return characters[unit_id]
    if enemies.has(unit_id):
        return enemies[unit_id]
    return null

## 指定座標に、指定ユニット以外の生存ユニット（味方・魔女）がいるか
func _is_occupied_by_other(coord: Vector2i, unit_id: String) -> bool:
    for c in characters.values():
        if c.character_id != unit_id and c.is_alive and c.current_coord == coord:
            return true
    for e in enemies.values():
        if e.enemy_id != unit_id and e.is_dangerous() and e.current_coord == coord:
            return true  ## スタン中の魔女のマスには着地できる
    return false

## 風魔術の吹き飛び結果を計算する（状態は変更しない）
## 戻り値: {"path": Array[Vector2i]（出発点〜着地点）, "to": 着地点, "captured_by": 捕縛した魔女ID（なければ ""）}
## - 通路がつながっている限りまっすぐ進む。途中のマス効果（水罠など）は無視する
## - 主人公・少女が魔女のいるマスに入ったらそこで止まり捕縛される。それ以外のユニット同士はすり抜ける
## - 着地マスが埋まっていれば、空いているマスまで1マスずつ手前に戻る
func compute_wind_blow(unit_id: String, dir: Vector2i) -> Dictionary:
    var path: Array[Vector2i] = []
    var unit = get_unit(unit_id)
    if unit == null or board == null or not WIND_DIRECTIONS.has(dir):
        return {"path": path, "to": Vector2i.ZERO, "captured_by": ""}
    var is_character = characters.has(unit_id)
    var current: Vector2i = unit.current_coord
    path.append(current)
    var captured_by = ""
    while true:
        var cell = board.get_cell(current)
        var next_coord = current + dir
        if cell == null or not cell.connections.get(dir, false) or not board.has_cell(next_coord):
            break
        current = next_coord
        path.append(current)
        if is_character:
            for e in enemies.values():
                if e.is_dangerous() and e.current_coord == current:
                    captured_by = e.enemy_id
                    break
            if not captured_by.is_empty():
                break
    if captured_by.is_empty():
        while path.size() > 1 and _is_occupied_by_other(path[-1], unit_id):
            path.pop_back()
    return {"path": path, "to": path[-1], "captured_by": captured_by}

## 風魔術で指定ユニットを飛ばせる方向一覧（1マス以上動ける方向のみ）
func get_wind_directions(unit_id: String) -> Array[Vector2i]:
    var dirs: Array[Vector2i] = []
    for d in WIND_DIRECTIONS:
        var blow = compute_wind_blow(unit_id, d)
        if blow["path"].size() > 1:
            dirs.append(d)
    return dirs

## 風魔術の対象にできるユニットID一覧
## 射程内にいる生存中の主人公・少女・魔女で、1方向以上に飛ばせるもの。潜行中は対象外（詠唱者自身は詠唱で地上に出るため可）
func get_wind_targets(caster_id: String) -> Array[String]:
    var targets: Array[String] = []
    if board == null or not characters.has(caster_id) or not characters[caster_id].is_alive:
        return targets
    var in_range = _get_cells_in_range(characters[caster_id].current_coord, wind_range)
    for c in characters.values():
        if not c.is_alive or (c.is_burrowed and c.character_id != caster_id):
            continue
        if in_range.has(c.current_coord) and not get_wind_directions(c.character_id).is_empty():
            targets.append(c.character_id)
    for e in enemies.values():
        if e.is_alive and in_range.has(e.current_coord) and not get_wind_directions(e.enemy_id).is_empty():
            targets.append(e.enemy_id)
    return targets

## 風魔術の実行：対象ユニットを指定方向の最遠マスへ吹き飛ばす（着地マスの効果は発動しない）
## 戻り値: {"result": "BLOWN" | "GIRL_DIED" | "GAME_OVER" | "ERROR", "unit_id", "path", "to"}
func execute_wind(caster_id: String, unit_id: String, dir: Vector2i) -> Dictionary:
    if not characters.has(caster_id):
        DebugLogger.error("TurnManager.execute_wind", "詠唱者が存在しません", {"id": caster_id})
        return {"result": "ERROR"}
    var caster = characters[caster_id]
    if not caster.is_alive or caster.has_acted:
        DebugLogger.warn("TurnManager.execute_wind", "詠唱者は死亡中または行動済みです", {"id": caster_id})
        return {"result": "ERROR"}
    if not get_wind_targets(caster_id).has(unit_id):
        DebugLogger.warn("TurnManager.execute_wind", "指定ユニットは風魔術の対象にできません", {"unit_id": unit_id})
        return {"result": "ERROR"}
    if not get_wind_directions(unit_id).has(dir):
        DebugLogger.warn("TurnManager.execute_wind", "指定方向には吹き飛ばせません", {"unit_id": unit_id, "dir": dir})
        return {"result": "ERROR"}

    caster.is_burrowed = false
    var blow = compute_wind_blow(unit_id, dir)
    var unit = get_unit(unit_id)
    unit.current_coord = blow["to"]
    caster.has_acted = true
    emit_signal("magic_executed", Enums.ElementType.WIND, caster_id, blow["to"])

    var result = "BLOWN"
    if not blow["captured_by"].is_empty():
        if unit_id == "HERO":
            current_phase = Enums.TurnPhase.GAME_OVER
            emit_signal("game_over_triggered", "吹き飛ばされた先で魔女に捕縛された")
            result = "GAME_OVER"
        else:
            unit.kill()
            emit_signal("unit_killed", unit_id)
            result = "GIRL_DIED"
    return {"result": result, "unit_id": unit_id, "path": blow["path"], "to": blow["to"], "captured_by": blow["captured_by"]}

## 土魔術の対象にできるユニットID一覧
## 射程内にいる、生存中で潜行していない主人公・少女（自分自身も可）と、スタンしていない生存中の魔女
## スタンが解けた直後（stun_immune_turns > 0）の魔女は連続スタン防止のため対象外
func get_earth_targets(caster_id: String) -> Array[String]:
    var targets: Array[String] = []
    if board == null or not characters.has(caster_id) or not characters[caster_id].is_alive:
        return targets
    var in_range = _get_cells_in_range(characters[caster_id].current_coord, earth_range)
    for c in characters.values():
        if c.is_alive and not c.is_burrowed and in_range.has(c.current_coord):
            targets.append(c.character_id)
    for e in enemies.values():
        if e.is_dangerous() and e.stun_immune_turns <= 0 and in_range.has(e.current_coord):
            targets.append(e.enemy_id)
    return targets

## 土魔術の実行：味方なら潜行させ、魔女なら1ターン行動不能（スタン）にする
## 自分以外を対象にした場合、詠唱者は地上に出る（潜行解除）
func execute_earth(caster_id: String, unit_id: String) -> bool:
    if not characters.has(caster_id):
        DebugLogger.error("TurnManager.execute_earth", "詠唱者が存在しません", {"id": caster_id})
        return false
    var caster = characters[caster_id]
    if not caster.is_alive or caster.has_acted:
        DebugLogger.warn("TurnManager.execute_earth", "詠唱者は死亡中または行動済みです", {"id": caster_id})
        return false
    if not get_earth_targets(caster_id).has(unit_id):
        DebugLogger.warn("TurnManager.execute_earth", "指定ユニットは土魔術の対象にできません", {"unit_id": unit_id})
        return false
    if unit_id != caster_id:
        caster.is_burrowed = false
    var unit = get_unit(unit_id)
    if characters.has(unit_id):
        unit.is_burrowed = true
    else:
        unit.stun_turns = EARTH_STUN_TURNS
    caster.has_acted = true
    emit_signal("magic_executed", Enums.ElementType.EARTH, caster_id, unit.current_coord)
    return true

## 魔女の復活時・スタン解除時の捕縛判定：魔女と同じマスにいる地上のキャラを捕縛する（潜行中はやり過ごし）
## 主人公を捕縛した場合は GAME_OVER へ遷移し true を返す
func _resolve_revive_capture(enemy: EnemyData) -> bool:
    for c in characters.values():
        if not c.is_alive or c.current_coord != enemy.current_coord:
            continue
        if c.is_burrowed:
            emit_signal("burrow_pass_succeeded", c.character_id, enemy.enemy_id)
        elif c.character_id == "HERO":
            current_phase = Enums.TurnPhase.GAME_OVER
            emit_signal("game_over_triggered", "復活した魔女に捕縛された")
            return true
        else:
            c.kill()
            emit_signal("unit_killed", c.character_id)
    return false

## ワープ・復活などで移動したキャラが、捕縛判定のある魔女と同じマスにいれば捕まえる（潜行中はやり過ごし）
## 主人公を捕縛した場合は GAME_OVER へ遷移し true を返す
func _capture_character_if_on_enemy(character: CharacterData) -> bool:
    if character == null or not character.is_alive:
        return false
    for e in enemies.values():
        if not e.is_dangerous() or e.current_coord != character.current_coord:
            continue
        if character.is_burrowed:
            emit_signal("burrow_pass_succeeded", character.character_id, e.enemy_id)
            return false
        if character.character_id == "HERO":
            current_phase = Enums.TurnPhase.GAME_OVER
            emit_signal("game_over_triggered", "魔女のいるマスに戻されて捕縛された")
            return true
        character.kill()
        emit_signal("unit_killed", character.character_id)
        return false
    return false

## 待機・祈る（潜行中は潜行継続）
func execute_wait(character_id: String) -> void:
    if characters.has(character_id):
        var c = characters[character_id]
        c.has_acted = true

## 魔女ターゲット選定ロジック
func select_witch_target(enemy: EnemyData) -> CharacterData:
    var candidates: Array[CharacterData] = []
    for c in characters.values():
        if c.is_alive and not c.is_burrowed:
            candidates.append(c)
            
    if candidates.is_empty():
        return null  ## 全員潜行中
        
    var best_target: CharacterData = null
    var min_dist: int = 999999
    
    var priority_map = {
        "HERO": 0, "GIRL_FIRE": 1, "GIRL_WIND": 2, "GIRL_WATER": 3, "GIRL_EARTH": 4
    }
    
    for c in candidates:
        var path = board.find_shortest_path(enemy.current_coord, c.current_coord) if board else []
        var dist = path.size() - 1 if path.size() > 0 else 999999
        
        if dist < min_dist:
            min_dist = dist
            best_target = c
        elif dist == min_dist and best_target != null:
            var current_prio = priority_map.get(c.character_id, 99)
            var best_prio = priority_map.get(best_target.character_id, 99)
            if current_prio < best_prio:
                best_target = c
                
    return best_target

## 魔女ターンに行動できる魔女（生存中かつスタンしていない）。登録順
func get_active_enemies() -> Array[EnemyData]:
    var result: Array[EnemyData] = []
    for e in enemies.values():
        if e.is_dangerous():
            result.append(e)
    return result

## 魔女のこのターンの移動経路（出発点を含み、最大 ENEMY_STEPS 歩）
## ターゲット（select_witch_target）へ最短経路で近づく。ターゲットがいなければ初期位置へ戻る
## 動けない場合は出発点だけ（要素数1）を返す。不正な入力では空配列
func plan_enemy_path(enemy: EnemyData) -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    if enemy == null or board == null:
        DebugLogger.error("TurnManager.plan_enemy_path", "魔女または盤面が未設定です")
        return result
    var target = select_witch_target(enemy)
    var goal: Vector2i = target.current_coord if target else enemy.initial_coord
    var path = board.find_shortest_path(enemy.current_coord, goal)
    if path.is_empty():
        result.append(enemy.current_coord)
        return result
    for i in range(min(path.size(), ENEMY_STEPS + 1)):
        result.append(path[i])
    return result

## 魔女の1歩の進行とリアルタイム判定
## 戻り値 result: "CONTINUE" | "WATER_TRAP_STOP"（水罠で停止・残り歩数破棄）| "GAME_OVER"（主人公捕縛）| "GIRL_DIED"（少女捕縛。魔女はそこで止まる）| "ERROR"
## 判定順は 1. 地上のキャラとの接触（潜行中はやり過ごし） 2. 水罠（水罠の上にいるキャラも捕まる。PLAN.md A102）
func step_enemy(enemy: EnemyData, to_coord: Vector2i) -> Dictionary:
    if enemy == null or board == null:
        DebugLogger.error("TurnManager.step_enemy", "魔女または盤面が未設定です")
        return {"result": "ERROR"}
    var from_coord = enemy.current_coord
    enemy.current_coord = to_coord
    emit_signal("enemy_step_moved", enemy.enemy_id, from_coord, to_coord)

    # 1. 味方ユニットとの接触（水罠の上にいるキャラも捕まる。PLAN.md A102）
    for c in characters.values():
        if not c.is_alive or c.current_coord != to_coord:
            continue
        if c.is_burrowed:
            emit_signal("burrow_pass_succeeded", c.character_id, enemy.enemy_id)
            continue
        if c.character_id == "HERO":
            current_phase = Enums.TurnPhase.GAME_OVER
            emit_signal("game_over_triggered", "魔女に背後から追いつかれた")
            return {"result": "GAME_OVER", "coord": to_coord}
        c.kill()
        emit_signal("unit_killed", c.character_id)
        return {"result": "GIRL_DIED", "coord": to_coord}

    # 2. 水魔術トラップ：踏んだ瞬間に停止
    var cell = board.get_cell(to_coord)
    if cell and cell.cell_type == Enums.CellType.WATER_TRAP:
        return {"result": "WATER_TRAP_STOP", "coord": to_coord}
    return {"result": "CONTINUE", "coord": to_coord}

## ターン終了・復活カウント更新
func end_turn_and_advance() -> void:
    # 少女の復活カウント処理（復活位置に魔女がいれば、復活した瞬間に再び捕まる。PLAN.md A101）
    for c in characters.values():
        if c.tick_revive():
            if _capture_character_if_on_enemy(c):
                return
        
    # エネミーの復活カウント処理（復活した瞬間に復活位置のキャラを捕縛判定）
    for e in enemies.values():
        if e.tick_revive():
            if _resolve_revive_capture(e):
                return  ## 主人公捕縛：ゲームオーバーのため次ターンへ進めない
        elif e.is_alive and e.stun_turns > 0:
            # スタンのカウント処理（解けた瞬間に同じマスのキャラを捕縛判定。次のターンは再スタン不可）
            e.stun_turns -= 1
            if e.stun_turns == 0:
                e.stun_immune_turns = 1
                if _resolve_revive_capture(e):
                    return
        elif e.stun_immune_turns > 0:
            e.stun_immune_turns -= 1

    current_turn += 1
    start_player_turn()

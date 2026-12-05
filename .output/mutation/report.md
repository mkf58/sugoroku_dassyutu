# Mutation test report

elapsed: 121 sec

| file | mutants | killed | survived | invalid | score |
|---|---|---|---|---|---|
| src/core/turn_manager.gd | 363 | 344 | 19 | 0 | 94.8% |
| src/core/grid_board.gd | 73 | 58 | 15 | 0 | 79.5% |
| src/core/inventory.gd | 20 | 13 | 6 | 1 | 68.4% |
| src/core/cell_data.gd | 30 | 30 | 0 | 0 | 100.0% |
| src/core/character_data.gd | 39 | 39 | 0 | 0 | 100.0% |
| src/core/enemy_data.gd | 36 | 36 | 0 | 0 | 100.0% |
| src/core/stage_data.gd | 20 | 20 | 0 | 0 | 100.0% |
| src/core/save_data.gd | 33 | 30 | 3 | 0 | 90.9% |
| src/core/save_manager.gd | 77 | 69 | 8 | 0 | 89.6% |
| src/core/suspend_data.gd | 100 | 99 | 1 | 0 | 99.0% |
| src/core/scene_manager.gd | 54 | 37 | 17 | 0 | 68.5% |
| **total** | 845 | 775 | 69 | 1 | 91.8% |

## Survived

### src/core/turn_manager.gd

- L220 [false->true] `return false` => `return true`
- L230 [true->false] `result[coord] = true` => `result[coord] = false`
- L245 [true->false] `result[coord] = true` => `result[coord] = false`
- L299 [false->true] `if cell == null or not cell.connections.get(dir, false) or not board.has_cell(next_coord):` => `if cell == null or not cell.connections.get(dir, true) or not board.has_cell(next_coord):`
- L437 [or->and] `if character == null or not character.is_alive:` => `if character == null and not character.is_alive:`
- L438 [false->true] `return false` => `return true`
- L444 [false->true] `return false` => `return true`
- L448 [true->false] `return true` => `return false`
- L471 [num-1] `var min_dist: int = 999999` => `var min_dist: int = 999998`
- L474 [num+1] `"HERO": 0, "GIRL_FIRE": 1, "GIRL_WIND": 2, "GIRL_WATER": 3, "GIRL_EARTH": 4` => `"HERO": 0, "GIRL_FIRE": 1, "GIRL_WIND": 2, "GIRL_WATER": 3, "GIRL_EARTH": 5`
- L479 [minus->plus] `var dist = path.size() - 1 if path.size() > 0 else 999999` => `var dist = path.size() + 1 if path.size() > 0 else 999999`
- L479 [num+1] `var dist = path.size() - 1 if path.size() > 0 else 999999` => `var dist = path.size() - 2 if path.size() > 0 else 999999`
- L479 [num-1] `var dist = path.size() - 1 if path.size() > 0 else 999999` => `var dist = path.size() - 0 if path.size() > 0 else 999999`
- L479 [num+1] `var dist = path.size() - 1 if path.size() > 0 else 999999` => `var dist = path.size() - 1 if path.size() > 0 else 1000000`
- L485 [num+1] `var current_prio = priority_map.get(c.character_id, 99)` => `var current_prio = priority_map.get(c.character_id, 100)`
- L485 [num-1] `var current_prio = priority_map.get(c.character_id, 99)` => `var current_prio = priority_map.get(c.character_id, 98)`
- L486 [num+1] `var best_prio = priority_map.get(best_target.character_id, 99)` => `var best_prio = priority_map.get(best_target.character_id, 100)`
- L486 [num-1] `var best_prio = priority_map.get(best_target.character_id, 99)` => `var best_prio = priority_map.get(best_target.character_id, 98)`
- L487 [lt->le] `if current_prio < best_prio:` => `if current_prio <= best_prio:`

### src/core/grid_board.gd

- L42 [or->and] `if not cells.has(start) or not cells.has(goal):` => `if not cells.has(start) and not cells.has(goal):`
- L84 [true->false] `reachable_exits[n] = true` => `reachable_exits[n] = false`
- L102 [le->lt] `if not shortest.is_empty() and (shortest.size() - 1) <= steps:` => `if not shortest.is_empty() and (shortest.size() - 1) < steps:`
- L102 [and->or] `if not shortest.is_empty() and (shortest.size() - 1) <= steps:` => `if not shortest.is_empty() or (shortest.size() - 1) <= steps:`
- L102 [minus->plus] `if not shortest.is_empty() and (shortest.size() - 1) <= steps:` => `if not shortest.is_empty() and (shortest.size() + 1) <= steps:`
- L102 [num+1] `if not shortest.is_empty() and (shortest.size() - 1) <= steps:` => `if not shortest.is_empty() and (shortest.size() - 2) <= steps:`
- L102 [num-1] `if not shortest.is_empty() and (shortest.size() - 1) <= steps:` => `if not shortest.is_empty() and (shortest.size() - 0) <= steps:`
- L106 [num+1] `if shortest.size() == steps + 1:` => `if shortest.size() == steps + 2:`
- L106 [num-1] `if shortest.size() == steps + 1:` => `if shortest.size() == steps + 0:`
- L113 [true->false] `visited_states["%d,%d:0" % [start.x, start.y]] = true` => `visited_states["%d,%d:0" % [start.x, start.y]] = false`
- L113 [stmt->pass] `visited_states["%d,%d:0" % [start.x, start.y]] = true` => `pass`
- L129 [num+1] `var state_key = "%d,%d:%d" % [n.x, n.y, step_idx + 1]` => `var state_key = "%d,%d:%d" % [n.x, n.y, step_idx + 2]`
- L129 [num-1] `var state_key = "%d,%d:%d" % [n.x, n.y, step_idx + 1]` => `var state_key = "%d,%d:%d" % [n.x, n.y, step_idx + 0]`
- L131 [true->false] `visited_states[state_key] = true` => `visited_states[state_key] = false`
- L131 [stmt->pass] `visited_states[state_key] = true` => `pass`

### src/core/inventory.gd

- L13 [num+1] `static var _id_seq: int = 0` => `static var _id_seq: int = 1`
- L18 [ne->eq] `if value != v:` => `if value == v:`
- L22 [+=->-=] `_id_seq += 1` => `_id_seq -= 1`
- L22 [num+1] `_id_seq += 1` => `_id_seq += 2`
- L22 [num-1] `_id_seq += 1` => `_id_seq += 0`
- L22 [stmt->pass] `_id_seq += 1` => `pass`

### src/core/save_data.gd

- L7 [num+1] `const CURRENT_VERSION: int = 1` => `const CURRENT_VERSION: int = 2`
- L67 [stmt->pass] `d.cleared_stage_name = ""` => `pass`
- L74 [num-1] `inv.append(Inventory.make_fixed_dice(1, "DICE_1_INIT"))` => `inv.append(Inventory.make_fixed_dice(0, "DICE_1_INIT"))`

### src/core/save_manager.gd

- L31 [stmt->pass] `f.close()` => `pass`
- L42 [stmt->pass] `f.close()` => `pass`
- L68 [num-1] `for s in range(1, SLOT_COUNT + 1):` => `for s in range(0, SLOT_COUNT + 1):`
- L68 [num+1] `for s in range(1, SLOT_COUNT + 1):` => `for s in range(1, SLOT_COUNT + 2):`
- L77 [num-1] `for s in range(1, SLOT_COUNT + 1):` => `for s in range(0, SLOT_COUNT + 1):`
- L77 [num+1] `for s in range(1, SLOT_COUNT + 1):` => `for s in range(1, SLOT_COUNT + 2):`
- L103 [stmt->pass] `f.close()` => `pass`
- L114 [stmt->pass] `f.close()` => `pass`

### src/core/suspend_data.gd

- L7 [num+1] `const CURRENT_VERSION: int = 1` => `const CURRENT_VERSION: int = 2`

### src/core/scene_manager.gd

- L27 [stmt->pass] `current_scene_path = get_tree().current_scene.scene_file_path` => `pass`
- L58 [eq->ne] `if is_test_mode or not with_fade or fade_rect == null:` => `if is_test_mode or not with_fade or fade_rect != null:`
- L58 [or->and] `if is_test_mode or not with_fade or fade_rect == null:` => `if is_test_mode and not with_fade or fade_rect == null:`
- L58 [or->and] `if is_test_mode or not with_fade or fade_rect == null:` => `if is_test_mode or not with_fade and fade_rect == null:`
- L58 [drop-not] `if is_test_mode or not with_fade or fade_rect == null:` => `if is_test_mode or with_fade or fade_rect == null:`
- L63 [stmt->pass] `fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP` => `pass`
- L65 [stmt->pass] `tween.tween_property(fade_rect, "color:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)` => `pass`
- L72 [and->or] `if tree and not is_test_mode:` => `if tree or not is_test_mode:`
- L72 [drop-not] `if tree and not is_test_mode:` => `if tree and is_test_mode:`
- L74 [ne->eq] `if err != OK:` => `if err == OK:`
- L76 [stmt->pass] `_finish_transition()` => `pass`
- L78 [stmt->pass] `current_scene_path = target_scene_path` => `pass`
- L79 [stmt->pass] `call_deferred("_fade_in_after_load")` => `pass`
- L84 [eq->ne] `if fade_rect == null or is_test_mode:` => `if fade_rect != null or is_test_mode:`
- L84 [or->and] `if fade_rect == null or is_test_mode:` => `if fade_rect == null and is_test_mode:`
- L85 [stmt->pass] `_finish_transition()` => `pass`
- L89 [stmt->pass] `tween.tween_property(fade_rect, "color:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)` => `pass`


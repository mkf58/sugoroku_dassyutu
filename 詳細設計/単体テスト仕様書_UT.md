# 詳細設計書：単体テスト仕様書 (UT Specification)

本書は、「すごろく×魔女の館脱出ゲーム」のコアロジックに対する単体テスト（Unit Test）仕様書である。
仕様書ベース・テスト生成スキル（`spec-to-test`）の体系に準拠し、**正常系・準正常系（エラー/バリデーション）・境界値・デシジョンテーブル**の4大観点により全テストケースを網羅的に定義する。

---

## 1. 単体テストスイート構成一覧

| テストスイート名 | 対象クラス | 検証概要 | テストファイル配置先 |
| :--- | :--- | :--- | :--- |
| **UT-BOARD** | `GridBoard` | マス登録、隣接接続、最短経路探索(BFS)、出目折り返し到達判定、障害物回避到達判定、出目ちょうどの経路（折り返し含む）、マス情報の辞書変換 | `実装コード/tests/test_grid_board.gd` |
| **UT-STEP** | `TurnManager` | 1歩ごとの接触判定（即死・少女殺害・潜行やり過ごし）、水トラップ即停止、特殊マス停止解決 | `実装コード/tests/test_step_movement.gd` |
| **UT-ENEMY** | `TurnManager` | 魔女追跡ターゲット選定優先順位、全員潜行時の初期位置移動、行動できる魔女の抽出、移動経路（最大歩数）、1歩ごとの水罠停止・接触判定 | `実装コード/tests/test_enemy_ai.gd` |
| **UT-MAGIC** | `TurnManager` | 4属性魔法（炎撃破、水トラップ生成、風吹っ飛ばし、土潜行・スタン）、詠唱制約、祈る潜行維持 | `実装コード/tests/test_magic_system.gd` |
| **UT-TURN** | `TurnManager` | ターン進行ライフサイクル、少女死亡後3ターン復活、エネミー復活、行動選択制約 | `実装コード/tests/test_turn_lifecycle.gd` |
| **UT-ITEM** | `Inventory` / `SaveData` | 固定出目ダイス（1〜6の賽）の生成、所持品への追加・使用（ID指定）・宝箱入手、不正操作の防御、初期所持品 | `実装コード/tests/test_inventory_items.gd` |

---

## 2. 単体テスト観点マトリクス・詳細仕様

### 2.1 UT-BOARD：盤面および経路探索テスト (`test_grid_board.gd`)

| 区分 | テスト項目ID | テスト関数名 | 入力・事前条件 | 期待される判定・処理結果 |
| :--- | :--- | :--- | :--- | :--- |
| **正常系** | **UT-BOARD-N01** | `test_find_shortest_path_simple_line` | 3マスの直線盤面（`(0,0)-(1,0)-(2,0)`）、始点 `(0,0)`、終点 `(2,0)` | 経路配列 `[(0,0), (1,0), (2,0)]`（ステップ数2）が返却されること |
| **正常系** | **UT-BOARD-N02** | `test_reachable_cells_with_steps_allowing_turnaround` | 3マスの直線盤面、始点 `(0,0)`、出目 2 | `(2,0)`（直進）および `(0,0)`（折り返し）が到達可能マスに含まれること |
| **正常系** | **UT-BOARD-N05** | `test_reachable_cells_and_path_to_exit_with_excess_steps` | 距離2マスの位置にEXITマス、出目5（余り3）で振った場合 | 到達可能マスにEXITが含まれ、最短歩数で停止する有効経路が算出されること |
| **準正常系** | **UT-BOARD-E01** | `test_find_shortest_path_unreachable` | `(0,0)` と `(1,0)` の間に接続が存在しない未接続盤面 | 到達不能として空配列 `[]` が安全に返却されること |

| **準正常系** | **UT-BOARD-E02** | `test_find_path_goal_is_obstacle` | 目的地 `(2,0)` に障害物（未潜行魔女）が存在 | 目的地自体が進入禁止のため空配列 `[]` が返却されること |
| **境界値** | **UT-BOARD-B01** | `test_reachable_cells_min_step_one` | 3マスの直線盤面、始点 `(1,0)`、出目 1 | 隣接マス `(0,0)` と `(2,0)` のみ到達可能（現在地への折り返し不可） |
| **境界値** | **UT-BOARD-B02** | `test_reachable_cells_odd_vs_even_turnaround` | 直線盤面、出目 1（奇数） vs 出目 2（偶数） | 奇数出目では現在地停止不可、偶数出目でのみ現在地停止可能であること |
| **境界値** | **UT-BOARD-B03** | `test_reachable_cells_blocked_by_obstacles` | 唯一の通路に障害物（未潜行魔女）が配置されている | 障害物マスおよびその先のマスが除外され、到達可能マス集合が0件となること |
| **デシジョン** | **UT-BOARD-D01** | `test_find_path_detours_obstacles` | メインストリートと迂回路がある盤面（下記テーブル参照） | 障害物マスを回避し、迂回路を経由する安全な経路が算出されること |
| **正常系** | **UT-BOARD-N06** | `test_cell_data_round_trip` | 接続・イベントID・消費済み・イベント引数を持つマスを JSON 経由で辞書変換 | すべての項目が元どおりに復元される |
| **正常系** | **UT-BOARD-N07** | `test_find_path_with_steps_turnaround` | 4マスの直線盤面。出目2で元のマス、出目3で隣のマス、障害物の横で出目2 | 元のマスへは `(0,0)→(1,0)→(0,0)`。出目3は出目ちょうどの通路でつながった経路。障害物の側には折り返さない |
| **境界値** | **UT-BOARD-B04** | `test_find_path_with_steps_zero_and_one` | 出目0で同じマス・別のマス、出目1で隣のマス | 出目0は同じマスなら `[start]`、別のマスなら空。出目1は `[start, 隣]` |
| **正常系** | **UT-BOARD-N08** | `test_find_path_with_steps_exit_prefers_shortest` | 距離2の出口マスへ出目4、距離2の通常マスへ出目4 | 出口へは折り返さず最短の2歩。通常マスへは出目ちょうどの4歩 |
| **準正常系** | **UT-BOARD-E05** | `test_find_path_with_steps_no_exact_path` | 出目1で同じマスへ／つながっていないマスへ | 出目ちょうどの経路がなければ最短経路（`[start]`）。つながっていなければ空（現状の動き。画面側は到達可能マスしか選ばせない） |
| **準正常系** | **UT-BOARD-E06** | `test_connect_cells_missing_cell` | 片方のマスがない2点を接続 | 接続は作られず、隣のマスもない（クラッシュしない） |
| **境界値** | **UT-BOARD-B05** | `test_reachable_cells_zero_steps_and_values` | 出目0、途中に出口マスがある盤面で出目2 | 出目0は `{start: true}`。値はすべて `true` で、途中の出口マスも含む |
| **正常系** | **UT-BOARD-N09** | `test_cell_data_defaults_and_partial_dict` | 新しいマス、項目が欠けた辞書・一部だけある辞書から復元 | 初期値（ID 0・通常・属性なし・未消費・接続なし）。欠けた項目は初期値、ある項目は復元 |
| **正常系** | **UT-BOARD-N10** | `test_cell_data_round_trip_down_left` | 下・左の接続と水属性のマスをJSON経由で変換、接続の辞書が空のマス | 下・左の接続と属性が保たれる。接続の辞書が空ならすべて `false` で書き出す |

#### 【デシジョンテーブル：UT-BOARD-D01 迂回経路探索】
| 条件項目 | ケース1（直進安全） | ケース2（迂回路回避） | ケース3（完全閉塞） |
| :--- | :---: | :---: | :---: |
| 最短経路上に障害物 | なし | **あり** | **あり** |
| 代替の迂回路が存在 | - | **あり** | なし（袋小路） |
| **期待される経路** | 最短経路（直線） | **迂回路を経由する安全な経路** | 空配列 `[]`（到達不可） |

---

### 2.2 UT-STEP：1歩判定・接触・トラップ・特殊マス (`test_step_movement.gd`)

| 区分 | テスト項目ID | テスト関数名 | 入力・事前条件 | 期待される判定・処理結果 |
| :--- | :--- | :--- | :--- | :--- |
| **正常系** | **UT-STEP-N01** | `test_step_continue_on_normal_cell` | 残り歩数 2、通常マス `(1,0)` に進入 | 戻り値 `"CONTINUE"`、ユニットの現在地が `(1,0)` に更新されること |
| **正常系** | **UT-STEP-N02** | `test_step_arrived_on_normal_cell` | 残り歩数 0、通常マス `(2,0)` に進入 | 戻り値 `"ARRIVED"`、ユニットの `has_acted = true` となること |
| **正常系** | **UT-STEP-N03** | `test_water_trap_stops_movement_immediately` | 残り歩数 2、`WATER_TRAP` マス `(1,0)` に進入 | 戻り値 `"WATER_TRAP_STOP"`、残歩数破棄、即座に `has_acted = true` |
| **正常系** | **UT-STEP-N04** | `test_special_stop_cells_resolution` | `ADDITIONAL_MOVE` / `ROLL_AGAIN` / `RETURN_TO_START` / `SKIP_TURN` 停止 | 追加移動権付与、再ロール権付与、初期位置送還、`is_skipped = true` が反映 |
| **正常系** | **UT-STEP-N05** | `test_event_and_exit_cells_resolution` | `EVENT`（宝箱）および `EXIT` マス停止 | `is_consumed = true`・イベント発火、`STAGE_CLEAR` 遷移 |
| **準正常系** | **UT-STEP-E01** | `test_step_unit_null_guard` | `unit = null` で `step_unit` を呼び出す | 例外落ちせず `"ERROR"` が安全に返却されること |
| **準正常系** | **UT-STEP-E02** | `test_step_board_null_guard` | `board = null` で `step_unit` を呼び出す | 例外落ちせず `"ERROR"` が安全に返却されること |
| **準正常系** | **UT-STEP-E03** | `test_consumed_event_cell_not_retriggered` | 既に `is_consumed == true` の `EVENT` マスに停止 | `cell_event_triggered` シグナルが二重発火しないこと |
| **境界値** | **UT-STEP-B01** | `test_step_first_step_overlap_with_witch` | 出目 3 の 1歩目で魔女マスに侵入 | 残歩数が残っていても即座に接触判定（`GAME_OVER`）が発動すること |
| **境界値** | **UT-STEP-B02** | `test_step_final_step_on_water_trap` | 残り歩数 0（最終歩）で水トラップに進入 | 通常到着ではなく水トラップ停止（`WATER_TRAP_STOP`）として処理されること |
| **デシジョン** | **UT-STEP-D01** | `test_realtime_enemy_contact_decision` | ユニット種別 × 潜行状態 × 接触対象（下記テーブル参照） | 即時ゲームオーバー／少女殺害／やり過ごし成功の分岐 |
| **デシジョン** | **UT-STEP-D02** | `test_return_to_start_capture_decision` | 振り出しに戻った先（初期位置）に魔女がいる（下記テーブル参照） | 1歩ごとの接触判定と同じく捕縛される（PLAN.md A101） |
| **正常系** | **UT-STEP-N06** | `test_step_unit_signals_and_phase` | 主人公・少女・潜行中の少女が通常マス・水罠・魔女のマスへ1歩進む | `unit_step_moved`（ID・移動元・移動先・残り歩数）、`water_trap_triggered`、`burrow_pass_succeeded`、`unit_killed` が出る。主人公が捕まると `game_over_triggered` が出て `current_phase == GAME_OVER` |
| **正常系** | **UT-STEP-N07** | `test_stop_cell_signals` | +2（指定なし・`steps: 3`）・振り出し・もう1回・イベント・出口に止まる | `additional_move_granted` は指定なしで2、指定ありでその数。`returned_to_start_applied`・`roll_again_granted`・`cell_event_triggered`（マス）・`stage_cleared`（ステージID）が出る |
| **正常系** | **UT-STEP-N08** | `test_return_to_start_capture_signals` | 振り出しに戻った先に魔女。潜行中の少女／主人公 | 潜行中は `burrow_pass_succeeded` だけ。主人公は `game_over_triggered` |

#### 【デシジョンテーブル：UT-STEP-D01 リアルタイム接触判定】
| 操作ユニット | 潜行状態 (`is_burrowed`) | 進入マスの状態 | 戻り値ステータス | フェーズ / 状態変化 |
| :--- | :---: | :--- | :--- | :--- |
| 主人公 (`HERO`) | `false` (地上) | 生存中の魔女 | **`"GAME_OVER"`** | `current_phase = GAME_OVER`, 即死 |
| 主人公 (`HERO`) | `true` (地中) | 生存中の魔女 | **`"CONTINUE"`** | やり過ごし成功シグナル発火, 生存維持 |
| 少女 (`GIRL_*`) | `false` (地上) | 生存中の魔女 | **`"GIRL_DIED"`** | `is_alive = false`, `revive_turns = 3` |
| 少女 (`GIRL_*`) | `true` (地中) | 生存中の魔女 | **`"CONTINUE"`** | やり過ごし成功シグナル発火, 生存維持 |
| 任意ユニット | 任意 | 撃破済み魔女 | 通常進行 (`"CONTINUE"` / `"ARRIVED"`) | 接触判定スキップ（通過可能） |

---

#### 【デシジョンテーブル：UT-STEP-D02 振り出しに戻った先の捕縛判定】

| # | キャラ | 潜行 | 初期位置の魔女 | 結果 |
| :--- | :--- | :--- | :--- | :--- |
| 1 | 主人公 | 地上 | 通常 | ゲームオーバー |
| 2 | 少女 | 地上 | 通常 | 倒される（`unit_killed`） |
| 3 | 少女 | 潜行中 | 通常 | やり過ごし |
| 4 | 主人公 | 地上 | スタン中 | 無事 |
| 5 | 主人公 | 地上 | 撃破中 | 無事 |

移動（`step_unit`）で振り出しマスに止まった場合も同じ判定になること。

### 2.3 UT-ENEMY：魔女ターゲット選定・追跡・トラップ停止 (`test_enemy_ai.gd`)

| 区分 | テスト項目ID | テスト関数名 | 入力・事前条件 | 期待される判定・処理結果 |
| :--- | :--- | :--- | :--- | :--- |
| **正常系** | **UT-ENEMY-N01** | `test_witch_targets_nearest_unburrowed_unit` | 距離5の主人公、距離2の炎の少女（未潜行） | 最短距離の炎の少女 (`GIRL_FIRE`) が選定されること |
| **正常系** | **UT-ENEMY-N02** | `test_witch_targets_hero_on_equal_distance` | 距離2の主人公、距離2の炎の少女（同距離） | タイブレーク優先順位に従い主人公 (`HERO`) が選定されること |
| **正常系** | **UT-ENEMY-N03** | `test_witch_returns_to_initial_when_all_burrowed` | 生存味方全員が地中潜行中（`is_burrowed == true`） | ターゲットが `null` となり、初期配置マスへ向かうこと |
| **正常系** | **UT-ENEMY-N04** | `test_witch_stops_immediately_on_water_trap` | 主人公へ向かう経路の1歩目に `WATER_TRAP` マス | `plan_enemy_path` が2歩の経路を返し、`step_enemy` が1歩目で `WATER_TRAP_STOP` を返す（魔女は水罠のマスで止まる） |
| **正常系** | **UT-ENEMY-N05** | `test_active_enemies_exclude_stunned` | 通常・スタン中・撃破中の魔女が1体ずつ | `get_active_enemies` は通常の魔女だけを返す |
| **準正常系** | **UT-ENEMY-E01** | `test_witch_target_no_survivors` | 全味方ユニットが死亡中 | 例外をスローせず安全に `null` が返却されること |
| **境界値** | **UT-ENEMY-B01** | `test_witch_target_zero_distance` | 魔女と味方が同一座標に配置 | 距離 0 として正しく最短ターゲットに選定されること |
| **境界値** | **UT-ENEMY-B02** | `test_witch_path_step_limit` | 主人公までの距離 5 / 3 / 2 / 1 / 0 | 経路の要素数（出発点を含む）は 3 / 3 / 3 / 2 / 1（最大 `ENEMY_STEPS` = 2 歩） |
| **デシジョン** | **UT-ENEMY-D01** | `test_witch_target_selection_decision_table` | 生存・潜行・距離・属性優先度（下記テーブル参照） | 厳格なルールに基づく追跡ターゲット選定 |
| **正常系** | **UT-ENEMY-N06** | `test_witch_path_returns_to_initial` | 味方が全員潜行中で、魔女が初期位置から離れている | 初期位置へ向かう2歩の経路を返し、その経路を `CONTINUE` で進める |
| **準正常系** | **UT-ENEMY-E02** | `test_witch_move_invalid_input` | 魔女 null・盤面なし・主人公までの通路なし | `ERROR`／空の経路を返しクラッシュしない（魔女は動かない）。通路がなければ出発点だけを返す |
| **デシジョン** | **UT-ENEMY-D02** | `test_witch_step_contact_decision` | キャラ種別 × 潜行 × 移動先の水罠（下記テーブル参照） | 魔女の1歩の判定結果（接触 → 水罠の順） |
| **正常系** | **UT-ENEMY-N07** | `test_witch_target_priority_independent_of_order` | 全員が同じ距離。優先度の低い順（土→水→風→炎→主人公）に登録し、狙われたキャラを順に潜行させる | 登録順によらず 主人公 → 炎 → 風 → 水 → 土 の順に狙い、全員潜行したら `null` |
| **境界値** | **UT-ENEMY-B03** | `test_witch_ignores_unreachable_units` | 主人公が孤立マス、少女が遠いが通路でつながる／主人公だけ孤立／初期位置も孤立 | 通路でつながる少女を狙う。誰もいなければ `null` で初期位置へ2歩戻る。初期位置にもたどり着けなければその場にとどまる |
| **準正常系** | **UT-ENEMY-E03** | `test_witch_move_partial_input` | 盤面ありで魔女 `null`、魔女ありで盤面 `null` | `step_enemy` は `ERROR`、`plan_enemy_path` は空 |
| **正常系** | **UT-ENEMY-N08** | `test_witch_step_signals` | 魔女が少女・潜行中の少女・主人公のマスへ順に1歩ずつ進む | `enemy_step_moved`（魔女ID・移動元・移動先）、`unit_killed`、`burrow_pass_succeeded` が出る。主人公を捕まえると `game_over_triggered` が出て `GAME_OVER` |

#### 【デシジョンテーブル：UT-ENEMY-D01 ターゲット選定優先順位】
| 候補ユニット | 生存状態 | 潜行状態 | 魔女からの距離 | 属性優先度 | 判定結果 |
| :--- | :---: | :---: | :---: | :---: | :--- |
| 炎の少女 | 生存 | 未潜行 | **2マス** | 2位 | **選定（最短距離優先）** |
| 主人公 | 生存 | 未潜行 | 3マス | 1位 | 次点（距離が遠いため） |
| 風の少女 | **死亡** | 未潜行 | 1マス | 3位 | **除外（死亡中）** |
| 水の少女 | 生存 | **潜行中** | 1マス | 4位 | **除外（感知不能）** |
| 主人公 | 生存 | 未潜行 | **2マス** | **1位** | **選定（同距離タイブレーク）** |
| 炎の少女 | 生存 | 未潜行 | **2マス** | 2位 | 次点 |
| 全味方 | 生存 | **全員潜行中** | - | - | **`null`（初期位置へ帰還）** |

---

#### 【デシジョンテーブル：UT-ENEMY-D02 魔女の1歩の接触判定】

| # | 移動先にいるキャラ | 潜行 | 移動先が水罠 | result | キャラ | ゲームオーバー |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | 主人公 | 地上 | いいえ | `GAME_OVER` | - | する |
| 2 | 主人公 | 潜行中 | いいえ | `CONTINUE` | やり過ごし | しない |
| 3 | 少女 | 地上 | いいえ | `GIRL_DIED` | 倒される | しない |
| 4 | 少女 | 潜行中 | いいえ | `CONTINUE` | やり過ごし | しない |
| 5 | なし | - | いいえ | `CONTINUE` | - | しない |
| 6 | 少女 | 地上 | はい | `GIRL_DIED` | 倒される（接触が先に判定される。PLAN.md A102） | しない |
| 7 | 主人公 | 地上 | はい | `GAME_OVER` | - | する |
| 8 | 少女 | 潜行中 | はい | `WATER_TRAP_STOP` | やり過ごし（魔女は水罠で止まる） | しない |

### 2.4 UT-MAGIC：4属性魔法効果・制約・潜行継続 (`test_magic_system.gd`)

| 区分 | テスト項目ID | テスト関数名 | 入力・事前条件 | 期待される判定・処理結果 |
| :--- | :--- | :--- | :--- | :--- |
| **正常系** | **UT-MAGIC-N01** | `test_fire_magic_defeats_witch` | 2マス以内の魔女を対象に炎魔法詠唱 | 魔女撃破（`is_alive = false`）、復活カウンタ 2、詠唱者行動済み |
| **正常系** | **UT-MAGIC-N02** | `test_water_magic_creates_trap` | 盤面マスを対象に水魔法詠唱 | 対象マスが `WATER_TRAP` に変更、詠唱者行動済み |
| **正常系** | **UT-MAGIC-N03** | `test_burrowed_unit_wait_maintains_burrow` | 潜行中ユニットで「待機・祈る」実行 | `is_burrowed = true` を維持したまま行動済みとなること |
| **正常系** | **UT-MAGIC-N04** | `test_unburrow_on_action` | 潜行中ユニットで魔法詠唱 | 詠唱と同時に地中から出現し `is_burrowed = false` |
| **正常系** | **UT-MAGIC-N05** | `test_unburrow_on_movement` | 潜行中ユニットで移動完了（残り歩数0到着） | 到着と同時に地中から出現し `is_burrowed = false` |
| **準正常系** | **UT-MAGIC-E01** | `test_magic_fails_when_dead` | 死亡中ユニット（`is_alive == false`）で詠唱 | 詠唱拒否（戻り値 `false`） |
| **準正常系** | **UT-MAGIC-E02** | `test_magic_fails_when_already_acted` | 既に行動済みユニット（`has_acted == true`）で詠唱 | 詠唱拒否（戻り値 `false`） |
| **準正常系** | **UT-MAGIC-E03** | `test_magic_fails_caster_not_found` | 未登録のキャラクターIDで詠唱 | 詠唱拒否（戻り値 `false`） |
| **準正常系** | **UT-MAGIC-E04** | `test_fire_magic_fails_no_target` | 対象座標に魔女が存在しない | 詠唱失敗（戻り値 `false`） |
| **境界値** | **UT-MAGIC-B01** | `test_fire_magic_range_boundary` | 距離 2（境界内） vs 距離 3（境界外）。射程は `TurnManager.FIRE_RANGE`（2） | 距離3は失敗（魔女は生存、詠唱者は未行動のまま）、距離2は成功すること |
| **正常系** | **UT-MAGIC-N06** | `test_water_trap_targets_normal_cells_only` | 全マス種別を並べた盤面で設置可能マスを取得し、魔女のいるNORMALマスへ詠唱 | 設置可能マスは NORMAL のみ（足元・魔女のいるマスを含む）。指定マスだけが `WATER_TRAP` になり、足元は変化しない |
| **準正常系** | **UT-MAGIC-E05** | `test_water_magic_fails_on_special_cell` | EXIT・EVENT・+2・戻る・休み・もう1回・設置済み水罠の各マスへ詠唱 | 詠唱失敗（`false`）、マス種別は不変、詠唱者は未行動のまま |
| **準正常系** | **UT-MAGIC-E06** | `test_water_magic_fails_on_missing_cell` | 盤面にない座標への詠唱／未登録の詠唱者 | 詠唱失敗、詠唱者は未行動のまま。未登録の詠唱者は設置可能マスが空 |
| **境界値** | **UT-MAGIC-B02** | `test_water_magic_range_boundary` | 既定射程（`WATER_TRAP_RANGE = -1`）と、射程2に変更した場合 | 既定は全範囲。射程2では距離2は設置可・距離3は不可、設置可能マスは3マス |
| **正常系** | **UT-MAGIC-N07** | `test_wind_blows_unit_to_farthest_cell` | 一直線＋枝道の盤面で主人公を右へ／潜行中の詠唱者が自分自身を右へ | 枝道に曲がらず最遠マスへ移動、経路は出発点〜着地点、詠唱者は行動済み。自分自身も対象にでき、詠唱で潜行解除 |
| **正常系** | **UT-MAGIC-N08** | `test_wind_hero_hits_witch_game_over` | 主人公を飛ばす進路上に魔女 | 魔女のマスで止まり `GAME_OVER`、`game_over_triggered` を1回発行 |
| **正常系** | **UT-MAGIC-N09** | `test_wind_ignores_cell_effects` | 進路の途中に水罠、着地マスがEXIT／イベント | 水罠を素通りし、EXITでもクリアにならず、イベントも未消費のまま |
| **準正常系** | **UT-MAGIC-E07** | `test_wind_invalid_targets` | 潜行中・死亡中・撃破中・未登録の対象、未登録・行動済みの詠唱者、動けない方向・斜め方向、`execute_magic` での風指定 | すべて `ERROR`（または `false`）で、詠唱者は移動・行動済みにならない |
| **境界値** | **UT-MAGIC-B03** | `test_wind_range_boundary` | 既定射程（`WIND_RANGE = -1`）と、射程2に変更した場合 | 既定は全範囲。射程2では距離2は対象可・距離3は対象外 |
| **デシジョン** | **UT-MAGIC-D02** | `test_wind_collision_decision` | 下記テーブル参照 | 進路・着地の衝突が仕様どおりに解決される |
| **デシジョン** | **UT-MAGIC-D01** | `test_earth_magic_burrow_and_stun` | `execute_earth` の対象（自分自身 / 味方 / 魔女、下記テーブル参照） | 対象の潜行 または 魔女スタンが排他発動 |
| **準正常系** | **UT-MAGIC-E08** | `test_earth_invalid_targets` | 潜行中の自分・味方、死亡中の味方、スタン中・撃破中の魔女、未登録の対象・詠唱者、行動済みの詠唱者、`execute_magic` での土指定 | すべて失敗し、詠唱者の行動済み・潜行は変わらず、スタンも重ならない |
| **境界値** | **UT-MAGIC-B04** | `test_earth_range_boundary` | 射程（`EARTH_RANGE = 6`）で距離6と距離7の魔女 | 距離6は対象可、距離7は対象外。距離0の自分自身は対象可 |
| **準正常系** | **UT-MAGIC-E09** | `test_earth_cannot_stun_consecutively` | スタン→2回のターン終了で解除→解除直後のターン→さらに1ターン後、および撃破 | 解除直後のターンは対象外・詠唱失敗（味方への詠唱は可）。その次のターンから再びスタンできる。撃破でスタン・再スタン不可はリセット |
| **正常系** | **UT-MAGIC-N10** | `test_stunned_witch_is_harmless` | スタン中の魔女のマスへ1歩移動／停止、風魔術で飛ばしたキャラの進路にスタン中の魔女 | 捕まらずに通過・停止できる。風魔術でもぶつからず、そのマスに着地できる |
| **正常系** | **UT-MAGIC-N11** | `test_fire_defeats_stunned_witch` | 土でスタンさせた魔女を炎で撃破し、ターン終了を2回 | 撃破できる。スタンは消え、2ターン後にスタンなし・再スタン不可なしで復活 |
| **デシジョン** | **UT-MAGIC-D03** | `test_wind_witch_onto_water_trap` | 風で魔女を水罠のマスへ飛ばし、次の魔女の1歩 | 水罠の上に着地（水罠は残る）。次の移動は足元の水罠で止まらず出ていける |
| **デシジョン** | **UT-MAGIC-D04** | `test_wind_into_stunned_witch_then_stun_ends` | スタン1の魔女のマスへ風で少女を飛ばし、ターン終了 | 着地時は無事。スタンが解けた瞬間に捕まる |
| **正常系** | **UT-MAGIC-N12** | `test_fire_targets_living_witch_on_cell` | 潜行中の炎の少女。遠くの魔女（先に登録）と、射程内の対象マスの魔女 | 対象マスの魔女だけ倒れ、詠唱者は地上に出る。`magic_executed`（属性・詠唱者・対象マス）。倒れている魔女のマスには撃てない |
| **正常系** | **UT-MAGIC-N13** | `test_magic_signals` | 水・風・土の魔法を順に詠唱 | `magic_executed` に、水は設置マス、風は着地マス、土は対象のいるマスが入る |
| **境界値** | **UT-MAGIC-B05** | `test_magic_range_zero_and_one` | 水の射程0、風の射程1 | 射程0は自分のマスだけ。射程1の風は距離1の魔女だけが対象で、距離2・3のキャラは対象外 |
| **準正常系** | **UT-MAGIC-E10** | `test_wind_and_earth_invalid_inputs` | 未登録のユニット・詠唱者、上下左右以外の方向、盤面の外にいるユニット、先のマスがない接続、盤面 `null` | 吹き飛ばない（経路は空、または今のマスだけ）・対象なし。先のマスがなければ手前で止まる |
| **準正常系** | **UT-MAGIC-E11** | `test_magic_fails_on_none_element` | 属性なし（`NONE`）で詠唱 | 失敗し、行動済みにならない |

#### 【デシジョンテーブル：UT-MAGIC-D01 土魔法の効果分岐】
| 対象 | 対象の潜行状態 | 詠唱者の潜行状態 | 魔女のスタンターン (`stun_turns`) | 備考 |
| :--- | :---: | :---: | :---: | :--- |
| 自分自身 | **`is_burrowed = true`** | （対象と同じ） | 変化なし | 地中潜行（魔女やり過ごしモード） |
| 味方 | **`is_burrowed = true`** | 解除（`false`） | 変化なし | 味方を潜らせる。詠唱者は地上に出る |
| 魔女 | － | 解除（`false`） | **`stun_turns = 2`** | 魔女の足止め（詠唱したターンと次のターンの魔女ターンを2回休み） |

#### 【デシジョンテーブル：UT-MAGIC-D02 風魔術の衝突判定】
| Case | 飛ばすユニット | 進路・着地の状況 | 結果 |
| :--- | :--- | :--- | :--- |
| 1 | 少女 | 進路上に魔女 | 魔女のマスで止まり捕縛（`GIRL_DIED`、ゲームオーバーにはならない） |
| 2 | 魔女 | 進路上に主人公 | すり抜けて最遠マスへ。主人公は捕まらない |
| 3 | 主人公 | 進路上に味方 | すり抜けて最遠マスへ |
| 4 | 魔女 | 着地マスに詠唱者、その手前に別の魔女 | 空いているマスまで手前に戻って着地 |
| 5 | 主人公 | 手前に戻ると出発点になる | その方向は選べない（反対方向は選べる） |

---

### 2.5 UT-TURN：ターン進行・復活・行動選択制約 (`test_turn_lifecycle.gd`)

| 区分 | テスト項目ID | テスト関数名 | 入力・事前条件 | 期待される判定・処理結果 |
| :--- | :--- | :--- | :--- | :--- |
| **正常系** | **UT-TURN-N01** | `test_turn_advance_and_reselection` | ターン終了（`end_turn_and_advance`）実行 | `current_turn` が +1 され、全生存ユニットの `has_acted = false` リセット |
| **正常系** | **UT-TURN-N02** | `test_girl_revives_after_three_turns` | 少女死亡（`revive_turn_count = 3`）から3ターン経過 | 1T後:2, 2T後:1, 3T後:0（`is_alive = true`、初期座標復活） |
| **正常系** | **UT-TURN-N03** | `test_witch_revives_after_two_turns` | 魔女撃破（`revive_turn_count = 2`）から2ターン経過 | 1T後:1, 2T後:0（`is_alive = true`、初期座標復活） |
| **準正常系** | **UT-TURN-E01** | `test_select_character_fails_when_dead` | 死亡中ユニットを選択 | 選択拒否（戻り値 `false`） |
| **準正常系** | **UT-TURN-E02** | `test_select_character_fails_when_acted` | 行動済みユニットを選択 | 選択拒否（戻り値 `false`） |
| **準正常系** | **UT-TURN-E03** | `test_select_character_fails_when_skipped` | 1回休み（`is_skipped == true`）のユニットを選択 | 選択拒否（戻り値 `false`） |
| **準正常系** | **UT-TURN-E04** | `test_select_character_fails_not_found` | 登録されていないキャラクターIDを選択 | 選択拒否（戻り値 `false`） |
| **正常系** | **UT-TURN-N04** | `test_multiple_allies_sequential_action` | 主人公行動後に未行動の少女が存在 | 主人公が選択不可になり、少女が選択可能。次ターンで両者リセット |
| **正常系** | **UT-TURN-N05** | `test_girl_death_during_step_movement` | 少女が魔女のいるマスへ1歩侵入 | 戻り値 `GIRL_DIED`、少女のみ死亡（カウント3）、ゲームオーバーにならない |
| **境界値** | **UT-TURN-B01** | `test_revive_exact_turn_boundary` | 復活カウント 1（前ターン） vs 0（完了時） | カウント1では依然死亡、0になった瞬間に完全復活 |
| **正常系** | **UT-TURN-N06** | `test_revived_witch_captures_girl` | 魔女（復活カウント1）の初期位置に少女が停止中でターン終了 | 魔女復活と同時に少女が捕縛（カウント3、`unit_killed` 発行）。ゲームオーバーにならず次ターンへ進む |
| **正常系** | **UT-TURN-N07** | `test_revived_witch_captures_hero_game_over` | 魔女（復活カウント1）の初期位置に主人公が停止中でターン終了 | `GAME_OVER` へ遷移し `game_over_triggered` を1回発行。次のプレイヤーターンは始めない（ターン数据え置き） |
| **デシジョン** | **UT-TURN-D01** | `test_revive_capture_decision` | 下記テーブル参照 | 復活した瞬間に復活位置にいる地上のキャラだけが捕縛される |
| **正常系** | **UT-TURN-N08** | `test_stun_decrements_on_turn_end` | スタン1の魔女でターン終了を2回 | 1回目で0になり、2回目も0のまま（負にならない） |
| **正常系** | **UT-TURN-N10** | `test_earth_stun_lasts_two_enemy_turns` | 土魔術で魔女をスタンさせてターン終了を2回 | 2→1→0。1回目のターン終了後（次のプレイヤーターン）も無害、解除後は捕縛判定あり |
| **正常系** | **UT-TURN-N09** | `test_stun_end_captures_unit_on_same_cell` | スタンが解ける魔女と同じマスに少女／潜行中の少女／主人公、スタン2の魔女と同じマスに少女 | 解けた瞬間に地上の少女は捕縛、潜行中はやり過ごし、主人公はゲームオーバー。スタンが残る間は捕縛しない |
| **デシジョン** | **UT-TURN-D02** | `test_girl_revive_onto_witch_decision` | 少女が復活する初期位置に、通常の魔女／スタン中の魔女／魔女なし | 通常の魔女なら復活した瞬間に再び捕まる（カウント3、`unit_killed` 発行、ゲームオーバーにならない。PLAN.md A101）。スタン中・魔女なしなら無事に復活 |
| **正常系** | **UT-TURN-N11** | `test_skipped_unit_consumes_turn` | 1回休みのユニットでターン終了を2回 | 1回目の後は休みが消化され行動済み（選択不可）、2回目の後は行動・選択できる |
| **正常系** | **UT-TURN-N12** | `test_setup_select_and_start_turn` | 作った直後、別ステージの開始、ユニット選択、プレイヤーターン開始 | 最初は1ターン目。別ステージを始めると前のキャラ・魔女は消えターン数は1。選択で `active_character_id` と行動選択状態、`unit_selected`。ターン開始で選択解除・ユニット選択状態、`turn_changed`（ターン数・状態） |
| **正常系** | **UT-TURN-N13** | `test_revive_returns_to_initial_coord` | 移動してから倒された少女・魔女でターン終了を3回 | 魔女は2ターン、少女は3ターンで初期位置に復活。ターンは4まで進む |
| **正常系** | **UT-TURN-N14** | `test_unit_data_state_changes` | `CharacterData` / `EnemyData` を作り、1回休み・潜行中に倒される・復活・スタン中に倒される | 初期状態（生存・未行動・カウント0・潜行なし・休みなし／スタン0・再スタン不可0・巡回0）。休みはターン開始で行動済みになり解ける。倒されると潜行解除・復活まで3。復活したキャラは未行動。倒れた魔女はスタンと再スタン不可が消え復活まで2 |
| **準正常系** | **UT-TURN-E05** | `test_tick_revive_invalid_state` | 倒れていて復活カウント0、生きていて復活カウント2（キャラ・魔女） | 復活処理をせず、状態もカウントも変わらない |

#### 【デシジョンテーブル：UT-TURN-D01 魔女復活時の捕縛判定】
| Case | 魔女の状態 | キャラの位置 | キャラの潜行状態 | 結果 |
| :--- | :--- | :--- | :---: | :--- |
| 1 | このターンで復活 | 復活位置 | 潜行中 | やり過ごし（`burrow_pass_succeeded` 発行、生存） |
| 2 | このターンで復活 | 復活位置以外 | 地上 | 捕縛されない |
| 3 | まだ復活しない（カウント2→1） | 復活位置 | 地上 | 捕縛されない |
| 4 | 撃破されていない（同じマスにいる） | 同じマス | 地上 | ターン終了処理では捕縛しない（復活ではないため） |

---

### 2.6 UT-ITEM：アイテムデータ・インベントリ操作 (`test_inventory_items.gd`)

| 区分 | テスト項目ID | テスト関数名 | 入力・事前条件 | 期待される判定・処理結果 |
| :--- | :--- | :--- | :--- | :--- |
| **正常系** | **UT-ITEM-N01** | `test_fixed_dice_items_model` | `Inventory.make_fixed_dice(1〜6)`、ID指定、同じ値で2回生成 | 値・名称（「Nの賽」）・種別 `FIXED_DICE` が正しい。ID指定が効き、自動IDは重ならない |
| **正常系** | **UT-ITEM-N02** | `test_inventory_add_and_consume` | 3個追加し、真ん中の賽を `take_item` で使用 | 指定IDの賽だけが取り出され、残りは順番どおり残る |
| **境界値** | **UT-ITEM-B01** | `test_dice_value_boundaries` | 値 1・6（境界内）、0・7（範囲外） | 1・6はそのまま、0は1、7は6に丸める |
| **境界値** | **UT-ITEM-B02** | `test_inventory_empty_to_populated` | 空の所持品で `open_chest`、その賽を使用 | 0 → 1 → 0 個。入手した賽が所持品に入る |
| **準正常系** | **UT-ITEM-E01** | `test_inventory_invalid_operations` | 存在しないIDの使用、空の辞書・IDのない辞書の追加 | 使用は空の辞書、追加は `false`。所持品は変わらない |
| **正常系** | **UT-ITEM-N03** | `test_initial_inventory_uses_fixed_dice` | `SaveData.initial_inventory()` | 1の賽1個（ID `DICE_1_INIT`、`make_fixed_dice` と同じ形） |

---

### 2.7 UT-SCENE：画面遷移管理・パラメータ保持 (`test_scene_manager.gd`)

| 区分 | テスト項目ID | テスト関数名 | 入力・事前条件 | 期待される判定・処理結果 |
| :--- | :--- | :--- | :--- | :--- |
| **正常系** | **UT-SCENE-N01** | `test_change_scene_registers_target` | 遷移先パスとパラメータを指定して `change_scene` 呼び出し | ターゲットパスおよび渡したパラメータが `SceneManager` に正しく保持されること |
| **正常系** | **UT-SCENE-N02** | `test_scene_param_get_and_set` | `set_param("stage_id", "STAGE_1")` 実行 | `get_param("stage_id")` で `"STAGE_1"` が取得できること |
| **正常系** | **UT-SCENE-N03** | `test_convenience_methods` | `change_to_title()`, `change_to_main_game()` 呼び出し | 定義された定数パス（`SCENE_TITLE`, `SCENE_MAIN_GAME`）が正しくターゲットに設定されること |
| **準正常系** | **UT-SCENE-E01** | `test_prevent_double_transition` | 遷移中フラグ `is_transitioning = true` の状態で再度 `change_scene` 呼び出し | 重複実行が無視（スキップ）され、最初の遷移先が保持されること |
| **準正常系** | **UT-SCENE-E02** | `test_invalid_param_key` | 未設定のパラメータキーを `get_param("unknown", "default_val")` で取得 | 指定したデフォルト値 `"default_val"` が安全に返却されること |
| **境界値** | **UT-SCENE-B01** | `test_empty_params_dictionary` | パラメータに空の辞書 `{}` を渡して遷移 | エラーなく受け付けられ、パラメータがクリア/空辞書となること |
| **正常系** | **UT-SCENE-N04** | `test_unit_piece_does_not_block_clicks` | `unit_piece.tscn` をインスタンス化し、子の Control を走査 | すべて `MOUSE_FILTER_IGNORE`（コマの上のクリックが下のマスに届く） |
| **正常系** | **UT-SCENE-N05** | `test_fade_overlay_setup` | `_setup_fade_overlay()`、テストモードで `_ready()` | レイヤー128の最前面に、画面全体を覆う透明な黒（クリックは通す）を作る。テストモードでは作らない |
| **正常系** | **UT-SCENE-N06** | `test_transition_signals` | テストモードで遷移 | `transition_started`（遷移中）→ `transition_finished`（遷移中でない）の順に、遷移先パス付きで出る |
| **正常系** | **UT-SCENE-N07** | `test_has_save_data` | テスト用の保存先で、何もない／スロットだけ／中断データだけ | 何もなければ `false`、どちらかがあれば `true` |
| **正常系** | **UT-SCENE-N08** | `test_ready_creates_fade_overlay_by_default` | 既定の設定で `_ready()` | 既定はテストモードでなく、暗転用の画面を作る |

---

### 2.8 UT-STAGE：ステージデータおよび階層遷移定義 (`test_stage_system.gd`)

| 区分 | テスト項目ID | テスト関数名 | 入力・事前条件 | 期待される判定・処理結果 |
| :--- | :--- | :--- | :--- | :--- |
| **正常系** | **UT-STAGE-N01** | `test_get_stage_data_returns_valid_stage` | `StageRepository.get_stage("STAGE_1")` 実行 | 有効な `StageData` が返却され、盤面モデル・主人公座標・魔女が設定されていること |
| **正常系** | **UT-STAGE-N02** | `test_stage_transition_chain` | Stage 1 から `next_stage_id` を走査 | STAGE_1〜6 まで順序正しくチェーンし、最終ステージ（STAGE_6）の `next_stage_id` は空文字であること |
| **正常系** | **UT-STAGE-N03** | `test_companion_elements_per_stage` | 各ステージの同行者設定を走査 | Stage 1 は同行者0人、Stage 2は炎、Stage 3は水、Stage 4は風、Stage 5は土の少女が設定されていること |
| **準正常系** | **UT-STAGE-E01** | `test_get_invalid_stage_returns_null` | 未知のステージID（例：`"STAGE_999"`）を指定 | 例外クラッシュせず安全に `null` が返却されること |
| **境界値** | **UT-STAGE-B01** | `test_all_stage_ids_registered` | `StageRepository.get_all_stage_ids()` 呼び出し | 登録数が 6 件（STAGE_1 〜 STAGE_6）過不足なく返却されること |
| **正常系** | **UT-STAGE-N04** | `test_all_units_placed_on_valid_cells` | 全6ステージの主人公・少女・魔女の初期配置座標を検証 | 全ユニットの初期座標が盤面上（`board.has_cell == true`）に存在すること |
| **正常系** | **UT-STAGE-N05** | `test_stage_data_fields` | `StageData.new()`、全引数を指定した `StageData.new(...)` | 既定値（1階・主人公 `(1,3)`・カメラ `(480,200)`／`0.95`・空の盤面）と、渡した値がそのまま入る |




## UT-SAVE：セーブ・ロードシステム（`test_save_system.gd`）
| ID | 観点 | 内容 |
| --- | --- | --- |
| UT-SAVE-N01 | N | SaveData の辞書変換が可逆 |
| UT-SAVE-N02 | N | 新規 SaveData の初期値（拡張枠は空） |
| UT-SAVE-N03 | N | JSON 経由（float化）でもアイテム値が int で復元 |
| UT-SAVE-N04 | N | スロット保存・読込 |
| UT-SAVE-N05 | N | スロット削除（二重削除は false） |
| UT-SAVE-N06 | N | セーブ有無・最新スロット判定 |
| UT-SAVE-N07 | N | スロット一覧（常に3件、空きは null） |
| UT-SAVE-N08 | N | 「はじめから」用の初期セーブデータ（ステージ1開始状態・開始前判定） |
| UT-SAVE-E01 | E | 不正な辞書からの復元は null |
| UT-SAVE-E02 | E | 未保存スロットの読込は null |
| UT-SAVE-E03 | E | 破損ファイルの読込は null |
| UT-SAVE-E04 | E | 未来バージョンのデータは読込拒否 |
| UT-SAVE-B01 | B | スロット境界（1・3 は有効、スロット数は3） |
| UT-SAVE-B02 | B | 範囲外スロット（0・4・-1）と null データは拒否 |
| UT-SAVE-D01 | D | 使用済みスロットへの「はじめから」は初期セーブで上書き、空きスロットには新規作成 |
| UT-SAVE-N09 | N | 辞書変換は深いコピー（元データの入れ子を後から書き換えても、変換結果・復元結果は変わらない） |
| UT-SAVE-N10 | N | 「はじめから」のセーブ日時は端末の現在時刻を「YYYY-MM-DD HH:MM:SS」で記録 |
| UT-SAVE-B03 | B | これまでのバージョン1のセーブファイルは読み込める |
| UT-SAVE-N11 | N | 保存先のフォルダがなければ作って保存する（スロット・中断データ） |
| UT-SAVE-E05 | E | 書き込めない保存先（同じ名前のファイルがある）への保存は false |
| UT-SAVE-B04 | B | セーブの有無・最新スロット・一覧はスロット1〜3のすべてを見る。日時が同じなら若い番号 |
| UT-SAVE-N12 | N | 後ろのスロットのほうが新しければ、そのスロットが最新 |


## UT-SUSP：中断セーブ（`test_suspend_system.gd`）
| ID | 観点 | 内容 |
| --- | --- | --- |
| UT-SUSP-N01 | N | ターン数・ユニット状態（座標・生死・復活カウンタ・休み・スタン・巡回）のスナップショット |
| UT-SUSP-N07 | N | 再スタン不可ターン（`stun_immune_turns`）の保存・JSON経由の復元。キーのない古いデータは0 |
| UT-SUSP-N02 | N | 初期盤面との差分マス（消費済み・水トラップ）のみ保存 |
| UT-SUSP-N03 | N | 復元で盤面状態が再現される |
| UT-SUSP-N04 | N | JSON経由でも型（int・Vector2i）が正しく復元される |
| UT-SUSP-N05 | N | 中断データの保存・読込・削除 |
| UT-SUSP-N06 | N | 中断データのロードは1回で消える |
| UT-SUSP-E01 | E | 不明なID・座標は無視、TurnManager が null なら失敗 |
| UT-SUSP-E02 | E | 不正な辞書からの復元は null |
| UT-SUSP-E03 | E | 破損ファイルの読込は null |
| UT-SUSP-B01 | B | 新たに中断セーブすると上書き（1枠のみ） |
| UT-SUSP-D01 | D | どのスロットをロードしても中断データが消える（読込失敗時は保持） |
| UT-SUSP-N08 | N | 古いデータで項目が欠けていたら既定値で復元（生存・未行動・カウント0・潜行なし・休みなし・スタン0・巡回0） |
| UT-SUSP-N09 | N | 潜行・1回休み・魔女の生死と復活カウント・巡回位置・マスの差分・バージョン・保存日時・フラグもJSON経由で復元 |
| UT-SUSP-N10 | N | 辞書変換は深いコピー（元データの入れ子を後から書き換えても、変換結果・復元結果は変わらない） |
| UT-SUSP-E04 | E | 必須項目（バージョン・ステージID・ターン数・キャラ・魔女）が1つでも欠けたら null。そのような中断ファイルは読み込まない |
| UT-SUSP-B02 | B | 既定値（1ターン目・オートセーブ先スロット1）。オートセーブ先が欠けていればスロット1。バージョン1は読み込める |
| UT-SUSP-N11 | N | 取り込み時の保存日時は現在時刻。初期盤面がなければマスの差分を取らない |
| UT-SUSP-E05 | E | 今より新しいバージョンの中断ファイルは読み込まない |

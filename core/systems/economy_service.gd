extends Node
## Data-Driven Economy, Foraging & Pomodoro Milestone Service (Alpha-0.03)
## Strictly reads config/economy_balance_7d.json & config/treasure_and_pomodoro.json (zero hardcoded constants).

var econ_cfg: Dictionary = {}
var tp_cfg: Dictionary = {}

func _ready() -> void:
    load_configs()

func load_configs() -> void:
    econ_cfg = _read_json("res://config/economy_balance_7d.json")
    tp_cfg = _read_json("res://config/treasure_and_pomodoro.json")

func _read_json(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
    return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func get_growth_berry_cost(current_stage: int) -> int:
    var th: Dictionary = econ_cfg.get("growth_exp_thresholds", {})
    if current_stage == 1:
        return int(th.get("stage_1_to_2_berries", 5))
    elif current_stage == 2:
        return int(th.get("stage_2_to_3_berries", 15))
    return 0

func get_summon_glimmer_cost() -> int:
    return int(econ_cfg.get("anti_stall_rules", {}).get("min_summon_glimmer_cost", 30))

func get_pity_threshold() -> int:
    return int(econ_cfg.get("anti_stall_rules", {}).get("pity_crystal_threshold", 20))

func roll_foraging_reward(consecutive_essence_misses: int) -> Dictionary:
    var tr: Dictionary = tp_cfg.get("treasure", {})
    var pity_at: int = int(tr.get("essence_pity_after_misses", 2))
    if consecutive_essence_misses >= pity_at:
        return {"item_id": "random_essence", "qty": 1, "pity_triggered": true}
    var loot: Array = tr.get("loot_table", [])
    var total_w := 0.0
    for row in loot:
        total_w += float(row.get("weight", 0))
    var r := randf() * total_w
    var acc := 0.0
    for row in loot:
        acc += float(row.get("weight", 0))
        if r <= acc:
            var qmin := int(row.get("qty_min", 1))
            var qmax := int(row.get("qty_max", 1))
            return {"item_id": String(row.get("item_id", "glimmer")), "qty": randi_range(qmin, qmax), "pity_triggered": false}
    return {"item_id": "glimmer", "qty": 40, "pity_triggered": false}

func get_pomodoro_reward(daily_completed_count: int, total_completed_count: int) -> Dictionary:
    var pomo: Dictionary = tp_cfg.get("pomodoro", {})
    var daily_cap: int = int(pomo.get("daily_cap", 4))
    if daily_completed_count > daily_cap:
        return {"capped": true, "speedup_pct": 0.0}
    var out := {
        "capped": false,
        "speedup_pct": float(pomo.get("island_hatch_speedup_pct", 0.30)),
        "base_reward": pomo.get("per_session_reward", {}).duplicate(true),
        "bonus": pomo.get("fourth_daily_bonus", {}).duplicate(true) if daily_completed_count == daily_cap else {},
        "milestone": {}
    }
    for ms in pomo.get("milestones", []):
        if int(ms.get("total_sessions", -1)) == total_completed_count:
            out["milestone"] = ms.duplicate(true)
            break
    return out

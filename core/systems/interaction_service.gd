extends Node
## Dual-Dragon Easter Egg & Low-Disturbance Desktop Bubble Service (Alpha-0.03)
## Strictly reads config/interaction_eggs.json.

var cfg: Dictionary = {}
var _pair_last_triggered: Dictionary = {}
var _daily_egg_count: int = 0

func _ready() -> void:
    load_config()

func load_config() -> void:
    if FileAccess.file_exists("res://config/interaction_eggs.json"):
        var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://config/interaction_eggs.json"))
        if typeof(parsed) == TYPE_DICTIONARY:
            cfg = parsed

func try_trigger_dual_dragon_egg(species_a: String, species_b: String, now_unix: int) -> Dictionary:
    var egg_cfg: Dictionary = cfg.get("dual_dragon_egg", {})
    if _daily_egg_count >= int(egg_cfg.get("daily_cap", 6)):
        return {}
    var pair_key := "%s|%s" % [species_a, species_b] if species_a < species_b else "%s|%s" % [species_b, species_a]
    var cd: int = int(egg_cfg.get("pair_cooldown_sec", 7200))
    if now_unix - int(_pair_last_triggered.get(pair_key, 0)) < cd:
        return {}
    if randf() > float(egg_cfg.get("trigger_prob", 0.15)):
        return {}
    for entry in egg_cfg.get("pair_ids", []):
        var p: Array = entry.get("pair", [])
        if p.size() == 2 and ((p[0] == species_a and p[1] == species_b) or (p[0] == species_b and p[1] == species_a)):
            _pair_last_triggered[pair_key] = now_unix
            _daily_egg_count += 1
            return {
                "line": String(entry.get("line", "")),
                "reward_glimmer": int(egg_cfg.get("reward_glimmer", 15))
            }
    return {}

func can_show_desktop_bubble(is_pomodoro_active: bool, seconds_since_last_bubble: int, user_actively_typing: bool) -> Dictionary:
    var rules: Dictionary = cfg.get("desktop_bubble_rules", {})
    if is_pomodoro_active and int(rules.get("pomodoro_active_popup_cap", 0)) == 0:
        return {"allowed": false, "reason": "pomodoro_silence"}
    if user_actively_typing and bool(rules.get("busy_silence_enabled", true)):
        return {"allowed": false, "reason": "busy_input_silence"}
    var min_sec: int = int(rules.get("idle_min_sec", 2700))
    if seconds_since_last_bubble < min_sec:
        return {"allowed": false, "reason": "cooldown"}
    return {"allowed": true, "ttl_sec": int(rules.get("ttl_sec", 4))}

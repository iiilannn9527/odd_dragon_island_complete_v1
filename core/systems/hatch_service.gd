extends Node
## Pure gameplay logic: 5-essence summon, 20-pull pity, 30% warm-tap cap, 25m Pomodoro 30% accel

const MAX_WARM_REDUCTION_RATIO := 0.30
const POMODORO_ACCEL_RATIO := 0.30
const POMODORO_DAILY_CAP := 4

var species_db: Array = []

func _ready() -> void:
    var raw := FileAccess.get_file_as_string("res://config/dragon_species.json")
    var parsed = JSON.parse_string(raw)
    if typeof(parsed) == TYPE_DICTIONARY:
        species_db = parsed.get("species", [])

func apply_warm_tap(egg: Dictionary, reduce_sec: int = 30) -> bool:
    var total: int = int(egg.get("total_sec", 1800))
    var warmed: int = int(egg.get("warmed_sec", 0))
    var max_warm: int = int(total * MAX_WARM_REDUCTION_RATIO)
    if warmed >= max_warm or int(egg.get("remaining_sec", 0)) <= 0:
        return false
    var applied := mini(reduce_sec, max_warm - warmed)
    egg["warmed_sec"] = warmed + applied
    egg["remaining_sec"] = maxi(0, int(egg.get("remaining_sec", 0)) - applied)
    return true

func apply_pomodoro_completion(eggs: Array, daily_count: int) -> int:
    if daily_count >= POMODORO_DAILY_CAP:
        return 0
    var affected := 0
    for egg in eggs:
        var rem: int = int(egg.get("remaining_sec", 0))
        if rem > 0:
            var delta := int(int(egg.get("total_sec", rem)) * POMODORO_ACCEL_RATIO)
            egg["remaining_sec"] = maxi(0, rem - delta)
            affected += 1
    return affected

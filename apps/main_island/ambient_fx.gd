extends Node2D
## Alpha-0.05 RC1 Cozy Ambient FX (<=20 firefly particles, day/night tint, evolve 0.08s burst)

const MAX_FIREFLIES := 20
const TOD_TINTS := {
    "morning": Color(1.0, 0.94, 0.85, 1.0),
    "noon": Color(1.0, 1.0, 1.0, 1.0),
    "night": Color(0.84, 0.90, 1.0, 1.0)
}

@export var time_of_day: String = "morning"

func set_time_of_day(mode: String) -> void:
    if TOD_TINTS.has(mode):
        time_of_day = mode
        modulate = TOD_TINTS[mode]

func trigger_evolve_burst() -> void:
    AudioManager.play_sfx("sfx_evolve_spark", false)

extends Node
## Alpha-0.05 RC1 Zero-Text-Wall 5-Minute FTUE Controller (wired to TelemetryService)

var steps: Array = []
var current_step_idx: int = 0
var _start_unix: int = 0

func _ready() -> void:
    _start_unix = int(Time.get_unix_time_from_system())
    if FileAccess.file_exists("res://config/telemetry_events.json"):
        var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://config/telemetry_events.json"))
        if typeof(parsed) == TYPE_DICTIONARY:
            steps = parsed.get("ftue_steps", [])

func complete_current_step() -> Dictionary:
    if current_step_idx >= steps.size():
        return {"done": true}
    var step: Dictionary = steps[current_step_idx]
    var elapsed := int(Time.get_unix_time_from_system()) - _start_unix
    TelemetryService.track("ftue_step", {"step_id": step.get("step_id", ""), "elapsed_sec": elapsed})
    current_step_idx += 1
    return {"done": current_step_idx >= steps.size(), "completed": step}

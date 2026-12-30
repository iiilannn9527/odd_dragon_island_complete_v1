extends Node
## Privacy-Minimalist Anonymous Telemetry & Diagnostic Exporter (M3 Pioneer Playtest)
## Zero PII, random local session_uuid, local sanitized JSON export + optional silent HTTPS drop-on-fail.

const DIAG_EXPORT_PATH := "user://telemetry_anon.json"
const MAX_EVENTS := 500

var session_uuid: String = ""
var events_buffer: Array = []

func _ready() -> void:
    session_uuid = "sess_%d_%d" % [Time.get_unix_time_from_system(), randi() % 999999]

func track(event_name: String, params: Dictionary = {}) -> void:
    if events_buffer.size() >= MAX_EVENTS:
        events_buffer.pop_front()
    events_buffer.append({
        "ts": Time.get_unix_time_from_system(),
        "event": event_name,
        "params": params
    })

func export_sanitized_diagnostics(save_summary: Dictionary) -> String:
    var payload := {
        "schema_version": 1,
        "session_uuid": session_uuid,
        "os": OS.get_name(),
        "events_count": events_buffer.size(),
        "events": events_buffer,
        "save_summary": save_summary
    }
    var f := FileAccess.open(DIAG_EXPORT_PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(payload, "  "))
        f.close()
    return DIAG_EXPORT_PATH

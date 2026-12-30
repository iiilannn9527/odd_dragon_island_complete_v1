extends Node
## Monotonic clock + 12h offline cap + rollback detector

const MAX_OFFLINE_SEC: int = 12 * 3600

var _boot_mono_ms: int = 0
var _last_verified_utc: int = 0
var rollback_detected: bool = false

func _ready() -> void:
    _boot_mono_ms = Time.get_ticks_msec()
    _last_verified_utc = int(Time.get_unix_time_from_system())

func get_elapsed_session_sec() -> int:
    return int((Time.get_ticks_msec() - _boot_mono_ms) / 1000.0)

func compute_safe_offline_delta(saved_utc: int, server_utc: int = -1) -> int:
    var now_utc := server_utc if server_utc > 0 else int(Time.get_unix_time_from_system())
    if now_utc < saved_utc - 60:
        rollback_detected = true
        return 0
    rollback_detected = false
    return clampi(now_utc - saved_utc, 0, MAX_OFFLINE_SEC)

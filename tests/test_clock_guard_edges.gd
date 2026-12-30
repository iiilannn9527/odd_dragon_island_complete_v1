extends SceneTree
## M2 W3 Anti-Clock-Tampering Edge Test Suite (4 mandatory CTO cases)

const MAX_OFFLINE_SEC := 43200 # 12h cap
const DRIFT_TOLERANCE_SEC := 60

func compute_safe_delta(last_wall: int, now_wall: int, mono_delta: int = -1) -> Dictionary:
    var raw := now_wall - last_wall
    if raw < 0:
        return {"delta": 0, "tampered": true, "reason": "rollback"}
    if mono_delta >= 0 and abs(raw - mono_delta) > DRIFT_TOLERANCE_SEC:
        return {"delta": min(mono_delta, MAX_OFFLINE_SEC), "tampered": true, "reason": "monotonic_drift"}
    if raw > MAX_OFFLINE_SEC:
        return {"delta": MAX_OFFLINE_SEC, "tampered": false, "reason": "capped_12h"}
    return {"delta": raw, "tampered": false, "reason": "ok"}

func _init() -> void:
    var base := 1767000000
    var c1 := compute_safe_delta(base, base - 3600)
    assert(c1["delta"] == 0 and c1["tampered"] == true)
    var c2 := compute_safe_delta(base, base - 86400)
    assert(c2["delta"] == 0 and c2["tampered"] == true)
    var c3 := compute_safe_delta(base, base + 172800)
    assert(c3["delta"] == 43200 and c3["reason"] == "capped_12h")
    var c4 := compute_safe_delta(base, base + 3600, 120)
    assert(c4["delta"] == 120 and c4["tampered"] == true)
    print("PASS: 4/4 ClockGuard edge cases verified")
    quit(0)

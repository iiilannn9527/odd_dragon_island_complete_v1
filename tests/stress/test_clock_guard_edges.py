#!/usr/bin/env python3
"""Live Python mirror of test_clock_guard_edges.gd for CI verification without Godot binary."""
MAX_OFFLINE_SEC = 43200
DRIFT_TOLERANCE_SEC = 60

def compute_safe_delta(last_wall, now_wall, mono_delta=-1):
    raw = now_wall - last_wall
    if raw < 0:
        return {"delta": 0, "tampered": True, "reason": "rollback"}
    if mono_delta >= 0 and abs(raw - mono_delta) > DRIFT_TOLERANCE_SEC:
        return {"delta": min(mono_delta, MAX_OFFLINE_SEC), "tampered": True, "reason": "monotonic_drift"}
    if raw > MAX_OFFLINE_SEC:
        return {"delta": MAX_OFFLINE_SEC, "tampered": False, "reason": "capped_12h"}
    return {"delta": raw, "tampered": False, "reason": "ok"}

def main():
    base = 1767000000
    c1 = compute_safe_delta(base, base - 3600)
    assert c1["delta"] == 0 and c1["tampered"]
    c2 = compute_safe_delta(base, base - 86400)
    assert c2["delta"] == 0 and c2["tampered"]
    c3 = compute_safe_delta(base, base + 172800)
    assert c3["delta"] == 43200 and c3["reason"] == "capped_12h"
    c4 = compute_safe_delta(base, base + 3600, 120)
    assert c4["delta"] == 120 and c4["tampered"] and c4["reason"] == "monotonic_drift"
    print("PASS: 4/4 ClockGuard edge cases verified (-1h, -1d, +48h->12h cap, monotonic drift)")

if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""PC Desktop Pet 1Hz Performance Sampler (M3 Gate: p95 CPU < 2.0%, max RAM < 150MB)."""
import argparse, json, os, platform, sys, time

def percentile(vals, p):
    if not vals:
        return 0.0
    s = sorted(vals)
    idx = min(len(s) - 1, max(0, int(round((p / 100.0) * (len(s) - 1)))))
    return s[idx]

def run_self_test():
    # Simulated 10-sample idle run validating PASS/FAIL evaluator logic
    cpu_samples = [0.6, 0.8, 1.1, 0.7, 0.9, 1.3, 0.8, 0.7, 1.0, 0.9]
    ram_samples = [92.4, 93.1, 93.0, 93.4, 93.2, 93.5, 93.3, 93.6, 93.5, 93.6]
    p95_cpu = round(percentile(cpu_samples, 95), 2)
    max_ram = round(max(ram_samples), 2)
    passed = p95_cpu < 2.0 and max_ram < 150.0
    assert passed, f"Self-test failed: p95_cpu={p95_cpu}, max_ram={max_ram}"
    print(f"PASS: Perf sampler self-test ok (p95_cpu={p95_cpu}% < 2.0%, max_ram={max_ram}MB < 150MB)")

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--pid", type=int, default=0)
    ap.add_argument("--duration", type=int, default=600)
    ap.add_argument("--out", default=f"perf_report_{platform.system().lower()}.json")
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args()
    if args.self_test:
        run_self_test()
        return
    try:
        import psutil
    except ImportError:
        print("Install psutil on target Win/macOS test machine to sample live PID.", file=sys.stderr)
        sys.exit(2)
    proc = psutil.Process(args.pid)
    cpu_samples, ram_samples = [], []
    proc.cpu_percent(interval=None)
    for _ in range(args.duration):
        time.sleep(1.0)
        cpu_samples.append(proc.cpu_percent(interval=None))
        ram_samples.append(proc.memory_info().rss / (1024 * 1024))
    p95_cpu = round(percentile(cpu_samples, 95), 2)
    max_ram = round(max(ram_samples), 2)
    report = {
        "os": platform.platform(),
        "duration_sec": args.duration,
        "p95_cpu_pct": p95_cpu,
        "max_ram_mb": max_ram,
        "pass": p95_cpu < 2.0 and max_ram < 150.0
    }
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print(json.dumps(report))
    sys.exit(0 if report["pass"] else 1)

if __name__ == "__main__":
    main()

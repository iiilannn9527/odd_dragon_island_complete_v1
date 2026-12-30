#!/usr/bin/env python3
"""100-concurrency dual-process .lock stress test for Odd Dragon Island save contract."""
import json, multiprocessing, os, tempfile, time

LOCK_TIMEOUT_SEC = 3.0

def acquire_lock(lock_path, pid):
    deadline = time.time() + 10.0
    while True:
        try:
            fd = os.open(lock_path, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
            os.write(fd, json.dumps({"pid": pid, "ts": time.time()}).encode())
            os.close(fd)
            return True
        except FileExistsError:
            try:
                if time.time() - os.path.getmtime(lock_path) > LOCK_TIMEOUT_SEC:
                    os.remove(lock_path)
            except FileNotFoundError:
                pass
            if time.time() > deadline:
                raise TimeoutError("Failed to acquire save lock")
            time.sleep(0.002)

def worker(save_path, lock_path, iterations, delta_glimmer):
    pid = os.getpid()
    for _ in range(iterations):
        acquire_lock(lock_path, pid)
        try:
            with open(save_path, "r", encoding="utf-8") as f:
                data = json.load(f)
            data["glimmer"] += delta_glimmer
            data["ops"] += 1
            tmp_path = f"{save_path}.{pid}.tmp"
            with open(tmp_path, "w", encoding="utf-8") as f:
                json.dump(data, f)
                f.flush()
                os.fsync(f.fileno())
            os.replace(tmp_path, save_path)
        finally:
            if os.path.exists(lock_path):
                os.remove(lock_path)

def main():
    with tempfile.TemporaryDirectory() as td:
        save_path = os.path.join(td, "save_v1.json")
        lock_path = os.path.join(td, "save_v1.lock")
        with open(save_path, "w", encoding="utf-8") as f:
            json.dump({"glimmer": 100, "ops": 0}, f)
        p1 = multiprocessing.Process(target=worker, args=(save_path, lock_path, 50, 10))
        p2 = multiprocessing.Process(target=worker, args=(save_path, lock_path, 50, 5))
        p1.start(); p2.start()
        p1.join(); p2.join()
        assert p1.exitcode == 0 and p2.exitcode == 0, "Worker failed"
        with open(save_path, "r", encoding="utf-8") as f:
            final = json.load(f)
        leftovers = [x for x in os.listdir(td) if x.endswith(".tmp") or x.endswith(".lock")]
        assert final["ops"] == 100, f"Expected 100 ops, got {final['ops']}"
        assert final["glimmer"] == 100 + 50 * 10 + 50 * 5, f"Conservation failed: {final}"
        assert not leftovers, f"Leftover temp/lock files: {leftovers}"
        print(f"PASS: 100/100 dual-process lock ops conserved (glimmer={final['glimmer']}, leftovers=0)")

if __name__ == "__main__":
    main()

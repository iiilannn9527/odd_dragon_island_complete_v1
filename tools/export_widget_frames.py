#!/usr/bin/env python3
"""Pre-baked 256x256px 4-6fps Widget sprite exporter with <=300KB per-dragon hard guard."""
import argparse, os, sys
from PIL import Image

MAX_BYTES_PER_DRAGON = 300 * 1024

def export_frames(src_dir, out_dir, size=256):
    os.makedirs(out_dir, exist_ok=True)
    total_bytes = 0
    exported = []
    for fname in sorted(os.listdir(src_dir)):
        if not fname.lower().endswith((".png", ".webp")):
            continue
        src_p = os.path.join(src_dir, fname)
        out_p = os.path.join(out_dir, os.path.splitext(fname)[0] + ".webp")
        with Image.open(src_p) as im:
            im = im.convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)
            im.save(out_p, format="WEBP", quality=78, method=6)
        sz = os.path.getsize(out_p)
        total_bytes += sz
        exported.append((out_p, sz))
    if total_bytes > MAX_BYTES_PER_DRAGON:
        print(f"FAIL: Total widget bundle {total_bytes/1024:.1f}KB exceeds 300KB cap!", file=sys.stderr)
        sys.exit(1)
    print(f"PASS: Exported {len(exported)} frames ({total_bytes/1024:.1f}KB / 300KB cap)")

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src_dir")
    ap.add_argument("out_dir")
    ap.add_argument("--size", type=int, default=256)
    args = ap.parse_args()
    export_frames(args.src_dir, args.out_dir, args.size)

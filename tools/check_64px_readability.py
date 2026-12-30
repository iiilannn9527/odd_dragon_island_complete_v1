#!/usr/bin/env python3
"""
M1 W2 Art Quality Gate Tool: 64x64px Silhouette & Readability Pre-check
Downscales dragon benchmark/export art to 64x64 (Dynamic Island / mini desk pet size),
measures silhouette contrast & edge clarity, and builds a QA contact sheet.
"""
import os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageStat

def evaluate_tile(img: Image.Image) -> dict:
    thumb = img.convert("RGB").resize((64, 64), Image.Resampling.LANCZOS)
    edges = thumb.convert("L").filter(ImageFilter.FIND_EDGES)
    edge_mean = ImageStat.Stat(edges).mean[0]
    # Check color contrast against warm cream background
    gray = thumb.convert("L")
    std_dev = ImageStat.Stat(gray).stddev[0]
    passed = edge_mean >= 12.0 and std_dev >= 22.0
    return {
        "thumb": thumb,
        "edge_clarity": round(edge_mean, 2),
        "contrast_std": round(std_dev, 2),
        "pass": passed
    }

def build_qa_sheet(image_paths: list, out_path: str) -> dict:
    rows = []
    for label, path in image_paths:
        if not os.path.exists(path):
            continue
        im = Image.open(path)
        w, h = im.size
        # Split 3-stage horizontal sheet into Stage 1, Stage 2, Stage 3 crops
        crops = [
            im.crop((0, 0, w // 3, h)),
            im.crop((w // 3, 0, 2 * w // 3, h)),
            im.crop((2 * w // 3, 0, w, h))
        ]
        metrics = [evaluate_tile(c) for c in crops]
        rows.append((label, metrics))

    sheet_w = 460
    sheet_h = 44 + len(rows) * 86
    sheet = Image.new("RGB", (sheet_w, sheet_h), (251, 247, 238))
    draw = ImageDraw.Draw(sheet)
    draw.text((16, 12), "Odd Dragon Island - 64x64px Readability QA Sheet", fill=(33, 68, 58))

    summary = []
    for r_idx, (label, metrics) in enumerate(rows):
        y = 44 + r_idx * 86
        draw.text((16, y + 24), label, fill=(33, 68, 58))
        row_pass = True
        for s_idx, m in enumerate(metrics):
            x = 155 + s_idx * 96
            sheet.paste(m["thumb"], (x, y))
            border_col = (34, 197, 94) if m["pass"] else (239, 68, 68)
            draw.rectangle([x - 1, y - 1, x + 64, y + 64], outline=border_col, width=2)
            draw.text((x, y + 67), f"S{s_idx+1} {'OK' if m['pass'] else 'FIX'}", fill=border_col)
            row_pass = row_pass and m["pass"]
        summary.append({
            "dragon": label,
            "stages": [{"edge": m["edge_clarity"], "std": m["contrast_std"], "pass": m["pass"]} for m in metrics],
            "all_pass": row_pass
        })

    os.makedirs(os.path.dirname(out_path) or ".", exist_ok=True)
    sheet.save(out_path)
    return {"sheet": out_path, "results": summary}

if __name__ == "__main__":
    print("Run build_qa_sheet(image_paths, out_path) to verify 64x64px readability.")

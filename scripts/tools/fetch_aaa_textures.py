"""Stage 1: fetch real CC0 2K PBR sets from PolyHaven (offline synthesis fallback).

Usage: python scripts/tools/fetch_aaa_textures.py
Outputs 2048x2048 PNG maps into assets/textures/aaa/:
    <set>_albedo.png, <set>_normal.png, <set>_roughness.png, <set>_ao.png
"""
import io
import json
import os
import sys
import urllib.request

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "textures", "aaa")
API = "https://api.polyhaven.com/files/"

# (output name, candidate PolyHaven asset ids, albedo brightness)
SETS = [
    ("cobble_street", ["cobblestone_floor_08", "cobblestone_pavement", "cobblestone_floor_05"], 1.10),
    ("plaza_flagstone", ["stone_tiles_02", "sandstone_blocks_05", "paving_stones_02"], 1.12),
    ("wall_stucco_limestone", ["plastered_wall", "painted_plaster_wall", "clay_plaster"], 1.18),
    ("carved_stone_trim", ["sandstone_blocks_05", "medieval_blocks_05", "stone_tiles_02"], 1.14),
    ("slate_roof", ["roof_slates_02", "roof_3", "castle_wall_slates"], 1.00),
    ("dark_timber", ["dark_wooden_planks", "dark_wood", "medieval_wood"], 1.06),
    ("wrought_iron", ["metal_plate_02", "metal_plate", "worn_corrugated_iron"], 1.12),
]
MAPS = [("Diffuse", "albedo"), ("nor_gl", "normal"), ("Rough", "roughness"), ("AO", "ao")]
SIZE = 2048


def fetch_json(url, timeout=40):
    req = urllib.request.Request(url, headers={"User-Agent": "DMC-Gothic-Builder/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode("utf-8"))


def fetch_bytes(url, timeout=90):
    req = urllib.request.Request(url, headers={"User-Agent": "DMC-Gothic-Builder/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


def polyhaven_url(data, category):
    if not data or category not in data:
        return None
    resolutions = data[category]
    for res in ("2k", "1k", "4k"):
        if res not in resolutions:
            continue
        formats = resolutions[res]
        for fmt in ("jpg", "png"):
            if fmt in formats and formats[fmt].get("url"):
                return formats[fmt]["url"]
    return None


def save_map(path, image, map_name, bright):
    img = image.convert("RGB")
    if img.size != (SIZE, SIZE):
        img = img.resize((SIZE, SIZE), Image.LANCZOS)
    if map_name == "albedo":
        a = np.asarray(img, dtype=np.float32) * bright
        img = Image.fromarray(np.clip(a, 10, 250).astype(np.uint8), "RGB")
    img.save(path, "PNG", optimize=True)
    return os.path.getsize(path)


def synth(variant, map_name):
    rng = np.random.default_rng(hash(variant) & 0xFFFFFFFF)
    h = np.array(Image.fromarray((rng.random((64, 64)) * 255).astype(np.uint8)).resize((SIZE, SIZE), Image.BICUBIC), dtype=np.float32) / 255.0
    octave = np.array(Image.fromarray((rng.random((256, 256)) * 255).astype(np.uint8)).resize((SIZE, SIZE), Image.BILINEAR), dtype=np.float32) / 255.0
    grain = rng.random((SIZE, SIZE), dtype=np.float32)
    base = 0.60 * h + 0.28 * octave + 0.12 * grain
    gy, gx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    if "cobble" in variant or "flagstone" in variant or "stone" in variant:
        cells = 11 if "flagstone" in variant else 26
        cx = gx / SIZE * cells + h * 0.35
        cy = gy / SIZE * cells + octave * 0.35
        edge = np.minimum(np.abs(np.mod(cx, 1.0) - 0.5), np.abs(np.mod(cy, 1.0) - 0.5))
        base = base * (0.58 + 0.42 * np.clip(edge * 9.0, 0.0, 1.0))
    warm = np.array([0.72, 0.66, 0.56], dtype=np.float32)
    if "slate" in variant:
        warm = np.array([0.34, 0.39, 0.46], dtype=np.float32)
    if "timber" in variant:
        warm = np.array([0.40, 0.28, 0.19], dtype=np.float32)
    if "iron" in variant:
        warm = np.array([0.36, 0.38, 0.40], dtype=np.float32)
    if map_name == "albedo":
        arr = np.clip(base[..., None] * warm * 255.0 * 1.45, 10, 245).astype(np.uint8)
    elif map_name == "normal":
        gy2, gx2 = np.gradient(base)
        nx, ny, nz = -gx2 * 8.0, -gy2 * 8.0, np.ones_like(base)
        norm = np.sqrt(nx * nx + ny * ny + nz * nz)
        arr = np.clip(((np.stack([nx / norm, ny / norm, nz / norm], -1) * 0.5 + 0.5) * 255.0), 0, 255).astype(np.uint8)
    elif map_name == "roughness":
        v = np.clip((0.58 + 0.3 * (1.0 - base)) * 255.0, 30, 245).astype(np.uint8)
        arr = np.repeat(v[..., None], 3, -1)
    else:
        v = np.clip((0.62 + 0.38 * base) * 255.0, 60, 255).astype(np.uint8)
        arr = np.repeat(v[..., None], 3, -1)
    return Image.fromarray(arr, "RGB")


def main():
    os.makedirs(OUT, exist_ok=True)
    report = []
    for name, candidates, bright in SETS:
        used = "SYNTH"
        file_data = None
        for asset in candidates:
            try:
                file_data = fetch_json(API + asset)
                used = asset
                break
            except Exception as exc:
                print("  candidate %s failed: %s" % (asset, exc))
        sizes = {}
        for category, map_name in MAPS:
            dest = os.path.join(OUT, "%s_%s.png" % (name, map_name))
            image = None
            if file_data:
                url = polyhaven_url(file_data, category)
                if url:
                    try:
                        image = Image.open(io.BytesIO(fetch_bytes(url)))
                    except Exception as exc:
                        print("  download %s/%s failed: %s" % (name, map_name, exc))
            if image is None:
                image = synth(name, map_name)
            sizes[map_name] = save_map(dest, image, map_name, bright)
        report.append({"set": name, "source": used, "sizes": sizes})
        print("%-24s source=%-24s %s" % (name, used, sizes))
    with open(os.path.join(OUT, "_manifest.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)
    print("TEXTURES_DONE")


if __name__ == "__main__":
    sys.exit(main())

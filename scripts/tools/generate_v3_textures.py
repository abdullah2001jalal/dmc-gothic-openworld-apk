"""Generates crisp seamless 1024x1024 PBR texture sets for ground and architecture.

Uses the real PolyHaven scans already in assets/textures/aaa as detail sources,
re-graded into the v3 palettes and overlaid with structural patterns (tiles,
cobbles, slabs, bricks, ashlar, roof scallops, earth/grass).

Outputs (albedo/normal/roughness per set):
  assets/textures/ground/{plaza_ornate_tiles,boulevard_cobble,cathedral_flagstone,outskirts_earth_grass}
  assets/textures/architecture/{arch_ashlar_dark,arch_oxblood_brick,arch_slate_limestone,arch_roof_slate,arch_verdigris}
"""
import os

import numpy as np
from PIL import Image

SRC = os.path.join("assets", "textures", "aaa")
GROUND = os.path.join("assets", "textures", "ground")
ARCH = os.path.join("assets", "textures", "architecture")
S = 1024


# ----------------------------------------------------------------- helpers
def load(name, kind):
    p = os.path.join(SRC, "%s_%s.png" % (name, kind))
    a = np.asarray(Image.open(p).convert("RGB"), dtype=np.float32) / 255.0
    if a.shape[:2] != (S, S):
        a = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((S, S), Image.LANCZOS),
                      dtype=np.float32) / 255.0
    return a


def lum(a):
    return a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722


def stretch(x, lo=2, hi=98):
    a, b = np.percentile(x, lo), np.percentile(x, hi)
    return np.clip((x - a) / max(b - a, 1e-4), 0.0, 1.0)


def grade(l, stops):
    out = np.zeros(l.shape + (3,), np.float32)
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]
        p1, c1 = stops[i + 1]
        m = (l >= p0) & (l <= p1)
        t = ((l - p0) / max(p1 - p0, 1e-5))[..., None]
        out = np.where(m[..., None], np.array(c0, np.float32) * (1 - t) + np.array(c1, np.float32) * t, out)
    out[l < stops[0][0]] = stops[0][1]
    out[l > stops[-1][0]] = stops[-1][1]
    return np.clip(out, 0, 1)


def fft_noise(size, scale, seed):
    rng = np.random.default_rng(seed)
    w = rng.standard_normal((size, size))
    f = np.fft.fft2(w)
    fy = np.fft.fftfreq(size)[:, None]
    fx = np.fft.fftfreq(size)[None, :]
    fr = np.sqrt(fx * fx + fy * fy)
    filt = 1.0 / np.maximum(fr * scale, 1e-3)
    filt[0, 0] = 0.0
    n = np.real(np.fft.ifft2(f * filt))
    return stretch(n)


def tile_field(size, cols, rows, mortar, row_offset=0.0):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / size
    yy = y * rows
    row = np.floor(yy)
    xx = x * cols + (row % 2) * row_offset
    dx = np.minimum(xx % 1.0, 1.0 - (xx % 1.0))
    dy = np.minimum(yy % 1.0, 1.0 - (yy % 1.0))
    d = np.minimum(dx, dy) * 2.0
    h = np.clip(d / max(mortar, 1e-3), 0.0, 1.0)
    h = h * h * (3.0 - 2.0 * h)
    return h, row.astype(np.int32), np.floor(xx).astype(np.int32)


def normal_from_height(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    nz = np.ones_like(h)
    n = np.stack([-gx, -gy, nz], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def blend_normals(base, pat, w):
    b = base * 2.0 - 1.0
    p = pat * 2.0 - 1.0
    n = b * (1.0 - w[..., None]) + p * w[..., None]
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-4)
    return n * 0.5 + 0.5


def save(folder, name, alb, nor, rough):
    os.makedirs(folder, exist_ok=True)
    for kind, arr in (("albedo", alb), ("normal", nor), ("roughness", rough)):
        a = np.clip(arr, 0.0, 1.0)
        if kind == "roughness":
            a = np.repeat(a[..., None], 3, -1) if a.ndim == 2 else a
        Image.fromarray((a * 255).astype(np.uint8), "RGB").save(
            os.path.join(folder, "%s_%s.png" % (name, kind)), "PNG", optimize=True)
    print("SET", name, "->", folder)


def stone_set(folder, name, base_name, cols, rows, mortar, row_offset, palette,
              rough_lo, rough_hi, grout_rough, moss=0.0, seed=1, accent=None):
    alb0 = load(base_name, "albedo")
    nor0 = load(base_name, "normal")
    rgh0 = load(base_name, "roughness")
    l = stretch(lum(alb0))
    h, row, col = tile_field(S, cols, rows, mortar, row_offset)
    idx = (row * 7 + col * 13 + seed) % len(palette)
    if accent is not None:
        idx = np.where(((row % rows) == 0) | ((col % cols) == 0), len(palette) - 1, idx)
    tint = np.array(palette, np.float32)[idx]
    alb = tint * (0.55 + 0.75 * l)[..., None] * (0.85 + 0.15 * h[..., None])
    grout = np.array([0.12, 0.13, 0.15], np.float32)
    alb = alb * h[..., None] + grout * (1.0 - h[..., None])
    if moss > 0.0:
        mn = fft_noise(S, 18, seed + 5)
        moss_mask = np.clip((mn - 0.55) * 3.0, 0, 1) * (1.0 - h) * moss
        alb = alb * (1 - moss_mask[..., None]) + np.array([0.16, 0.22, 0.12]) * moss_mask[..., None]
    pat_n = normal_from_height(h, 6.0)
    nor = blend_normals(nor0, pat_n, np.clip(1.0 - h, 0, 1) * 0.85 + 0.15)
    rough = np.clip(rgh0[..., 0] * 0.3 + (rough_lo + (rough_hi - rough_lo) * l) * 0.7, 0.3, 0.98)
    rough = rough * h + grout_rough * (1.0 - h)
    damp = np.clip((fft_noise(S, 9, seed + 11) - 0.62) * 4.0, 0, 1)
    rough = rough * (1 - damp * 0.6) + 0.32 * damp * 0.6
    save(folder, name, alb, nor, rough)


# ----------------------------------------------------------------- ground sets
def plaza_tiles():
    stone_set(GROUND, "plaza_ornate_tiles", "plaza_flagstone", 6, 6, 0.09, 0.0,
              [[0.23, 0.25, 0.28], [0.35, 0.38, 0.43], [0.56, 0.52, 0.46], [0.43, 0.21, 0.19]],
              0.62, 0.86, 0.96, moss=0.55, seed=3, accent=True)


def boulevard_cobble():
    stone_set(GROUND, "boulevard_cobble", "cobble_street", 9, 14, 0.10, 0.5,
              [[0.22, 0.24, 0.27], [0.27, 0.29, 0.33], [0.32, 0.35, 0.39], [0.38, 0.41, 0.45]],
              0.58, 0.88, 0.95, moss=0.25, seed=4)


def cathedral_slabs():
    stone_set(GROUND, "cathedral_flagstone", "plaza_flagstone", 4, 4, 0.05, 0.0,
              [[0.18, 0.20, 0.23], [0.24, 0.27, 0.31], [0.30, 0.33, 0.38], [0.36, 0.39, 0.44]],
              0.66, 0.9, 0.95, moss=0.35, seed=5)


def outskirts():
    n1 = fft_noise(S, 7, 21)
    n2 = fft_noise(S, 32, 22)
    n3 = fft_noise(S, 90, 23)
    grass = np.array([0.24, 0.32, 0.21], np.float32)
    olive = np.array([0.30, 0.36, 0.20], np.float32)
    soil = np.array([0.29, 0.24, 0.20], np.float32)
    dry = np.array([0.40, 0.36, 0.27], np.float32)
    alb = grass * n1[..., None] + olive * (1 - n1[..., None])
    alb = alb * (0.55 + 0.6 * n3[..., None])
    dirt = np.clip((n2 - 0.52) * 3.0, 0, 1)
    alb = alb * (1 - dirt[..., None]) + soil * dirt[..., None]
    path = np.clip((fft_noise(S, 12, 24) - 0.6) * 3.0, 0, 1)
    alb = alb * (1 - path[..., None] * 0.7) + dry * path[..., None] * 0.7
    h = 0.35 * n3 + 0.35 * n2 + 0.3 * path
    y, x = np.mgrid[0:S, 0:S].astype(np.float32)
    pebble = np.zeros((S, S), np.float32)
    rng = np.random.default_rng(31)
    for _ in range(140):
        cx, cy = rng.uniform(0, S, 2)
        rad = rng.uniform(3, 9)
        dx = np.abs(x - cx); dx = np.minimum(dx, S - dx)
        dy = np.abs(y - cy); dy = np.minimum(dy, S - dy)
        pebble = np.maximum(pebble, np.clip(1.0 - np.sqrt(dx * dx + dy * dy) / rad, 0, 1))
    alb = alb * (1 - pebble[..., None] * 0.5) + np.array([0.42, 0.41, 0.38]) * pebble[..., None] * 0.5
    nor = normal_from_height(h + pebble * 0.6, 4.0)
    rough = np.clip(0.86 - n3 * 0.18 + pebble * 0.05, 0.6, 0.96)
    save(GROUND, "outskirts_earth_grass", alb, nor, rough)


# ----------------------------------------------------------------- architecture
def arch_ashlar():
    stone_set(ARCH, "arch_ashlar_dark", "carved_stone_trim", 5, 7, 0.055, 0.5,
              [[0.16, 0.17, 0.20], [0.22, 0.24, 0.27], [0.28, 0.30, 0.34], [0.33, 0.35, 0.39]],
              0.6, 0.9, 0.94, moss=0.4, seed=7)


def arch_brick():
    stone_set(ARCH, "arch_oxblood_brick", "wall_stucco_limestone", 10, 18, 0.14, 0.5,
              [[0.20, 0.09, 0.08], [0.29, 0.12, 0.11], [0.36, 0.16, 0.14], [0.42, 0.20, 0.17]],
              0.7, 0.92, 0.97, moss=0.2, seed=8)


def arch_slate():
    stone_set(ARCH, "arch_slate_limestone", "wall_stucco_limestone", 4, 6, 0.05, 0.0,
              [[0.15, 0.17, 0.20], [0.21, 0.23, 0.27], [0.26, 0.29, 0.33], [0.31, 0.34, 0.38]],
              0.58, 0.88, 0.95, moss=0.6, seed=9)


def arch_roof():
    stone_set(ARCH, "arch_roof_slate", "slate_roof", 10, 16, 0.12, 0.5,
              [[0.07, 0.08, 0.10], [0.10, 0.12, 0.15], [0.14, 0.16, 0.20], [0.18, 0.21, 0.25]],
              0.42, 0.68, 0.9, moss=0.2, seed=10)


def arch_verdigris():
    base = load("wrought_iron", "albedo")
    l = stretch(lum(base))
    n = fft_noise(S, 14, 41)
    patina = np.array([0.15, 0.30, 0.26], np.float32) * (0.6 + 0.6 * n[..., None])
    copper = np.array([0.18, 0.22, 0.19], np.float32)
    alb = copper * (1 - l[..., None] * 0.4) + patina * (0.4 + 0.5 * l[..., None])
    nor = load("wrought_iron", "normal")
    rough = np.clip(0.55 + n * 0.25, 0.4, 0.9)
    save(ARCH, "arch_verdigris", alb, nor, rough)


def main():
    plaza_tiles()
    boulevard_cobble()
    cathedral_slabs()
    outskirts()
    arch_ashlar()
    arch_brick()
    arch_slate()
    arch_roof()
    arch_verdigris()
    print("V3_TEXTURES_DONE")


if __name__ == "__main__":
    main()

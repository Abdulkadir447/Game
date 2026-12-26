#!/usr/bin/env python3
"""Aether Isle v3 texture foundry.

Generates seamless PBR texture sets (albedo + normal + roughness) for the
whole game — terrain, buildings, props, foliage, characters — offline with
numpy, so the game ships real textured art without external assets or
licensing. Every map tiles perfectly (all noise is evaluated on a torus).

Usage:  python3 tools/gen_textures.py [name ...]   (no args = everything)
Output: textures/<name>_a.png (albedo), _n.png (OpenGL normal), _r.png (rough)
"""
import sys, os, math
import numpy as np

OUT = os.path.join(os.path.dirname(__file__), "..", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(20261203)

# ---------------------------------------------------------------- noise kit
def fbm(n, base_freq, octaves, seed, persistence=0.5):
    """Seamless fractal value noise on an n x n torus. Returns 0..1."""
    r = np.random.default_rng(seed)
    total = np.zeros((n, n)); amp = 1.0; norm = 0.0; freq = base_freq
    for _ in range(octaves):
        g = r.random((freq, freq))
        ys = np.linspace(0, freq, n, endpoint=False)
        xs = np.linspace(0, freq, n, endpoint=False)
        xi = np.floor(xs).astype(int) % freq; yi = np.floor(ys).astype(int) % freq
        xf = xs - np.floor(xs); yf = ys - np.floor(ys)
        xf = xf * xf * (3 - 2 * xf); yf = yf * yf * (3 - 2 * yf)
        g00 = g[np.ix_(yi, xi)]; g10 = g[np.ix_(yi, (xi + 1) % freq)]
        g01 = g[np.ix_((yi + 1) % freq, xi)]; g11 = g[np.ix_((yi + 1) % freq, (xi + 1) % freq)]
        a = g00 + (g10 - g00) * xf[None, :]
        b = g01 + (g11 - g01) * xf[None, :]
        total += (a + (b - a) * yf[:, None]) * amp
        norm += amp; amp *= persistence; freq *= 2
    return total / norm

def voronoi(n, cells, seed, jitter=0.9):
    """Seamless cellular noise. Returns (F1 dist, cell id grid 0..1, edge dist)."""
    r = np.random.default_rng(seed)
    px = (np.arange(cells)[None, :] + 0.5 + (r.random((cells, cells)) - 0.5) * jitter) / cells
    py = (np.arange(cells)[:, None] + 0.5 + (r.random((cells, cells)) - 0.5) * jitter) / cells
    px = np.broadcast_to(px, (cells, cells)); py = np.broadcast_to(py, (cells, cells))
    ys = (np.arange(n) + 0.5) / n; xs = (np.arange(n) + 0.5) / n
    X, Y = np.meshgrid(xs, ys)
    d1 = np.full((n, n), 9.0); d2 = np.full((n, n), 9.0); cid = np.zeros((n, n))
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            for cy in range(cells):
                for cx in range(cells):
                    dx = X - (px[cy, cx] + ox); dy = Y - (py[cy, cx] + oy)
                    d = np.sqrt(dx * dx + dy * dy)
                    closer = d < d1
                    d2 = np.where(closer, d1, np.minimum(d2, d))
                    cid = np.where(closer, (cy * cells + cx) / float(cells * cells), cid)
                    d1 = np.where(closer, d, d1)
    return d1, cid, d2 - d1

def cracks(n, cells, width, seed):
    """Edge-of-voronoi mask (1 on the crack line, 0 away)."""
    _, _, edge = voronoi(n, cells, seed)
    return np.clip(1.0 - edge / width, 0.0, 1.0)

def normal_from_height(h, strength):
    """OpenGL-style tangent normal map from a heightfield (wraps)."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    nz = np.ones_like(h)
    l = np.sqrt(dx * dx + dy * dy + nz * nz)
    n = np.stack([-dx / l, dy / l, nz / l], -1)  # +Y up in OpenGL convention
    return n * 0.5 + 0.5

def lerp(a, b, t):
    t = t[..., None] if isinstance(t, np.ndarray) and t.ndim == 2 else t
    return np.asarray(a) + (np.asarray(b) - np.asarray(a)) * t

def ramp(t, stops):
    """t in 0..1 (2D) -> RGB via [(pos, (r,g,b)), ...] gradient."""
    out = np.zeros(t.shape + (3,))
    stops = sorted(stops)
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]; p1, c1 = stops[i + 1]
        m = (t >= p0) & (t <= p1 + (1e-9 if i == len(stops) - 2 else 0))
        f = np.clip((t - p0) / max(p1 - p0, 1e-9), 0, 1)
        col = np.asarray(c0) + (np.asarray(c1) - np.asarray(c0)) * f[..., None]
        out = np.where(m[..., None], col, out)
    return np.clip(out, 0, 1)

def linear_to_srgb(col):
    """Authored colours are linear; PNG bytes are read as sRGB by the engine.
    Encode here so the game sees the intended albedo under linear rendering."""
    c = np.clip(np.asarray(col, dtype=float), 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1.0 / 2.4) - 0.055)

def srgb_shade(col, f):
    """Multiply-shade an RGB field by scalar field f, clamped."""
    return np.clip(col * f[..., None], 0, 1)

def to8(a):
    return (np.clip(a, 0, 1) * 255.0 + 0.5).astype(np.uint8)

def save(name, albedo, height, rough, nstrength=6.0):
    from PIL import Image
    normal = normal_from_height(height, nstrength)
    # encode authored linear colours -> sRGB bytes for correct in-game albedo
    Image.fromarray(to8(linear_to_srgb(albedo))).save(os.path.join(OUT, name + "_a.png"))
    Image.fromarray(to8(normal)).save(os.path.join(OUT, name + "_n.png"))
    r = rough if isinstance(rough, np.ndarray) else np.full(height.shape, rough)
    Image.fromarray(to8(r * np.ones_like(height))).save(os.path.join(OUT, name + "_r.png"))
    print("baked", name, albedo.shape[0])

N = 512  # master resolution; props bake at 256

# ---------------------------------------------------------------- terrain
def gen_grass():
    n = N
    big = fbm(n, 4, 4, 11); mid = fbm(n, 16, 4, 12); fine = fbm(n, 64, 3, 13)
    blades = fbm(n, 128, 2, 14)
    t = np.clip(big * 0.45 + mid * 0.35 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.16, 0.28, 0.10)), (0.35, (0.24, 0.42, 0.14)),
                   (0.62, (0.33, 0.52, 0.18)), (0.85, (0.42, 0.58, 0.22)), (1.0, (0.5, 0.62, 0.28))])
    col = srgb_shade(col, 0.85 + blades * 0.35)
    # tiny flowers/dry specks
    sp = fbm(n, 96, 2, 15)
    col = np.where((sp > 0.86)[..., None], lerp(col, (0.85, 0.82, 0.5), 0.7), col)
    col = np.where(((sp < 0.1) & (mid > 0.6))[..., None], lerp(col, (0.45, 0.38, 0.2), 0.5), col)
    h = mid * 0.4 + fine * 0.4 + blades * 0.5
    save("grass", col, h, np.clip(0.86 + fine * 0.12, 0, 1), 5.0)

def gen_forest():
    n = N
    big = fbm(n, 4, 4, 21); mid = fbm(n, 20, 4, 22); fine = fbm(n, 80, 3, 23)
    # needle streaks: noise stretched along one axis
    streak = fbm(n, 8, 3, 25)
    ys = np.arange(n)[:, None] * (2 * np.pi / n)
    streak = streak * (0.75 + 0.25 * np.sin(ys * 40))  # horizontal needle streaks, seamless
    needles = fbm(n, 96, 2, 26) * 0.6 + streak * 0.4
    litter = voronoi(n, 22, 27)[1]
    t = np.clip(big * 0.4 + mid * 0.35 + fine * 0.25, 0, 1)
    col = ramp(t, [(0.0, (0.10, 0.14, 0.07)), (0.4, (0.17, 0.2, 0.1)),
                   (0.7, (0.24, 0.22, 0.12)), (1.0, (0.3, 0.26, 0.15))])
    col = np.where((litter > 0.72)[..., None], lerp(col, (0.4, 0.28, 0.14), 0.55), col)  # dead leaves
    col = srgb_shade(col, 0.8 + needles * 0.4)
    moss = np.clip((fbm(n, 6, 3, 28) - 0.62) * 5, 0, 1)
    col = lerp(col, (0.2, 0.34, 0.14), moss * 0.7)
    h = mid * 0.35 + needles * 0.5 + moss * 0.3
    save("forest", col, h, np.clip(0.9 + fine * 0.08, 0, 1), 5.5)

def gen_dirt():
    n = N
    big = fbm(n, 5, 4, 31); mid = fbm(n, 24, 4, 32); fine = fbm(n, 96, 2, 33)
    d1, cid, edge = voronoi(n, 26, 34)
    pebbles = np.clip((0.055 - d1) * 18, 0, 1)
    t = np.clip(big * 0.5 + mid * 0.3 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.28, 0.19, 0.12)), (0.5, (0.42, 0.3, 0.19)), (1.0, (0.55, 0.42, 0.28))])
    peb_col = ramp(cid, [(0.0, (0.45, 0.4, 0.33)), (1.0, (0.62, 0.57, 0.5))])
    col = lerp(col, peb_col, pebbles * 0.85)
    h = mid * 0.4 + fine * 0.25 + pebbles * 0.9
    save("dirt", col, h, np.clip(0.82 + pebbles * 0.12 - fine * 0.1, 0, 1), 6.0)

def gen_sand():
    n = N
    big = fbm(n, 4, 3, 41); fine = fbm(n, 128, 2, 42); mid = fbm(n, 20, 3, 43)
    ys = np.linspace(0, 2 * np.pi, n, endpoint=False)[:, None]
    xs = np.linspace(0, 2 * np.pi, n, endpoint=False)[None, :]
    ripple = np.sin(ys * 6 + np.sin(xs * 2 + big * 6) * 2.2 + big * 3) * 0.5 + 0.5
    t = np.clip(big * 0.5 + mid * 0.3 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.62, 0.54, 0.36)), (0.5, (0.76, 0.68, 0.47)), (1.0, (0.86, 0.79, 0.58))])
    col = srgb_shade(col, 0.9 + ripple * 0.16)
    shell = fbm(n, 64, 2, 44)
    col = np.where((shell > 0.9)[..., None], lerp(col, (0.95, 0.93, 0.88), 0.8), col)
    h = ripple * 0.5 + fine * 0.35 + mid * 0.2
    save("sand", col, h, np.clip(0.75 + fine * 0.15, 0, 1), 4.5)

def gen_rock():
    n = N
    big = fbm(n, 4, 4, 51); mid = fbm(n, 16, 4, 52); fine = fbm(n, 64, 3, 53)
    cr = cracks(n, 7, 0.05, 54) * (0.5 + 0.5 * mid)
    strata = fbm(n, 3, 3, 55)
    strata = np.repeat(strata[::8, :], 8, 0)
    t = np.clip(big * 0.45 + mid * 0.3 + fine * 0.15 + strata * 0.25, 0, 1)
    col = ramp(t, [(0.0, (0.28, 0.27, 0.27)), (0.4, (0.42, 0.41, 0.4)),
                   (0.75, (0.55, 0.53, 0.5)), (1.0, (0.64, 0.62, 0.58))])
    col = srgb_shade(col, 1.0 - cr * 0.45)
    moss = np.clip((fbm(n, 5, 3, 56) - 0.66) * 5, 0, 1) * (1 - strata)
    col = lerp(col, (0.25, 0.36, 0.16), moss * 0.75)
    h = mid * 0.4 + fine * 0.3 - cr * 0.7 + strata * 0.5
    save("rock", col, h, np.clip(0.88 - moss * 0.1 + fine * 0.08, 0, 1), 7.0)

def gen_snow():
    n = N
    big = fbm(n, 4, 3, 61); mid = fbm(n, 18, 3, 62); fine = fbm(n, 96, 2, 63)
    t = np.clip(big * 0.5 + mid * 0.3 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.72, 0.78, 0.88)), (0.5, (0.86, 0.9, 0.96)), (1.0, (0.97, 0.98, 1.0))])
    spark = (fbm(n, 200, 1, 64) > 0.93).astype(float)
    col = lerp(col, (1.0, 1.0, 1.0), spark * 0.6)
    h = mid * 0.4 + fine * 0.5 + spark * 0.2
    save("snow", col, h, np.clip(0.55 + fine * 0.25 - spark * 0.2, 0, 1), 3.5)

# ---------------------------------------------------------------- materials
def gen_wood():
    n = N
    plank_w = n // 4
    ys = np.arange(n)[:, None].repeat(n, 1).astype(float)
    xs = np.arange(n)[None, :].repeat(n, 0).astype(float)
    plank_id = (xs // plank_w).astype(int)
    r = np.random.default_rng(71)
    tone = r.random(4)[plank_id % 4]
    grain = fbm(n, 3, 4, 72)
    grain = np.take_along_axis(grain, ((xs * 0.15 + grain * 24) % n).astype(int), 1)
    rings = np.sin((xs + grain * 90) * (2 * np.pi / (plank_w * 0.9)) + tone * 6) * 0.5 + 0.5
    fine = fbm(n, 64, 2, 73)
    t = np.clip(rings * 0.45 + grain * 0.35 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.25, 0.16, 0.09)), (0.45, (0.42, 0.28, 0.15)), (1.0, (0.58, 0.41, 0.23))])
    col = srgb_shade(col, 0.82 + tone * 0.3)
    seam = ((xs % plank_w) < 3).astype(float)
    col = srgb_shade(col, 1.0 - seam * 0.55)
    knot = fbm(n, 7, 3, 74)
    km = np.clip((0.16 - knot) * 6, 0, 1)
    col = lerp(col, (0.2, 0.12, 0.06), km * 0.8)
    h = rings * 0.35 + grain * 0.3 - seam * 1.2 - km * 0.4
    save("wood", col, h, np.clip(0.78 + fine * 0.15, 0, 1), 6.5)

def gen_plaster():
    n = N
    big = fbm(n, 4, 4, 81); mid = fbm(n, 20, 4, 82); fine = fbm(n, 96, 2, 83)
    cr = cracks(n, 5, 0.035, 84) * np.clip((big - 0.55) * 4, 0, 1)
    t = np.clip(big * 0.5 + mid * 0.3 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.72, 0.66, 0.54)), (0.55, (0.84, 0.78, 0.66)), (1.0, (0.93, 0.89, 0.79))])
    col = srgb_shade(col, 1.0 - cr * 0.5)
    grime = np.clip((fbm(n, 6, 3, 85) - 0.7) * 4, 0, 1)
    col = lerp(col, (0.5, 0.45, 0.36), grime * 0.45)
    h = mid * 0.3 + fine * 0.4 - cr * 0.6
    save("plaster", col, h, np.clip(0.9 + fine * 0.08, 0, 1), 4.5)

def gen_roof():
    n = N
    rows = 8; cols = 5
    ys = np.arange(n)[:, None].repeat(n, 1).astype(float)
    xs = np.arange(n)[None, :].repeat(n, 0).astype(float)
    row_h = n / rows; col_w = n / cols
    row_i = (ys // row_h).astype(int)
    off = (row_i % 2) * col_w * 0.5
    col_i = (((xs + off) % n) // col_w).astype(int)
    r = np.random.default_rng(91)
    tone = r.random((rows, cols))[row_i % rows, col_i % cols]
    fy = ((ys % row_h) / row_h); fx = (((xs + off) % col_w) / col_w)
    edge = np.minimum(np.minimum(fy, 1 - fy) * row_h, np.minimum(fx, 1 - fx) * col_w)
    gap = np.clip(1 - edge / 3.0, 0, 1)
    curve = np.sin(fx * np.pi) * np.sin(fy * np.pi * 0.8)
    fine = fbm(n, 48, 2, 92); mid = fbm(n, 12, 3, 93)
    t = np.clip(tone * 0.5 + mid * 0.3 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.32, 0.13, 0.10)), (0.5, (0.5, 0.2, 0.15)), (1.0, (0.64, 0.28, 0.2))])
    col = srgb_shade(col, 1.0 - gap * 0.6)
    moss = np.clip((fbm(n, 5, 3, 94) - 0.7) * 4, 0, 1)
    col = lerp(col, (0.3, 0.36, 0.2), moss * 0.5)
    h = curve * 0.7 - gap * 1.1 + mid * 0.25
    save("roof", col, h, np.clip(0.8 + fine * 0.12, 0, 1), 8.0)

def gen_cobble():
    n = N
    d1, cid, edge = voronoi(n, 9, 101, jitter=0.75)
    d1b, cidb, edgeb = voronoi(n, 17, 102, jitter=0.8)
    mix = fbm(n, 4, 2, 103)
    d1x = np.where(mix > 0.5, d1, d1b); cidx = np.where(mix > 0.5, cid, cidb); edgex = np.where(mix > 0.5, edge, edgeb)
    stone = np.clip(edgex * 14, 0, 1)
    round_top = np.clip(1 - d1x * 4.5, 0, 1)
    t = np.clip(cidx * 0.7 + fbm(n, 32, 2, 104) * 0.3, 0, 1)
    col = ramp(t, [(0.0, (0.35, 0.34, 0.33)), (0.5, (0.52, 0.5, 0.47)), (1.0, (0.66, 0.63, 0.58))])
    mortar = (0.24, 0.22, 0.2)
    col = lerp(np.broadcast_to(mortar, col.shape), col, stone)
    moss = np.clip((fbm(n, 6, 3, 105) - 0.62) * 4, 0, 1) * (1 - stone * 0.7)
    col = lerp(col, (0.25, 0.35, 0.16), moss * 0.6)
    h = round_top * stone * 0.9 + fbm(n, 48, 2, 106) * 0.2
    save("cobble", col, h, np.clip(0.85 - stone * 0.1, 0, 1), 7.5)

def gen_bark():
    n = N
    xs = np.arange(n)[None, :].repeat(n, 0).astype(float)
    grain = fbm(n, 4, 4, 111)
    g2 = np.take_along_axis(grain, ((xs + grain * 40) % n).astype(int), 1)
    ridges = np.sin((xs * 0.35 + g2 * 26) * (2 * np.pi / n) * 24) * 0.5 + 0.5
    fine = fbm(n, 64, 2, 112); mid = fbm(n, 16, 3, 113)
    t = np.clip(ridges * 0.5 + g2 * 0.3 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.14, 0.09, 0.06)), (0.5, (0.28, 0.19, 0.12)), (1.0, (0.42, 0.3, 0.2))])
    moss = np.clip((fbm(n, 5, 3, 114) - 0.68) * 4, 0, 1)
    col = lerp(col, (0.22, 0.32, 0.15), moss * 0.5)
    h = ridges * 0.8 + mid * 0.3 + fine * 0.2
    save("bark", col, h, np.clip(0.92 + fine * 0.06, 0, 1), 8.0)

def gen_leaves():
    n = N
    d1, cid, edge = voronoi(n, 14, 121, jitter=1.0)
    d1b, cidb, edgeb = voronoi(n, 30, 122, jitter=1.0)
    leaf = np.clip(1 - d1 * 5.5, 0, 1) + np.clip(1 - d1b * 6.5, 0, 1) * 0.7
    leaf = np.clip(leaf, 0, 1)
    fine = fbm(n, 64, 2, 123); big = fbm(n, 4, 3, 124)
    t = np.clip(cid * 0.45 + cidb * 0.35 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.09, 0.22, 0.07)), (0.35, (0.17, 0.37, 0.12)),
                   (0.7, (0.3, 0.5, 0.18)), (1.0, (0.45, 0.62, 0.26))])
    dark = np.clip(leaf, 0, 1)
    col = srgb_shade(col, 0.3 + dark * 0.8)
    edge_dark = np.clip(edge * 30, 0, 1)
    col = srgb_shade(col, 0.55 + edge_dark * 0.45)
    gold = np.clip((big - 0.75) * 5, 0, 1)
    col = lerp(col, (0.55, 0.5, 0.2), gold * 0.35)
    h = leaf * 0.9 + fine * 0.3
    save("leaves", col, h, np.clip(0.85 - dark * 0.12, 0, 1), 7.0)

def gen_linen():
    n = 256
    ys = np.arange(n)[:, None].repeat(n, 1).astype(float); xs = np.arange(n)[None, :].repeat(n, 0).astype(float)
    weave = (np.sin(xs * 2 * np.pi / 4) * 0.5 + 0.5) * (np.sin(ys * 2 * np.pi / 4) * 0.5 + 0.5)
    fine = fbm(n, 48, 2, 131); big = fbm(n, 4, 3, 132)
    col = np.full((n, n, 3), (0.9, 0.87, 0.8))
    col = srgb_shade(col, 0.88 + weave * 0.16 + (big - 0.5) * 0.1)
    h = weave * 0.6 + fine * 0.4
    save("linen", col, h, np.clip(0.92 + fine * 0.05, 0, 1), 3.0)

def gen_leather():
    n = 256
    d1, cid, edge = voronoi(n, 20, 141, jitter=0.95)
    fine = fbm(n, 64, 3, 142); big = fbm(n, 4, 3, 143)
    cr = cracks(n, 9, 0.04, 144) * 0.4
    t = np.clip(big * 0.5 + cid * 0.3 + fine * 0.2, 0, 1)
    col = ramp(t, [(0.0, (0.24, 0.15, 0.08)), (0.5, (0.38, 0.24, 0.13)), (1.0, (0.5, 0.33, 0.18))])
    col = srgb_shade(col, 1.0 - cr * 0.4)
    h = fine * 0.5 - cr * 0.6 + (1 - np.clip(d1 * 3, 0, 1)) * 0.3
    save("leather", col, h, np.clip(0.62 + fine * 0.2, 0, 1), 5.0)

def gen_metal():
    n = 256
    ys = np.arange(n)[:, None].repeat(n, 1).astype(float)
    brushed = fbm(n, 4, 3, 151)
    brushed = np.repeat(brushed[::2, :], 2, 0) * 0.5 + fbm(n, 8, 2, 152) * 0.5
    scratch = (fbm(n, 48, 2, 153) > 0.88).astype(float) * 0.3
    big = fbm(n, 3, 3, 154)
    col = np.full((n, n, 3), (0.75, 0.76, 0.8))
    col = srgb_shade(col, 0.82 + brushed * 0.25 + (big - 0.5) * 0.12)
    col = srgb_shade(col, 1.0 - scratch * 0.3)
    h = brushed * 0.3 - scratch * 0.5
    save("metal", col, h, np.clip(0.3 + brushed * 0.25 + scratch * 0.3, 0, 1), 3.5)

def gen_lava():
    n = N
    flow = fbm(n, 3, 4, 161); cr = cracks(n, 8, 0.09, 162)
    fine = fbm(n, 48, 2, 163)
    hot = np.clip(cr * (0.6 + flow * 0.8), 0, 1)
    col = ramp(hot, [(0.0, (0.12, 0.08, 0.07)), (0.35, (0.5, 0.12, 0.02)),
                     (0.7, (1.0, 0.42, 0.05)), (1.0, (1.0, 0.85, 0.35))])
    col = srgb_shade(col, 0.9 + fine * 0.15)
    h = -cr * 0.6 + flow * 0.4
    save("lava", col, h, np.clip(0.9 - hot * 0.4, 0, 1), 6.0)

def gen_grain():  # soft alpha-ish blob for particles/decals (stored RGB, luminance used)
    n = 128
    xs = np.linspace(-1, 1, n)[None, :]; ys = np.linspace(-1, 1, n)[:, None]
    r = np.sqrt(xs * xs + ys * ys)
    fall = np.clip(1 - r, 0, 1) ** 1.8
    noise = fbm(n, 6, 3, 171)
    v = np.clip(fall * (0.7 + noise * 0.6), 0, 1)
    col = np.stack([v, v, v], -1)
    from PIL import Image
    Image.fromarray(to8(col)).save(os.path.join(OUT, "soft_particle_a.png"))
    print("baked soft_particle")

def gen_stone():
    n = N
    d1, cid, edge = voronoi(n, 6, 181, jitter=0.5)
    big = fbm(n, 4, 4, 182); fine = fbm(n, 64, 3, 183)
    block = np.clip(edge * 22, 0, 1)
    ys = np.arange(n)[:, None].repeat(n, 1).astype(float)
    xs = np.arange(n)[None, :].repeat(n, 0).astype(float)
    rows = np.clip(np.abs(((ys + fbm(n, 3, 2, 184) * 30) % (n // 4)) - 2) / 2, 0, 1)
    t = np.clip(cid * 0.5 + big * 0.35 + fine * 0.15, 0, 1)
    col = ramp(t, [(0.0, (0.4, 0.39, 0.38)), (0.5, (0.56, 0.54, 0.51)), (1.0, (0.7, 0.68, 0.63))])
    col = srgb_shade(col, 0.55 + block * 0.45 * (0.8 + rows * 0.2))
    moss = np.clip((fbm(n, 5, 3, 185) - 0.72) * 4, 0, 1)
    col = lerp(col, (0.28, 0.36, 0.2), moss * 0.5)
    h = block * 0.8 + rows * 0.2 + fine * 0.3
    save("stone_block", col, h, np.clip(0.86 + fine * 0.1, 0, 1), 7.0)

def gen_canvas():
    n = 256
    big = fbm(n, 4, 3, 191); fine = fbm(n, 48, 2, 192)
    ys = np.arange(n)[:, None].repeat(n, 1).astype(float); xs = np.arange(n)[None, :].repeat(n, 0).astype(float)
    weave = np.sin(xs * np.pi / 2) * np.sin(ys * np.pi / 2) * 0.5 + 0.5
    col = np.full((n, n, 3), (0.88, 0.83, 0.7))
    col = srgb_shade(col, 0.86 + weave * 0.12 + (big - 0.5) * 0.14)
    stain = np.clip((fbm(n, 6, 3, 193) - 0.66) * 4, 0, 1)
    col = lerp(col, (0.6, 0.53, 0.4), stain * 0.5)
    h = weave * 0.5 + fine * 0.3
    save("canvas", col, h, np.clip(0.9 + fine * 0.06, 0, 1), 3.0)

GENS = {
    "grass": gen_grass, "forest": gen_forest, "dirt": gen_dirt, "sand": gen_sand,
    "rock": gen_rock, "snow": gen_snow, "wood": gen_wood, "plaster": gen_plaster,
    "roof": gen_roof, "cobble": gen_cobble, "bark": gen_bark, "leaves": gen_leaves,
    "linen": gen_linen, "leather": gen_leather, "metal": gen_metal, "lava": gen_lava,
    "grain": gen_grain, "stone_block": gen_stone, "canvas": gen_canvas,
}

if __name__ == "__main__":
    names = sys.argv[1:] or list(GENS)
    bad = 0
    for nm in names:
        try:
            GENS[nm]()
        except Exception as e:
            print("FAILED", nm, ":", e); bad += 1
    print("done —", len(names) - bad, "ok,", bad, "failed")
    sys.exit(1 if bad else 0)

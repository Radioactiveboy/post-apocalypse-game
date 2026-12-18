import numpy as np, colorsys, sys
from PIL import Image
rng = np.random.default_rng(7)
def noise(size, scales=((8, .5), (32, .3), (128, .2))):
    out = np.zeros((size, size), np.float32)
    for s, w in scales:
        n = Image.fromarray((rng.random((s, s)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
        out += np.asarray(n, np.float32) / 255 * w
    return out
def weather(src, dst, recolor, grime=0.45, ramp=0.0, wear=None):
    im = Image.open(src)
    alpha = np.asarray(im.getchannel("A"), np.float32) / 255 if im.mode == "RGBA" else None
    a = np.asarray(im.convert("RGB"), np.float32) / 255
    h, w = a.shape[:2]
    lum = a.mean(2, keepdims=True)
    mx, mn = a.max(2), a.min(2)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-4), 0)[..., None]
    out = recolor(a, lum, sat)
    n = noise(h)[..., None]
    dirt = np.clip((n - 0.45) * 2.2, 0, 1) * grime
    if ramp:
        y = np.linspace(0, 1, h, dtype=np.float32)[:, None, None]
        dirt = np.clip(dirt + y ** 3 * ramp, 0, 0.85)
    dirt_col = np.array([0.24, 0.19, 0.13], np.float32)
    out = out * (1 - dirt) + dirt_col * lum * 1.4 * dirt
    out = np.clip(out * (0.92 + n * 0.16), 0, 1)
    if wear:
        if alpha is None:
            alpha = np.ones(out.shape[:2], np.float32)
        out, alpha = wear(out, lum, alpha)
    res = Image.fromarray((out * 255).astype(np.uint8))
    if alpha is not None:
        res.putalpha(Image.fromarray((alpha * 255).astype(np.uint8)))
    res.save(dst)



def _blob(h, w, cx, cy, r, ragged=0.5):
    """Soft-edged, ragged round mask (0..1) of radius r pixels."""
    y, x = np.ogrid[:h, :w]
    d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / r
    edge = noise(h, ((16, .5), (64, .5)))
    return np.clip((1.0 - d + (edge - 0.5) * ragged) * 4, 0, 1)


def holes(count, size, cloth=None):
    """Moth holes and tears: see-through frayed holes (alpha 0) with a lighter,
    frayed rim. Only placed where `cloth` (a mask of used texture area) is set."""
    def apply(out, lum, alpha):
        h, w = out.shape[:2]
        for _ in range(count):
            for _try in range(40):
                cx, cy = rng.integers(0, w), rng.integers(0, h)
                if cloth is None or cloth[cy, cx]:
                    break
            r = size * rng.uniform(0.5, 1.4)
            hole = _blob(h, w, cx, cy, r, 0.9)[..., None]
            rim = np.clip(_blob(h, w, cx, cy, r * 1.5, 0.9)[..., None] - hole, 0, 1)
            out = out * (1 - rim * 0.35) + np.array([0.55, 0.5, 0.42]) * lum * rim * 0.35
            out = out * (1 - hole) + np.array([0.08, 0.07, 0.06]) * hole
            alpha = np.minimum(alpha, 1 - hole[..., 0])
        return out, alpha
    return apply


def patches(count, size, colors, cloth=None):
    """Sewn-on rectangles of other cloth, with a dark running stitch."""
    def apply(out, lum, alpha):
        h, w = out.shape[:2]
        n = noise(h, ((32, .6), (256, .4)))[..., None]
        for _ in range(count):
            for _try in range(40):
                cx, cy = rng.integers(0, w), rng.integers(0, h)
                if cloth is None or cloth[cy, cx]:
                    break
            pw, ph = size * rng.uniform(0.7, 1.3), size * rng.uniform(0.6, 1.1)
            y, x = np.ogrid[:h, :w]
            inside = (np.abs(x - cx) < pw / 2) & (np.abs(y - cy) < ph / 2)
            border = inside & ((np.abs(x - cx) > pw / 2 - 5) | (np.abs(y - cy) > ph / 2 - 5))
            dash = ((x + y) // 7) % 2 == 0
            col = np.array(colors[rng.integers(len(colors))], np.float32)
            out = np.where(inside[..., None], col * (0.75 + n * 0.5), out)
            out = np.where((border & dash)[..., None], out * 0.35, out)
        return out, alpha
    return apply


def both(*fns):
    def apply(out, lum, alpha):
        for f in fns:
            out, alpha = f(out, lum, alpha)
        return out, alpha
    return apply


def cloth_mask(path):
    im = Image.open(path)
    if im.mode == "RGBA":
        return np.asarray(im.getchannel("A")) > 128
    return np.asarray(im.convert("L")) > 12


def tone(color, gamma=1.0, ref=0.45):
    """Recolours a garment to `color`, keeping its weave and shading."""
    c = np.array(color, np.float32)
    return lambda a, lum, sat: c * (lum / ref) ** gamma


D = "/root/.config/blender/5.3/extensions/.user/user_default/mpfb/data/"
C = D + "clothes/"
T = "/tmp/character-build/tex/"
# Hive-world scavenger: a moth-eaten knit jumper gone grey-brown with soot,
# patched and holed; wrapped trousers; cracked boots; cloth hand wraps.
SWEATER = C + "toigo_fisherman_sweater/shirt-knit.png"
sweater_cloth = cloth_mask(SWEATER)
weather(SWEATER, T + "survivor_sweater_diffuse.png", tone((0.40, 0.37, 0.32), 1.1, 0.3), grime=0.6, ramp=0.5,
        wear=both(patches(5, 150, [(0.30, 0.27, 0.22), (0.36, 0.30, 0.24), (0.26, 0.27, 0.25)], sweater_cloth),
                  holes(20, 34, sweater_cloth)))
PANTS = C + "rehmanpolanski_viking_pants/PantsViking.png"
weather(PANTS, T + "survivor_pants_diffuse.png", tone((0.27, 0.25, 0.21), 1.2, 0.35), grime=0.7, ramp=0.4,
        wear=both(patches(3, 110, [(0.22, 0.2, 0.17), (0.33, 0.29, 0.23)]), holes(6, 16)))
weather(C + "rehmanpolanski_viking_boots/BootsViking.png", T + "survivor_boots_diffuse.png",
        tone((0.2, 0.15, 0.11), 1.2, 0.4), grime=0.8)
weather(C + "learning_mma_fighting_gloves/tex2.png", T + "survivor_wraps_diffuse.png",
        lambda a, lum, sat: np.array([0.33, 0.3, 0.26], np.float32) * (0.6 + lum * 0.5), grime=0.8)
# Skin: soot and grime smudges, lighter than on the clothes.
weather(D + "skins/middleage_caucasian_male/middleage_lightskinned_male_diffuse.png", T + "survivor_skin_diffuse.png",
        lambda a, lum, sat: a, grime=0.22)

# Eyes: the raw sclera is near white and glows in sunlight; tone it down a bit.
eye = Image.open(D + "eyes/materials/brown_eye.png")
e = np.asarray(eye, np.float32)
e[..., :3] *= np.array([0.8, 0.77, 0.74], np.float32)
Image.fromarray(e.astype(np.uint8), "RGBA").save(T + "survivor_eye.png")

import numpy as np, colorsys, sys
from PIL import Image
rng = np.random.default_rng(7)
def noise(size, scales=((8, .5), (32, .3), (128, .2))):
    out = np.zeros((size, size), np.float32)
    for s, w in scales:
        n = Image.fromarray((rng.random((s, s)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
        out += np.asarray(n, np.float32) / 255 * w
    return out
def weather(src, dst, recolor, grime=0.45, ramp=0.0):
    im = Image.open(src); alpha = im.getchannel("A") if im.mode == "RGBA" else None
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
    res = Image.fromarray((out * 255).astype(np.uint8))
    if alpha: res.putalpha(alpha)
    res.save(dst)

D = "/root/.config/blender/5.3/extensions/.user/user_default/mpfb/data/clothes/"
OLIVE = np.array([0.36, 0.34, 0.22], np.float32)
SHIRT = np.array([0.62, 0.57, 0.48], np.float32)
def suit(a, lum, sat):
    blue = np.clip((a[..., 2:3] - a[..., 0:1]) * 3, 0, 1)
    white = np.clip((lum - 0.75) * 4, 0, 1) * (1 - blue)
    canvas = OLIVE * (lum / 0.55) ** 1.1
    out = a * (1 - blue) + canvas * blue
    return out * (1 - white) + SHIRT * lum * white
def boots(a, lum, sat):
    return np.array([0.30, 0.20, 0.12], np.float32) * (lum / 0.4) ** 1.2
weather(D + "male_worksuit01/male_worksuit01_diffuse.png", "/tmp/character-build/tex/survivor_outfit_diffuse.png", suit, grime=0.5, ramp=0.6)
weather(D + "shoes06/shoes06_diffuse.png", "/tmp/character-build/tex/survivor_boots_diffuse.png", boots, grime=0.6)

# Eyes: the raw sclera is near white and glows in sunlight; tone it down a bit.
eye = Image.open(D + "../eyes/materials/brown_eye.png")
e = np.asarray(eye, np.float32)
e[..., :3] *= np.array([0.8, 0.77, 0.74], np.float32)
Image.fromarray(e.astype(np.uint8), "RGBA").save("/tmp/character-build/tex/survivor_eye.png")

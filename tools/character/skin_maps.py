"""Paints the skin's surface: normal maps, how oily or wet it is, and scars.
python3 skin_maps.py ../../assets/characters/skins   (needs numpy, scipy, pillow, and MakeHuman's
skins02_cc0.zip installed with packs.py)

The muscle, tendons and skin grain are Mindfront's sculpted normal map (CC0,
skin_male_african_middleage). It's split into its broad shapes and its grain,
so a body can have more or less of either:
  detail_lean.jpg   every muscle, for bruisers and the wiry
  detail_soft.jpg   hardly any, for the heavy, the slight and the young
  detail_old.jpg    the same with creases, lifted from an old man's skin
  sheen.jpg         roughness: oily brow, nose and lips, dry elbows
  sheen_wet.jpg     the same, sweating: a film with beads and runs in it
  scars_1..3.webp   scars, see-through elsewhere, and scars_N_detail.webp, their normals
All of them are laid out on the skin's own UVs."""
import os, sys, glob
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates

out = sys.argv[1]
D = os.path.expanduser("~/.config/blender/5.3/extensions/.user/user_default/mpfb/data/skins/")
N = 2048
rng = np.random.default_rng(41)


def load(path, mode="RGB"):
    return np.asarray(Image.open(path).convert(mode), np.float32) / 255


def slopes(normal):
    """How steep a normal map is each way."""
    n = normal * 2 - 1
    z = np.maximum(n[..., 2], 0.2)
    return n[..., 0] / z, n[..., 1] / z


def packed(x, y):
    n = np.stack([x, y, np.ones_like(x)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def bumps(height, strength):
    """Slopes of a height map (up is out), as OpenGL has them."""
    gy, gx = np.gradient(height)
    return -gx * strength, gy * strength


def save(a, name, quality=90):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(out, name), quality=quality, subsampling=0)


src = D + "mindfront_skin_male_african_middleage/skin_male_african_middleage"
sx, sy = slopes(load(src + "_NRM.png"))
flat = load(src + ".png", "L") < 0.004  # outside the skin
keep = gaussian_filter((~flat).astype(np.float32), 1.0)
broad = [gaussian_filter(s, 7.0) for s in (sx, sy)]
grain = [(s - b) * keep for s, b in zip((sx, sy), broad)]

# Where the face is on the map, and the scalp above it (x runs from the back
# of the head to the chin, y from ear to ear).
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
face = np.exp(-(((xx - 0.875) / 0.085) ** 2 + ((yy - 0.515) / 0.125) ** 2) ** 2)

# Pores: tiny pits, thickest on the nose and cheeks.
pits = gaussian_filter((rng.random((N, N)) < 0.045).astype(np.float32), 0.9)
fine = gaussian_filter(rng.random((N, N)).astype(np.float32), 0.8)
leather = gaussian_filter(rng.random((N, N)).astype(np.float32), 2.2)
pores = bumps(-pits * (0.25 + 1.0 * face) + (fine - 0.5) * 0.5 + (leather - 0.5) * 1.6, 0.75)


def creases():
    """An old man's lines, read off his painted skin: dark is deep."""
    lines = np.zeros((N, N), np.float32)
    for path in glob.glob(D + "old_caucasian_male/*diffuse*.png")[:1]:
        lum = np.asarray(Image.open(path).convert("L").resize((N, N), Image.LANCZOS), np.float32) / 255
        lines += gaussian_filter(lum, 1.2) - gaussian_filter(lum, 9.0)
    # Not the lips, nostrils and lids, which are dark because they're dark.
    return np.clip(lines, -0.12, 0.06) * keep


old = bumps(creases(), 13.0)
folds = bumps(gaussian_filter(rng.random((N, N)).astype(np.float32), (2.5, 9.0)), 2.0)
for name, muscle, skin, wrinkle in [("lean", 1.0, 1.0, 0.0), ("soft", 0.22, 0.9, 0.0), ("old", 0.32, 0.75, 0.9)]:
    x, y = (muscle * b + skin * (g + p) + wrinkle * (o + f) for b, g, p, o, f in zip(broad, grain, pores, old, folds))
    save(packed(x, y), f"detail_{name}.jpg")

# Roughness: MakeHuman's shine map, oilier down the middle of the face.
shine = load(src + "_SPEC.png", "L")
shine = np.where(flat, 0.5, shine)
t_zone = np.exp(-(((yy - 0.515) / 0.035) ** 2 + ((xx - 0.85) / 0.075) ** 2))
cloud = gaussian_filter(rng.random((N // 4, N // 4)).astype(np.float32), 14)
cloud = np.asarray(Image.fromarray((cloud - cloud.mean()) / cloud.std()).resize((N, N), Image.BICUBIC))
rough = 0.66 - (gaussian_filter(shine, 1.0) - 0.45) * 0.35 + pits * 0.35 + cloud * 0.025 - 0.17 * t_zone
rough = np.clip(rough, 0.36, 0.9)
half = lambda a: np.asarray(Image.fromarray(a.astype(np.float32)).resize((N // 2, N // 2), Image.BOX))
save(half(rough), "sheen.jpg", 88)

# Sweat: a wet film that comes and goes, with beads standing on it.
beads = np.zeros((N, N), np.float32)
for count, size in ((9000, 1.4), (3500, 2.2), (500, 3.4)):
    dots = np.zeros((N, N), np.float32)
    dots[rng.integers(0, N, count), rng.integers(0, N, count)] = 1.0
    beads = np.maximum(beads, np.clip(gaussian_filter(dots, size) * size * size * 6.5, 0, 1) ** 0.5)
film = np.clip(0.62 + cloud * 0.22, 0.15, 1.0)
wet = rough * (1 - film) + 0.4 * film
wet = wet * (1 - beads * 0.6) + 0.16 * beads * 0.6
save(half(wet), "sheen_wet.jpg", 88)


# --- Scars -------------------------------------------------------------------
def cut(canvas, points, wide, stitches=0):
    """A raised, ragged line through `points` (texture fractions)."""
    height, tint = canvas
    pts = np.array(points, np.float32) * N
    t = np.linspace(0, 1, 400)
    k = np.linspace(0, 1, len(pts))
    line = np.stack([np.interp(t, k, pts[:, 0]), np.interp(t, k, pts[:, 1])], 1)
    line = gaussian_filter(line, (22, 0), mode="nearest")
    wob = gaussian_filter(rng.standard_normal(400), 6); wob /= np.abs(wob).max()
    way = np.gradient(line, axis=0); way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
    side = np.stack([-way[:, 1], way[:, 0]], 1)
    line += side * wob[:, None] * wide * 0.7
    im = Image.new("L", (N, N)); draw = ImageDraw.Draw(im)
    for i, (x, y) in enumerate(line):
        r = wide * (0.35 + 0.65 * np.sin(np.pi * t[i]) ** 0.6) * (1 + 0.25 * wob[(i * 7) % 400])
        draw.ellipse([x - r, y - r, x + r, y + r], fill=255)
    for n in range(stitches):
        i = int(400 * (n + 0.7) / (stitches + 0.4))
        a, b = line[i] - side[i] * wide * 3.0, line[i] + side[i] * wide * 3.0
        draw.line([tuple(a), tuple(b)], fill=200, width=max(2, int(wide * 0.55)))
    mark = np.asarray(im, np.float32) / 255
    height += gaussian_filter(mark, wide * 0.35) - 0.45 * gaussian_filter(mark, wide * 1.3)
    np.maximum(tint, gaussian_filter(mark, wide * 0.3), out=tint)


def burn(canvas, x, y, size):
    height, tint = canvas
    d = np.hypot(xx * N - x * N, yy * N - y * N) / (size * N)
    ragged = gaussian_filter(rng.random((N, N)).astype(np.float32), 9); ragged = (ragged - ragged.mean()) / ragged.std()
    area = np.clip((1 - d + ragged * 0.16) * 4, 0, 1)
    ropes = gaussian_filter(rng.random((N, N)).astype(np.float32), (2.2, 5)); ropes = (ropes - ropes.mean()) / ropes.std()
    height += gaussian_filter(area, 2) * (0.25 + ropes * 0.35)
    np.maximum(tint, gaussian_filter(area, 2) * np.clip(0.6 + ropes * 0.2, 0, 1), out=tint)


SETS = {
    # A slash down through an eyebrow, a stitched chest, forearm nicks.
    1: lambda c: (cut(c, [(0.80, 0.455), (0.835, 0.462), (0.885, 0.44)], 3.4), cut(c, [(0.27, 0.185), (0.31, 0.225), (0.36, 0.25)], 6, 6),
                  cut(c, [(0.085, 0.155), (0.12, 0.175)], 4), cut(c, [(0.10, 0.19), (0.135, 0.20)], 3), cut(c, [(0.44, 0.38), (0.47, 0.44)], 5, 4)),
    # Split lip and cheek, a burnt shoulder, a long one across the belly.
    2: lambda c: (cut(c, [(0.885, 0.57), (0.915, 0.595), (0.94, 0.585)], 3.6), cut(c, [(0.895, 0.50), (0.925, 0.497)], 2.6), burn(c, 0.19, 0.14, 0.05),
                  cut(c, [(0.31, 0.40), (0.38, 0.43), (0.45, 0.415)], 5.5, 9), cut(c, [(0.62, 0.15), (0.67, 0.17)], 4)),
    # Knife work: short ones, on the arms, ribs and jaw.
    3: lambda c: (cut(c, [(0.90, 0.42), (0.95, 0.455)], 3.6, 5), cut(c, [(0.80, 0.55), (0.80, 0.585)], 2.8), cut(c, [(0.07, 0.17), (0.11, 0.165)], 3.6),
                  cut(c, [(0.64, 0.18), (0.69, 0.155)], 4.2, 3), cut(c, [(0.26, 0.31), (0.30, 0.33)], 4.5), cut(c, [(0.27, 0.34), (0.30, 0.355)], 4), burn(c, 0.47, 0.22, 0.022)),
}
half4 = lambda a: np.stack([half(a[..., k]) for k in range(a.shape[-1])], -1)
for n, wounds in SETS.items():
    canvas = (np.zeros((N, N), np.float32), np.zeros((N, N), np.float32))
    wounds(canvas)
    height, tint = canvas
    x, y = bumps(height + (fine - 0.5) * 0.12 * tint, 5.0)
    # Paler and pinker than the skin round it, and see-through enough to take its tone.
    around = np.clip(gaussian_filter(tint, 9) * 1.4, 0, 1)
    alpha = np.clip(np.maximum(tint * 0.6, around * 0.3), 0, 1)
    pink = np.array([0.55, 0.30, 0.25]) * (1 - tint[..., None]) + np.array([0.78, 0.55, 0.48]) * tint[..., None]
    rgba = np.concatenate([pink, alpha[..., None]], -1).astype(np.float32)
    Image.fromarray((np.clip(half4(rgba), 0, 1) * 255).astype(np.uint8)).save(os.path.join(out, f"scars_{n}.webp"), quality=85, exact=True)
    Image.fromarray((np.clip(half4(packed(x, y).astype(np.float32)), 0, 1) * 255).astype(np.uint8)).save(os.path.join(out, f"scars_{n}_detail.webp"), quality=92)
print("done")

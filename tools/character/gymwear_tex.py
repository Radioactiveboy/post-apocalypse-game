"""Paints one item of gym kit for gymwear.py (in its own process: PIL inside
Blender's crashes), from where on the body each texel is rather than from the
item's own texture, plus its prints: see-through PNGs the game lays over the
cloth untinted (NpcLook's "prints").
python gymwear_tex.py ITEM PAINT BAKED.npz SOURCE_TEXTURE OUT.jpg PRINT_DIR   (needs numpy, scipy, Pillow)"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter
from scipy.spatial import cKDTree

item, paint, baked, source, out_path, print_dir = sys.argv[1:7]
HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "../../assets/fonts/Orbitron-Variable.ttf")
rng = np.random.default_rng(sum(map(ord, item)))
data = np.load(baked)
pos, rim = data["pos"], data["rim"]
size = pos.shape[0]
used = ~np.isnan(pos[..., 0])
gap, near = distance_transform_edt(~used, return_distances=True, return_indices=True)
pos = pos[near[0], near[1]]  # cloth runs on past its seams, so mipmaps don't bleed
x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
ax = np.abs(x)
to_rim = cKDTree(rim).query(pos.reshape(-1, 3), workers=-1)[0].reshape(size, size)


def noise(*scales):
    out = np.zeros((size, size), np.float32)
    for s, w in scales:
        out += np.asarray(Image.fromarray(rng.random((s, s)).astype(np.float32)).resize((size, size), Image.BICUBIC)) * w
    return out


def band(v, lo, hi, soft):
    """1 between lo and hi, fading over soft."""
    return np.clip((v - lo) / soft + 0.5, 0, 1) * np.clip((hi - v) / soft + 0.5, 0, 1)


def seam(d, at, width=0.0016):
    return band(d, at - width, at + width, 0.0012)


def grime(rgb, amount, damp=0.0):
    n = noise((6, 0.5), (24, 0.3), (110, 0.2))
    dirt = np.clip((n - 0.47) * 2.6, 0, 1) * amount
    out = rgb * (1 - dirt[..., None]) + np.array([0.24, 0.19, 0.13]) * dirt[..., None]
    if damp:  # sweat, down the breastbone, the back and under the arms
        wet = np.exp(-((ax / 0.07) ** 2)) * band(z, 1.18, 1.5, 0.12) + np.exp(-(((ax - 0.19) / 0.05) ** 2)) * band(z, 1.18, 1.36, 0.1)
        out *= (1 - damp * np.clip(wet * (0.55 + noise((14, 1.0)) * 0.9), 0, 1))[..., None]
    return out


def folds(strength):
    """Creases, slanting across the cloth where it bunches."""
    wave = np.sin((z * 70 + ax * 45 + noise((5, 1.0), (12, 0.6)) * 14))
    return 1 + strength * gaussian_filter(wave, 2) * np.clip(noise((7, 1.0)) * 1.6 - 0.4, 0, 1)


def cloth(base, weave, rib, damp):
    v = np.full((size, size), base, np.float32) * folds(0.1)
    if weave == "mesh":
        v *= 1 - 0.16 * ((np.sin(z * 2100) > 0.35) & (np.sin((x + y) * 2100) > 0.35))
    else:
        v *= 1 + 0.07 * (rng.random((size, size)) - 0.5) + 0.05 * (noise((200, 1.0)) - 0.5)
    v = np.where(to_rim < rib, v * (0.8 + 0.1 * np.sin(np.arctan2(x, y + 0.02) * 160)), v)
    v *= 1 - 0.4 * seam(to_rim, rib) - 0.18 * seam(to_rim, rib + 0.006, 0.0008)
    return grime(np.repeat(v[..., None], 3, 2), 0.4, damp)


def save(rgb):
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(out_path, quality=86)


if paint == "jersey":
    save(cloth(0.8, "mesh", 0.012, 0.3))
elif paint == "fleece":
    save(cloth(0.72, "plain", 0.004 if item == "cutoff_sweatshirt" else 0.04 if item == "sweatshirt" else 0.05, 0.22))
elif paint == "knit":
    v = 0.6 * (1 + 0.1 * np.sin(np.arctan2(x, y + 0.05) * 70) * (z < 1.85) + 0.06 * np.sin(z * 900))
    v = np.where(to_rim < 0.009, v * 0.75, v)
    save(grime(np.repeat(v[..., None], 3, 2), 0.35))
elif paint == "cap":
    v = np.full((size, size), 0.68, np.float32) * (1 + 0.05 * (rng.random((size, size)) - 0.5))
    around = np.arctan2(x, -(y + 0.05))
    v *= 1 - 0.35 * band(np.abs(np.sin(around * 3)), -1, 0.035, 0.02) * (z > 1.79)
    save(grime(np.repeat(v[..., None], 3, 2), 0.55))
elif paint == "trainers":
    im = np.asarray(Image.open(source).convert("RGB").resize((size, size), Image.LANCZOS), np.float32) / 255
    lum = im.mean(2, keepdims=True)
    save(grime(im * 0.45 + lum * 0.5, 0.6))
elif paint == "plate":
    # Offcuts of plate, beaten round and welded up.
    n = noise((9, 0.5), (40, 0.3), (170, 0.2))
    rgb = np.array([0.46, 0.44, 0.41]) * (0.72 + n * 0.55)[..., None]
    rust = np.clip((noise((7, 0.45), (30, 0.35), (120, 0.2)) - 0.46) * 5, 0, 1)[..., None]
    rgb = rgb * (1 - rust * 0.8) + np.array([0.34, 0.17, 0.08]) * (0.6 + n * 0.7)[..., None] * rust * 0.8
    dent = gaussian_filter(rng.random((size, size)), 9)
    dent = (dent - dent.mean()) / dent.std()
    rgb *= (1 + 0.09 * dent)[..., None]
    around = np.arctan2(x, -(y + 0.06))
    weld = np.maximum(seam(ax, 0.0, 0.004) * (z > 1.77), seam(np.abs(z - 1.79 - 0.05 * np.abs(np.sin(around))), 0.0, 0.0035))
    rgb = rgb * (1 - weld[..., None]) + np.array([0.24, 0.22, 0.21]) * (0.7 + 0.6 * rng.random((size, size)))[..., None] * weld[..., None]
    rivet = np.sqrt(((to_rim - 0.011) / 0.0042) ** 2 + (np.sin(around * 14) * 1.9) ** 2)
    rgb *= (1 - 0.45 * band(rivet, 0.9, 1.5, 0.3))[..., None]
    rgb = np.where((rivet < 0.9)[..., None], np.array([0.6, 0.57, 0.52]) * (1.1 - 0.4 * rivet)[..., None], rgb)
    rgb *= (1 - 0.35 * band(to_rim, -1, 0.004, 0.002))[..., None]
    save(rgb)


# --- Prints ----------------------------------------------------------------------
BONE, AMBER, RED, INK = (0.8, 0.77, 0.7), (0.86, 0.52, 0.12), (0.5, 0.05, 0.045), (0.07, 0.065, 0.06)
ART = 512


def art(draw):
    im = Image.new("L", (ART, ART), 0)
    draw(ImageDraw.Draw(im))
    return np.asarray(im, np.float32) / 255


def crown(d, box=(40, 110, 472, 400), fill=255):
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    tops = [(0.0, 0.18), (0.25, 0.04), (0.5, -0.12), (0.75, 0.04), (1.0, 0.18)]
    pts = [(0.06, 0.78)]
    for i, (px, py) in enumerate(tops):
        pts.append((px, py))
        if i < 4:
            pts.append((px + 0.125, 0.5))
    pts.append((0.94, 0.78))
    d.polygon([(x0 + a * w, y0 + b * h) for a, b in pts], fill=fill)
    d.rectangle([x0 + 0.06 * w, y0 + 0.84 * h, x0 + 0.94 * w, y0 + h], fill=fill)


def words(lines, height):
    def draw(d):
        for i, line in enumerate(lines):
            font = ImageFont.truetype(FONT, height)
            font.set_variation_by_axes([900])
            fit = min(1.0, (ART - 16) / d.textlength(line, font=font))
            font = ImageFont.truetype(FONT, int(height * fit))
            font.set_variation_by_axes([900])
            d.text((ART / 2, ART / 2 + (i - (len(lines) - 1) / 2) * height * 1.05), line, font=font, anchor="mm", fill=255)
    return draw


def press(picture, across, middle, back=False):
    """Pressed on flat from the front (or the back), `across` metres wide."""
    u = (x if back else -x) / across + 0.5
    # Seen from the front, his left (+x) is on the right.
    u = 1 - u
    v = (middle - z) / across + 0.5
    inside = (u > 0) & (u < 1) & (v > 0) & (v < 1) & ((y > 0.0) if back else (y < -0.03))
    i, j = (v.clip(0, 0.999) * ART).astype(int), (u.clip(0, 0.999) * ART).astype(int)
    return np.where(inside, picture[i, j], 0.0)


def side_stripes():
    if item in ("joggers", "gym_trunks"):
        axis = np.where(z > 0.538, 0.157 - (z - 0.538) / 0.468 * 0.042, 0.205 - (z - 0.077) / 0.461 * 0.048)
        d = np.where(ax > axis, y + 0.012, 1.0)
        return np.maximum(band(np.abs(d - 0.016), -1, 0.008, 0.002), band(np.abs(d + 0.016), -1, 0.008, 0.002)) * (to_rim > 0.012)
    out = np.zeros((size, size), np.float32)
    turn = np.arctan2(ax, -(y + 0.02))
    side = np.maximum(band(turn, 1.42, 1.56, 0.02), band(turn, 1.68, 1.82, 0.02)) * (z < 1.38) * (ax < 0.23)
    out = np.maximum(out, side)
    if item == "sweatshirt":  # and down the arms
        for a, b in (((0.206, -0.02, 1.496), (0.386, -0.022, 1.29)), ((0.386, -0.022, 1.29), (0.525, -0.22, 1.157))):
            a, b = np.array(a), np.array(b)
            way = (b - a) / np.linalg.norm(b - a)
            p = np.stack([ax, y, z], -1) - a
            t = p @ way
            off = p - t[..., None] * way
            up = np.cross(np.cross(way, [0.75, 0, 0.66]), way)
            up /= np.linalg.norm(up)
            aside = off @ np.cross(way, up)
            length = np.linalg.norm(b - a)
            on = (t > (-0.03 if a[0] < 0.3 else 0)) & (t < length + (0 if a[0] < 0.3 else 0.03)) & (off @ up > 0) & (ax > 0.2)
            out = np.maximum(out, band(np.abs(np.abs(aside) - 0.011), -1, 0.006, 0.002) * on)
        out *= to_rim > 0.045
    return out


def lay(name, layers):
    """Saves the layers, one over another, cracked and washed out."""
    rgb = np.zeros((size, size, 3), np.float32)
    alpha = np.zeros((size, size), np.float32)
    for mask, colour in layers:
        rgb = np.where(mask[..., None] > 0.001, np.array(colour, np.float32), rgb)
        alpha = np.maximum(alpha, mask)
    worn = np.clip((noise((60, 0.3), (300, 0.7)) - 0.2) * 5, 0.62, 1) * (0.92 + 0.08 * noise((9, 1.0)))
    alpha = alpha * worn * 0.94 * (gap < 10)
    # Colour runs on under the see-through part, so the edges don't go dark.
    solid = alpha > 0.02
    if solid.any():
        k = distance_transform_edt(~solid, return_distances=False, return_indices=True)
        rgb = rgb[k[0], k[1]]
    out = Image.fromarray((np.dstack([rgb, alpha]) * 255).clip(0, 255).astype(np.uint8), "RGBA")
    if size > 512:
        out = out.resize((512, 512), Image.LANCZOS)
    out.save(os.path.join(print_dir, "%s_%s.png" % (item, name)))


binding = band(to_rim, -1, 0.011, 0.002)
if item in ("gym_singlet", "gym_stringer", "gym_tee"):
    lay("stripes", [(side_stripes(), BONE), (binding, BONE)])
    lay("crown", [(press(art(crown), 0.2, 1.36), BONE)])
    lay("number", [(press(art(words(["11TY"], 210)), 0.2, 1.34, back=True), BONE), (press(art(words(["11"], 300)), 0.17, 1.34), BONE), (binding, BONE)])
    lay("lift", [(press(art(words(["YOU", "LIFT?"], 150)), 0.22, 1.35), INK)])
elif item in ("sweatshirt", "cutoff_sweatshirt"):
    lay("stripes", [(side_stripes(), BONE)])
    lay("crown", [(press(art(crown), 0.2, 1.36), BONE), (press(art(crown), 0.24, 1.36, back=True), BONE)])
    lay("kronos", [(press(art(words(["KRONOS", "GYM"], 130)), 0.26, 1.37), AMBER)])
elif item in ("joggers", "gym_trunks"):
    lay("stripes", [(side_stripes(), BONE)])
    lay("amber", [(side_stripes(), AMBER)])
elif item == "ball_cap":
    lay("crown", [(press(art(crown), 0.06, 1.822) * (z > 1.79), BONE)])
elif item == "scrap_helm":
    lay("crown", [(press(art(crown), 0.085, 1.835) * (y < -0.06), RED)])
    lay("stripe", [(band(ax, -1, 0.016, 0.002) * (z > 1.775), RED)])
elif item in ("ski_mask", "balaclava"):
    lay("stripe", [(np.maximum(band(z, 1.828, 1.838, 0.002), band(z, 1.812, 1.822, 0.002)), BONE)])

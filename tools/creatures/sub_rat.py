"""Builds the Sub-Rat (assets/creatures/sub_rat.glb) and its fur texture.

A dog-sized mutated rat: slate-blue fur, a ridge of bristles down the spine,
deep grey eyes (and a second, smaller pair behind them), yellow incisors and
a thick tail twisted like a hank of cable. The body is modelled as smooth
blends of round cones (a signed distance field) turned into triangles with
marching cubes, then painted and skinned from the same cones, so the whole
animal can be reshaped by editing numbers here.

    pip install numpy scikit-image fast-simplification pillow
    python3 tools/creatures/sub_rat.py assets/creatures

It faces -Z (Godot's forward) with its feet on y = 0. Joints have no rest
rotation, so scripts/creatures/sub_rat_model.gd can pose it in plain model
axes. Meshes in the file:

    Body      skin, limbs, ears, jaw and tail; COLOR = paint
    Fur       a lighter mesh that sub_rat_model.gd copies outward in shells;
              UV + UV2.x = rest position (what the fur texture is mapped by),
              UV2.y = fur length in metres
    Bristles  spine quills, whiskers, teeth, claws and tail wires
    Eyes
"""

import json
import struct
import sys
from pathlib import Path

import fast_simplification
import numpy as np
from PIL import Image
from skimage import measure

RNG = np.random.default_rng(1406)

# --- Skeleton: name -> (parent, position) -----------------------------------

JOINTS: dict[str, tuple[str | None, tuple[float, float, float]]] = {
	"root": (None, (0, 0, 0)),
	"hips": ("root", (0, 0.36, 0.25)),
	"spine": ("hips", (0, 0.41, 0.07)),
	"chest": ("spine", (0, 0.385, -0.14)),
	"neck": ("chest", (0, 0.40, -0.29)),
	"head": ("neck", (0, 0.41, -0.40)),
	"jaw": ("head", (0, 0.365, -0.445)),
}
for side, s in (("l", -1.0), ("r", 1.0)):
	JOINTS |= {
		f"ear_{side}": ("head", (s * 0.065, 0.475, -0.385)),
		f"arm_{side}": ("chest", (s * 0.105, 0.32, -0.19)),
		f"forearm_{side}": (f"arm_{side}", (s * 0.135, 0.185, -0.11)),
		f"hand_{side}": (f"forearm_{side}", (s * 0.13, 0.045, -0.20)),
		f"thigh_{side}": ("hips", (s * 0.10, 0.33, 0.24)),
		f"shin_{side}": (f"thigh_{side}", (s * 0.165, 0.19, 0.12)),
		f"foot_{side}": (f"shin_{side}", (s * 0.155, 0.085, 0.31)),
	}
TAIL = 10
TAIL_POINTS = [np.array([0.0, 0.37 - 0.33 * (1 - (1 - i / TAIL) ** 2.2), 0.40 + i * 0.105]) for i in range(TAIL + 1)]
for i in range(TAIL):
	JOINTS[f"tail_{i}"] = ("hips" if i == 0 else f"tail_{i - 1}", tuple(TAIL_POINTS[i]))
NAMES = list(JOINTS)
POS = {n: np.array(p, float) for n, (_, p) in JOINTS.items()}


# --- Round cones ------------------------------------------------------------

def cone(a, b, ra, rb, bone, end=None, start=None):
	"""A round cone from a to b that moves with `bone`, blending into the
	bone `start` at a and `end` at b."""
	return dict(a=np.array(a, float), b=np.array(b, float), ra=ra, rb=rb, bone=bone, end=end, start=start)


def dist(c, p):
	ab = c["b"] - c["a"]
	t = np.clip(((p - c["a"]) @ ab) / max(ab @ ab, 1e-9), 0.0, 1.0)
	r = c["ra"] + (c["rb"] - c["ra"]) * t
	return np.linalg.norm(p - c["a"] - t[..., None] * ab, axis=-1) - r, t


def smin(a, b, k):
	h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return b + (a - b) * h - k * h * (1.0 - h)


def field(cones, k, p):
	d = None
	for c in cones:
		e, _ = dist(c, p)
		d = e if d is None else smin(d, e, k)
	return d


def body_cones():
	c = [
		cone((0, 0.375, 0.30), (0, 0.41, 0.10), 0.135, 0.155, "hips", "spine"),
		cone((0, 0.41, 0.10), (0, 0.385, -0.12), 0.155, 0.14, "spine", "chest", "hips"),
		cone((0, 0.33, 0.12), (0, 0.325, -0.08), 0.13, 0.115, "spine", "chest", "hips"),
		cone((0, 0.385, -0.12), (0, 0.395, -0.28), 0.14, 0.105, "chest", "neck", "spine"),
		# A hump of muscle over the shoulders.
		cone((0, 0.47, -0.10), (0, 0.46, -0.22), 0.075, 0.06, "chest", "neck", "spine"),
		cone((0, 0.395, -0.28), (0, 0.41, -0.40), 0.10, 0.085, "neck", "head", "chest"),
		# Skull, brow and a long wedge of a muzzle.
		cone((0, 0.425, -0.40), (0, 0.42, -0.46), 0.085, 0.074, "head", None, "neck"),
		cone((0, 0.41, -0.46), (0, 0.385, -0.63), 0.068, 0.033, "head"),
		cone((0, 0.375, 0.40), (0, 0.365, 0.46), 0.085, 0.05, "hips", "tail_0"),
	]
	for side, s in (("l", -1.0), ("r", 1.0)):
		c += [
			cone((s * 0.045, 0.385, -0.44), (s * 0.03, 0.375, -0.53), 0.045, 0.03, "head"),
			cone((s * 0.045, 0.462, -0.455), (s * 0.03, 0.445, -0.51), 0.022, 0.016, "head"),
			# Foreleg: shoulder blade, upper arm, forearm.
			cone((s * 0.075, 0.41, -0.14), (s * 0.105, 0.32, -0.19), 0.075, 0.07, f"chest", f"arm_{side}"),
			cone((s * 0.105, 0.32, -0.19), (s * 0.135, 0.185, -0.11), 0.068, 0.045, f"arm_{side}", f"forearm_{side}", "chest"),
			cone((s * 0.135, 0.185, -0.11), (s * 0.13, 0.05, -0.195), 0.043, 0.024, f"forearm_{side}", f"hand_{side}", f"arm_{side}"),
			# Hind leg: a heavy haunch, a bony shin.
			cone((s * 0.095, 0.35, 0.25), (s * 0.155, 0.215, 0.135), 0.115, 0.07, f"thigh_{side}", f"shin_{side}", "hips"),
			cone((s * 0.16, 0.20, 0.13), (s * 0.155, 0.085, 0.305), 0.058, 0.026, f"shin_{side}", f"foot_{side}", f"thigh_{side}"),
			cone((s * 0.155, 0.08, 0.305), (s * 0.155, 0.032, 0.20), 0.026, 0.026, f"foot_{side}", None, f"shin_{side}"),
		]
	# Growths under the hide: what the sumps did to it. Not the same each side.
	c += [
		cone((0.125, 0.46, 0.06), (0.115, 0.475, 0.0), 0.042, 0.03, "spine"),
		cone((0.13, 0.42, 0.17), (0.13, 0.42, 0.17), 0.036, 0.036, "hips"),
		cone((-0.115, 0.475, -0.09), (-0.115, 0.475, -0.09), 0.036, 0.036, "chest"),
	]
	return c


def jaw_cones():
	return [
		cone((0, 0.36, -0.44), (0, 0.342, -0.585), 0.042, 0.017, "jaw"),
		cone((-0.03, 0.365, -0.43), (-0.012, 0.345, -0.56), 0.024, 0.014, "jaw"),
		cone((0.03, 0.365, -0.43), (0.012, 0.345, -0.56), 0.024, 0.014, "jaw"),
	]


def paw_cones(side, s, front):
	if front:
		bone, at = f"hand_{side}", np.array([s * 0.13, 0.03, -0.205])
		c = [cone(at + (0, 0.015, 0.01), at + (0, -0.004, -0.03), 0.024, 0.021, bone)]
		reach, spread = 0.062, (-0.95, -0.42, 0.05, 0.55, 1.0)
	else:
		bone, at = f"foot_{side}", np.array([s * 0.155, 0.028, 0.21])
		c = [cone(at + (0, 0.006, 0.05), at + (0, -0.004, -0.03), 0.024, 0.023, bone)]
		reach, spread = 0.085, (-0.7, -0.33, 0.0, 0.34, 0.75)
	tips = []
	for a in spread:
		d = np.array([np.sin(a), 0.0, -np.cos(a)])
		root = at + d * 0.018 + (0, -0.002, -0.012)
		knuckle = root + d * reach * 0.5 + (0, 0.012, 0)
		tip = root + d * reach + (0, -0.014, 0)
		c += [cone(root, knuckle, 0.012, 0.0105, bone), cone(knuckle, tip, 0.0105, 0.0075, bone)]
		tips.append((tip, d, bone))
	return c, tips


# --- Meshing ------------------------------------------------------------------

def mesh_of(f, lo, hi, step, target):
	lo, hi = np.array(lo, float), np.array(hi, float)
	axes = [np.arange(lo[i], hi[i] + step, step) for i in range(3)]
	grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
	d = np.concatenate([f(part) for part in np.array_split(grid, 12)])
	v, tris, _, _ = measure.marching_cubes(d, 0.0, spacing=(step,) * 3)
	v = v + lo
	if len(tris) > target:
		v, tris = fast_simplification.simplify(v.astype(np.float32), tris.astype(np.int32), target_count=target)
	n = gradient(f, v)
	# Wind the triangles to agree with the normals (counter-clockwise, as glTF wants).
	face = np.cross(v[tris[:, 1]] - v[tris[:, 0]], v[tris[:, 2]] - v[tris[:, 0]])
	flip = np.einsum("ij,ij->i", face, n[tris].sum(1)) < 0
	tris[flip] = tris[flip][:, ::-1]
	return v, n, tris


def gradient(f, v, e=0.002):
	g = np.stack([f(v + np.eye(3)[i] * e) - f(v - np.eye(3)[i] * e) for i in range(3)], -1)
	return g / np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9)


def weights(cones, v, soft=0.016):
	"""Joint weights from how close each cone's surface is, its ends blending
	into the bones it runs between."""
	w = np.zeros((len(v), len(NAMES)))
	ds = np.stack([dist(c, v)[0] for c in cones], -1)
	near = np.exp(-(ds - ds.min(-1, keepdims=True)) / soft)
	for i, c in enumerate(cones):
		_, t = dist(c, v)
		to_end = 0.5 * np.clip((t - 0.55) / 0.45, 0, 1) if c["end"] else 0 * t
		to_start = 0.5 * np.clip((0.45 - t) / 0.45, 0, 1) if c["start"] else 0 * t
		w[:, NAMES.index(c["bone"])] += near[:, i] * (1 - to_end - to_start)
		if c["end"]:
			w[:, NAMES.index(c["end"])] += near[:, i] * to_end
		if c["start"]:
			w[:, NAMES.index(c["start"])] += near[:, i] * to_start
	return top4(w)


def top4(w):
	idx = np.argsort(-w, axis=1)[:, :4]
	val = np.take_along_axis(w, idx, 1)
	val /= val.sum(1, keepdims=True)
	return idx.astype(np.uint8), val.astype(np.float32)


def solid(count, bone):
	idx = np.zeros((count, 4), np.uint8)
	idx[:, 0] = NAMES.index(bone)
	val = np.zeros((count, 4), np.float32)
	val[:, 0] = 1
	return idx, val


def value_noise(p, scale, seed):
	q = p * scale + seed * 17.13
	i = np.floor(q).astype(np.int64)
	f = q - i
	f = f * f * (3 - 2 * f)
	out = 0.0
	for dx in (0, 1):
		for dy in (0, 1):
			for dz in (0, 1):
				h = ((i[:, 0] + dx) * 73856093) ^ ((i[:, 1] + dy) * 19349663) ^ ((i[:, 2] + dz) * 83492791) ^ (seed * 2654435)
				r = ((h * 1103515245 + 12345) & 0x7FFFFFFF) / 0x7FFFFFFF
				wx = f[:, 0] if dx else 1 - f[:, 0]
				wy = f[:, 1] if dy else 1 - f[:, 1]
				wz = f[:, 2] if dz else 1 - f[:, 2]
				out = out + r * wx * wy * wz
	return out


class Part:
	"""Vertices gathered for one mesh of the file."""

	def __init__(self):
		self.v, self.n, self.c, self.j, self.w, self.t, self.uv, self.uv2 = [], [], [], [], [], [], [], []
		self.count = 0

	def add(self, v, n, c, jw, tris, fur=None):
		v = np.asarray(v, np.float32)
		self.v.append(v)
		self.n.append(np.asarray(n, np.float32))
		self.c.append(np.broadcast_to(np.asarray(c, np.float32), (len(v), 3)))
		self.j.append(jw[0])
		self.w.append(jw[1])
		self.t.append(np.asarray(tris, np.uint32) + self.count)
		self.uv.append(v[:, :2])
		self.uv2.append(np.stack([v[:, 2], np.zeros(len(v)) if fur is None else fur], -1).astype(np.float32))
		self.count += len(v)


# --- Paint --------------------------------------------------------------------

SLATE = np.array([0.066, 0.081, 0.108])
BLUE = np.array([0.140, 0.172, 0.222])
BELLY = np.array([0.195, 0.218, 0.250])
SKIN = np.array([0.27, 0.215, 0.225])
DARK_SKIN = np.array([0.12, 0.10, 0.115])


def mix(a, b, t):
	return a + (b - a) * np.asarray(t)[:, None]


def smooth(lo, hi, x):
	t = np.clip((x - lo) / (hi - lo), 0, 1)
	return t * t * (3 - 2 * t)


def fur_color(v, n):
	up = smooth(-0.55, 0.75, n[:, 1])
	c = mix(BELLY, BLUE, smooth(0.0, 0.45, up))
	ridge = smooth(0.13, 0.03, np.abs(v[:, 0])) * smooth(0.36, 0.5, v[:, 1])
	c = mix(c, SLATE, np.clip(0.75 * ridge + 0.4 * smooth(0.55, 1.0, up), 0, 1))
	c = mix(c, SLATE, 0.6 * smooth(0.52, 0.72, value_noise(v, 9.0, 3)))
	c = mix(c, SLATE * 0.8, 0.7 * smooth(0.16, 0.05, v[:, 1]))  # Filthy legs.
	return c * (0.85 + 0.3 * value_noise(v, 40.0, 5))[:, None]


def bald(v):
	"""1 on the raw patches: over the growths and a couple of old scars."""
	b = np.zeros(len(v))
	for at, r in [((0.15, 0.475, 0.03), 0.05), ((0.155, 0.43, 0.175), 0.042), ((-0.14, 0.49, -0.09), 0.042), ((-0.14, 0.35, 0.09), 0.035)]:
		d = np.linalg.norm(v - np.array(at), axis=1) + 0.02 * (value_noise(v, 60.0, 9) - 0.5)
		b = np.maximum(b, smooth(r, r * 0.55, d))
	return b


def fur_length(v, n):
	length = np.full(len(v), 0.034)
	length += 0.03 * smooth(0.12, 0.0, np.abs(v[:, 0])) * smooth(0.40, 0.5, v[:, 1]) * smooth(-0.42, -0.25, v[:, 2])
	length += 0.014 * smooth(0.30, 0.2, v[:, 1]) * smooth(0.12, 0.05, np.abs(v[:, 0]))  # Shaggy belly.
	length += 0.012 * smooth(-0.40, -0.30, v[:, 2]) * smooth(-0.15, -0.28, v[:, 2])  # Ruff.
	face = smooth(-0.36, -0.60, v[:, 2])
	length = length * (1 - face) + 0.004 * face
	limb = smooth(0.24, 0.07, v[:, 1])
	length = length * (1 - limb) + 0.006 * limb
	length *= 0.7 + 0.6 * value_noise(v, 14.0, 7)
	for at, r in EYES:  # Bare round the eyes.
		length *= smooth(r * 1.15, r * 2.3, np.linalg.norm(v - at, axis=1))
	length *= smooth(-0.648, -0.6, v[:, 2])
	return length * (1 - bald(v))


# --- Pieces -------------------------------------------------------------------

def tube(part, path, radius, color, joints, sides=10, lobes=0, lobe_depth=0.0, twist=0.0, rings=0.0):
	"""A swept tube; `lobes` twisted round it make it read as wound cable."""
	path = np.asarray(path, float)
	tangent = np.gradient(path, axis=0)
	tangent /= np.linalg.norm(tangent, axis=1, keepdims=True)
	right = np.array([1.0, 0, 0])
	up = np.cross(tangent, right)
	up /= np.linalg.norm(up, axis=1, keepdims=True)
	m = len(path)
	a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
	v, n, c = [], [], []
	for i in range(m):
		s = i / (m - 1)
		phase = a * lobes + twist * s
		lobe = np.abs(np.cos(phase / 2)) if lobes else np.ones(sides)
		r = radius[i] * (1 - lobe_depth * (1 - lobe)) * (1 + rings * (i % 2))
		d = np.cos(a)[:, None] * right + np.sin(a)[:, None] * up[i]
		v.append(path[i] + d * r[:, None])
		n.append(d)
		c.append(color[i] * (0.35 + 0.75 * lobe)[:, None])
	v, n, c = np.concatenate(v), np.concatenate(n), np.concatenate(c)
	tris = []
	for i in range(m - 1):
		for k in range(sides):
			p, q = i * sides + k, i * sides + (k + 1) % sides
			tris += [(p, q, p + sides), (q, q + sides, p + sides)]
	tris = np.array(tris)
	# True normals from the lobed surface.
	face = np.cross(v[tris[:, 1]] - v[tris[:, 0]], v[tris[:, 2]] - v[tris[:, 0]])
	if np.einsum("ij,ij->i", face, n[tris[:, 0]]).sum() < 0:
		tris = tris[:, ::-1]
		face = -face
	nn = np.zeros_like(v)
	for k in range(3):
		np.add.at(nn, tris[:, k], face)
	nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
	part.add(v, nn, c, joints, tris)


def spike(part, base, tip, radius, base_color, tip_color, jw, bend=None, sides=3, steps=3):
	"""A tapering quill, claw or tooth from base to tip, optionally bent."""
	base, tip = np.array(base, float), np.array(tip, float)
	axis = tip - base
	x = np.cross(axis, (0.31, 0.9, 0.2))
	x /= np.linalg.norm(x)
	y = np.cross(axis, x)
	y /= np.linalg.norm(y)
	v, n, c = [], [], []
	for i in range(steps):
		t = i / steps
		mid = base + axis * t + (np.array(bend) * t * t if bend is not None else 0)
		for k in range(sides):
			a = 2 * np.pi * k / sides
			d = np.cos(a) * x + np.sin(a) * y
			v.append(mid + d * radius * (1 - t) ** 0.8)
			n.append(d)
			c.append(np.array(base_color) * (1 - t) + np.array(tip_color) * t)
	v.append(tip + (np.array(bend) if bend is not None else 0))
	n.append(axis / np.linalg.norm(axis))
	c.append(np.array(tip_color))
	tris = []
	for i in range(steps - 1):
		for k in range(sides):
			p, q = i * sides + k, i * sides + (k + 1) % sides
			tris += [(p, q, p + sides), (q, q + sides, p + sides)]
	last = (steps - 1) * sides
	for k in range(sides):
		tris.append((last + k, last + (k + 1) % sides, steps * sides))
	v, n = np.array(v), np.array(n)
	tris = np.array(tris)
	face = np.cross(v[tris[:, 1]] - v[tris[:, 0]], v[tris[:, 2]] - v[tris[:, 0]])
	flip = np.einsum("ij,ij->i", face, n[tris].sum(1)) < 0
	tris[flip] = tris[flip][:, ::-1]
	part.add(v, n, np.array(c), (np.repeat(jw[0], len(v), 0), np.repeat(jw[1], len(v), 0)), tris)


def ball(part, at, r, color, bone, rows=10, cols=14):
	v, tris = [], []
	for i in range(rows + 1):
		for k in range(cols):
			a, b = np.pi * i / rows, 2 * np.pi * k / cols
			v.append((np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)))
	for i in range(rows):
		for k in range(cols):
			p, q = i * cols + k, i * cols + (k + 1) % cols
			tris += [(p, q, p + cols), (q, q + cols, p + cols)]
	n = np.array(v)
	part.add(n * r + np.array(at), n, color, solid(len(n), bone), tris)


def onto(f, at, way):
	"""The point on the skin going from `at` (inside) along `way`."""
	at, way = np.array(at, float), np.array(way, float) / np.linalg.norm(way)
	for _ in range(60):
		at = at - way * float(f(at[None])[0]) * 0.8
	return at


# Where the eyes sit and how big they are: filled in once there's a skull.
EYES = []


def build():
	body, fur, bristles, eyes = Part(), Part(), Part(), Part()
	cones = body_cones()
	f = lambda p: field(cones, 0.045, p)
	# Two pairs of eyes, bulging; the back ones half the size.
	for s in (-1.0, 1.0):
		for at, way, r in [((0.0, 0.41, -0.505), (s * 0.80, 0.52, -0.12), 0.0235), ((0.0, 0.42, -0.435), (s * 0.78, 0.60, 0.0), 0.0135)]:
			way = np.array(way) / np.linalg.norm(way)
			EYES.append((onto(f, at, way) - way * r * 0.30, r))
	lo, hi = (-0.30, 0.0, -0.70), (0.30, 0.62, 0.54)
	for part, target in ((body, 15000), (fur, 8000)):
		v, n, tris = mesh_of(f, lo, hi, 0.0085, target)
		length = fur_length(v, n)
		color = fur_color(v, n)
		if part is body:
			skin = mix(np.broadcast_to(SKIN, v.shape), DARK_SKIN, 0.6 * value_noise(v, 30.0, 2))
			skin = mix(skin, np.array([0.34, 0.13, 0.13]), 0.6 * bald(v))
			nose = smooth(-0.635, -0.655, v[:, 2])
			skin = mix(skin, np.array([0.13, 0.07, 0.08]), nose)
			# Under the muzzle, where the jaw opens: a wet dark mouth.
			mouth = smooth(-0.3, -0.75, n[:, 1]) * smooth(-0.45, -0.49, v[:, 2])
			skin = mix(skin, np.array([0.16, 0.03, 0.035]), mouth)
			color = mix(skin, color * 0.45, smooth(0.002, 0.012, length))
			part.add(v, n, color, weights(cones, v), tris)
		else:
			keep = (length[tris] > 0.0015).any(1)
			used = np.unique(tris[keep])
			remap = np.full(len(v), -1)
			remap[used] = np.arange(len(used))
			jw = weights(cones, v)
			part.add(v[used], n[used], color[used], (jw[0][used], jw[1][used]), remap[tris[keep]], length[used])

	# Jaw.
	jaw = jaw_cones()
	v, n, tris = mesh_of(lambda p: field(jaw, 0.02, p), (-0.1, 0.28, -0.65), (0.1, 0.43, -0.36), 0.005, 1400)
	c = mix(np.broadcast_to(SKIN * 0.9, v.shape), np.array([0.2, 0.035, 0.04]), smooth(0.2, 0.7, n[:, 1]))
	c = mix(c, SLATE, 0.6 * smooth(-0.1, -0.7, n[:, 1]))
	body.add(v, n, c, solid(len(v), "jaw"), tris)

	# Ears: thin cupped discs with bites out of them.
	for side, s in (("l", -1.0), ("r", 1.0)):
		at = POS[f"ear_{side}"]
		axis = np.array([s * 0.62, 0.74, 0.12])
		axis /= np.linalg.norm(axis)
		facing = np.array([s * 0.35, -0.12, -0.93])
		facing -= axis * (facing @ axis)
		facing /= np.linalg.norm(facing)
		wide = np.cross(axis, facing)
		bites = [(at + axis * 0.10 + wide * 0.030 * s, 0.017), (at + axis * 0.065 - wide * 0.048, 0.013 if s > 0 else 0.021)]

		def ear(p, at=at, axis=axis, facing=facing, wide=wide, bites=bites):
			q = p - at
			h, w, z = q @ axis, q @ wide, q @ facing
			z = z + 9.0 * w * w - 0.004  # Cupped.
			d = (np.sqrt(((h - 0.05) / 0.062) ** 2 + (w / 0.047) ** 2 + (z / 0.0062) ** 2) - 1) * 0.0062
			for b, r in bites:
				d = np.maximum(d, r - np.linalg.norm(p - b, axis=-1))
			return d

		v, n, tris = mesh_of(ear, at - 0.1, at + 0.14, 0.0036, 1300)
		inner = smooth(0.1, 0.7, n @ facing)
		c = mix(np.broadcast_to(SLATE * 1.1, v.shape), np.array([0.33, 0.20, 0.21]), inner)
		c = c * (0.7 + 0.6 * value_noise(v, 70.0, 4))[:, None]
		body.add(v, n, c, solid(len(v), f"ear_{side}"), tris)

	# Paws and claws.
	for side, s in (("l", -1.0), ("r", 1.0)):
		for front in (True, False):
			pc, tips = paw_cones(side, s, front)
			pts = np.array([q for c in pc for q in (c["a"], c["b"])])
			v, n, tris = mesh_of(lambda p: field(pc, 0.008, p), pts.min(0) - 0.035, pts.max(0) + 0.035, 0.0042, 2000)
			c = mix(np.broadcast_to(SKIN, v.shape), DARK_SKIN, 0.8 * value_noise(v, 55.0, 6))
			body.add(v, n, c, solid(len(v), pc[0]["bone"]), tris)
			for tip, d, bone in tips:
				spike(bristles, tip - d * 0.004, tip + d * 0.032 + (0, -0.010, 0), 0.0058, (0.10, 0.09, 0.09), (0.34, 0.31, 0.26), solid(1, bone), bend=(0, -0.004, 0), sides=5)

	# Tail: four sinews wound round each other, thick to the tip.
	steps = 90
	t = np.linspace(0, 1, steps)
	along = np.array([[np.interp(x * TAIL, range(TAIL + 1), [q[k] for q in TAIL_POINTS]) for k in range(3)] for x in t])
	along[:, 1] = np.convolve(np.pad(along[:, 1], 4, "edge"), np.ones(9) / 9, "valid")
	radius = 0.046 * (1 - t) ** 0.55 * 0.82 + 0.0085
	c = np.stack([SKIN * 0.95 * (1 - x) + DARK_SKIN * 1.25 * x for x in t])
	w = np.zeros((steps, len(NAMES)))
	for i, x in enumerate(t):
		pos = min(x * TAIL, TAIL - 1e-6)
		b = int(pos)
		blend = np.clip((pos - b) - 0.5, -0.5, 0.5)
		w[i, NAMES.index(f"tail_{b}")] += 1 - abs(blend)
		other = np.clip(b + (1 if blend > 0 else -1), 0, TAIL - 1)
		w[i, NAMES.index(f"tail_{other}") if b or blend > 0 else NAMES.index("hips")] += abs(blend)
	sides = 16
	j4, w4 = top4(w)
	tube(body, along, radius, c, (np.repeat(j4, sides, 0), np.repeat(w4, sides, 0)), sides, lobes=4, lobe_depth=0.42, twist=52.0, rings=0.05)
	# Stiff wires standing out of it.
	for _ in range(190):
		i = int(RNG.uniform(2, steps - 3))
		a = RNG.uniform(0, 2 * np.pi)
		d = np.array([np.cos(a), np.sin(a), 0.0])
		at = along[i] + d * radius[i] * 0.8
		reach = RNG.uniform(0.02, 0.05) * (1.1 - 0.4 * t[i])
		spike(bristles, at, at + d * reach * 0.6 + np.array([0, 0, reach]), 0.0016, SLATE * 0.5, SLATE * 1.6, (j4[i:i + 1], w4[i:i + 1]), steps=2)

	# Bristles: a mane of quills from the skull to the rump.
	for _ in range(560):
		z = RNG.uniform(-0.40, 0.36)
		x = RNG.normal(0, 0.028)
		y = 0.7
		for _ in range(40):  # March down onto the back.
			y -= float(f(np.array([[x, y, z]]))[0]) * 0.8
		at = np.array([[x, y, z]])
		n = gradient(f, at)[0]
		peak = np.exp(-((z + 0.12) / 0.2) ** 2)
		reach = (0.070 + 0.105 * peak) * RNG.uniform(0.65, 1.2)
		d = n * 0.9 + np.array([RNG.normal(0, 0.16), 0, 0.75 + RNG.normal(0, 0.15)])
		d /= np.linalg.norm(d)
		tipc = np.array([0.24, 0.29, 0.37]) * RNG.uniform(0.6, 1.1)
		spike(bristles, at[0] - d * 0.012, at[0] + d * reach, RNG.uniform(0.0030, 0.0052), (0.012, 0.016, 0.024), tipc, weights(cones, at), bend=(0, -0.012, 0.02))

	# Whiskers.
	for s in (-1.0, 1.0):
		for k in range(9):
			at = np.array([s * 0.03, 0.385 + 0.008 * (k % 3), -0.585 + 0.012 * (k // 3)])
			d = np.array([s * RNG.uniform(0.8, 1.0), RNG.uniform(-0.25, 0.35), RNG.uniform(-0.25, 0.35)])
			spike(bristles, at, at + d * RNG.uniform(0.09, 0.15), 0.0011, (0.05, 0.05, 0.06), (0.4, 0.42, 0.45), solid(1, "head"), bend=(0, -0.02, 0.03))

	# Teeth: long yellow incisors, and a row of needles no rat should have.
	stain, enamel = (0.36, 0.21, 0.07), (0.62, 0.52, 0.31)
	for s in (-1.0, 1.0):
		spike(bristles, (s * 0.0095, 0.365, -0.632), (s * 0.008, 0.305, -0.628), 0.0095, stain, enamel, solid(1, "head"), bend=(0, 0, 0.014), sides=6, steps=5)
		spike(bristles, (s * 0.0085, 0.342, -0.578), (s * 0.007, 0.392, -0.605), 0.0075, stain, enamel, solid(1, "jaw"), bend=(0, 0, 0.006), sides=6, steps=5)
		for k in range(6):
			z = -0.60 + k * 0.021
			x = 0.017 + k * 0.0042
			spike(bristles, (s * x, 0.366 - k * 0.001, z), (s * x, 0.340 - 0.004 * (k % 2), z + 0.003), 0.0042, stain, enamel, solid(1, "head"), sides=4, steps=2)
			spike(bristles, (s * x * 0.85, 0.350, z + 0.018), (s * x * 0.85, 0.372, z + 0.016), 0.0036, stain, enamel, solid(1, "jaw"), sides=4, steps=2)

	for at, r in EYES:
		ball(eyes, at, r, (0.130, 0.145, 0.165), "head")
	return {"Body": body, "Fur": fur, "Bristles": bristles, "Eyes": eyes}


# --- glTF ---------------------------------------------------------------------

def write_glb(parts, path):
	blob = bytearray()
	views, accessors = [], []

	def push(array, component, kind, target=None, bounds=False):
		while len(blob) % 4:
			blob.append(0)
		data = array.tobytes()
		view = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)}
		if target:
			view["target"] = target
		views.append(view)
		blob.extend(data)
		acc = {"bufferView": len(views) - 1, "componentType": component, "count": len(array), "type": kind}
		if bounds:
			acc["min"], acc["max"] = array.min(0).tolist(), array.max(0).tolist()
		accessors.append(acc)
		return len(accessors) - 1

	nodes = []
	for name in NAMES:
		parent = JOINTS[name][0]
		offset = POS[name] - (POS[parent] if parent else 0)
		nodes.append({"name": name, "translation": [round(float(x), 5) for x in offset]})
	for i, name in enumerate(NAMES):
		kids = [k for k, other in enumerate(NAMES) if JOINTS[other][0] == name]
		if kids:
			nodes[i]["children"] = kids
	inverse = np.tile(np.eye(4, dtype=np.float32), (len(NAMES), 1, 1))
	for i, name in enumerate(NAMES):
		inverse[i, 3, :3] = -POS[name]  # Column-major, so the translation is the last row here.
	skin = {"joints": list(range(len(NAMES))), "skeleton": 0, "inverseBindMatrices": push(inverse.reshape(-1, 16), 5126, "MAT4")}
	meshes, materials, scene = [], [], [0]
	for name, p in parts.items():
		attributes = {
			"POSITION": push(np.concatenate(p.v), 5126, "VEC3", 34962, True),
			"NORMAL": push(np.concatenate(p.n), 5126, "VEC3", 34962),
			"COLOR_0": push(np.concatenate(p.c).astype(np.float32), 5126, "VEC3", 34962),
			"JOINTS_0": push(np.concatenate(p.j), 5121, "VEC4", 34962),
			"WEIGHTS_0": push(np.concatenate(p.w), 5126, "VEC4", 34962),
		}
		if name in ("Body", "Fur"):
			attributes["TEXCOORD_0"] = push(np.concatenate(p.uv), 5126, "VEC2", 34962)
			attributes["TEXCOORD_1"] = push(np.concatenate(p.uv2), 5126, "VEC2", 34962)
		tris = np.concatenate(p.t).astype(np.uint32)
		materials.append({"name": name})
		meshes.append({"name": name, "primitives": [{"attributes": attributes, "indices": push(tris.reshape(-1), 5125, "SCALAR", 34963), "material": len(materials) - 1}]})
		nodes.append({"name": name, "mesh": len(meshes) - 1, "skin": 0})
		scene.append(len(nodes) - 1)
		print(f"{name}: {p.count} vertices, {len(tris)} triangles")
	doc = {
		"asset": {"version": "2.0", "generator": "tools/creatures/sub_rat.py"}, "scene": 0, "scenes": [{"name": "SubRat", "nodes": scene}],
		"nodes": nodes, "meshes": meshes, "materials": materials, "skins": [skin],
		"bufferViews": views, "accessors": accessors, "buffers": [{"byteLength": len(blob)}],
	}
	text = json.dumps(doc, separators=(",", ":")).encode()
	text += b" " * (-len(text) % 4)
	blob.extend(b"\0" * (-len(blob) % 4))
	with open(path, "wb") as out:
		out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
		out.write(struct.pack("<I4s", len(text), b"JSON") + text)
		out.write(struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def fur_texture(path, size=256, strands=2600):
	"""Tiling strands seen end on. R: how high the strand reaches at this
	pixel (its tip is a point); G: a shade of its own; B: soft clumps."""
	tall = np.zeros((size, size))
	shade = np.full((size, size), 0.5)
	r = 4
	for x, y, h, g in zip(RNG.uniform(0, size, strands), RNG.uniform(0, size, strands), RNG.uniform(0.45, 1.0, strands), RNG.uniform(0, 1, strands)):
		xs, ys = np.arange(int(x) - r, int(x) + r + 1), np.arange(int(y) - r, int(y) + r + 1)
		gx, gy = np.meshgrid(xs, ys)
		value = h * np.clip(1.15 - np.hypot(gx - x, gy - y) / 3.0, 0, 1)
		at = (gy % size, gx % size)
		win = value > tall[at]
		tall[at] = np.where(win, value, tall[at])
		shade[at] = np.where(win, g, shade[at])
	clump = RNG.standard_normal((size, size))
	fx = np.fft.fftfreq(size)[:, None] ** 2 + np.fft.fftfreq(size)[None] ** 2
	clump = np.fft.ifft2(np.fft.fft2(clump) * np.exp(-fx * 2200)).real
	clump = (clump - clump.min()) / np.ptp(clump)
	Image.fromarray((np.stack([tall, shade, clump], -1) * 255).astype(np.uint8)).save(path)


def main():
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	write_glb(build(), out / "sub_rat.glb")
	fur_texture(out / "sub_rat_fur.png")


if __name__ == "__main__":
	main()

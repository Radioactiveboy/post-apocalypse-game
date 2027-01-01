"""What the gas made of Floor 4's crew: sculpts and paints the mutants.

    python3 tools/character/mutants.py assets/characters [reacher crawler bloat] [skin] [rags]

Takes the survivor's own body (player.glb), teeth and a worksuit
(wardrobe.glb) and pulls them about, so they keep its skeleton and every clip
made for it still plays:

  reacher  starved and stretched: arms to the shins, fingers like canes, a jaw
           that's come unhinged, a spine coming through
  crawler  goes on its hands and feet: a neck too long, ribs opened out, and
           a second pair of arms coming in
  bloat    swollen down one side, one arm a club and one withered, and somebody
           else's face coming up through the shoulder

All of them have skin grown over where their eyes were. Each goes into
mutants/<name>.glb with its skeleton (limbs longer than the survivor's, which
CharacterModel.own_bones keeps) and no textures: MutantLook puts those on. The
skins are painted by where each texel is on the body, so nothing breaks at a
seam: skin_pale and skin_sick, with _normal and _wet (roughness) each.

Needs numpy, scipy and pillow. The body, clothes and skin it starts from are
MakeHuman's (CC0).
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.sparse import coo_matrix, diags
from scipy.spatial import cKDTree

SRC = Path(sys.argv[1])
OUT = SRC / "mutants"
WHAT = sys.argv[2:] or ["reacher", "crawler", "bloat", "skin", "rags"]
SIZE = 2048
TYPES = {5126: "f4", 5123: "u2", 5125: "u4", 5121: "u1"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


# --- Files ------------------------------------------------------------------------------

class Glb:
	def __init__(self, path):
		raw = Path(path).read_bytes()
		n = struct.unpack("<I", raw[12:16])[0]
		self.j = json.loads(raw[20:20 + n])
		self.b = raw[20 + n + 8:]

	def get(self, i):
		a = self.j["accessors"][i]
		v = self.j["bufferViews"][a["bufferView"]]
		kind, wide = TYPES[a["componentType"]], WIDE[a["type"]]
		return np.frombuffer(self.b, kind, a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide)

	def mesh(self, called):
		for node in self.j["nodes"]:
			if "mesh" in node and (node["name"] == called or self.j["meshes"][node["mesh"]]["name"] == called):
				p = self.j["meshes"][node["mesh"]]["primitives"][0]
				at = p["attributes"]
				w = self.get(at["WEIGHTS_0"]).astype(float)
				w = w / w.sum(1, keepdims=True)
				names = [self.j["nodes"][k]["name"] for k in self.j["skins"][node["skin"]]["joints"]]
				bones = np.zeros((len(w), len(BONES)))
				joints = self.get(at["JOINTS_0"]).astype(int)
				to = np.array([BONES.index(n) if n in BONES else 0 for n in names])
				for k in range(4):
					np.add.at(bones, (np.arange(len(w)), to[joints[:, k]]), w[:, k])
				return Part(self.get(at["POSITION"]).astype(float), self.get(at["TEXCOORD_0"]).astype(float), bones, self.get(p["indices"]).astype(int).reshape(-1, 3))
		raise KeyError(called)


class Part:
	def __init__(self, v, uv, w, f):
		self.v, self.uv, self.w, self.f = v, uv, w, f
		self.rest = v.copy()
		_, self.weld = np.unique(np.round(v, 5), axis=0, return_inverse=True)
		self.weld = self.weld.ravel()

	def normals(self):
		n = np.zeros((self.weld.max() + 1, 3))
		a, b, c = (self.v[self.f[:, k]] for k in range(3))
		face = np.cross(b - a, c - a)
		for k in range(3):
			np.add.at(n, self.weld[self.f[:, k]], face)
		n = n[self.weld]
		return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

	def smooth(self, where, times=10, hold=0.5):
		"""Evens out the surface, by `where` (0 to 1 a vertex)."""
		count = self.weld.max() + 1
		e = np.vstack([self.f[:, [0, 1]], self.f[:, [1, 2]], self.f[:, [2, 0]]])
		e = self.weld[np.vstack([e, e[:, ::-1]])]
		m = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (count, count)).tocsr()
		m.data[:] = 1.0
		m = diags(1.0 / np.maximum(np.asarray(m.sum(1)).ravel(), 1)) @ m
		at = np.zeros((count, 3))
		at[self.weld] = self.v
		amount = np.zeros((count, 1))
		amount[self.weld, 0] = where * hold
		for _ in range(times):
			at += (m @ at - at) * amount
		self.v = at[self.weld]

	def only(self, keep):
		"""The faces whose corners are all in `keep`."""
		f = self.f[keep[self.f].all(1)]
		used, back = np.unique(f, return_inverse=True)
		p = Part(self.v[used], self.uv[used], self.w[used], back.reshape(-1, 3))
		p.rest = self.rest[used]
		return p


def joined(*parts):
	at = np.cumsum([0] + [len(p.v) for p in parts])
	p = Part(np.vstack([p.v for p in parts]), np.vstack([p.uv for p in parts]), np.vstack([p.w for p in parts]), np.vstack([p.f + k for p, k in zip(parts, at)]))
	p.rest = np.vstack([p.rest for p in parts])
	return p


PLAYER = Glb(SRC / "player.glb")
SKIN = PLAYER.j["skins"][0]
BONES = [PLAYER.j["nodes"][k]["name"] for k in SKIN["joints"]]
REST = np.linalg.inv(PLAYER.get(SKIN["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float))
PARENT = {}
for _k in SKIN["joints"]:
	for _c in PLAYER.j["nodes"][_k].get("children", []):
		PARENT[PLAYER.j["nodes"][_c]["name"]] = PLAYER.j["nodes"][_k]["name"]


def group(w, *starts):
	return w[:, [k for k, b in enumerate(BONES) if b.startswith(starts)]].sum(1)


def ease(x, a, b):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


# --- Sculpting ----------------------------------------------------------------------------

# How much each part of the face goes with the jaw: MakeHuman's own, by where
# it is at rest (from face_expressions.res).
HINGE = np.array([1.722, 0.06])
JAW = np.load(Path(__file__).parent / "jaw_moves.npz")


def jaw_of(rest, part="body"):
	"""1 for what goes with the jaw, 0 for what stays."""
	moves = JAW[part]
	far, near = cKDTree(moves[:, :3]).query(rest)
	return np.where(far < 0.0006, np.clip((moves[near, 3] - 0.06) / 0.94, 0, 1), 0.0)


def drop_jaw(p, angle, down, forward=0.0, crook=0.0):
	j = jaw_of(p.rest)
	a = j * angle
	dy, dz = p.v[:, 1] - HINGE[0], p.v[:, 2] - HINGE[1]
	p.v[:, 1] = HINGE[0] + dy * np.cos(a) - dz * np.sin(a) - down * j
	p.v[:, 2] = HINGE[1] + dz * np.cos(a) + dy * np.sin(a) + forward * j
	p.v[:, 0] += crook * j
	return j


def grow_over_eyes(p, ex=0.0325, ey=1.745, sink=0.007):
	"""Skin from brow to cheek, with a hollow where there was an eye."""
	for s in (-1, 1):
		x, y = (p.rest[:, 0] * s - ex) / 0.024, (p.rest[:, 1] - ey) / 0.0175
		r = np.hypot(x, y)
		front = (p.rest[:, 2] > 0.06) & (group(p.w, "head") > 0.5)
		ring = front & (r > 1.0) & (r < 1.55) & (p.rest[:, 2] > 0.085)
		def terms(k): return np.c_[np.ones(k.sum()), x[k], y[k], x[k] ** 2, y[k] ** 2, x[k] * y[k]]
		fit, *_ = np.linalg.lstsq(terms(ring), p.v[ring, 2], rcond=None)
		lid = front & (r < 1.0)
		flat = terms(lid) @ fit - sink * (1 - r[lid] ** 2) ** 0.8
		deep = np.clip(flat - p.v[lid, 2], 0, 0.03)
		p.v[lid, 2] = flat - deep * 0.05


def stretched(bones):
	"""The skeleton with its bones longer or thicker: {bone: (long, thick)}.
	Gives where each is now, and what moves the skin to it."""
	now, move = {}, []
	for k, b in enumerate(BONES):
		long, thick = bones.get(b, (1.0, 1.0))
		if b in PARENT:
			up = BONES.index(PARENT[b])
			local = np.linalg.inv(REST[up]) @ REST[k]
			at = local.copy()
			at[1, 3] *= bones.get(PARENT[b], (1.0, 1.0))[0]
			now[b] = now[PARENT[b]] @ at
		else:
			now[b] = REST[k].copy()
		move.append(now[b] @ np.diag([thick, long, thick, 1.0]) @ np.linalg.inv(REST[k]))
	return now, np.array(move)


def both(**bones):
	out = {}
	for b, size in bones.items():
		if b in BONES:
			out[b] = size
		for s in "lr":
			if b + "_" + s in BONES:
				out[b + "_" + s] = size
	return out


def fingers(long, thick):
	return both(**{"%s_0%d" % (f, k): (long, thick) for f in ("index", "middle", "ring", "pinky", "thumb") for k in (1, 2, 3)})


def pull(p, move):
	m = np.einsum("vb,bij->vij", p.w, move)
	p.v = np.einsum("vij,vj->vi", m[:, :3, :3], p.v) + m[:, :3, 3]


def lumps(p, spots, n=None):
	"""Swellings: [where (x, y, z on the survivor), how wide, how far out]."""
	n = p.normals() if n is None else n
	out = np.zeros(len(p.v))
	for at, wide, tall in spots:
		d = np.linalg.norm(p.rest - np.array(at), axis=1) / wide
		out = np.maximum(out, tall * np.sqrt(np.clip(1 - d * d, 0, 1)) * np.where(d < 1, 1, 0) * 0.8 + 0.35 * tall * np.exp(-(d / 0.9) ** 2 * 1.3))
	p.v = p.v + n * out[:, None]


def starve(p, belly=0.05, sides=0.018):
	"""In under the ribs, in at the temples and cheeks, and bone everywhere else."""
	x, y, z = p.rest.T
	trunk = group(p.w, "spine", "pelvis")
	mid = np.exp(-((y - 1.145) / 0.085) ** 2) * trunk
	p.v[:, 2] -= belly * mid * ease(z, 0.0, 0.1)
	p.v[:, 2] += 0.3 * belly * mid * ease(-z, 0.02, 0.1)
	p.v[:, 0] -= np.sign(x) * sides * mid * ease(np.abs(x), 0.05, 0.14)
	# The hips and the bottom of the ribs stand out over it.
	head = group(p.w, "head")
	cheek = np.exp(-((np.abs(x) - 0.052) / 0.02) ** 2 - ((y - 1.69) / 0.026) ** 2) * ease(z, 0.05, 0.1) * head
	p.v[:, 0] -= np.sign(x) * 0.013 * cheek
	p.v[:, 2] -= 0.008 * cheek
	temple = np.exp(-((y - 1.772) / 0.02) ** 2 - ((z - 0.095) / 0.03) ** 2) * ease(np.abs(x), 0.045, 0.065) * head
	p.v[:, 0] -= np.sign(x) * 0.008 * temple


def rot_nose(p):
	x, y, z = p.rest.T
	nose = np.exp(-(x / 0.0165) ** 2 - ((y - 1.705) / 0.018) ** 2) * ease(z, 0.145, 0.168)
	p.v[:, 2] -= 0.027 * nose
	p.v[:, 1] += 0.004 * nose


# --- Things that weren't there -------------------------------------------------------------

def bone_part():
	return {"v": [], "n": [], "c": [], "w": [], "f": []}


def horn(out, body, line, thick, weight, colours=((0.16, 0.02, 0.015), (0.62, 0.54, 0.4)), round_=8):
	"""A spur of bone along `line`, thick at its foot and bloody there."""
	line = np.asarray(line, float)
	n = len(line)
	way = np.gradient(line, axis=0)
	way /= np.linalg.norm(way, axis=1, keepdims=True)
	side = np.cross(way, [0.31, 0.2, 0.93])
	side /= np.linalg.norm(side, axis=1, keepdims=True)
	other = np.cross(way, side)
	start = len(out["v"])
	for k in range(n):
		t = k / (n - 1)
		r = thick * (1 - t) ** 0.7 * (1 + 0.14 * np.sin(k * 2.1)) + 0.0006
		colour = np.array(colours[0]) + (np.array(colours[1]) - np.array(colours[0])) * min(t * 2.2, 1)
		for m in range(round_):
			a = m * 2 * np.pi / round_
			away = side[k] * np.cos(a) + other[k] * np.sin(a)
			out["v"].append(line[k] + away * r)
			out["n"].append(away)
			out["c"].append(colour * (0.85 + 0.15 * np.cos(a * 3 + k)))
			out["w"].append(weight)
	for k in range(n - 1):
		for m in range(round_):
			a, b = start + k * round_ + m, start + k * round_ + (m + 1) % round_
			out["f"] += [[a, b, a + round_], [b, b + round_, a + round_]]


def curve(a, b, c, n=8):
	t = np.linspace(0, 1, n)[:, None]
	a, b, c = (np.asarray(k, float) for k in (a, b, c))
	return (1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c


def spine_out(out, p, tall, rng, top=1.56, bottom=1.03):
	"""Every knuckle of the back, through the skin."""
	n = p.normals()
	y = bottom
	while y < top:
		near = np.argmin(np.abs(p.rest[:, 1] - y) + np.abs(p.rest[:, 0]) * 2 + np.where(p.rest[:, 2] > 0.0, 9, 0))
		at, out_way = p.v[near], n[near] * [0, 1, 1]
		out_way = out_way / np.linalg.norm(out_way)
		h = tall * (0.55 + 0.6 * np.sin((y - bottom) / (top - bottom) * np.pi)) * rng.uniform(0.75, 1.2)
		lean = np.array([rng.uniform(-0.3, 0.3), -0.5, 0])
		horn(out, p, curve(at - out_way * 0.012, at + out_way * h * 0.7, at + out_way * h + lean * h * 0.8), 0.011, p.w[near])
		y += 0.033


# --- Writing --------------------------------------------------------------------------------

def top4(w):
	order = np.argsort(-w, axis=1)[:, :4]
	best = np.take_along_axis(w, order, 1)
	return order, best / best.sum(1, keepdims=True)


class Writer:
	def __init__(self):
		self.blob = bytearray()
		self.j = {"asset": {"version": "2.0", "generator": "mutants.py"}, "scene": 0, "bufferViews": [], "accessors": [], "nodes": [], "meshes": [], "materials": [], "skins": [], "animations": []}

	def put(self, a, kind, shape, target=None, bounds=False):
		a = np.ascontiguousarray(a.astype(kind))
		while len(self.blob) % 4:
			self.blob.append(0)
		view = {"buffer": 0, "byteOffset": len(self.blob), "byteLength": a.nbytes}
		if target:
			view["target"] = target
		self.blob += a.tobytes()
		self.j["bufferViews"].append(view)
		acc = {"bufferView": len(self.j["bufferViews"]) - 1, "componentType": {"f4": 5126, "u2": 5123, "u4": 5125, "u1": 5121}[kind], "count": len(a), "type": shape}
		if bounds:
			flat = a.reshape(len(a), -1)
			acc["min"], acc["max"] = flat.min(0).astype(float).tolist(), flat.max(0).astype(float).tolist()
		self.j["accessors"].append(acc)
		return len(self.j["accessors"]) - 1

	def skeleton(self, bones, parent, now):
		for b in bones:
			local = np.linalg.inv(now[parent[b]]) @ now[b] if b in parent else now[b]
			self.j["nodes"].append({"name": b, "matrix_": local})
		for k, b in enumerate(bones):
			node = self.j["nodes"][k]
			m = node.pop("matrix_")
			node["translation"] = m[:3, 3].tolist()
			node["rotation"] = quat(m[:3, :3]).tolist()
			kids = [i for i, c in enumerate(bones) if parent.get(c) == b]
			if kids:
				node["children"] = kids
		inverse = np.array([np.linalg.inv(now[b]).T for b in bones]).reshape(-1, 16)
		self.j["skins"].append({"joints": list(range(len(bones))), "inverseBindMatrices": self.put(inverse, "f4", "MAT4")})

	def part(self, name, v, n, w, f, uv=None, colour=None, morph=None):
		joints, weights = top4(w)
		at = {"POSITION": self.put(v, "f4", "VEC3", 34962, True), "NORMAL": self.put(n, "f4", "VEC3", 34962), "JOINTS_0": self.put(joints, "u2", "VEC4", 34962), "WEIGHTS_0": self.put(weights, "f4", "VEC4", 34962)}
		if uv is not None:
			at["TEXCOORD_0"] = self.put(uv, "f4", "VEC2", 34962)
		if colour is not None:
			at["COLOR_0"] = self.put(colour, "f4", "VEC3", 34962)
		prim = {"attributes": at, "indices": self.put(f.reshape(-1), "u4", "SCALAR", 34963), "material": len(self.j["materials"])}
		mesh = {"name": name, "primitives": [prim]}
		if morph is not None:
			dv, dn = morph
			prim["targets"] = [{"POSITION": self.put(dv, "f4", "VEC3", None, True), "NORMAL": self.put(dn, "f4", "VEC3")}]
			mesh["weights"] = [0.0]
			mesh["extras"] = {"targetNames": ["howl"]}
		self.j["materials"].append({"name": "mutant." + name})
		self.j["meshes"].append(mesh)
		self.j["nodes"].append({"name": name, "mesh": len(self.j["meshes"]) - 1, "skin": 0})

	def still(self, bones):
		"""An animation to hang the others on: everything where it lies."""
		times = self.put(np.array([0.0, 1.0]), "f4", "SCALAR", None, True)
		anim = {"name": "Idle", "samplers": [], "channels": []}
		for k in range(len(bones)):
			q = np.array([self.j["nodes"][k]["rotation"]] * 2)
			anim["samplers"].append({"input": times, "output": self.put(q, "f4", "VEC4")})
			anim["channels"].append({"sampler": k, "target": {"node": k, "path": "rotation"}})
		self.j["animations"].append(anim)

	def save(self, path):
		self.j["scenes"] = [{"name": "Scene", "nodes": [len(self.j["nodes"])]}]
		tops = [0] + [k for k, n in enumerate(self.j["nodes"]) if "mesh" in n]
		self.j["nodes"].append({"name": "Mutant", "children": tops})
		self.j["buffers"] = [{"byteLength": len(self.blob)}]
		text = json.dumps(self.j, separators=(",", ":")).encode()
		text += b" " * (-len(text) % 4)
		blob = bytes(self.blob) + b"\0" * (-len(self.blob) % 4)
		path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)
		print(path.name, len(blob) // 1024, "KB", [(m["name"], self.j["accessors"][m["primitives"][0]["indices"]]["count"] // 3) for m in self.j["meshes"]])


def quat(m):
	w = np.sqrt(max(0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
	x = np.sqrt(max(0, 1 + m[0, 0] - m[1, 1] - m[2, 2])) / 2
	y = np.sqrt(max(0, 1 - m[0, 0] + m[1, 1] - m[2, 2])) / 2
	z = np.sqrt(max(0, 1 - m[0, 0] - m[1, 1] + m[2, 2])) / 2
	q = np.array([np.copysign(x, m[2, 1] - m[1, 2]), np.copysign(y, m[0, 2] - m[2, 0]), np.copysign(z, m[1, 0] - m[0, 1]), w])
	return q / np.linalg.norm(q)


# --- The three of them ---------------------------------------------------------------------

def parts():
	body = PLAYER.mesh("base")
	teeth = PLAYER.mesh("teeth_base")
	suit = Glb(SRC / "wardrobe.glb").mesh("male_worksuit01")
	# Only the dungarees: not the vest under them (the white piece).
	vest = (suit.uv[:, 0] > 0.3) & (suit.uv[:, 1] < 0.345) & (suit.uv[:, 0] < 0.69)
	boots = suit.uv[:, 1] < 0.19
	buckle = (suit.uv[:, 0] > 0.19) & (suit.uv[:, 0] < 0.25) & (suit.uv[:, 1] > 0.78)
	sole = (suit.uv[:, 0] > 0.4) & (suit.uv[:, 0] < 0.55) & (suit.uv[:, 1] > 0.81)
	return body, teeth, suit.only(~(vest | boots | buckle | sole))


def teeth_jaw(teeth, angle, down, forward=0.0, crook=0.0):
	# A plate's rigid: all one way or all the other.
	j = (jaw_of(teeth.rest, "teeth") > 0.01).astype(float)
	dy, dz = teeth.v[:, 1] - HINGE[0], teeth.v[:, 2] - HINGE[1]
	a = j * angle
	teeth.v[:, 1] = HINGE[0] + dy * np.cos(a) - dz * np.sin(a) - down * j
	teeth.v[:, 2] = HINGE[1] + dz * np.cos(a) + dy * np.sin(a) + forward * j
	teeth.v[:, 0] += crook * j


def howling(make):
	"""The same twice, the second with its mouth as wide as it'll go."""
	return make(0.0), make(1.0)


def reacher(wide):
	rng = np.random.default_rng(4)
	body, teeth, suit = parts()
	size = both(upperarm=(1.22, 0.74), lowerarm=(1.5, 0.66), hand=(1.25, 0.82), thigh=(1.0, 0.76), calf=(1.0, 0.72), neck_01=(1.35, 0.74), clavicle=(1.05, 0.9))
	size.update(fingers(2.15, 0.72))
	now, move = stretched(size)
	starve(body, 0.062, 0.026)
	starve(suit, 0.045, 0.014)
	rot_nose(body)
	grow_over_eyes(body, sink=0.01)
	jaw = (0.62 + 0.42 * wide, 0.014 + 0.016 * wide, -0.004, 0.009)
	drop_jaw(body, *jaw)
	teeth.v[:, 2] -= 0.002
	teeth_jaw(teeth, *jaw)
	lumps(body, [((0.1, 1.5, -0.05), 0.045, 0.02), ((-0.16, 1.53, 0.01), 0.04, 0.022), ((-0.05, 1.8, 0.0), 0.035, 0.014), ((0.13, 0.8, 0.05), 0.05, 0.016)])
	for p in (body, teeth, suit):
		pull(p, move)
	bones = bone_part()
	spine_out(bones, body, 0.055, rng)
	for s in (-1, 1):
		near = np.argmin(np.linalg.norm(body.rest - [s * 0.385, 1.28, -0.02], axis=1))
		at = body.v[near]
		horn(bones, body, curve(at + [0, 0, 0.012], at + [s * 0.02, 0.0, -0.05], at + [s * 0.01, 0.05, -0.11]), 0.013, body.w[near])
	return now, BONES, PARENT, body, teeth, suit, bones


def crawler(wide):
	rng = np.random.default_rng(9)
	body, teeth, suit = parts()
	size = both(upperarm=(1.2, 0.8), lowerarm=(1.42, 0.7), hand=(1.15, 0.95), thigh=(0.96, 0.78), calf=(1.12, 0.7), foot=(1.2, 0.85), neck_01=(1.75, 0.7))
	size.update(fingers(1.7, 0.85))
	now, move = stretched(size)
	starve(body, 0.085, 0.034)
	starve(suit, 0.06, 0.02)
	rot_nose(body)
	grow_over_eyes(body, sink=0.008)
	jaw = (0.8 + 0.4 * wide, 0.02 + 0.014 * wide, 0.004, -0.006)
	drop_jaw(body, *jaw)
	teeth_jaw(teeth, *jaw)
	# The ribs have let go at the front.
	x, y, z = body.rest.T
	trunk = group(body.w, "spine")
	gape = np.exp(-(x / 0.04) ** 2 - ((y - 1.33) / 0.11) ** 2) * ease(z, 0.03, 0.09) * trunk
	body.v[:, 2] -= 0.055 * gape
	flare = np.exp(-((y - 1.27) / 0.09) ** 2) * ease(np.abs(x), 0.05, 0.13) * trunk
	body.v[:, 0] += np.sign(x) * 0.034 * flare
	lumps(body, [((0.05, 1.83, -0.03), 0.04, 0.02), ((-0.09, 1.42, -0.08), 0.06, 0.03), ((0.12, 1.02, -0.09), 0.05, 0.022)])
	for p in (body, teeth, suit):
		pull(p, move)
	names, parent = list(BONES), dict(PARENT)
	# Another pair of arms, small, out of the flanks.
	arms = []
	width = len(BONES)
	for s, root, share in (("l", np.array([0.135, 1.262, 0.03]), 0.62), ("r", np.array([-0.13, 1.2, 0.035]), 0.5)):
		kin = [k for k, b in enumerate(BONES) if b.endswith("_" + s) and b.startswith(("upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"))]
		of = body.w[:, kin].sum(1)
		arm = body.only(of > 0.55)
		pivot = now["upperarm_" + s][:3, 3]
		out = np.zeros((len(arm.v), width + 2 * len(kin)))
		at = np.eye(4)
		at[:3, :3] *= share
		at[:3, 3] = root - pivot * share
		arm.v = arm.v @ at[:3, :3].T + at[:3, 3]
		for k in kin:
			b = "x_" + BONES[k]
			spot = now[BONES[k]].copy()
			spot[:3, 3] = spot[:3, 3] * share + at[:3, 3]
			now[b] = spot
			parent[b] = "x_" + PARENT[BONES[k]] if not BONES[k].startswith("upperarm") else "spine_02"
			names.append(b)
			out[:, names.index(b)] = arm.w[:, k]
		left = 1 - out.sum(1)
		out[:, names.index("x_upperarm_" + s)] += left
		arm.w = out
		arms.append(arm)
	full = len(names)
	for arm in arms:
		arm.w = arm.w[:, :full]
	for p in (body, teeth, suit, *arms):
		p.w = np.hstack([p.w, np.zeros((len(p.w), full - p.w.shape[1]))])
	bones = bone_part()
	spine_out(bones, body, 0.075, rng, 1.52)
	for s in (-1, 1):
		for k in range(5):
			y = 1.24 + k * 0.047
			near = np.argmin(np.linalg.norm(body.rest - [s * 0.085, y, 0.1], axis=1))
			at = body.v[near]
			reach = 0.13 - 0.012 * k
			horn(bones, body, curve(at - [s * -0.02, 0, 0.02], at + [s * 0.05, 0.015, reach * 0.9], at + [s * -0.02, -0.02, reach * 1.25], 9), 0.0095, body.w[near])
	return now, names, parent, joined(body, *arms), teeth, suit, bones


def bloat(wide):
	rng = np.random.default_rng(21)
	body, teeth, suit = parts()
	size = both(thigh=(1.0, 1.0), calf=(0.98, 1.0))
	size.update({"upperarm_r": (1.18, 1.75), "lowerarm_r": (1.3, 1.95), "hand_r": (1.5, 1.7), "upperarm_l": (0.82, 0.6), "lowerarm_l": (0.78, 0.55), "hand_l": (0.8, 0.7), "calf_r": (1.0, 1.35), "neck_01": (0.8, 1.15)})
	size.update({b: (1.25, 1.75) for b in fingers(1, 1) if b.endswith("_r")})
	size.update({b: (0.8, 0.75) for b in fingers(1, 1) if b.endswith("_l")})
	now, move = stretched(size)
	rot_nose(body)
	grow_over_eyes(body, sink=0.005)
	x, y, z = body.rest.T
	for p in (body, suit):
		x, y, z = p.rest.T
		trunk = group(p.w, "spine", "pelvis", "thigh")
		gut = np.exp(-((x + 0.05) / 0.16) ** 2 - ((y - 1.13) / 0.15) ** 2) * trunk
		p.v[:, 2] += 0.15 * gut * ease(z, -0.02, 0.1)
		p.v[:, 0] -= 0.06 * np.exp(-((y - 1.15) / 0.14) ** 2) * ease(-x, 0.02, 0.14) * trunk
		p.v[:, 1] -= 0.03 * gut
	jaw = (0.34 + 0.5 * wide, 0.006 + 0.012 * wide, 0.0, 0.016)
	drop_jaw(body, *jaw)
	teeth_jaw(teeth, *jaw)
	spots = [((-0.17, 1.5, 0.0), 0.13, 0.1), ((-0.1, 1.42, 0.1), 0.1, 0.05), ((-0.2, 1.38, -0.05), 0.11, 0.06), ((-0.05, 1.77, 0.02), 0.06, 0.045), ((-0.06, 1.68, 0.06), 0.045, 0.028)]
	for _ in range(46):
		at = body.rest[rng.integers(len(body.rest))]
		if at[1] < 0.25 or (at[2] > 0.02 and at[1] > 1.6) or abs(at[0]) > 0.5:
			continue
		r = rng.uniform(0.014, 0.05)
		spots.append((at, r, r * rng.uniform(0.35, 0.75)))
	lumps(body, spots)
	lumps(suit, [s for s in spots[:5]])
	body.smooth(np.exp(-(np.linalg.norm(body.rest - [-0.16, 1.47, 0.03], axis=1) / 0.14) ** 4), 5)
	# The suit's outside whatever's under it.
	for p in (body, teeth, suit):
		pull(p, move)
	near, _ = cKDTree(body.v).query(suit.v)
	suit.v += suit.normals() * np.where(near < 0.014, 0.012, 0.002)[:, None]
	# Somebody else, coming up out of the shoulder and looking out of it.
	head = group(body.w, "head")
	face = body.only((head > 0.9) & (body.rest[:, 2] > 0.055) & (body.rest[:, 1] > 1.628) & (body.rest[:, 1] < 1.805))
	c = np.array([0, 1.715, 0.085])
	local = face.v - c
	edge = np.clip(np.hypot(face.rest[:, 0] / 0.072, (face.rest[:, 1] - 1.716) / 0.092), 0, 1.3)
	local[:, 2] -= 0.055 * ease(edge, 0.68, 1.15)
	# Flat against the swelling, wherever that's got to, and not quite upright.
	on = np.argmin(np.linalg.norm(body.rest - [-0.15, 1.475, 0.085], axis=1))
	out_way = body.normals()[on] + [0.1, 0.1, 0.9]
	out_way /= np.linalg.norm(out_way)
	across = np.cross([0.38, 1, 0], out_way)
	across /= np.linalg.norm(across)
	face.v = local * 1.02 @ np.c_[across, np.cross(out_way, across), out_way].T + body.v[on] + out_way * 0.022
	face.w = np.zeros_like(face.w)
	face.w[:, BONES.index("spine_03")] = 0.6
	face.w[:, BONES.index("clavicle_r")] = 0.4
	bones = bone_part()
	for k in range(9):
		near = np.argmin(np.linalg.norm(body.rest - [-0.3 - 0.022 * k, 1.4 - 0.026 * k, -0.02 + 0.02 * k], axis=1))
		at, way = body.v[near], body.normals()[near]
		horn(bones, body, curve(at - way * 0.015, at + way * 0.03, at + way * 0.05 + [0, 0.03, 0]), 0.014, body.w[near])
	return now, BONES, PARENT, joined(body, face), teeth, suit, bones


def write(name, make):
	shut, open_ = howling(make)
	now, names, parent, body, teeth, suit, bones = shut
	_, _, _, body2, teeth2, _, _ = open_
	w = Writer()
	w.skeleton(names, parent, now)
	n, n2 = body.normals(), body2.normals()
	w.part("skin", body.v, n, body.w, body.f, body.uv, morph=(body2.v - body.v, n2 - n))
	n, n2 = teeth.normals(), teeth2.normals()
	w.part("teeth", teeth.v, n, teeth.w, teeth.f, teeth.uv, morph=(teeth2.v - teeth.v, n2 - n))
	w.part("rags", suit.v, suit.normals(), suit.w, suit.f, suit.uv)
	w.part("bone", np.array(bones["v"]), np.array(bones["n"]), np.array(bones["w"]), np.array(bones["f"]), colour=np.array(bones["c"]))
	w.still(names)
	w.save(OUT / (name + ".glb"))


# --- Painting ------------------------------------------------------------------------------

def noise(p, freq, seed):
	"""Smooth noise in space, 0 to 1."""
	rng = np.random.default_rng(seed)
	grid = rng.random((48, 48, 48))
	q = p * freq + seed * 7.31
	t = q - np.floor(q)
	return map_coordinates(grid, (np.floor(q) + t * t * (3 - 2 * t)).T % 48, order=1, mode="grid-wrap")


def cloud(p, freq, seed, octaves=4):
	return sum(noise(p, freq * 2.03 ** k, seed + k) * 0.5 ** k for k in range(octaves)) / sum(0.5 ** k for k in range(octaves))


def veins(p, freq, seed, thin):
	bend = np.c_[noise(p, freq * 0.8, seed + 50), noise(p, freq * 0.8, seed + 51), noise(p, freq * 0.8, seed + 52)] * 0.9 / freq
	return ease(1 - np.abs(noise(p + bend, freq, seed) * 2 - 1), 1 - thin, 1.0)


def sores(p, count, lo, hi, seed, of):
	"""How deep in a sore each place is: 1 in the middle, 0 at the rim, less
	outside it. `of` is the skin to pick from."""
	rng = np.random.default_rng(seed)
	at = of[rng.integers(len(of), size=count)]
	size = rng.uniform(lo, hi, count)
	best = np.full(len(p), -9.0)
	tree = cKDTree(p)
	for c, r in zip(at, size):
		k = np.array(tree.query_ball_point(c, r * 2.2))
		if len(k):
			d = np.linalg.norm(p[k] - c, axis=1) / r
			best[k] = np.maximum(best[k], 1 - d * (0.8 + 0.4 * noise(p[k], 1.2 / r * 0.35, seed + 9)))
	return best


def texels(part, size):
	"""Where on the body each texel is: [rows, columns], the face each is in
	and how far across it."""
	uv = part.uv * size - 0.5
	face = np.full((size, size), -1, np.int32)
	bary = np.zeros((size, size, 3), np.float32)
	for k, f in enumerate(part.f):
		a, b, c = uv[f]
		x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)
		x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
		x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, size - 1), min(y1, size - 1)
		area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
		if x1 < x0 or y1 < y0 or abs(area) < 1e-9:
			continue
		xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
		v = ((xs - a[0]) * (c[1] - a[1]) - (ys - a[1]) * (c[0] - a[0])) / area
		w = ((b[0] - a[0]) * (ys - a[1]) - (b[1] - a[1]) * (xs - a[0])) / area
		inside = (v >= -0.02) & (w >= -0.02) & (v + w <= 1.02)
		face[ys[inside], xs[inside]] = k
		bary[ys[inside], xs[inside]] = np.c_[1 - v - w, v, w][inside.ravel()] if inside.ndim == 1 else np.stack([1 - v - w, v, w], -1)[inside]
	return face, bary


def spread(image, inside):
	"""Carries the edge of every island outwards, so none of it shows at a seam."""
	_, near = distance_transform_edt(~inside, return_indices=True)
	return image[near[0], near[1]]


def save(a, name, quality=88):
	Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / name, quality=quality)


def mix(a, colour, t):
	return a + (np.asarray(colour) - a) * np.clip(t, 0, 1)[:, None]


def paint_skin():
	body = PLAYER.mesh("base")
	face, bary = texels(body, SIZE)
	inside = face >= 0
	f = body.f[face[inside]]
	b = bary[inside][:, :, None]
	p = (body.v[f] * b).sum(1)
	n = (body.normals()[f] * b).sum(1)
	w = (body.w[f] * b).sum(1)
	# Metres to a texel, to know how steep a bump is.
	metres = np.sqrt(np.linalg.norm(np.cross(body.v[f[:, 1]] - body.v[f[:, 0]], body.v[f[:, 2]] - body.v[f[:, 0]]), axis=1) / np.maximum(np.abs(np.cross(np.c_[(body.uv[f[:, 1]] - body.uv[f[:, 0]]), np.zeros(len(f))], np.c_[(body.uv[f[:, 2]] - body.uv[f[:, 0]]), np.zeros(len(f))])[:, 2]), 1e-12)) / SIZE
	old = np.asarray(Image.open(SRC / "skins/old_caucasian.jpg").convert("RGB").resize((SIZE, SIZE), Image.LANCZOS), np.float32) / 255
	lum = old.mean(-1)
	fine = (lum / np.maximum(gaussian_filter(lum, 40), 0.05))[inside]
	hairy = old[inside].mean(-1)
	x, y, z = p.T
	hands, feet = group(w, "hand", "index", "middle", "ring", "pinky", "thumb"), group(w, "foot", "ball")
	tips = group(w, *("%s_0%d" % (k, m) for k in ("index", "middle", "ring", "pinky", "thumb") for m in (2, 3)))
	head, arms, legs = group(w, "head"), group(w, "lowerarm"), group(w, "calf")
	trunk = group(w, "spine")
	inner = (head > 0.5) & (n[:, 2] < 0.2) & (z > 0.06) & (np.abs(x) < 0.03) & (y > 1.62) & (y < 1.71) & (z < 0.145) & (old[inside][:, 0] > 1.7 * old[inside][:, 1])
	skin_at = body.v[(body.rest[:, 1] > 0.2)]
	crown = (head > 0.6) & (y > 1.77)
	for name, sick in (("skin_pale", 0.0), ("skin_sick", 1.0)):
		s = 100 if sick else 10
		base = np.array([0.63, 0.62, 0.57]) if not sick else np.array([0.6, 0.55, 0.38])
		c = np.tile(base, (len(p), 1)) * np.clip(0.45 + 0.55 * np.where(crown | (hairy < 0.45), 1.0, fine), 0.55, 1.25)[:, None]
		h = np.zeros(len(p))
		# Blotches: bloodless, bruised, and livid where it's settled.
		c = mix(c, [0.68, 0.68, 0.62], 0.7 * ease(cloud(p, 9, s + 1), 0.5, 0.7))
		c = mix(c, [0.47, 0.44, 0.26] if sick else [0.5, 0.53, 0.42], 0.75 * ease(cloud(p, 6, s + 2), 0.48, 0.68))
		c = mix(c, [0.37, 0.24, 0.31], (0.75 if sick else 0.6) * ease(cloud(p, 7, s + 3) + 0.16 * (arms + legs), 0.53, 0.72))
		c = mix(c, [0.3, 0.17, 0.22], 0.55 * ease(cloud(p, 22, s + 4), 0.58, 0.7))
		# Veins, near the top and too many.
		big, small = veins(p, 11, s + 5, 0.085), veins(p, 27, s + 6, 0.11)
		where = ease(cloud(p, 5, s + 7), 0.36, 0.56)
		c = mix(c, [0.15, 0.17, 0.25], 0.72 * big * where)
		c = mix(c, [0.28, 0.15, 0.24], 0.55 * small * where)
		h += 0.0016 * big * where + 0.0006 * small * where
		# Ribs, where there's no fat left to cover them.
		rib = np.sin((y + np.abs(x) * 0.42 - z * 0.25) * 2 * np.pi / 0.036)
		cage = trunk * ease(y, 1.19, 1.25) * (1 - ease(y, 1.43, 1.5)) * ease(np.abs(x), 0.014, 0.045)
		h += 0.0042 * rib * cage
		c = mix(c, [0.28, 0.2, 0.2], 0.42 * cage * ease(-rib, 0.1, 0.9))
		# Wrinkled where it's hung, tight and cracked elsewhere.
		h += 0.0012 * (cloud(p * [1, 2.4, 1], 60, s + 8, 3) - 0.5) + 0.0005 * (noise(p, 420, s + 9) - 0.5)
		# Dead at the ends.
		gone = np.clip(ease(tips + 0.5 * hands + 0.55 * feet + 0.25 * arms * cloud(p, 14, s + 12), 0.3, 1.1) + 0.3 * (cloud(p, 20, s + 11) - 0.5) * (hands + feet), 0, 1)
		c = mix(c, [0.075, 0.05, 0.06], 0.9 * gone)
		wet = 0.52 + 0.16 * (cloud(p, 30, s + 13) - 0.5)
		# Where it's come away.
		peel = cloud(p, 8.5, s + 14, 5) + (0.03 if sick else 0.0)
		raw = ease(peel, 0.655, 0.685)
		rim = np.exp(-((peel - 0.652) / 0.013) ** 2)
		meat = np.array([0.15, 0.03, 0.028]) + (np.array([0.37, 0.13, 0.1]) - np.array([0.15, 0.03, 0.028])) * ease(noise(p * [1, 0.25, 1], 210, s + 15), 0.3, 0.9)[:, None]
		c = c + (meat - c) * raw[:, None]
		c = mix(c, [0.72, 0.66, 0.5], 0.6 * rim)
		h += -0.0026 * raw + 0.0014 * rim + 0.0008 * raw * noise(p * [1, 0.25, 1], 210, s + 15)
		wet = np.where(raw > 0.5, 0.2, wet)
		# Sores, with something in them.
		deep = sores(p, 210 if sick else 90, 0.004, 0.017, s + 16, skin_at)
		c = mix(c, [0.38, 0.13, 0.13], 0.7 * ease(deep, -0.75, 0.05))
		c = mix(c, [0.5, 0.43, 0.25], 0.6 * ease(deep, 0.08, 0.3))
		c = mix(c, [0.12, 0.03, 0.03], 0.9 * ease(deep, 0.4, 0.62))
		h += 0.0035 * ease(deep, -0.3, 0.3) - 0.006 * ease(deep, 0.42, 0.62)
		wet = np.where(deep > 0.05, 0.16, wet)
		# The face: hollows, lips gone, and what's run down from the mouth.
		for side in (-1, 1):
			r = np.hypot((x * side - 0.0325) / 0.025, (y - 1.745) / 0.018)
			eye = (head > 0.5) & (z > 0.06)
			c = mix(c, [0.24, 0.13, 0.17], 0.85 * eye * (1 - ease(r, 0.45, 1.55)))
			thread = veins(p, 75, s + 30, 0.2)
			c = mix(c, [0.45, 0.07, 0.08], 0.6 * eye * thread * (1 - ease(r, 0.7, 1.7)))
			h += 0.0008 * eye * thread * (1 - ease(r, 0.7, 1.7))
		lip = head * ease(z, 0.1, 0.13) * np.exp(-(x / 0.034) ** 4 - ((y - 1.672) / 0.015) ** 2)
		c = mix(c, [0.16, 0.025, 0.03], 0.92 * lip)
		run = ease(noise(np.c_[x, y * 0.06, z * 0.3], 130, s + 31), 0.35, 0.75) * ease(z, 0.02, 0.07) * np.exp(-(x / 0.05) ** 4) * ease(y, 1.3, 1.5) * (1 - ease(y, 1.655, 1.67))
		c = mix(c, [0.13, 0.02, 0.02], 0.85 * run)
		wet = np.where((lip > 0.4) | (run > 0.5), 0.14, wet)
		red = old[inside][:, 0] > 1.55 * old[inside][:, 1]
		c = mix(c, [0.2, 0.02, 0.025], 0.95 * red)
		wet = np.where(red, 0.12, wet)
		ragged = ease(cloud(p, 120, s + 33, 2), 0.3, 0.8)
		c *= (0.82 + 0.3 * ragged)[:, None]
		picture = np.zeros((SIZE, SIZE, 3), np.float32)
		picture[inside] = np.clip(c, 0, 1)
		save(spread(picture, inside), name + ".jpg")
		height, scale = np.zeros((SIZE, SIZE), np.float32), np.ones((SIZE, SIZE), np.float32)
		height[inside], scale[inside] = h, metres
		height, scale = spread(height, inside), spread(scale, inside)
		gy, gx = np.gradient(height)
		normal = np.stack([-gx / scale, gy / scale, np.ones_like(gx)], -1)
		normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
		save(normal * 0.5 + 0.5, name + "_normal.jpg", 90)
		rough = np.zeros((SIZE, SIZE), np.float32)
		rough[inside] = np.clip(wet, 0, 1)
		Image.fromarray((gaussian_filter(spread(rough, inside), 1) * 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save(OUT / (name + "_wet.jpg"), quality=88)
		print(name)


def paint_rags():
	_, _, suit = parts()
	size = 1024
	face, bary = texels(suit, size)
	inside = face >= 0
	f = suit.f[face[inside]]
	p = (suit.v[f] * bary[inside][:, :, None]).sum(1)
	x, y, z = p.T
	cloth = np.asarray(Image.open(SRC / "wardrobe_male_worksuit01.jpg").convert("RGB").resize((size, size), Image.LANCZOS), np.float32) / 255
	c = cloth[inside].mean(-1, keepdims=True) * np.array([0.5, 0.47, 0.4])
	c = mix(c, [0.1, 0.06, 0.05], 0.8 * ease(cloud(p, 7, 301), 0.42, 0.66))
	c = mix(c, [0.16, 0.03, 0.025], 0.8 * ease(cloud(p, 9, 311) + 0.3 * np.exp(-((y - 1.3) / 0.1) ** 2), 0.56, 0.72))
	c *= (0.7 + 0.5 * noise(p, 300, 320))[:, None]
	# In ribbons below the knee, and mostly gone above the waist; whole between.
	hang = cloud(p * [1, 0.35, 1], 24, 330, 4)
	worn = 0.66 - 0.36 * (1 - ease(y, 0.22, 0.74)) - 0.16 * ease(y, 1.12, 1.35) + 0.5 * np.exp(-((y - 0.97) / 0.16) ** 4)
	keep = ease(worn - hang + 0.02, -0.02, 0.02)
	frayed = np.exp(-((worn - hang) / 0.03) ** 2)
	c = mix(c, [0.3, 0.27, 0.22], 0.35 * frayed)
	out = np.zeros((size, size, 4), np.float32)
	out[inside] = np.c_[np.clip(c, 0, 1), keep]
	out = spread(out, inside)
	Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(OUT / "rags.png", optimize=True)
	print("rags", keep.mean())


if __name__ == "__main__":
	OUT.mkdir(exist_ok=True)
	for name, make in (("reacher", reacher), ("crawler", crawler), ("bloat", bloat)):
		if name in WHAT:
			write(name, make)
	if "skin" in WHAT:
		paint_skin()
	if "rags" in WHAT:
		paint_rags()

"""Paints the Dagbore Industries posters for the Employment Centre, and the
labour card's icon and the site guard's armour markings (see CUTOUTS).

    python3 tools/dagbore/posters.py assets/dagbore

Each poster is an SVG drawn here and photographed by headless Chromium. The
bull and cog come from the tables in scripts/dagbore/dagbore_emblem.gd, so the
badge on the posters is the one on the shopfront. Needs Node with Playwright
(`require("playwright")`) and Pillow; lettering is Orbitron, from assets/fonts.
"""

import base64
import json
import math
import random
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = (ROOT / "scripts/dagbore/dagbore_emblem.gd").read_text()
W, H = 640, 960
INK = "#17110c"
CREAM = "#e9d8b0"
RUST = "#a83c1a"
AMBER = "#f09a34"


def table(name: str):
	"""A `const NAME := [...]` from the emblem script."""
	start = SOURCE.index(f"const {name} := ") + len(f"const {name} := ")
	depth = 0
	for i in range(start, len(SOURCE)):
		depth += {"[": 1, "]": -1}.get(SOURCE[i], 0)
		if depth == 0:
			return json.loads(re.sub(r",\s*\]", "]", SOURCE[start:i + 1]))
	raise ValueError(name)


def sub(a, b):
	return [a[i] - b[i] for i in range(3)]


def cross(a, b):
	return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def dot(a, b):
	return sum(x * y for x, y in zip(a, b))


def unit(a):
	n = math.sqrt(dot(a, a)) or 1.0
	return [x / n for x in a]


def bull_facets():
	"""[(triangle, kind)] for the whole head, the same solid as the script's facets()."""
	points, horn, radius = table("POINTS"), table("HORN"), table("HORN_RADIUS")
	out = []

	def add(tri, inside, kind):
		n = cross(sub(tri[1], tri[0]), sub(tri[2], tri[0]))
		mid = [sum(p[i] for p in tri) / 3 for i in range(3)]
		if dot(n, sub(mid, inside)) < 0:
			tri = [tri[0], tri[2], tri[1]]
		out.append((tri, kind))

	for side in (1, -1):
		def at(p):
			return [p[0] * side, p[1], p[2]]
		heart = [0, -0.15, -0.6]
		for f in table("HEAD"):
			add([at(points[i]) for i in f], heart, "head")
		for name in ("EYE", "NOSTRIL"):
			q = [at(p) for p in table(name)]
			add([q[0], q[1], q[2]], heart, name.lower())
			add([q[0], q[2], q[3]], heart, name.lower())
		ear, ridge = [at(p) for p in table("EAR")], at(table("EAR_RIDGE"))
		for i in range(4):
			add([ear[i], ear[(i + 1) % 4], ridge], [ridge[0], ridge[1], ridge[2] - 1], "ear")
		spine = [at(p) for p in horn]
		rings = []
		for i, p in enumerate(spine):
			along = unit(sub(spine[min(i + 1, len(spine) - 1)], spine[max(i - 1, 0)]))
			across = unit(cross(along, [0, 0, 1]))
			up = cross(across, along)
			rings.append([[p[k] + (across[k] * math.cos(a) + up[k] * math.sin(a)) * radius[i] for k in range(3)]
				for a in (math.tau * s / 8 for s in range(8))])
		for i in range(len(spine) - 1):
			mid = [(spine[i][k] + spine[i + 1][k]) / 2 for k in range(3)]
			for k in range(8):
				n = (k + 1) % 8
				add([rings[i][k], rings[i][n], rings[i + 1][n]], mid, "horn")
				add([rings[i][k], rings[i + 1][n], rings[i + 1][k]], mid, "horn")
	return out


FACETS = bull_facets()
SHADES = {"head": (0.74, 0.50, 0.26), "ear": (0.74, 0.50, 0.26), "horn": (0.88, 0.70, 0.44)}


def bull(x: float, y: float, r: float) -> str:
	light = unit([-0.45, 0.65, 0.62])
	order = {"horn": -2, "ear": -3, "eye": 2, "nostril": 2}
	parts = []
	for tri, kind in sorted(FACETS, key=lambda f: sum(p[2] for p in f[0]) / 3 + order.get(f[1], 0)):
		n = unit(cross(sub(tri[1], tri[0]), sub(tri[2], tri[0])))
		if n[2] <= 0:
			continue
		if kind in SHADES:
			lit = 0.28 + 0.95 * max(dot(n, light), 0)
			color = "rgb(%s)" % ",".join(str(min(int(c * lit * 255), 255)) for c in SHADES[kind])
		else:
			color = {"eye": "#ffa53a", "nostril": "#170d08"}[kind]
		pts = " ".join(f"{x + p[0] * r:.1f},{y - p[1] * r:.1f}" for p in tri)
		parts.append(f'<polygon points="{pts}" fill="{color}" stroke="{color}" stroke-width=".7"/>')
	parts.append(f'<path d="M{x - .13 * r} {y + .72 * r}a{.13 * r} {.15 * r} 0 0 0 {.26 * r} 0" fill="none" stroke="#e0b270" stroke-width="{.045 * r}"/>')
	return "".join(parts)


def cog(x: float, y: float, r: float, fill: str, hole: str = "", teeth: int = 16) -> str:
	pts = []
	for i in range(teeth):
		for off, rad in ((-.30, 1.32), (-.19, 1.52), (.19, 1.52), (.30, 1.32)):
			a = (i + off) * math.tau / teeth
			pts.append(f"{x + math.cos(a) * rad * r:.1f},{y + math.sin(a) * rad * r:.1f}")
	out = f'<polygon points="{" ".join(pts)}" fill="{fill}"/>'
	if hole:
		out += f'<circle cx="{x}" cy="{y}" r="{1.08 * r}" fill="{hole}"/>'
	return out


def badge(x: float, y: float, r: float) -> str:
	return cog(x, y, r, "#6b3f1c", "#1d120a") + f'<circle cx="{x}" cy="{y}" r="{1.2 * r}" fill="none" stroke="#a8682f" stroke-width="{.14 * r}"/>' + bull(x, y, r)


def text(s: str, x: float, y: float, size: float, fill: str, weight=900, width: float = 0, anchor="middle", spacing=0) -> str:
	fit = f' textLength="{width}" lengthAdjust="spacingAndGlyphs"' if width else ""
	return f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{weight}" fill="{fill}" text-anchor="{anchor}" letter-spacing="{spacing}"{fit}>{s}</text>'


def rays(x: float, y: float, count: int, color: str, opacity=1.0) -> str:
	out = ""
	for i in range(count):
		a, b = math.tau * i / count, math.tau * (i + .5) / count
		out += f'<path d="M{x} {y}L{x + math.cos(a) * 1600:.0f} {y + math.sin(a) * 1600:.0f}L{x + math.cos(b) * 1600:.0f} {y + math.sin(b) * 1600:.0f}Z" fill="{color}" opacity="{opacity}"/>'
	return out


def worker(x: float, y: float, s: float, fill: str, lamp="#ffd98a") -> str:
	"""Head and shoulders in a hard hat, seen from the front."""
	return (f'<g transform="translate({x} {y}) scale({s})">'
		f'<path d="M-95 190C-95 95-62 74-30 62L-24 40H24L30 62C62 74 95 95 95 190Z" fill="{fill}"/>'
		f'<path d="M-33-8C-33 34-18 58 0 58S33 34 33-8Z" fill="{fill}"/>'
		f'<path d="M-52-8C-50-14-44-16-41-16C-41-50-22-66 0-66S41-50 41-16C44-16 50-14 52-8Z" fill="{fill}"/>'
		f'<circle cy="-36" r="10" fill="{lamp}"/></g>')


def footer(color: str, ground: str, line: str) -> str:
	return (f'<rect y="{H - 84}" width="{W}" height="84" fill="{ground}"/>' + badge(58, H - 42, 21)
		+ text("DAGBORE INDUSTRIES", 104, H - 44, 25, color, 900, 0, "start", 2)
		+ text(line, 104, H - 20, 13, color, 600, 0, "start", 2))


def herd() -> str:
	out = f'<rect width="{W}" height="{H}" fill="{RUST}"/>' + rays(320, 350, 22, "#c9541f") + cog(320, 350, 185, INK, "#2a1609") + bull(320, 356, 196)
	for i, x in enumerate((-10, 130, 510, 650)):
		out += worker(x, 700, 1.0, "#3a1c0e", "#e07a2a")
	for x in (60, 230, 410, 580):
		out += worker(x, 748, 1.12, INK)
	out += f'<rect y="776" width="{W}" height="100" fill="{CREAM}"/>' + text("JOIN THE HERD", 320, 850, 66, INK, 900, 580)
	return out + text("DAGBORE WANTS YOU", 320, 56, 30, CREAM, 800, 0, "middle", 6) + footer(CREAM, INK, "SIGN TODAY  ·  START TODAY  ·  STAY")


def dig() -> str:
	rng = random.Random(4)
	out = f'<rect width="{W}" height="{H}" fill="#d9a04c"/>' + rays(320, 178, 18, "#e6b566")
	out += "".join(f'<rect x="{x}" y="{y}" width="{w}" height="{300 - y}" fill="#6e4420"/>' for x, y, w in ((0, 150, 90), (76, 156, 60), (128, 176, 90), (440, 168, 70), (500, 148, 58), (550, 160, 90)))
	bands = ["#7a3a1c", "#5d2a16", "#452013", "#32180f", "#22110b", "#150b07"]
	for i, color in enumerate(bands):
		y = 262 + i * 102
		edge = "".join(f"L{x} {y + rng.uniform(-13, 13):.0f}" for x in range(0, W + 41, 40))
		out += f'<path d="M0 {y}{edge}V{H}H0Z" fill="{color}"/>'
		for _ in range(12):
			x, dy, w = rng.uniform(0, W), rng.uniform(24, 90), rng.uniform(8, 34)
			out += f'<path d="M{x:.0f} {y + dy:.0f}l{w:.0f}-6l{w * .5:.0f} 9l-{w * .9:.0f} 6z" fill="#000" opacity=".22"/>'
	out += f'<path d="M272 240H368V770H272Z" fill="#0c0705"/><path d="M320 700L150 {H}H490Z" fill="#0c0705"/>'
	out += '<path d="M320 560L276 250H364Z" fill="#ffcf7a" opacity=".32"/>'
	for y in range(262, 760, 42):
		out += f'<path d="M272 {y}H368M272 {y}L368 {y + 42}" stroke="#a8682f" stroke-width="4" fill="none"/>'
	out += '<path d="M320 250V610" stroke="#caa06a" stroke-width="4"/><rect x="288" y="606" width="64" height="76" fill="#caa06a"/><rect x="296" y="616" width="48" height="44" fill="#ffdf9a"/>'
	out += worker(312, 646, .19, INK) + worker(330, 648, .17, INK)
	out += '<path d="M272 240L320 176L368 240Z" fill="none" stroke="#2a1609" stroke-width="12"/><circle cx="320" cy="186" r="20" fill="#2a1609"/>'
	# The fire at the bottom of the shaft.
	out += f'<path d="M320 690L176 {H}H464Z" fill="#b8400f"/>'
	for x, top, w in ((236, 742, 60), (404, 736, 60), (282, 690, 74), (360, 698, 74), (320, 650, 84)):
		out += f'<path d="M{x - w / 2} 800C{x - w / 2} 760 {x - w * .12} 752 {x} {top}C{x + w * .1} 748 {x + w / 2} 758 {x + w / 2} 800Z" fill="#f07a1e"/>'
		out += f'<path d="M{x - w / 4} 800C{x - w / 4} 776 {x - w * .05} 768 {x} {top + 40}C{x + w * .06} 768 {x + w / 4} 776 {x + w / 4} 800Z" fill="#ffd884"/>'
	out += f'<rect y="786" width="{W}" height="90" fill="{INK}"/>'
	out += text("THE FIRE OF", 320, 54, 40, INK, 900, 580) + text("INDUSTRY", 320, 132, 90, INK, 900, 580)
	return out + text("WAITS FOR NO MAN.", 320, 850, 56, AMBER, 900, 590) + footer(CREAM, INK, "DEEP SHAFT 7  ·  VACANCIES AT EVERY LEVEL")


def report() -> str:
	out = f'<rect width="{W}" height="{H}" fill="#d8c9a2"/>'
	out += "".join(f'<path d="M{x} 0h50l-50 70h-50z" fill="{INK}"/>' for x in range(0, W + 100, 100)) + f'<rect y="70" width="{W}" height="6" fill="{INK}"/>'
	out += text("SEEN SOMEONE", 320, 168, 58, INK, 900, 560) + text("RESTING?", 320, 262, 100, RUST, 900, 560)
	out += f'<rect x="60" y="300" width="520" height="390" fill="{RUST}"/><circle cx="320" cy="500" r="150" fill="#d8c9a2"/>'
	out += f'<path d="M150 500Q320 350 490 500Q320 650 150 500Z" fill="{CREAM}" stroke="{INK}" stroke-width="16"/>'
	out += cog(320, 500, 52, INK, AMBER, 12) + f'<circle cx="320" cy="500" r="24" fill="{INK}"/><circle cx="308" cy="488" r="8" fill="{CREAM}"/>'
	out += "".join(f'<path d="M{320 + math.cos(a) * 180:.0f} {500 + math.sin(a) * 160:.0f}L{320 + math.cos(a) * 226:.0f} {500 + math.sin(a) * 186:.0f}" stroke="{INK}" stroke-width="14"/>' for a in (-2.2, -1.85, -1.5708, -1.29, -.94))
	out += text("TELL A FOREMAN.", 320, 762, 46, INK, 900, 560)
	return out + text("EVERY IDLE MINUTE IS STOLEN FROM SOMEBODY WHO ISN'T IDLE.", 320, 806, 15, INK, 700, 560) + text("A KIN FOR EVERY NAME.", 320, 850, 28, RUST, 900, 0, "middle", 3) + footer(CREAM, INK, "WORKFORCE HARMONY OFFICE")


def cutter() -> str:
	out = f'<rect width="{W}" height="{H}" fill="#10212a"/>' + rays(320, 560, 26, "#17303c")
	out += '<path d="M190 150H450V360H190Z" fill="#3d4a4e"/><path d="M190 150H250V360H190Z" fill="#5d6d70"/><path d="M400 150H450V360H400Z" fill="#273236"/>'
	out += "".join(f'<circle cx="{x}" cy="{y}" r="7" fill="#8fa0a0"/>' for x in range(212, 450, 36) for y in (172, 338))
	for i in range(7):
		w, y = 178 - i * 25, 360 + i * 54
		nw = 178 - (i + 1) * 25
		out += f'<path d="M{320 - w} {y}H{320 + w}L{320 + nw} {y + 54}H{320 - nw}Z" fill="{"#a8682f" if i % 2 else "#7c4a20"}"/><path d="M{320 - w} {y}H{320 - w * .45}L{320 - nw * .45} {y + 54}H{320 - nw}Z" fill="{"#e0a050" if i % 2 else "#b87432"}"/>'
		for k in range(5):
			tx = 320 - w + (2 * w) * (k + .5) / 5
			out += f'<path d="M{tx - 9} {y + 2}h18l-9 30z" fill="{CREAM}"/>'
	out += '<path d="M317 738L230 800L290 790L250 850L320 792L396 846L354 788L414 796Z" fill="#ffb347"/><path d="M320 738L280 790L320 776L362 788Z" fill="#fff0c0"/>'
	out += text("THE CUTTER", 320, 78, 64, CREAM, 900, 560) + text("NEVER SLEEPS", 320, 128, 40, AMBER, 900, 560)
	out += f'<g transform="rotate(-9 480 640)"><rect x="372" y="596" width="240" height="86" fill="{RUST}"/>' + text("NIGHT CREWS", 492, 632, 24, CREAM, 900, 208) + text("DOUBLE RATIONS", 492, 664, 18, CREAM, 800, 208) + "</g>"
	return out + footer(CREAM, "#0a1419", "CUTTING CREWS  ·  ASK AT WINDOW TWO")


def card_icon() -> str:
	"""The labour card's inventory icon (256 square, transparent)."""
	bars, x, rng = "", 34, random.Random(4)
	while x < 214:
		w = rng.randint(2, 6)
		bars += f'<rect x="{x}" y="158" width="{w}" height="18" fill="{INK}"/>'
		x += w + rng.randint(3, 6)
	card = f'''<path d="M24 56H232L244 68V188L232 200H24L12 188V68Z" fill="#8a5a2c"/><path d="M26 61H230L239 70V186L230 195H26L17 186V70Z" fill="#cdb88c"/>
<rect x="17" y="72" width="222" height="26" fill="{INK}"/><rect x="17" y="98" width="222" height="3" fill="{AMBER}"/>
<rect x="32" y="110" width="40" height="42" fill="{INK}"/><circle cx="52" cy="125" r="8" fill="#b08a5c"/><path d="M37 152C37 138 67 138 67 152Z" fill="#b08a5c"/>
<rect x="82" y="112" width="70" height="8" fill="{INK}"/><rect x="82" y="127" width="52" height="5" fill="#7a644a"/><rect x="82" y="139" width="62" height="5" fill="#7a644a"/>{bars}'''
	return '<g transform="rotate(-9 128 128)">' + card + badge(192, 118, 34) + "</g>"


def chest_decal() -> str:
	"""Sprayed on the site guard's breastplate (SecurityArmour's "dagbore" livery)."""
	return badge(256, 92, 52) + text("DAGBORE", 256, 206, 60, CREAM, 900, 420) + text("SITE SECURITY", 256, 240, 22, AMBER, 800, 420)


def pauldron_decal() -> str:
	return badge(128, 128, 74)


def page(art: str, seed: int) -> str:
	font = base64.b64encode((ROOT / "assets/fonts/Orbitron-Variable.ttf").read_bytes()).decode()
	rng = random.Random(seed)
	creases = "".join(f'<path d="M0 {y}H{W}" stroke="#fff" stroke-width="1.5" opacity=".10"/><path d="M0 {y + 2}H{W}" stroke="#000" stroke-width="2" opacity=".16"/>' for y in (H // 3, 2 * H // 3))
	scuffs = "".join(f'<path d="M{rng.uniform(0, W):.0f} {rng.uniform(0, H):.0f}l{rng.uniform(-60, 60):.0f} {rng.uniform(-60, 60):.0f}" stroke="#f0dcb4" stroke-width="{rng.uniform(.5, 1.8):.1f}" opacity=".22"/>' for _ in range(26))
	return f"""<style>@font-face{{font-family:O;src:url(data:font/ttf;base64,{font});font-weight:400 900}}*{{margin:0}}svg{{display:block}}</style>
<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="O">
<filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".8" numOctaves="2" seed="{seed}"/><feColorMatrix values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -1.4 .95"/></filter>
<filter id="stain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".006 .011" numOctaves="4" seed="{seed + 9}"/><feColorMatrix values="0 0 0 0 .1 0 0 0 0 .06 0 0 0 0 .03 0 0 0 -3.4 1.75"/></filter>
{art}{creases}{scuffs}<rect width="{W}" height="{H}" filter="url(#stain)" opacity=".75"/><rect width="{W}" height="{H}" filter="url(#grain)" opacity=".28"/></svg>"""


# Transparent pictures: name -> (drawing, width, height, where it goes).
CUTOUTS = {
	"card": (card_icon, 256, 256, "assets/ui/items/dagbore_card.png"),
	"chest": (chest_decal, 512, 256, "assets/characters/armour/decal_dagbore_chest.png"),
	"pauldron": (pauldron_decal, 256, 256, "assets/characters/armour/decal_dagbore_pauldron.png"),
}


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	posters = {"poster_herd": herd(), "poster_dig": dig(), "poster_report": report(), "poster_cutter": cutter()}
	with tempfile.TemporaryDirectory() as tmp:
		for i, (name, art) in enumerate(posters.items()):
			(Path(tmp) / f"{name}.html").write_text(page(art, i + 3))
		font = base64.b64encode((ROOT / "assets/fonts/Orbitron-Variable.ttf").read_bytes()).decode()
		for name, (art, w, h, _) in CUTOUTS.items():
			(Path(tmp) / f"{name}.html").write_text(f'<style>@font-face{{font-family:O;src:url(data:font/ttf;base64,{font});font-weight:400 900}}*{{margin:0}}svg{{display:block}}</style><svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" font-family="O">{art()}</svg>')
		script = """const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();
const p=await b.newPage({viewport:{width:%d,height:%d}});
for(const n of %s){await p.goto('file://%s/'+n+'.html');await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:'%s/'+n+'.png'});}
for(const [n,w,h] of %s){await p.goto('file://%s/'+n+'.html');await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:'%s/'+n+'.png',omitBackground:true,clip:{x:0,y:0,width:w,height:h}});}
await b.close();})()""" % (W, H, json.dumps(list(posters)), tmp, tmp, json.dumps([[n, c[1], c[2]] for n, c in CUTOUTS.items()]), tmp, tmp)
		subprocess.run(["node", "-e", script], check=True)
		for name in posters:
			Image.open(Path(tmp) / f"{name}.png").convert("RGB").save(out / f"{name}.jpg", quality=88)
		for name, cutout in CUTOUTS.items():
			Image.open(Path(tmp) / f"{name}.png").save(ROOT / cutout[3])


if __name__ == "__main__":
	main()

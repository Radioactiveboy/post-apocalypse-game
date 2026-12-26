#!/usr/bin/env python3
"""Paints everything printed in the Dag-Mart: the packets and bottles on its
shelves (assets/dagmart/products.png, 8 by 8) and its signs, posters and
notices (assets/dagmart/signs.jpg), all of it the worse for wear, and the dirty
paintwork behind them (assets/dagmart/grime.jpg, which tiles).

    python3 tools/dagmart/art.py FONTS_DIR

Each sheet is an SVG drawn here and photographed by headless Chromium. The
lettering is part of the picture, so the game needs no font for it. FONTS_DIR
holds DelaGothicOne-Regular, MochiyPopOne-Regular, MPLUSRounded1c-Black,
MPLUSRounded1c-Bold and YujiBoku-Regular (.ttf, SIL Open Font License, from
https://github.com/google/fonts). Needs Node with Playwright, Pillow and
numpy.

DagMartKit in scripts/dagmart/ knows where each thing is on the sheets: SIGNS
here and its SIGNS have to agree, as do the rows of products.
"""

import math
import random
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/dagbore"))
from posters import badge, bull  # noqa: E402

OUT = ROOT / "assets/dagmart"
CELL = 192
SHEET = 2048
WHITE, AMBER, OX, IRON, PINE = "#f6f1e4", "#f3a02a", "#b3261b", "#1d1a18", "#1f6b4a"
rng = random.Random(24)


def text(x, y, s, size, fill=IRON, font="Dela", anchor="middle", extra="") -> str:
	return f'<text x="{x}" y="{y}" font-family="{font}" font-size="{size}" fill="{fill}" text-anchor="{anchor}" {extra}>{s}</text>'


def fit(x, y, s, size, width, fill=IRON, font="Dela", anchor="middle", extra="") -> str:
	"""Text squeezed to `width` if it would come out wider."""
	wide = sum(1.0 if ord(c) > 0x2E7F else 0.62 for c in s) * size
	squeeze = f'textLength="{width}" lengthAdjust="spacingAndGlyphs" ' if wide > width else ""
	return text(x, y, s, size, fill, font, anchor, squeeze + extra)


def down(x, y, s, size, fill=IRON, font="Dela", step=1.04) -> str:
	return "".join(text(x, y + i * size * step, "｜" if c == "ー" else c, size, fill, font) for i, c in enumerate(s))


def rect(x, y, w, h, fill, r=0, extra="") -> str:
	return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" {extra}/>'


def stripes(x, y, w, h) -> str:
	"""The shop's three bands."""
	return rect(x, y, w, h * .5, AMBER) + rect(x, y + h * .5, w, h * .3, OX) + rect(x, y + h * .8, w, h * .2, IRON)


def burst(x, y, r, fill, points=16, inner=.82) -> str:
	pts = " ".join(f"{x + math.cos(i * math.pi / points) * r * (1 if i % 2 else inner):.1f},{y + math.sin(i * math.pi / points) * r * (1 if i % 2 else inner):.1f}" for i in range(points * 2))
	return f'<polygon points="{pts}" fill="{fill}"/>'


def shade(x, y, w, h, r=0) -> str:
	return rect(x, y, w, h, "url(#round)", r)


# --- What's on the shelves (192 px cells) -------------------------------------

def can(color, ink, name, small, mark="") -> str:
	b = rect(50, 14, 92, 172, "#b9b6ae", 14) + rect(46, 26, 100, 150, color, 7)
	b += rect(46, 122, 100, 24, ink) + mark
	b += fit(96, 104, name, 30, 90, ink) + fit(96, 140, small, 15, 88, color, "Round")
	return b + shade(46, 14, 100, 172, 12)


def bottle(liquid, label, ink, name, small, cap=OX) -> str:
	b = f'<path d="M80 26h32v14q0 12 14 24q10 10 10 26v84q0 14-14 14h-52q-14 0-14-14v-84q0-16 10-26q14-12 14-24z" fill="{liquid}"/>'
	b += rect(78, 6, 36, 24, cap, 4) + rect(56, 92, 80, 62, label)
	b += fit(96, 126, name, 28, 74, ink) + fit(96, 146, small, 13, 72, ink, "Round")
	return b + f'<path d="M80 26h32v14q0 12 14 24q10 10 10 26v84q0 14-14 14h-52q-14 0-14-14v-84q0-16 10-26q14-12 14-24z" fill="url(#round)"/>'


def carton(color, ink, name, small) -> str:
	b = f'<polygon points="56,40 70,12 122,12 136,40" fill="{color}"/>' + rect(66, 4, 60, 12, "#ddd6c6") + rect(56, 40, 80, 146, color)
	b += rect(56, 148, 80, 38, ink) + fit(96, 104, name, 34, 72, ink) + fit(96, 173, small, 15, 72, color, "Round")
	return b + shade(56, 12, 80, 174)


def tray(kind, name) -> str:
	b = rect(4, 40, 184, 124, "#15110f", 10) + rect(12, 48, 168, 108, "#3a1210", 6)
	b += rect(16, 52, 92, 100, "#efe9da", 5)
	for _ in range(150):
		gx, gy = rng.uniform(21, 103), rng.uniform(57, 147)
		b += f'<ellipse cx="{gx:.0f}" cy="{gy:.0f}" rx="4" ry="2.2" fill="{rng.choice(["#fffaf0", "#ddd5c2", "#f7f0e0"])}" transform="rotate({rng.randint(0, 180)} {gx:.0f} {gy:.0f})" opacity=".8"/>'
	def lumps(n, color, dark, r, x0=122, x1=170, y0=64, y1=142):
		return "".join(f'<circle cx="{(cx := rng.uniform(x0, x1)):.0f}" cy="{(cy := rng.uniform(y0, y1)):.0f}" r="{r}" fill="{dark}"/><circle cx="{cx - 2:.0f}" cy="{cy - 3:.0f}" r="{r * .78}" fill="{color}"/>' for _ in range(n))
	if kind == "nori":
		b += rect(18, 58, 88, 60, "#101a14", 3) + rect(114, 58, 60, 30, "#c97a32", 12) + rect(114, 96, 28, 24, "#e9bb3a", 4) + lumps(5, "#4f8a3a", "#2c5a26", 7, 150, 170, 104, 144)
	elif kind == "fried":
		b += lumps(9, "#c27a2c", "#7e4212", 15) + f'<circle cx="60" cy="100" r="10" fill="{OX}"/>'
	elif kind == "fish":
		b += f'<path d="M112 80q30-30 62 4q-32 28-62-4z" fill="#d9764a"/><path d="M118 78h48M120 84h44" stroke="#f3b18c" stroke-width="3"/>' + rect(114, 110, 26, 30, "#e9bb3a", 4) + lumps(4, "#7a4f9a", "#4c2c66", 8, 152, 170, 114, 142)
	elif kind == "curry":
		b += rect(110, 52, 68, 100, "#7a4414", 8) + lumps(5, "#d9822b", "#5c300c", 9) + lumps(3, "#d8c27a", "#7a5a20", 9)
	elif kind == "mixed":
		b += "".join(rect(112 + (i % 2) * 32, 54 + (i // 2) * 34, 30, 31, c, 5) for i, c in enumerate(["#e9bb3a", "#c4553a", "#4f8a3a", "#d98a52", "#8a5a9a", "#e6d9b8"]))
	else:
		b += rect(16, 52, 160, 100, "#d9b45a", 6) + "".join(f'<path d="M{rng.randint(18, 40)} {rng.randint(56, 148)}q{rng.randint(20, 60)} {rng.randint(-40, 40)} {rng.randint(100, 130)} 0" stroke="{rng.choice(["#f0d288", "#b98a34"])}" stroke-width="5" fill="none"/>' for _ in range(26)) + lumps(5, "#4f8a3a", "#2c5a26", 7, 40, 150)
	# The lid's shine, and the band round it.
	b += '<polygon points="20,48 74,48 34,156 12,156 12,72" fill="#fff" opacity=".16"/>'
	b += rect(4, 126, 184, 30, AMBER) + fit(80, 149, name, 22, 142, IRON) + rect(154, 128, 30, 26, OX, 3) + text(169, 147, "風", 19, WHITE)
	return b


def sando(filling, crumb, name) -> str:
	b = f'<polygon points="10,176 182,176 182,30" fill="#e9dcc0"/><polygon points="26,168 172,168 172,48" fill="#fbf3e0"/>'
	b += f'<polygon points="58,146 172,146 172,118 92,118" fill="{filling}"/>' + "".join(f'<circle cx="{rng.uniform(92, 168):.0f}" cy="{rng.uniform(122, 143):.0f}" r="4" fill="{crumb}"/>' for _ in range(14))
	b += rect(118, 54, 64, 54, AMBER, 4) + fit(150, 78, name, 20, 58, IRON) + text(150, 100, "サンド", 16, OX, "Pop")
	return b + '<polygon points="60,176 90,176 182,60 182,30" fill="#fff" opacity=".3"/>'


def onigiri(band, name) -> str:
	b = f'<path d="M96 16q14 0 22 14l58 108q10 34-24 38H40q-34-4-24-38L74 30q8-14 22-14z" fill="#1a241c"/>'
	b += f'<path d="M96 16q14 0 22 14l16 30H58l16-30q8-14 22-14z" fill="#efe9da"/>'
	b += f'<path d="M66 60h60v116H66z" fill="{band}"/>' + fit(96, 116, name, 25, 56, WHITE) + text(96, 146, "おにぎり", 13, WHITE, "Round") + text(96, 168, "風", 18, WHITE)
	return b + '<path d="M30 130L78 40l10 4L46 150z" fill="#fff" opacity=".22"/>'


def bag(color, ink, name, small, blob) -> str:
	b = f'<path d="M24 12h144l-4 12q10 70 0 146l4 12H24l4-12q-10-70 0-146z" fill="{color}"/>'
	b += rect(24, 10, 144, 12, "#cfcabd") + rect(24, 172, 144, 12, "#cfcabd")
	b += "".join(f'<ellipse cx="{50 + i * 23 + rng.randint(-5, 5)}" cy="{140 + rng.randint(-10, 8)}" rx="19" ry="12" fill="{blob}" stroke="#0003" stroke-width="3" transform="rotate({rng.randint(-30, 30)} {50 + i * 23} 140)"/>' for i in range(5))
	b += burst(96, 74, 62, WHITE, 14, .88) + fit(96, 82, name, 36, 104, ink) + fit(96, 104, small, 15, 90, IRON, "Round")
	return b + '<path d="M40 24q-8 70 0 146h14q-10-70 0-146z" fill="#fff" opacity=".28"/>' + '<path d="M150 24q8 70 0 146h12q8-70 0-146z" fill="#000" opacity=".2"/>'


def carton_box(color, ink, name, small, picture="") -> str:
	b = rect(14, 8, 164, 178, color) + rect(14, 8, 164, 34, ink) + fit(96, 33, small, 18, 150, color, "Round")
	return b + fit(96, 86, name, 40, 148, ink) + picture + rect(14, 8, 164, 178, "none", 0, 'stroke="#0004" stroke-width="4"')


def cup(color, ink, name) -> str:
	b = f'<polygon points="30,30 162,30 144,186 48,186" fill="{WHITE}"/><polygon points="33,56 159,56 149,146 43,146" fill="{color}"/>' + rect(24, 20, 144, 16, "#d8d2c4", 6)
	return b + fit(96, 106, name, 36, 100, ink) + fit(96, 132, "3分 ・ 30分 ・ 3時間", 14, 96, ink, "Round") + '<polygon points="30,30 162,30 144,186 48,186" fill="url(#round)"/>'


def tin(color, ink, name, small) -> str:
	b = rect(26, 40, 140, 146, "#aaa79e", 8) + rect(26, 54, 140, 118, color)
	b += rect(26, 134, 140, 22, ink) + fit(96, 114, name, 42, 128, ink) + fit(96, 151, small, 16, 124, color, "Round")
	return b + shade(26, 40, 140, 146, 8)


def jug(color, ink, name, small) -> str:
	b = f'<path d="M66 34h44v18q40 4 42 40v78q0 16-16 16H54q-16 0-16-16V92q0-30 28-40z" fill="{color}"/>' + rect(64, 8, 48, 28, ink, 5)
	b += rect(48, 92, 96, 66, WHITE, 6) + fit(96, 126, name, 32, 90, ink) + fit(96, 148, small, 14, 86, IRON, "Round")
	return b + f'<path d="M66 34h44v18q40 4 42 40v78q0 16-16 16H54q-16 0-16-16V92q0-30 28-40z" fill="url(#round)"/>'


def magazine(back, ink, name, lines, art) -> str:
	b = rect(26, 4, 140, 184, back) + art + rect(26, 4, 140, 42, ink) + fit(96, 38, name, 34, 132, back)
	for i, line in enumerate(lines):
		b += rect(30, 126 + i * 20, 10 + len(line) * 12, 17, WHITE) + text(34, 140 + i * 20, line, 13, OX, "Round", "start")
	return b


def head(hair, skin="#d9a27c", coat=IRON) -> str:
	return f'<path d="M40 188q6-46 56-46t56 46z" fill="{coat}"/><rect x="84" y="116" width="24" height="34" fill="{skin}"/><ellipse cx="96" cy="94" rx="32" ry="38" fill="{skin}"/><path d="M62 96q-6-46 34-46t34 46q-10-26-34-26t-34 26z" fill="{hair}"/><path d="M78 92h12M102 92h12" stroke="{IRON}" stroke-width="4"/><path d="M86 114q10 5 20 0" stroke="#7a2a20" stroke-width="3" fill="none"/>'


def products() -> list:
	star = f'<path d="M96 34l8 18 20 2-15 13 5 19-18-10-18 10 5-19-15-13 20-2z" fill="{WHITE}"/>'
	bolt = f'<polygon points="104,30 74,68 94,68 84,88 118,54 98,54" fill="{IRON}"/>'
	leaf = '<path d="M70 74q8-38 54-38q-4 40-54 38z" fill="#eaf2d0"/>'
	bean = f'<ellipse cx="96" cy="58" rx="15" ry="22" fill="{WHITE}" transform="rotate(28 96 58)"/><path d="M88 74q8-14 16-32" stroke="#3a2216" stroke-width="4" fill="none"/>'
	return [
		# Row 0: cans.
		can(OX, WHITE, "コーラ風", "DAG-COLA", star), can("#ffd21f", IRON, "残業", "OVERTIME", bolt), can("#3a2216", AMBER, "カフ", "BLACK KAFF", bean), can("#b48a5e", "#3a2216", "カフ乳", "MILK, NEARLY", bean),
		can("#4d8a3c", WHITE, "お茶風", "TEA-ISH", leaf), can("#79c96a", WHITE, "メロン風", "GREEN FLAVOUR", star), can("#d8e4ea", "#1f5f8a", "空気", "TINNED AIR"), can("#e8c55a", IRON, "麦風", "BEER-SHAPED", star),
		# Row 1: bottles and cartons.
		bottle("#a9cfe0", WHITE, "#1f5f8a", "水", "WATER (MOST)", "#2f7fb4"), bottle("#7a4a1c", AMBER, IRON, "麦茶風", "BROWN"), bottle("#6f8f2c", WHITE, PINE, "緑茶風", "GREEN", PINE), bottle("#ef8a1c", WHITE, OX, "橙", "ORANGE (COLOUR)", AMBER),
		bottle("#d6e3ea", "#2f7fb4", WHITE, "汗", "SWEAT, IMPROVED", WHITE), bottle("#2a1410", OX, WHITE, "黒酢", "BLACK VINEGAR", IRON), carton(WHITE, "#2f7fb4", "牛乳風", "MILK-TYPE"), carton("#f0b43a", OX, "果汁", "0% JUICE"),
		# Row 2: bento.
		tray("nori", "のり弁当"), tray("fried", "唐揚弁当"), tray("fish", "焼魚弁当"), tray("curry", "カレー飯"), tray("mixed", "幕の内"), tray("noodle", "焼きそば"), tray("fried", "大盛唐揚"), tray("nori", "日替わり"),
		# Row 3: sandwiches and rice balls.
		sando("#f2cf4a", "#fff3b8", "玉子風"), sando("#e8a48e", "#f7d3c4", "ツナ風"), sando("#a85a2a", "#d98a4a", "カツ風"), sando("#e8e0f0", "#e05a6a", "果物風"),
		onigiri(OX, "梅"), onigiri(PINE, "昆布"), onigiri("#c9702a", "鮭"), onigiri("#5a4a8a", "謎"),
		# Row 4: bags.
		bag(AMBER, OX, "ポテ", "CHIP-ADJACENT", "#f0cc5a"), bag(PINE, PINE, "のり塩", "SEAWEED IDEA", "#cfd86a"), bag(OX, OX, "激辛", "HOT. JUST HOT.", "#e0662a"), bag("#e9a8b8", "#b0305a", "えび風", "PINK CURLS", "#f3c6b0"),
		bag("#7a5aa8", "#5a3a8a", "グミ", "CHEWS BACK", "#a8e05a"), bag("#2f7fb4", "#1f5f8a", "塩", "SALT, SALTED", "#efe9da"), bag("#5a3a1c", "#5a3a1c", "チョコ風", "BROWN SQUARES", "#3a2010"), bag("#e6e0d0", IRON, "せんべい", "ROOF TILE", "#b8782a"),
		# Row 5: boxes and cups.
		carton_box(WHITE, OX, "ビスケ", "BISCUIT, MARITIME", burst(96, 138, 36, "#c98a3a", 20, .92)), carton_box("#e8b43a", "#5a2a10", "カレー", "BLOCK, BROWN", rect(56, 104, 80, 60, "#6a3a14", 8)), carton_box("#58a0d0", WHITE, "洗剤", "SOAP DUST", burst(96, 140, 38, WHITE, 9, .6)), carton_box(IRON, AMBER, "電池", "CELLS x2", rect(56, 106, 34, 62, AMBER, 5) + rect(102, 106, 34, 62, AMBER, 5)),
		carton_box(WHITE, PINE, "包帯", "BANDAGE", rect(80, 102, 32, 72, OX) + rect(60, 122, 72, 32, OX)), carton_box("#cfe6e0", "#1f6b6a", "歯磨", "TOOTH POWDER", rect(50, 112, 92, 44, WHITE, 18)), cup(OX, WHITE, "麺"), cup("#e8b43a", OX, "味噌麺"),
		# Row 6: tins and jugs.
		tin(OX, WHITE, "豆", "BEANS"), tin("#2f7fb4", WHITE, "ツナ風", "WAS NEAR A FISH"), tin("#e9a83a", OX, "桃風", "PEACH-SHAPED"), tin(PINE, WHITE, "肉", "MEAT (LEGAL)"),
		jug(WHITE, "#2f7fb4", "漂白", "BLEACH"), jug("#e58fae", "#b0305a", "髪", "HAIR SOAP"), jug("#86c25a", PINE, "皿", "PLATE SOAP"), jug("#e07a2a", OX, "油", "OIL, SOME"),
		# Row 7: magazines.
		magazine("#f3d24a", OX, "週刊昇降", ["いつ直る？", "特集・階段"], rect(66, 52, 60, 70, IRON) + rect(94, 52, 4, 70, AMBER)), magazine("#e9b0bf", "#b0305a", "美髪", ["湿気に勝つ", "帽子入門"], head("#5a2a1c", coat="#b0305a")), magazine("#23272b", AMBER, "鉱夫", ["今月の岩", "地下の恋"], head("#1d1a18", "#c48a64", AMBER)), magazine("#d8e4ea", "#1f5f8a", "空", ["幻の写真集"], rect(26, 46, 140, 80, "#7fb8d8") + '<ellipse cx="80" cy="84" rx="34" ry="12" fill="#fff"/><ellipse cx="126" cy="104" rx="30" ry="9" fill="#fff"/>'),
		magazine("#b3261b", WHITE, "拳", ["九階の王者", "歯を守れ"], head("#1d1a18", "#c48a64", "#e8b43a")), magazine("#e6e0d0", PINE, "節約飯", ["缶一つで七日"], f'<ellipse cx="96" cy="92" rx="50" ry="22" fill="{IRON}"/><ellipse cx="96" cy="86" rx="44" ry="17" fill="#e9d8a0"/>'), magazine("#4a3a7a", AMBER, "占い", ["来週も同じ"], burst(96, 86, 36, AMBER, 8, .45)), magazine("#f6f1e4", IRON, "ダグ報", ["皆様は幸せ"], bull(96, 92, 30)),
	]


# --- Signs --------------------------------------------------------------------

def fascia(w, h):
	b = rect(0, 0, w, h, WHITE) + stripes(0, h * .72, w, h * .28)
	b += badge(150, 112, 62) + text(930, 186, "ダグマート", 186, OX, "Dela")
	b += fit(1450, 122, "DAG-MART", 80, 500, IRON, "Dela", "start") + text(1454, 182, "EVERYTHING. ALWAYS.", 44, "#6a6256", "RoundB", "start")
	return b + text(340, 170, "便利！", 74, "#d9731a", "Pop", "middle", 'transform="rotate(-8 340 150)"')


def blade(w, h):
	b = rect(0, 0, w, h, WHITE) + rect(0, 0, w, 210, AMBER) + badge(w / 2, 106, 52)
	b += down(w / 2, 350, "ダグマート", 128, OX) + rect(0, 920, w, h - 920, IRON)
	return b + text(w / 2, 1030, "24", 118, AMBER) + text(w / 2, 1072, "時間営業", 40, WHITE, "Round")


def billboard(w, h):
	b = rect(0, 0, w, h, AMBER) + "".join(f'<polygon points="600,330 {600 + math.cos(a) * 1200:.0f},{330 + math.sin(a) * 1200:.0f} {600 + math.cos(a + .13) * 1200:.0f},{330 + math.sin(a + .13) * 1200:.0f}" fill="#f8b84e"/>' for a in (i * math.tau / 24 for i in range(24)))
	b += f'<g transform="translate(330 60) scale(3.1) rotate(-6 96 100)">{tray("fried", "ダグ弁当")}</g>'
	b += "".join(f'<path d="M{x} 130q-24-30 0-56t0-56" stroke="#fff" stroke-width="13" fill="none" opacity=".8" stroke-linecap="round"/>' for x in (560, 640, 720))
	b += down(104, 156, "弁当風", 150, OX) + down(258, 116, "あたたかい気がする", 46, IRON, "Pop")
	b += rect(0, h - 76, w, 76, OX) + text(w / 2, h - 22, "DAG-BENTO  ・  ALL THE FEELING OF LUNCH", 40, WHITE, "Round")
	return b + text(w - 14, h - 92, "※食品ではありません", 22, IRON, "RoundB", "end")


def poster_overtime(w, h):
	b = rect(0, 0, w, h, IRON) + f'<polygon points="{w},0 {w * .35},{h} {w},{h}" fill="#ffd21f"/>'
	b += f'<g transform="translate({w * .33} {h * .24}) scale(1.4) rotate(10 96 96)">{can("#ffd21f", IRON, "残業", "OVERTIME", "")}</g>'
	return b + down(66, 84, "まだ帰れない", 60, "#ffd21f") + rect(0, h - 70, w, 70, OX) + fit(w / 2, h - 24, "OVERTIME: SLEEP IS A HABIT", 28, w - 30, WHITE, "Round")


def poster_hiring(w, h):
	b = rect(0, 0, w, h, WHITE) + stripes(0, 0, w, 60) + text(w / 2, 150, "店員募集", 82, OX)
	b += f'<circle cx="{w / 2}" cy="272" r="86" fill="#ddd5c2"/><g transform="translate({w / 2 - 96} 168)">{head("#1d1a18", coat=AMBER)}</g>'
	return b + fit(w / 2, 416, "NOW HIRING: 1", 44, w - 40, IRON) + fit(w / 2, 456, "TO REPLACE: 9", 34, w - 60, OX, "Round") + text(w / 2, 496, "笑顔は支給されません", 24, IRON, "RoundB")


def poster_rice(w, h):
	b = rect(0, 0, w, h, PINE) + burst(w / 2, 312, 146, "#e8b43a", 18, .86)
	b += f'<g transform="translate(78 200) scale(1.1)">{onigiri(OX, "謎")}</g>'
	return b + text(w / 2, 100, "新発売", 96, WHITE) + fit(w / 2, 150, "NEW FLAVOUR: UNKNOWN", 27, w - 40, "#e8b43a", "Round") + text(w / 2, 490, "謎にぎり  4 KIN", 34, WHITE, "Round")


def poster_law(w, h):
	b = rect(0, 0, w, h, "#fffdf6") + rect(12, 12, w - 24, h - 24, "none", 0, f'stroke="{OX}" stroke-width="8"')
	b += text(w / 2, 104, "お知らせ", 62, OX) + text(w / 2, 170, "当店の商品は", 38, IRON, "Round") + fit(w / 2, 222, "食品ではありません", 36, w - 70, OX, "Round")
	for i, line in enumerate(["NOTHING SOLD HERE", "IS FOOD, AS DEFINED BY", "THE FOOD (DEFINITION OF)", "DECREE. ENJOY YOUR MEAL."]):
		b += fit(w / 2, 280 + i * 36, line, 27, w - 60, IRON, "RoundB")
	return b + badge(w / 2, 456, 22)


def rota(w, h):
	b = rect(0, 0, w, h, "#e9e1cc") + text(w / 2, 58, "勤務表", 46, IRON) + text(w / 2, 86, "THIS WEEK'S TEAM", 20, IRON, "Round")
	for i, day in enumerate("月火水木金土日"):
		y = 104 + i * 54
		b += rect(18, y, w - 36, 50, "none", 0, 'stroke="#1d1a18" stroke-width="2"') + text(46, y + 36, day, 30, OX) + rect(74, y, 2, 50, IRON)
		b += text(152, y + 37, "ミナト", 32, "#23356a", "Yuji") + text(280, y + 37, "ミナト" if i != 3 else "ミナト？", 32, "#23356a", "Yuji")
	return b + text(w / 2, h - 14, "（正）（正）…  9", 24, OX, "Yuji")


def strip(kanji, english, back, ink):
	def draw(w, h):
		return rect(0, 0, w, h, back) + rect(0, h - 14, w, 14, OX if back != OX else AMBER) + text(w * .27, h * .72, kanji, h * .62, ink) + fit(w * .73, h * .64, english, h * .38, w * .44, ink, "Round")
	return draw


def counter(w, h):
	return rect(0, 0, w, h, WHITE) + stripes(0, h * .6, w, h * .4) + badge(110, h * .32, 38) + text(w * .36, h * .46, "いらっしゃいませ", 72, OX, "Pop") + fit(w * .79, h * .42, "PLEASE PAY. PLEASE LEAVE.", 34, w * .36, IRON, "Round")


def closed_till(w, h):
	return rect(0, 0, w, h, OX) + text(w / 2, 78, "休止中", 66, WHITE) + fit(w / 2, 112, "NEXT TILL PLEASE", 22, w - 20, WHITE, "Round")


def staff_only(w, h):
	return rect(0, 0, w, h, WHITE) + rect(0, 0, w, 60, OX) + text(w / 2, 46, "関係者以外", 40, WHITE) + text(w / 2, 122, "立入禁止", 54, OX) + fit(w / 2, 168, "STAFF ONLY", 34, w - 30, IRON, "Round") + text(w / 2, 212, "（ミナト）", 32, "#23356a", "Yuji")


def mat(w, h):
	return rect(0, 0, w, h, "#2a2724") + rect(14, 14, w - 28, h - 28, "none", 0, f'stroke="{AMBER}" stroke-width="7"') + text(w / 2, 138, "ようこそ", 92, AMBER) + text(w / 2, 200, "WIPE YOUR FEET. BOTH.", 30, "#cfc6b2", "Round")


def talkers(w, h):
	b = ""
	for i, (big, small) in enumerate([("4", "安い？"), ("7", "新発売"), ("5", "税込"), ("9", "人気"), ("特価", "SAME"), ("12", "最後")]):
		x = i * w / 6
		b += rect(x, 0, w / 6, h, ["#ffe14a", WHITE][i % 2]) + rect(x, 0, w / 6, 26, OX) + fit(x + w / 12, 21, small, 20, w / 6 - 8, WHITE, "Round") + fit(x + w / 12, 82, big, 54, w / 6 - 10, OX)
	return b


def screen(w, h):
	return rect(0, 0, w, h, "#10261c") + text(20, 50, "合計", 34, "#7dffb0", "Round", "start") + text(w - 20, 118, "4 KIN", 62, "#7dffb0", "Round", "end") + fit(w / 2, 172, "HAVE A NICE", 30, w - 30, "#7dffb0", "Round") + fit(w / 2, 208, "[DAY/NIGHT]", 30, w - 30, "#7dffb0", "Round")


def receiving(w, h):
	return rect(0, 0, w, h, AMBER) + text(w * .5, 84, "ダグマート 搬入口", 58, IRON) + fit(w / 2, 136, "DELIVERIES. KNOCK. HE'S ALWAYS IN.", 28, w - 40, IRON, "Round")


def hot(w, h):
	return rect(0, 0, w, h, OX) + text(w * .3, 92, "ホット", 78, AMBER, "Pop") + fit(w * .74, 86, "WARM THINGS", 44, w * .42, WHITE, "Round")


# name: (x, y, width, height, drawing), in pixels on the 2048 sheet.
SIGNS = {
	"fascia": (0, 0, 2048, 320, fascia),
	"blade": (0, 320, 288, 1088, blade),
	"billboard": (288, 320, 1024, 688, billboard),
	"overtime": (1312, 320, 368, 512, poster_overtime),
	"hiring": (1680, 320, 368, 512, poster_hiring),
	"rice": (1312, 832, 368, 512, poster_rice),
	"law": (1680, 832, 368, 512, poster_law),
	"rota": (288, 1008, 368, 512, rota),
	"bento": (656, 1008, 656, 112, strip("お弁当", "LUNCH, ROUGHLY", AMBER, IRON)),
	"drinks": (656, 1120, 656, 112, strip("飲料", "COLD AND WET", "#2f7fb4", WHITE)),
	"goods": (656, 1232, 656, 112, strip("日用品", "THINGS", PINE, WHITE)),
	"snacks": (656, 1344, 656, 112, strip("お菓子", "FOOD (ISH)", OX, WHITE)),
	"counter": (0, 1536, 1400, 256, counter),
	"hot": (1400, 1536, 560, 128, hot),
	"closed": (1400, 1664, 256, 128, closed_till),
	"screen": (1656, 1664, 256, 224, screen),
	"staff": (0, 1792, 256, 256, staff_only),
	"mat": (256, 1792, 512, 256, mat),
	"receiving": (768, 1792, 632, 160, receiving),
	"talkers": (1312, 1376, 720, 96, talkers),
}
BLANKS = {  # Plain patches of colour, for edges and backs: 32 px each along the foot.
	"white": WHITE, "amber": AMBER, "ox": OX, "iron": IRON, "pine": PINE,
}


def sheet(size, body, background="none") -> str:
	fonts = {"Dela": "DelaGothicOne-Regular", "Pop": "MochiyPopOne-Regular", "Round": "MPLUSRounded1c-Black", "RoundB": "MPLUSRounded1c-Bold", "Yuji": "YujiBoku-Regular"}
	folder = Path(sys.argv[1]).resolve()
	faces = "".join(f'@font-face{{font-family:{k};src:url("file://{folder}/{v}.ttf")}}' for k, v in fonts.items())
	return f"""<!doctype html><meta charset="utf-8"><style>{faces}*{{margin:0}}svg{{display:block}}</style>
<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}"><defs>
<linearGradient id="round"><stop offset="0" stop-color="#000" stop-opacity=".45"/><stop offset=".2" stop-color="#000" stop-opacity="0"/><stop offset=".3" stop-color="#fff" stop-opacity=".45"/><stop offset=".4" stop-color="#fff" stop-opacity="0"/><stop offset=".72" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".5"/></linearGradient></defs>
<rect width="{size}" height="{size}" fill="{background}"/>{body}</svg>"""


def noise(size, cells, rng, octaves=4):
	"""Cloudy noise, 0 to 1. `cells` is how many blobs across and down."""
	total = np.zeros((size, size), np.float32)
	for o in range(octaves):
		grid = rng.random((cells[1] * 2 ** o + 1, cells[0] * 2 ** o + 1), np.float32)
		total += np.asarray(Image.fromarray(grid).resize((size, size), Image.BICUBIC)) / 2 ** o
	total -= total.min()
	return total / total.max()


def weather(image, strength, seed):
	"""Years of fat, smoke, damp and thumbs: yellowed, blotched, streaked and scratched."""
	rng = np.random.default_rng(seed)
	size = image.width
	rgba = np.asarray(image.convert("RGBA")).astype(np.float32)
	blotch = np.clip((noise(size, (9, 9), rng) - .42) * 2.4, 0, 1)
	runs = np.clip((noise(size, (150, 3), rng, 2) - .56) * 3.2, 0, 1) * np.clip((noise(size, (7, 7), rng) - .3) * 2, 0, 1)
	flakes = noise(size, (90, 90), rng, 3) > .80 - .05 * strength
	flakes &= noise(size, (8, 8), rng) > .5
	dirt = np.clip(blotch * .6 + runs * .75, 0, 1)[..., None] * strength
	brown = np.array([.42, .30, .17], np.float32)
	aged = rgba[..., :3] * (1 - strength * np.array([.10, .15, .30], np.float32))
	aged *= 1 - dirt * (1 - brown)
	aged[flakes] = aged[flakes] * .35 + np.array([46, 38, 30], np.float32) * .65
	rgba[..., :3] = aged
	return Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")


def tiling(size, cells, rng, octaves=4):
	"""noise() that repeats without a seam."""
	total = np.zeros((size, size), np.float32)
	for o in range(octaves):
		across, down = cells[0] * 2 ** o, cells[1] * 2 ** o
		grid = np.pad(rng.random((down, across), np.float32), 2, mode="wrap")
		step = (size / across, size / down)
		big = Image.fromarray(grid).resize((round(size + 4 * step[0]), round(size + 4 * step[1])), Image.BICUBIC)
		x, y = round(2 * step[0]), round(2 * step[1])
		total += np.asarray(big)[y:y + size, x:x + size] / 2 ** o
	total -= total.min()
	return total / total.max()


def grime(size=1024, seed=7):
	"""Old paintwork: smoke-yellow, greasy in patches, with runs, flecks, scuffs and chips. It tiles."""
	rng = np.random.default_rng(seed)
	fine = tiling(size, (64, 64), rng, 3)
	greasy = np.clip((tiling(size, (4, 4), rng, 6) - .46) * 2.6, 0, 1)
	runs = np.clip((tiling(size, (128, 2), rng, 2) - .66) * 5, 0, 1) * np.clip((tiling(size, (5, 4), rng, 3) - .45) * 3, 0, 1)
	flecks = np.clip((tiling(size, (128, 128), rng, 2) - .74) * 7, 0, 1) * (.35 + greasy * .65)
	scuffs = Image.new("L", (size, size), 0)
	draw = ImageDraw.Draw(scuffs)
	for _ in range(150):
		x, y, a, long = rng.random() * size, rng.random() * size, rng.normal(0, .5), rng.random() * 70 + 12
		for ox in (-size, 0, size):
			for oy in (-size, 0, size):
				draw.line((x + ox, y + oy, x + ox + math.cos(a) * long, y + oy + math.sin(a) * long), fill=int(rng.integers(40, 150)), width=int(rng.integers(1, 3)))
	marks = np.asarray(scuffs.filter(ImageFilter.GaussianBlur(.6))).astype(np.float32) / 255
	dirt = np.clip(greasy * (.30 + fine * .32) + runs * .38 + flecks * .5 + marks * .45 + fine * .10, 0, .9)[..., None]
	chips = (tiling(size, (40, 40), rng, 3) > .80) & (greasy > .25)
	colour = np.array([242, 230, 200], np.float32) * (1 - dirt * (1 - np.array([.34, .25, .15], np.float32)))
	colour[chips] = np.array([74, 62, 50], np.float32) * (.8 + fine[chips][:, None] * .4)
	return Image.fromarray(np.clip(colour, 0, 255).astype(np.uint8))


def dead_tubes(signs):
	"""The stretches of the fascia and the blade with nothing lit behind them."""
	shade = Image.new("L", signs.size, 255)
	draw = ImageDraw.Draw(shade)
	for box in [(1130, 0, 1410, 320), (1790, 0, 1920, 320), (0, 870, 288, 1100)]:
		draw.rectangle(box, fill=62)
	return ImageChops.multiply(signs, Image.merge("RGB", [shade.filter(ImageFilter.GaussianBlur(14))] * 3))


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	grime().save(OUT / "grime.jpg", quality=88)
	cells = products()
	assert len(cells) == 64
	goods = "".join(f'<svg x="{i % 8 * CELL}" y="{i // 8 * CELL}" width="{CELL}" height="{CELL}" viewBox="0 0 {CELL} {CELL}">{c}</svg>' for i, c in enumerate(cells))
	signs = "".join(f'<svg x="{x}" y="{y}" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{draw(w, h)}</svg>' for x, y, w, h, draw in SIGNS.values())
	signs += "".join(rect(1400 + i * 64, 1952, 64, 96, c) for i, c in enumerate(BLANKS.values()))
	with tempfile.TemporaryDirectory() as tmp:
		pages = {"products": (8 * CELL, sheet(8 * CELL, goods)), "signs": (SHEET, sheet(SHEET, signs, WHITE))}
		script = "const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();"
		for name, (size, html) in pages.items():
			(Path(tmp) / f"{name}.html").write_text(html, encoding="utf-8")
			script += f"{{const p=await b.newPage({{viewport:{{width:{size},height:{size}}}}});await p.goto('file://{tmp}/{name}.html');await p.evaluate(()=>document.fonts.ready);await p.screenshot({{path:'{tmp}/{name}.png',omitBackground:true}});}}"
		subprocess.run(["node", "-e", script + "await b.close();})()"], check=True)
		weather(Image.open(Path(tmp) / "products.png"), .45, 9).save(OUT / "products.png", optimize=True)
		dead_tubes(weather(Image.open(Path(tmp) / "signs.png"), .95, 24).convert("RGB")).save(OUT / "signs.jpg", quality=90)


if __name__ == "__main__":
	main()

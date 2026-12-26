// Paints Tengoku's pachinko machines: the whole face of each model, the seven
// reel symbols, the pictures behind them, a steel ball and the dial, as SVG
// drawn by Chromium. The sizes match PachinkoFace and PachinkoBoard.
//
//     node tools/pachinko/art.js DelaGothicOne-Regular.ttf assets/pachinko
//
// Needs playwright. The font is from github.com/google/fonts (OFL). Then open
// the project in Godot, and run tools/pachinko/faces.gd for the small copies
// the 3D machines wear.

const fs = require("fs");
const path = require("path");
const { chromium } = require("playwright");

const [fontFile, out] = process.argv.slice(2);
const only = process.argv[4];
const FONT = fs.readFileSync(fontFile).toString("base64");
const W = 640, H = 720, CX = 320, CY = 292, R = 262;

let seed = 7;
const rnd = (a = 1, b) => {
	seed = (seed * 16807) % 2147483647;
	const t = seed / 2147483647;
	return b === undefined ? t * a : a + (b - a) * t;
};
const f = (n) => Number(n).toFixed(1);

const THEMES = {
	crane: {
		kanji: "千羽鶴", latin: "THOUSAND CRANES",
		sky: ["#ff7a3c", "#c81e1e", "#4a0710"], line: "#ffcf6b", frame: ["#ffe9a8", "#d99a2b", "#6d3a08"],
		body: ["#e02a22", "#7d0c12", "#2e0408"], neon: "#ff5a3c", ink: "#2a0406", lamp: "#ffd36b",
	},
	koi: {
		kanji: "登竜門", latin: "DRAGON GATE",
		sky: ["#3fe0d8", "#0b6f8f", "#04203c"], line: "#8ff5ea", frame: ["#f4fbff", "#8fb4c4", "#2c4a5c"],
		body: ["#118aa0", "#0a3a55", "#03141f"], neon: "#27e6ea", ink: "#021018", lamp: "#7ff8ff",
	},
	raijin: {
		kanji: "雷神", latin: "RAIJIN",
		sky: ["#a56bff", "#4b1c9c", "#12062e"], line: "#ffe45c", frame: ["#ffeaa0", "#b98a3a", "#402408"],
		body: ["#5a25a8", "#2a0f5a", "#0c0420"], neon: "#b56bff", ink: "#0c0320", lamp: "#ffe45c",
	},
};

// --- Bits of picture -------------------------------------------------------------

const waves = (y0, y1, r, a, b, line) => {
	let s = "";
	let row = 0;
	for (let y = y0; y < y1; y += r * 0.5, row++)
		for (let x = -r; x < W + r * 2; x += r * 2) {
			const cx = x + (row % 2 ? r : 0);
			for (const [k, fill] of [[1, a], [0.74, b], [0.48, a], [0.22, b]])
				s += `<circle cx="${f(cx)}" cy="${f(y + r)}" r="${f(r * k)}" fill="${fill}" stroke="${line}" stroke-width="${k === 1 ? 1.4 : 0.7}"/>`;
		}
	return s;
};

// A cloud the way a screen painter does them: long round-ended bars.
const cloud = (x, y, s, fill, line, flip = 1) => `<g transform="translate(${x} ${y}) scale(${s * flip} ${s})" stroke="${line}" stroke-width="1.6" fill="${fill}">
	<path d="M-60 0h84a11 11 0 0 0 0-22h-8a13 13 0 0 0-13-16h-34a14 14 0 0 0-13 16h-22a11 11 0 0 0 6 22z"/>
	<path d="M-22 0h92a9 9 0 0 1 0 18h-30a8 8 0 0 1-7 14h-46a8 8 0 0 1-5-14h-4a9 9 0 0 1 0-18z"/>
	<path d="M-48-9h40M6-9h16M-10 9h54" fill="none" stroke-width="1.2" stroke-linecap="round"/></g>`;

const crane = (x, y, s, turn, a = "#fffaf0", b = "#e8d9c4", tip = "#d3202a") => `<g transform="translate(${x} ${y}) rotate(${turn}) scale(${s})" stroke="#5a1408" stroke-width=".7" stroke-linejoin="round">
	<path d="M0 0 38-46 16 8z" fill="${a}"/><path d="M38-46 28-6 16 8z" fill="${b}"/>
	<path d="M0 0-26-50-14 6z" fill="${b}"/><path d="M-26-50-22-6-14 6z" fill="${a}"/>
	<path d="M-14 4 16 8 2 22z" fill="${a}"/><path d="M-14 4 2 22-6 0z" fill="${b}"/>
	<path d="M-12 6-46-10-60-4-44-3-8 18z" fill="${a}"/><path d="M-46-10-60-4-50-4z" fill="${tip}"/>
	<path d="M14 8 52-4 10 18z" fill="${b}"/></g>`;

const koi = (x, y, s, turn, a, b) => `<g transform="translate(${x} ${y}) rotate(${turn}) scale(${s})" stroke="#07222e" stroke-width="1.1" stroke-linejoin="round">
	<path d="M52-2C74-24 92-28 104-24 92-12 92-2 106 14 88 16 70 10 52 4z" fill="${a}" opacity=".95"/>
	<path d="M-6-17C6-36 26-36 40-26L30-10z" fill="${b}"/><path d="M-20 14C-22 30-10 38 4 38L4 14z" fill="${b}"/><path d="M22 12C24 24 34 28 42 26L36 8z" fill="${b}"/>
	<path d="M-62 2C-52-18-22-24 6-18 32-14 48-6 58 0 46 12 26 18 2 18-28 20-52 16-62 2z" fill="${a}"/>
	<path d="M-40-13C-26-22-10-20-6-10-14 0-32 2-40-13zM8-17C22-18 32-10 28-2 18 4 6-2 8-17zM-22 17C-14 8 0 8 6 17z" fill="${b}" stroke="none"/>
	<g fill="none" stroke-width=".8" opacity=".6">${[...Array(6)].map((_, i) => `<path d="M${-26 + i * 13}-12q7 11 0 24"/>`).join("")}</g>
	<path d="M-44-10Q-36 2-44 13" fill="none"/><circle cx="-51" cy="-3" r="3.2" fill="#fff"/><circle cx="-51.5" cy="-3" r="1.7" fill="#111"/>
	<path d="M-61 5q-7 3-10 9M-58 8q-3 5-3 10" fill="none"/></g>`;

const drum = (x, y, r, turn) => {
	const comma = `<path d="M0 0A${r * 0.3} ${r * 0.3} 0 1 1 ${r * 0.3}-${r * 0.3}A${r * 0.62} ${r * 0.62} 0 0 1 ${-r * 0.36} ${r * 0.44}A${r * 0.5} ${r * 0.5} 0 0 0 0 0z" fill="#1c0733"/>`;
	return `<g transform="translate(${f(x)} ${f(y)}) rotate(${turn})"><circle r="${r}" fill="#c9302c" stroke="#ffd96b" stroke-width="2"/>
	${[...Array(12)].map((_, i) => `<circle cx="${f(Math.cos(i * Math.PI / 6) * r * 0.9)}" cy="${f(Math.sin(i * Math.PI / 6) * r * 0.9)}" r="1.4" fill="#ffe9a8"/>`).join("")}
	<circle r="${r * 0.8}" fill="#fff3d6" stroke="#54210a" stroke-width="1"/>
	${[0, 120, 240].map((a) => `<g transform="rotate(${a}) translate(0 ${-r * 0.26})">${comma}</g>`).join("")}</g>`;
};

const bolt = (x, y, s, turn, fill = "#fff6b0") => `<g transform="translate(${x} ${y}) rotate(${turn}) scale(${s})" filter="url(#halo)"><path d="M6-60-18 2-2 0-16 58 22-14 4-12 20-60z" fill="${fill}" stroke="#ffb400" stroke-width="1.6" stroke-linejoin="round"/></g>`;

const oni = (x, y, s) => `<g transform="translate(${x} ${y}) scale(${s})" stroke="#1a0408" stroke-width="1.6" stroke-linejoin="round">
	<path d="M-30-14C-38-34-34-46-26-54-24-38-16-32-10-28zM30-14C38-34 34-46 26-54 24-38 16-32 10-28z" fill="#ffe9a8"/>
	<path d="M-34-8C-50-22-52-6-44 4-56 4-50 20-38 22zM34-8C50-22 52-6 44 4 56 4 50 20 38 22z" fill="#f4f0ff"/>
	<path d="M-34-6C-34-32 34-32 34-6 38 22 22 42 0 42S-38 22-34-6z" fill="#d7262b"/>
	<path d="M-28-10q12-10 24 2l-2 6q-12-6-20 0zM28-10q-12-10-24 2l2 6q12-6 20 0z" fill="#2a0508"/>
	<ellipse cx="-14" cy="3" rx="8" ry="5" fill="#fff7c4"/><ellipse cx="14" cy="3" rx="8" ry="5" fill="#fff7c4"/><circle cx="-12" cy="3" r="2.6" fill="#111"/><circle cx="12" cy="3" r="2.6" fill="#111"/>
	<path d="M-7 8q7-8 14 0l3 8q-10 5-20 0z" fill="#a8141c"/>
	<path d="M-22 22Q0 12 22 22 16 36 0 36T-22 22z" fill="#30060a"/><path d="M-18 21l4 9 4-10zM18 21l-4 9-4-10z" fill="#fff"/><path d="M-9 19.5h18v4h-18z" fill="#fff"/></g>`;

const scene = (id, t) => {
	if (id === "crane")
		return `<g opacity=".5">${[...Array(28)].map((_, i) => `<path d="M320 250L${f(320 + 520 * Math.cos((i * 2 * Math.PI) / 28))} ${f(250 + 520 * Math.sin((i * 2 * Math.PI) / 28))}L${f(320 + 520 * Math.cos(((i * 2 + 0.9) * Math.PI) / 28))} ${f(250 + 520 * Math.sin(((i * 2 + 0.9) * Math.PI) / 28))}z" fill="#ffb04a" opacity=".5"/>`).join("")}</g>
		<circle cx="320" cy="150" r="118" fill="url(#sun)"/>
		${cloud(118, 176, 1.0, "#f7c45a", "#7a3206")}${cloud(548, 134, 0.95, "#f7c45a", "#7a3206", -1)}${cloud(540, 352, 0.75, "#f09a3c", "#7a3206", -1)}${cloud(110, 330, 0.7, "#f09a3c", "#7a3206")}
		${waves(424, 600, 30, "#a8141c", "#d9362c", "#ffcf6b")}
		${crane(232, 92, 0.86, -14)}${crane(420, 84, 0.72, 12)}${crane(104, 262, 0.82, -8)}${crane(516, 232, 1.0, 10)}${crane(536, 420, 0.66, 4)}${crane(150, 470, 0.74, -10)}${crane(330, 500, 0.9, 3)}`;
	if (id === "koi")
		return `<g opacity=".55">${[...Array(46)].map((_, i) => { const x = 60 + i * 11.6; return `<path d="M${f(x)} 20Q${f(x + rnd(-8, 8))} 220 ${f(x + rnd(-10, 10))} 470" stroke="${rnd() > 0.5 ? "#bffcff" : "#4fd6e6"}" stroke-width="${f(rnd(1, 7))}" opacity="${f(rnd(0.15, 0.7))}" fill="none"/>`; }).join("")}</g>
		<circle cx="320" cy="96" r="62" fill="#fff9da" filter="url(#halo)"/><circle cx="320" cy="96" r="62" fill="#fff3c0"/>
		${cloud(168, 110, 0.86, "#d7fbff", "#0b5a74")}${cloud(486, 96, 0.8, "#d7fbff", "#0b5a74", -1)}
		${waves(430, 600, 34, "#0d6f92", "#25b4c4", "#d2fdff")}
		${[...Array(50)].map(() => `<circle cx="${f(rnd(70, 570))}" cy="${f(rnd(380, 470))}" r="${f(rnd(1.5, 7))}" fill="#eaffff" opacity="${f(rnd(0.2, 0.8))}"/>`).join("")}
		${koi(134, 244, 0.86, 62, "#fff4ea", "#f0502a")}${koi(514, 214, 0.92, 112, "#ffd34a", "#f28a1c")}${koi(520, 440, 0.8, 14, "#fff4ea", "#d92a2a")}${koi(140, 462, 0.76, 172, "#f9f1e8", "#2b2b3a")}`;
	return `${[...Array(9)].map((_, i) => `<ellipse cx="${f(rnd(80, 560))}" cy="${f(rnd(60, 440))}" rx="${f(rnd(90, 190))}" ry="${f(rnd(24, 60))}" fill="${i % 2 ? "#8a4be0" : "#2a0d66"}" opacity=".45" filter="url(#soft)"/>`).join("")}
		${[...Array(9)].map((_, i) => { const a = Math.PI * (1.0 + i / 8); return drum(320 + Math.cos(a) * 206, 268 + Math.sin(a) * 206, 25, i * 40 - 160); }).join("")}
		${bolt(96, 330, 1.15, 12)}${bolt(548, 344, 1.2, -14)}${bolt(176, 226, 0.6, 20)}${bolt(470, 216, 0.6, -20)}
		${cloud(130, 408, 0.95, "#cdb4ff", "#2a0d66")}${cloud(520, 418, 0.95, "#cdb4ff", "#2a0d66", -1)}
		${waves(454, 600, 28, "#2c1068", "#5a2fb4", "#c9a4ff")}`;
};

const defs = (t) => `<defs>
	<style>@font-face{font-family:Dela;src:url(data:font/ttf;base64,${FONT})} text{font-family:Dela;text-anchor:middle}</style>
	<radialGradient id="sky" cx=".5" cy=".35" r=".75"><stop offset="0" stop-color="${t.sky[0]}"/><stop offset=".5" stop-color="${t.sky[1]}"/><stop offset="1" stop-color="${t.sky[2]}"/></radialGradient>
	<radialGradient id="sun" cx=".5" cy=".4" r=".6"><stop offset="0" stop-color="#fff2b8"/><stop offset=".7" stop-color="#ffc247"/><stop offset="1" stop-color="#f08a1e"/></radialGradient>
	<linearGradient id="body" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${t.body[0]}"/><stop offset=".45" stop-color="${t.body[1]}"/><stop offset="1" stop-color="${t.body[2]}"/></linearGradient>
	<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${t.frame[0]}"/><stop offset=".45" stop-color="${t.frame[1]}"/><stop offset=".55" stop-color="${t.frame[2]}"/><stop offset="1" stop-color="${t.frame[1]}"/></linearGradient>
	<linearGradient id="chrome" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fbfdff"/><stop offset=".3" stop-color="#8d98a3"/><stop offset=".5" stop-color="#e8eef2"/><stop offset=".72" stop-color="#4a525a"/><stop offset="1" stop-color="#c9d2da"/></linearGradient>
	<linearGradient id="dark" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1b1a1f"/><stop offset="1" stop-color="#060608"/></linearGradient>
	<radialGradient id="vignette" cx=".5" cy=".5" r=".5"><stop offset=".7" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".6"/></radialGradient>
	<filter id="halo" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="6" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
	<filter id="soft" x="-30%" y="-60%" width="160%" height="220%"><feGaussianBlur stdDeviation="12"/></filter>
	<filter id="drop" x="-20%" y="-20%" width="140%" height="150%"><feDropShadow dx="0" dy="3" stdDeviation="3" flood-color="#000" flood-opacity=".7"/></filter>
	<filter id="grime" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".012 .02" numOctaves="5" seed="4"/><feColorMatrix values="0 0 0 0 .05  0 0 0 0 .035  0 0 0 0 .02  0 0 0 2.6 -1.25"/></filter>
	<filter id="scratch" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".9 .012" numOctaves="2" seed="9"/><feColorMatrix values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 3 -2.05"/></filter>
	<clipPath id="field"><circle cx="${CX}" cy="${CY}" r="${R}"/></clipPath></defs>`;

const face = (id) => {
	const t = THEMES[id];
	const pocket = (x, y, w, colour, words) => `<g filter="url(#drop)"><path d="M${x - w - 6} ${y - 2}h${w * 2 + 12}l-5 22q-${w} 10-${w * 2 + 2} 0z" fill="url(#gold)" stroke="#1a0c04"/><path d="M${x - w} ${y}h${w * 2}l-3 13h-${w * 2 - 6}z" fill="#0a0606"/>${words ? `<text x="${x}" y="${y + 21.5}" font-size="7.5" fill="#1c0a02">${words}</text>` : ""}</g>`;
	const lamps = (n, place) => [...Array(n)].map((_, i) => { const [x, y] = place(i / (n - 1)); return `<circle cx="${f(x)}" cy="${f(y)}" r="5" fill="#120a08" stroke="url(#gold)" stroke-width="1.6"/><circle cx="${f(x)}" cy="${f(y)}" r="3.2" fill="${t.lamp}" opacity=".55"/>`; }).join("");
	return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${defs(t)}
	<rect width="${W}" height="${H}" fill="#070405"/><rect x="2" y="2" width="${W - 4}" height="${H - 4}" rx="19" fill="url(#body)"/>
	<g opacity=".35" stroke="${t.line}" fill="none">${[...Array(9)].map((_, i) => `<path d="M0 ${40 + i * 74}Q60 ${20 + i * 74} 30 ${80 + i * 74}M640 ${40 + i * 74}Q580 ${20 + i * 74} 610 ${80 + i * 74}"/>`).join("")}</g>
	<rect x="5" y="5" width="${W - 10}" height="${H - 10}" rx="16" fill="none" stroke="url(#chrome)" stroke-width="9"/>
	<rect x="12" y="12" width="${W - 24}" height="${H - 24}" rx="11" fill="none" stroke="#080406" stroke-width="2.5"/>
	<!-- Corner lamps -->
	${[[1, 1, 18, 18], [-1, 1, 622, 18], [1, -1, 18, 566], [-1, -1, 622, 566]].map(([sx, sy, x, y]) => `<g transform="translate(${x} ${y}) scale(${sx} ${sy})"><path d="M0 0h112Q54 18 34 40T0 124z" fill="url(#gold)" stroke="#120602" stroke-width="1.5"/><path d="M8 8h76Q42 20 27 34T8 84z" fill="${t.neon}" opacity=".9"/><path d="M8 8h76Q42 20 27 34T8 84z" fill="none" stroke="#fff" stroke-opacity=".5"/><path d="M14 14h40Q32 20 24 28T14 50z" fill="#fff" opacity=".45"/></g>`).join("")}
	<!-- Field -->
	<circle cx="${CX}" cy="${CY}" r="${R + 14}" fill="#0a0506"/><circle cx="${CX}" cy="${CY}" r="${R + 9}" fill="none" stroke="url(#gold)" stroke-width="11"/>
	<g clip-path="url(#field)"><rect x="50" y="20" width="540" height="560" fill="url(#sky)"/>${scene(id, t)}<circle cx="${CX}" cy="${CY}" r="${R}" fill="url(#vignette)"/>
		<rect x="58" y="532" width="524" height="40" fill="url(#dark)"/><path d="M58 532h524" stroke="url(#gold)" stroke-width="4"/><path d="M296 538h48l-8 16h-32z" fill="#000" stroke="url(#gold)" stroke-width="2"/></g>
	<circle cx="${CX}" cy="${CY}" r="${R + 1.5}" fill="none" stroke="url(#chrome)" stroke-width="3"/>
	<path d="M${f(CX - (R - 17) * Math.cos(0.1))} ${f(CY - (R - 17) * Math.sin(0.1))}A${R - 17} ${R - 17} 0 0 0 ${f(CX - (R - 17) * Math.cos(-1.05))} ${f(CY - (R - 17) * Math.sin(-1.05))}" fill="none" stroke="#000" stroke-opacity=".5" stroke-width="5"/>
	<path d="M${f(CX - (R - 17) * Math.cos(0.1))} ${f(CY - (R - 17) * Math.sin(0.1))}A${R - 17} ${R - 17} 0 0 0 ${f(CX - (R - 17) * Math.cos(-1.05))} ${f(CY - (R - 17) * Math.sin(-1.05))}" fill="none" stroke="url(#chrome)" stroke-width="3.4" stroke-linecap="round"/>
	<!-- The surround: a temple gate -->
	<g filter="url(#drop)">
		<path d="M206 172V314H222V172zM418 172V314H434V172z" fill="url(#gold)" stroke="#1a0802"/>
		<path d="M204 300H436V315H204z" fill="url(#gold)" stroke="#1a0802"/>
		<path d="M190 178Q250 160 320 131 390 160 450 178L436 166Q380 146 320 122 260 146 204 166z" fill="url(#gold)" stroke="#1a0802"/>
		<path d="M204 176Q262 162 320 139 378 162 436 176V184H204z" fill="${t.body[1]}" stroke="#1a0802"/>
		${[...Array(17)].map((_, i) => { const u = (i - 8) / 8; return `<circle cx="${f(320 + u * 106)}" cy="${f(148 + Math.abs(u) * 25)}" r="3.6" fill="url(#gold)" stroke="#1a0802" stroke-width=".7"/>`; }).join("")}
		<rect x="191" y="201" width="15" height="19" rx="3" fill="#050304" stroke="url(#gold)" stroke-width="2.4"/>
	</g>
	<rect x="220" y="164" width="200" height="136" rx="5" fill="#030306" stroke="url(#gold)" stroke-width="4"/>
	${id === "raijin" ? oni(320, 126, 0.62) : id === "koi" ? `<g filter="url(#drop)"><circle cx="320" cy="128" r="17" fill="url(#gold)" stroke="#1a0802"/><text x="320" y="137" font-size="24" fill="#0a3a55">竜</text></g>` : `<g filter="url(#drop)"><circle cx="320" cy="128" r="17" fill="#c8161d" stroke="url(#gold)" stroke-width="3"/><text x="320" y="137" font-size="23" fill="#fff2c4">鶴</text></g>`}
	<text x="320" y="312" font-size="9.5" letter-spacing="2" fill="${t.ink}">${t.latin}</text>
	<!-- Pockets -->
	${pocket(168, 420, 9.5, 0, "1")}${pocket(214, 452, 9.5, 0, "1")}${pocket(262, 474, 9.5, 0, "1")}
	<g filter="url(#drop)"><path d="M296 398h48l-4 30q-20 12-40 0z" fill="url(#gold)" stroke="#1a0802"/><path d="M309 400h22l-2 13h-18z" fill="#080304"/><text x="320" y="426" font-size="11" fill="${t.ink}">天</text></g>
	<g filter="url(#drop)"><path d="M416 390H524L514 426Q470 436 426 426z" fill="url(#gold)" stroke="#1a0802"/><rect x="424" y="394" width="92" height="17" rx="2" fill="#080304"/><text x="470" y="424" font-size="10" fill="${t.ink}" letter-spacing="3">大当り</text></g>
	<!-- Deck -->
	<path d="M12 566H628V708H12z" fill="url(#dark)"/><path d="M12 566H628" stroke="url(#chrome)" stroke-width="6"/>
	<path d="M26 584H470Q486 584 484 600L476 664Q474 680 456 680H54Q32 680 30 664L20 600Q18 584 26 584z" fill="url(#body)" stroke="url(#chrome)" stroke-width="4"/>
	<path d="M44 596H460Q470 596 468 606L463 632Q461 642 450 642H60Q46 642 44 632L38 606Q36 596 44 596z" fill="#050405" stroke="url(#gold)" stroke-width="2.5"/>
	<text x="252" y="671" font-size="21" fill="${t.lamp}" letter-spacing="10">${t.kanji}</text>
	<path d="M66 663h96M342 663h96" stroke="url(#gold)" stroke-width="2.5"/>
	<circle cx="556" cy="636" r="59" fill="#0a0809" stroke="url(#chrome)" stroke-width="5"/><circle cx="556" cy="636" r="50" fill="url(#body)"/>
	${lamps(13, (u) => { const a = Math.PI * (0.78 + 1.44 * u); return [556 + Math.cos(a) * 54, 636 + Math.sin(a) * 54]; })}
	<!-- Years of other people -->
	<rect width="${W}" height="${H}" filter="url(#grime)" opacity=".5"/><rect width="${W}" height="${H}" filter="url(#scratch)" opacity=".1"/>
	</svg>`;
};

const EMBLEMS = [
	(c) => `<g transform="translate(96 100) scale(1.35)">${crane(4, 10, 1, 0, "#fff", "#e6e0ee", c)}</g>`,
	(c) => `<circle cx="96" cy="84" r="58" fill="${c}"/><g transform="translate(96 126) scale(1.1)">${cloud(0, 0, 1, "#fff", "#333")}</g>`,
	() => `<g transform="translate(96 100)"><path d="M0-70C40-66 66-34 60 6 56 44 26 62 0 64-26 62-56 44-60 6-66-34-40-66 0-70z" fill="#4fae5a" stroke="#123c1c" stroke-width="4"/><path d="M0-44 34-22V20L0 42-34 20V-22zM0-44V-70M34-22 56-34M34 20 54 34M0 42V64M-34 20-54 34M-34-22-56-34" fill="#8edb7e" stroke="#123c1c" stroke-width="4"/></g>`,
	() => `<g transform="translate(96 100)" stroke="#143018" stroke-width="3">${[[0, -34, 1], [-34, 0, 0.9], [34, 0, 0.9], [0, 26, 1.1]].map(([x, y, s]) => `<path transform="translate(${x} ${y}) scale(${s})" d="M-44 14Q-40-18 0-24 40-18 44 14 22 4 0 16-22 4-44 14z" fill="#2f9a4c"/>`).join("")}</g>`,
	(c) => `<g transform="translate(96 98)">${[...Array(5)].map((_, i) => `<path transform="rotate(${i * 72})" d="M0 0C-34-22-30-62-8-66L0-56 8-66C30-62 34-22 0 0z" fill="#ff9ec4" stroke="#8c1f4c" stroke-width="3"/>`).join("")}<circle r="13" fill="#ffd34a" stroke="#8c1f4c" stroke-width="3"/></g>`,
	() => `<g transform="translate(96 100)" stroke="#3a0a06" stroke-width="4"><path d="M-72-58Q0-42 72-58L66-34Q0-22-66-34z" fill="#e2332a"/><path d="M-52-10H52V6H-52z" fill="#e2332a"/><path d="M-44-32H-26L-30 64H-50zM44-32H26L30 64H50z" fill="#e2332a"/></g>`,
	(c) => `<g transform="translate(96 100)">${[...Array(16)].map((_, i) => `<path transform="rotate(${i * 22.5})" d="M-8-46 0-84 8-46z" fill="#ffd34a"/>`).join("")}<circle r="52" fill="#ffd34a" stroke="#b36a00" stroke-width="4"/></g>`,
];

const symbols = () => {
	let s = "";
	Object.entries(THEMES).forEach(([id, t], row) => {
		for (let i = 0; i < 7; i++) {
			const lucky = i % 2 === 0;
			s += `<g transform="translate(${i * 192} ${row * 192})"><g opacity=".95">${EMBLEMS[i](t.neon)}</g>
			<text x="96" y="152" font-size="150" fill="#000" stroke="#000" stroke-width="22" stroke-linejoin="round" opacity=".85">${i + 1}</text>
			<text x="96" y="152" font-size="150" fill="none" stroke="#fff" stroke-width="13" stroke-linejoin="round">${i + 1}</text>
			<text x="96" y="152" font-size="150" fill="url(#${lucky ? "red" : "blue"})">${i + 1}</text></g>`;
		}
	});
	return `<svg xmlns="http://www.w3.org/2000/svg" width="1344" height="576">${defs(THEMES.crane)}<defs><linearGradient id="red" x1="0" y1="0" x2="0" y2="1"><stop offset=".1" stop-color="#fff0a0"/><stop offset=".5" stop-color="#ff7a1c"/><stop offset=".55" stop-color="#e0121c"/><stop offset="1" stop-color="#8c0414"/></linearGradient><linearGradient id="blue" x1="0" y1="0" x2="0" y2="1"><stop offset=".1" stop-color="#e4fbff"/><stop offset=".5" stop-color="#4fb4ff"/><stop offset=".55" stop-color="#1654d8"/><stop offset="1" stop-color="#0a1f80"/></linearGradient></defs>${s}</svg>`;
};

const display = (id) => {
	const t = THEMES[id];
	return `<svg xmlns="http://www.w3.org/2000/svg" width="588" height="396" viewBox="70 60 500 337" preserveAspectRatio="xMidYMid slice">${defs(t)}<rect width="640" height="640" fill="url(#sky)"/>${scene(id, t)}<rect width="640" height="640" fill="${t.ink}" opacity=".45"/></svg>`;
};

const ball = () => `<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><defs><radialGradient id="b" cx=".36" cy=".3" r=".75"><stop offset="0" stop-color="#fff"/><stop offset=".18" stop-color="#e8eef4"/><stop offset=".5" stop-color="#8b959f"/><stop offset=".78" stop-color="#3a4048"/><stop offset=".93" stop-color="#171a1e"/><stop offset="1" stop-color="#7b8792"/></radialGradient></defs><circle cx="32" cy="32" r="30" fill="url(#b)"/><path d="M12 44A24 24 0 0 0 52 44 26 26 0 0 1 12 44z" fill="#ffc98a" opacity=".5"/><ellipse cx="23" cy="18" rx="9" ry="6" fill="#fff" transform="rotate(-35 23 18)"/></svg>`;

const dial = () => `<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="-64 -64 128 128">${defs(THEMES.koi)}<g filter="url(#drop)"><circle r="44" fill="url(#chrome)" stroke="#111" stroke-width="1.5"/>
	${[0, 1, 2].map((i) => `<path transform="rotate(${i * 42 - 42})" d="M-9-40Q-7-56 0-58 7-56 9-40z" fill="#25262b" stroke="#6b727a" stroke-width="1.4"/>`).join("")}
	<circle r="37" fill="#17181c"/><circle r="37" fill="none" stroke="#777f88" stroke-width="1.2"/><circle r="27" fill="url(#chrome)"/><circle r="22" fill="#0d0d10"/></g><path d="M-3-33h6l-3-7z" fill="#ff4a2a"/></svg>`;

// --- The parlour ------------------------------------------------------------------

// Carpet, 1024 to the tile: fans, coins and clouds, loud enough to hide anything.
const carpet = () => {
	const S = 1024;
	const wrap = (x, y, r, art) => [-S, 0, S].flatMap((dx) => [-S, 0, S].filter((dy) => x + dx > -r && x + dx < S + r && y + dy > -r && y + dy < S + r).map((dy) => `<g transform="translate(${x + dx} ${y + dy})">${art}</g>`)).join("");
	let s = "";
	for (let row = 0; row < 16; row++)
		for (let i = 0; i < 8; i++)
			s += wrap(i * 128 + (row % 2) * 64, row * 64, 80, [62, 47, 32, 16].map((r, k) => `<path d="M${-r} 0A${r} ${r} 0 0 1 ${r} 0z" fill="${k % 2 ? "#5c1140" : "#3d0a3a"}" stroke="#a5661c" stroke-width="${k ? 1.6 : 3}"/>`).join(""));
	const flower = (a, b) => [...Array(8)].map((_, i) => `<ellipse cy="-34" rx="17" ry="30" transform="rotate(${i * 45})" fill="${i % 2 ? a : b}" stroke="#2c0614" stroke-width="3"/>`).join("") + `<circle r="15" fill="#f0b03c" stroke="#2c0614" stroke-width="3"/>`;
	const coin = `<circle r="38" fill="#d08a26" stroke="#2c0614" stroke-width="4"/><circle r="29" fill="none" stroke="#7a3f0c" stroke-width="3"/><rect x="-11" y="-11" width="22" height="22" fill="#3d0a3a" stroke="#7a3f0c" stroke-width="3"/>`;
	for (const [x, y, k] of [[180, 160, 0], [700, 250, 1], [440, 560, 2], [930, 700, 0], [190, 800, 1], [660, 900, 2], [450, 60, 1], [930, 60, 2]])
		s += wrap(x, y, 90, k === 2 ? `<g transform="rotate(${x})">${coin}</g>` : `<g transform="rotate(${y}) scale(1.15)">${flower(...(k ? ["#13707a", "#1fa3a0"] : ["#c22a2a", "#e8602c"]))}</g>`);
	for (let i = 0; i < 26; i++)
		s += wrap(rnd(S), rnd(S), 20, `<ellipse rx="${f(rnd(5, 11))}" ry="${f(rnd(4, 8))}" fill="#0d0508" opacity=".85"/>`);
	return `<svg xmlns="http://www.w3.org/2000/svg" width="${S}" height="${S}">${defs(THEMES.crane)}<rect width="${S}" height="${S}" fill="#3d0a3a"/>${s}</svg>`;
};

// Heaven, for the wall over the machines: gold leaf, cloud and a sun, water-stained.
const mural = () => {
	const leaf = [...Array(160)].map((_, i) => { const x = (i % 20) * 103, y = Math.floor(i / 20) * 84; return `<rect x="${x}" y="${y}" width="103" height="84" fill="#${["d9a441", "cf9836", "e0ad4c", "c48c2c"][Math.floor(rnd(4))]}" stroke="#8a5a14" stroke-width="1.2" opacity=".9"/>`; }).join("");
	const bank = (y, n, fill, line, s0, s1) => [...Array(n)].map((_, i) => cloud(i * (2048 / n) + rnd(-40, 90), y + rnd(-26, 26), rnd(s0, s1), fill, line, rnd() > 0.5 ? 1 : -1)).join("");
	return `<svg xmlns="http://www.w3.org/2000/svg" width="2048" height="672">${defs(THEMES.crane)}${leaf}
		<circle cx="1240" cy="330" r="210" fill="#c4231c"/><circle cx="1240" cy="330" r="210" fill="none" stroke="#7c0f0c" stroke-width="5"/>
		${bank(150, 6, "#fff1d2", "#8a5a14", 1.7, 2.6)}${bank(420, 7, "#f7dca0", "#8a5a14", 1.6, 2.4)}
		<g transform="translate(0 470) scale(3.2 1.5)">${waves(0, 150, 30, "#0b4a63", "#1a7f93", "#f2cf83")}</g>
		${bank(560, 8, "#fff1d2", "#8a5a14", 1.5, 2.3)}
		${[[300, 250, 3.2, -10], [640, 170, 2.2, 8], [960, 300, 2.8, -6], [1500, 210, 3.0, 12], [1800, 330, 2.4, -14], [470, 420, 2.0, 4]].map((c) => crane(...c)).join("")}
		<rect width="2048" height="672" filter="url(#grime)" opacity=".85"/><rect width="2048" height="672" filter="url(#scratch)" opacity=".14"/></svg>`;
};

const poster = (id, top, foot) => {
	const t = THEMES[id];
	return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="768" viewBox="0 0 512 768">${defs(t)}<rect width="512" height="768" fill="url(#sky)"/><g transform="translate(-154 150) scale(1.28)">${scene(id, t)}</g>
		${id === "raijin" ? oni(256, 350, 2.5) : crane(250, 380, 3.4, -6)}
		<rect width="512" height="128" fill="#c8141a"/><path d="M0 128h512" stroke="#ffe08a" stroke-width="8"/><text x="256" y="96" font-size="86" fill="#fff2b0" textLength="430">${top}</text>
		<g font-size="${id === "raijin" ? 150 : 118}" stroke-linejoin="round"><text x="256" y="640" stroke="#1a0306" stroke-width="30">${t.kanji}</text><text x="256" y="640" stroke="#fff" stroke-width="13">${t.kanji}</text><text x="256" y="640" fill="url(#gold)">${t.kanji}</text></g>
		<rect y="682" width="512" height="86" fill="#0c0508"/><text x="256" y="742" font-size="44" fill="#ffd36b">${foot}</text>
		<rect width="512" height="768" filter="url(#grime)" opacity=".6"/></svg>`;
};

// Number plates for over the machines, 1 to 24, six to a row.
const numbers = () => `<svg xmlns="http://www.w3.org/2000/svg" width="768" height="256">${defs(THEMES.crane)}<rect width="768" height="256" fill="#0c0608"/>${[...Array(24)].map((_, i) => `<g transform="translate(${(i % 6) * 128} ${Math.floor(i / 6) * 64})"><rect x="5" y="5" width="118" height="54" rx="6" fill="#0c0608" stroke="#d99a2b" stroke-width="3"/><text x="64" y="49" font-size="46" fill="${i === 3 ? "#5a4a40" : "#ffd36b"}">${i + 1}</text></g>`).join("")}</svg>`;

(async () => {
	fs.mkdirSync(out, { recursive: true });
	const browser = await chromium.launch();
	const page = await browser.newPage({ deviceScaleFactor: 2 });
	const shoot = async (name, svg, w, h, scale) => {
		if (only && !name.startsWith(only)) return;
		await page.setViewportSize({ width: w, height: h });
		const shrink = scale / 2;
		await page.setContent(`<html><body style="margin:0;background:transparent;overflow:hidden"><div style="width:${w}px;height:${h}px;transform-origin:0 0;transform:scale(${shrink})">${svg}</div></body></html>`);
		await page.evaluate(() => document.fonts.ready);
		await page.waitForTimeout(150);
		await page.screenshot({ path: path.join(out, name + ".png"), omitBackground: true, clip: { x: 0, y: 0, width: w * shrink, height: h * shrink } });
	};
	for (const id of Object.keys(THEMES)) {
		await shoot(`cabinet_${id}`, face(id), W, H, 1.6);
		await shoot(`display_${id}`, display(id), 588, 396, 1);
	}
	await shoot("symbols", symbols(), 1344, 576, 1);
	await shoot("ball", ball(), 64, 64, 1);
	await shoot("dial", dial(), 256, 256, 1);
	await shoot("numbers", numbers(), 768, 256, 1);
	await shoot("carpet", carpet(), 1024, 1024, 1);
	await shoot("mural", mural(), 2048, 672, 1);
	await shoot("poster_raijin", poster("raijin", "新台入替", "NEW MACHINES"), 512, 768, 1);
	await shoot("poster_crane", poster("crane", "本日開放", "OPEN ALL NIGHT"), 512, 768, 1);
	await browser.close();
})();

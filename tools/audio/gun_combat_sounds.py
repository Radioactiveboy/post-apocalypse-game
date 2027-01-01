"""Builds the gunfire, bullet, reload and blow sounds in assets/audio/combat/
(CombatAudio, GunSounds, CombatSounds) from recordings, with some synthesis.

Every recording is CC0 1.0 (public domain): no credit needed, and they can go
in the game and this repository. Each page said so on 1 January 2027.

    firearm/    "The Free Firearm Sound Library", recorded at a range
        opengameart.org/content/the-free-firearm-sound-library
    handgun/    "Handgun Reload Sound Effect", zer0_sol
        opengameart.org/content/handgun-reload-sound-effect
    shotgun/    "Shotgun Reload Sound Effects", zer0_sol
        opengameart.org/content/shotgun-reload-sound-effects
    airsoft/    "Gun Reload Sounds", SpringySpringo
        opengameart.org/content/gun-reload-sounds
    clip/       "Gun Reload Sound Effects"
        opengameart.org/content/gun-reload-sound-effects
    clicks/     "Equipment Clicks III", LFA
        opengameart.org/content/equipment-clicks-iii
    impact/     "Impact", qubodup, and punch/ "Punch", qubodup
        opengameart.org/content/impact   opengameart.org/content/punch
    metalwood/  "100 CC0 metal and wood SFX"
        opengameart.org/content/100-cc0-metal-and-wood-sfx
    breaking/   "75 CC0 breaking / falling / hit sfx"
        opengameart.org/content/75-cc0-breaking-falling-hit-sfx
    clinks/     "Metal Impact Sounds", BMacZero
        opengameart.org/content/metal-impact-sounds
    squish/     "Squish Sounds Effects", EZduzziteh
        opengameart.org/content/squish-sounds-effects
    splatter/   "2 Wooden Squish Splatter Sequences", Independent.nu
        opengameart.org/content/2-wooden-squish-splatter-sequences

Synthesised here: the crack and hiss of a near miss, ricochets, the concourse's
echo, and the weight under the recordings.

    pip install numpy scipy
    python3 tools/audio/gun_combat_sounds.py <folder> assets/audio/combat [name ...]

with each pack unpacked in <folder> under the name above. Names build only the
sounds that start with them. Needs ffmpeg with libvorbis.
"""

import subprocess
import sys
import zlib
from pathlib import Path

import numpy as np
from scipy import signal

SR = 44100
SOURCES = Path()
_read = {}


# --- Tools ------------------------------------------------------------------------

def read(name: str) -> np.ndarray:
	"""The one file under SOURCES whose path ends with `name`."""
	if name not in _read:
		pack, _, rest = name.partition("/")
		found = sorted(p for p in (SOURCES / pack).rglob("*") if p.is_file() and str(p).endswith("/" + rest))
		if not found:
			raise SystemExit(f"no {name} in {SOURCES}")
		raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(found[0]), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
			check=True, capture_output=True).stdout
		_read[name] = np.frombuffer(raw, np.float32).astype(np.float64)
	return _read[name]


def cut(name: str, start=0.0, length=None, fade=0.03) -> np.ndarray:
	"""A piece of a recording, loudest sample at 1."""
	x = read(name)[int(start * SR):]
	x = x[:int(length * SR)].copy() if length else x.copy()
	return level(ends(x, fade))


def hit(name: str, near=0.0, length=0.5, fade=0.08, window=0.25) -> np.ndarray:
	"""The same, starting just before the sound does, at or after `near`."""
	x = read(name)[int(near * SR):]
	e = np.abs(x[:int(window * SR)])
	first = int(np.argmax(e > e.max() * 0.2))
	return cut(name, near + max(first / SR - 0.0015, 0.0), length, fade)


def ends(x: np.ndarray, fade: float) -> np.ndarray:
	n = min(int(fade * SR), len(x))
	x[len(x) - n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
	k = min(20, len(x))
	x[:k] *= np.linspace(0, 1, k)
	return x


def level(x: np.ndarray, peak=1.0) -> np.ndarray:
	return x * (peak / max(np.abs(x).max(), 1e-9))


def t_of(length: float) -> np.ndarray:
	return np.arange(int(length * SR)) / SR


def high(x, hz, order=2):
	return signal.sosfilt(signal.butter(order, hz, "highpass", fs=SR, output="sos"), x)


def low(x, hz, order=2):
	return signal.sosfilt(signal.butter(order, hz, "lowpass", fs=SR, output="sos"), x)


def band(x, a, b, order=2):
	return signal.sosfilt(signal.butter(order, [a, b], "bandpass", fs=SR, output="sos"), x)


def pitch(x, times):
	"""Played `times` as fast, as a tape would be."""
	return np.interp(np.arange(0, len(x) - 1, times), np.arange(len(x)), x)


def decay(x, seconds):
	return x * np.exp(-np.arange(len(x)) / SR / seconds)


def mix(*layers) -> np.ndarray:
	"""(sound, gain) or (sound, gain, seconds late)."""
	late = [int((l[2] if len(l) > 2 else 0.0) * SR) for l in layers]
	out = np.zeros(max(len(l[0]) + d for l, d in zip(layers, late)))
	for l, d in zip(layers, late):
		out[d:d + len(l[0])] += l[0] * l[1]
	return out


def drive(x, much):
	return np.tanh(level(x) * much) / np.tanh(much)


def thump(hz, seconds, fall=0.5):
	"""The weight of it: a low note that drops as it dies."""
	t = t_of(seconds * 6)
	f = hz * (fall + (1 - fall) * np.exp(-t / (seconds * 0.5)))
	return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / seconds) * np.minimum(t / 0.001, 1)


def ring(rng, hz, seconds, partials=(1.0, 2.76, 5.4, 8.93)):
	"""Struck metal."""
	t = t_of(seconds * 5)
	return sum(np.sin(2 * np.pi * hz * p * rng.uniform(0.985, 1.015) * t + rng.uniform(0, 6)) * np.exp(-t * (1 + 0.8 * k) / seconds) / (1 + 0.7 * k)
		for k, p in enumerate(partials) if hz * p < 17000)


def echo(rng, seconds, dull, early=()):
	"""The concourse answering: concrete, high and mostly empty."""
	t = t_of(seconds * 3.2)
	noise = rng.standard_normal(len(t))
	tail = low(noise, dull) * np.exp(-t / seconds) * np.minimum(t / 0.035, 1)
	# It loses its edge as it goes.
	tail = 0.45 * tail / np.sqrt(np.sum(tail ** 2)) + 0.55 * (d := low(noise, dull * 0.3) * np.exp(-t / (seconds * 1.35)) * np.minimum(t / 0.05, 1)) / np.sqrt(np.sum(d ** 2))
	for when, gain in early:
		tail[int(when * SR)] += gain
	return tail


def room(x, rng, seconds, wet, dull=3800, early=((0.019, 0.25), (0.031, -0.2), (0.047, 0.16))):
	return mix((x, 1.0), (signal.fftconvolve(x, echo(rng, seconds, dull, early)), wet))


def limit(x, loud):
	"""Brings the loudest 50 ms to `loud` dBFS RMS, holding the peaks under -1."""
	n = int(0.05 * SR)
	power = np.convolve(x ** 2, np.ones(n) / n, "same").max()
	x = x * 10 ** (loud / 20) / np.sqrt(power)
	top = 10 ** (-1 / 20)
	knee = 0.7 * top
	over = np.abs(x) > knee
	x[over] = np.sign(x[over]) * (knee + (top - knee) * np.tanh((np.abs(x[over]) - knee) / (top - knee)))
	return x


# --- Shots --------------------------------------------------------------------------

def shot(rng, name, at, length, weight, punch, speed=1.0, hot=2.0, wet=0.3, tail=0.3, body=(75.0, 0.06)):
	"""`punch` is how long (s) the blast itself lasts. The range's own echo is
	taken down after that, for the concourse's."""
	x = hit(name, at, length * speed, length * 0.5, 0.2)
	x = high(pitch(x, speed * rng.uniform(0.985, 1.015)), 45)
	x = drive(mix((x, 1.0), (thump(*body), weight)), hot)
	t = np.arange(len(x)) / SR
	x *= 0.06 * np.exp(-t / 0.4) + 0.94 * np.exp(-(t / punch) ** 1.3)
	return ends(room(x, rng, tail, wet), length * 0.4)


# The library's "near" takes, one shot at a time.
NEAR = {
	# RuneTech's pistol: a modern 9 mm.
	"shot_pistol": (-9.5, [("firearm/X_39P.wav", 1.32), ("firearm/X_39P.wav", 6.36), ("firearm/X_39P.wav", 10.58), ("firearm/F_47P.wav", 0.25)],
		dict(length=0.9, weight=0.55, punch=0.07, body=(105.0, 0.045), tail=0.26)),
	# A pipe with a nail in it: bigger and looser.
	"shot_pipe": (-9.0, [("firearm/V_27P.wav", 0.72), ("firearm/V_27P.wav", 6.13), ("firearm/A_42P.wav", 0.86), ("firearm/A_42P.wav", 4.92)],
		dict(length=1.0, weight=0.7, punch=0.09, body=(84.0, 0.06), speed=0.9, hot=2.8, tail=0.3, wet=0.34)),
	"shot_smg": (-11.5, [("firearm/P_30P.wav", at) for at in (0.88, 4.3, 8.16, 11.34, 15.01)],
		dict(length=0.5, weight=0.4, punch=0.05, body=(120.0, 0.032), tail=0.16, wet=0.22)),
	"shot_rattler": (-11.5, [("firearm/G_31P.wav", 0.23), ("firearm/G_31P.wav", 3.42), ("firearm/G_31P.wav", 6.64), ("firearm/G_20P.wav", 0.26), ("firearm/G_20P.wav", 5.18)],
		dict(length=0.5, weight=0.45, punch=0.055, body=(100.0, 0.036), speed=0.93, hot=2.8, tail=0.17, wet=0.22)),
	"shot_shotgun": (-7.5, [("firearm/O_21P.wav", 0.35), ("firearm/O_21P.wav", 3.38), ("firearm/N_30P.wav", 1.61), ("firearm/N_30P.wav", 4.88)],
		dict(length=1.4, weight=1.0, punch=0.14, body=(62.0, 0.1), speed=0.96, hot=2.6, tail=0.42, wet=0.36)),
	"shot_slam": (-7.5, [("firearm/K_22P.wav", 0.76), ("firearm/K_22P.wav", 7.36), ("firearm/N_30P.wav", 1.61), ("firearm/N_30P.wav", 4.88)],
		dict(length=1.4, weight=1.1, punch=0.15, body=(56.0, 0.11), speed=0.84, hot=3.2, tail=0.42, wet=0.38)),
}
SCRAP = ["metalwood/metal_sheet_04.ogg", "metalwood/metal_hit_05.ogg", "metalwood/tools_12.ogg", "metalwood/metal_spring_02.ogg"]


def near_shots(name):
	loud, takes, how = NEAR[name]
	for k, (source, at) in enumerate(takes):
		rng = random(name, k)
		x = shot(rng, source, at, **how)
		if name in ("shot_pipe", "shot_rattler", "shot_slam"):
			# Everything on it that isn't welded.
			x = mix((level(x), 1.0), (high(hit(SCRAP[k % 4], length=0.25), 900), 0.16, 0.018))
		yield x, loud


def rivet_shots():
	"""A ram, not a cartridge: a thud, air, and the steel ringing after."""
	for k, steel in enumerate(["breaking/bfh1_metal_hit_02.ogg", "metalwood/metal_slam_01.ogg", "breaking/bfh1_metal_hit_05.ogg", "metalwood/hammer_04.ogg"]):
		rng = random("shot_rivet", k)
		t = t_of(0.32)
		air = high(rng.standard_normal(len(t)), 2200) * np.exp(-t / 0.07) * np.minimum(t / 0.012, 1)
		x = mix((high(hit("firearm/V_27P.wav", 0.72, 0.4, 0.2), 60), 0.5), (pitch(hit(steel), 0.8), 0.8), (thump(70, 0.09), 1.0),
			(level(air), 0.28, 0.03), (ring(rng, 1720, 0.12), 0.1, 0.004))
		yield ends(room(decay(drive(x, 2.6), 0.13), rng, 0.3, 0.32), 0.3), -8.5


FAR = {
	"far_light": [("firearm/X_31P.wav", 1.0), ("firearm/X_31P.wav", 5.16), ("firearm/A_34P.wav", 1.46), ("firearm/F_41P.wav", 0.35), ("firearm/G_20P.wav", 2.17)],
	"far_heavy": [("firearm/N_26P.wav", 0.7), ("firearm/N_26P.wav", 4.49), ("firearm/O_17P.wav", 0.61), ("firearm/K_17P.wav", 6.97)],
}


def far_shots(name):
	"""From across the shaft: no edge on it, and more echo than bang."""
	heavy = name == "far_heavy"
	for k, (source, at) in enumerate(FAR[name]):
		rng = random(name, k)
		x = high(hit(source, at, 0.5, 0.35, 0.2), 70)
		x = mix((low(x, 2100 if not heavy else 1500), 0.8), (thump(95 if not heavy else 62, 0.05 if not heavy else 0.1), 0.35))
		x = drive(decay(x, 0.16), 1.5)
		yield ends(room(x, rng, 0.6 if heavy else 0.48, 0.6, 1900, ((0.05, 0.5), (0.11, 0.35), (0.19, 0.25))), 0.7), -14.0


# --- Past your head --------------------------------------------------------------------

def cracks():
	"""A round going by faster than its own noise: a snap, then the air closing."""
	for k in range(5):
		rng = random("crack", k)
		n = int(rng.uniform(0.00045, 0.0007) * SR)
		wave = np.concatenate([np.linspace(1, -1, n), np.zeros(int(0.03 * SR))])
		snap = high(wave, 500) + 0.5 * decay(high(rng.standard_normal(len(wave)), 3000), 0.003) * 0.5
		x = mix((level(snap), 1.0), (passing(rng, 0.2, 5200, 1500, 0.35), 0.24, 0.002))
		yield ends(room(x, rng, 0.2, 0.55, 6500), 0.15), -15.0


def passing(rng, length, start, stop, width, when=0.12):
	"""Air torn by something small: it climbs, passes `when` of the way in, and drops away."""
	t = t_of(length)
	passed = when * length
	centre = stop + (start - stop) / (1 + np.exp((t - passed) / (length * 0.07)))
	noise = rng.standard_normal(len(t))
	shifted = signal.hilbert(low(noise, 400 * width * 3)) * np.exp(2j * np.pi * np.cumsum(centre) / SR)
	env = np.where(t < passed, (t / passed) ** 2, np.exp(-(t - passed) / (length * 0.22)))
	return level(np.real(shifted) * env)


def whizzes():
	"""Slower ones (shot, a tumbling slug): a zip and no snap."""
	for k in range(5):
		rng = random("whizz", k)
		length = rng.uniform(0.22, 0.34)
		x = mix((passing(rng, length, rng.uniform(3600, 4800), rng.uniform(900, 1400), 0.5, 0.35), 1.0),
			(passing(rng, length, rng.uniform(1900, 2300), rng.uniform(500, 700), 0.15, 0.35), 0.5))
		yield ends(room(x, rng, 0.14, 0.35, 5000), 0.1), -17.0


def ricochets():
	"""Off something hard, end over end: a whine that wobbles and falls away."""
	for k in range(6):
		rng = random("ricochet", k)
		length = rng.uniform(0.45, 0.85)
		t = t_of(length)
		top, bottom = rng.uniform(2300, 3700), rng.uniform(700, 1300)
		f = bottom + (top - bottom) * np.exp(-t / (length * rng.uniform(0.3, 0.55)))
		tumble = 2 * np.pi * np.cumsum(rng.uniform(38, 70) * np.exp(-t / length * 0.7)) / SR
		f = f * (1 + 0.035 * np.sin(tumble))
		phase = 2 * np.pi * np.cumsum(f) / SR
		tone = np.sin(phase) + 0.4 * np.sin(2.01 * phase) + 0.18 * np.sin(3.03 * phase)
		air = np.real(signal.hilbert(low(rng.standard_normal(len(t)), 260)) * np.exp(1j * phase))
		env = np.minimum(t / 0.006, 1) * np.exp(-t / (length * 0.33)) * (0.72 + 0.28 * np.sin(tumble))
		x = (0.4 * tone + 0.9 * level(air)) * env
		start = hit(["breaking/bfh1_metal_hit_01.ogg", "breaking/bfh1_rock_hit_01.ogg", "metalwood/hammer_02.ogg"][k % 3], length=0.12)
		yield ends(room(mix((high(start, 1500), 0.35), (level(x), 0.8)), rng, 0.3, 0.5, 5000), 0.2), -17.0


# --- What they hit ------------------------------------------------------------------------

def snap(rng, hz=2500, seconds=0.0035):
	"""The bullet itself, going in."""
	return level(decay(high(rng.standard_normal(int(seconds * 8 * SR)), hz), seconds))


def grit(rng, count, over, hz=(2200, 6500)):
	"""Bits coming down after."""
	out = np.zeros(int((over + 0.06) * SR))
	for _ in range(count):
		at = int(over * rng.beta(1.3, 2.6) * SR)
		n = int(rng.uniform(0.004, 0.018) * SR)
		f = rng.uniform(*hz)
		tick = np.sin(2 * np.pi * f * np.arange(n) / SR) * np.exp(-np.arange(n) / n * 5) + 0.6 * rng.standard_normal(n) * np.exp(-np.arange(n) / n * 8)
		out[at:at + n] += tick * rng.uniform(0.15, 1.0) ** 2 * (1 - at / len(out))
	return level(out)


def on_concrete():
	stones = ["breaking/bfh1_rock_hit_01.ogg", "breaking/bfh1_rock_falling_04.ogg", "breaking/bfh1_rock_falling_08.ogg", "impact/qubodupImpactStone.flac", "breaking/bfh1_rock_breaking_03.ogg", "breaking/bfh1_rock_falling_07.ogg"]
	for k, stone in enumerate(stones):
		rng = random("hit_concrete", k)
		x = drive(mix((snap(rng), 0.8), (hit(stone, length=0.3, fade=0.15), 1.0), (thump(190, 0.018), 0.5)), 2.4)
		yield ends(room(mix((x, 1.0), (grit(rng, 34, 0.5), 0.22, 0.03)), rng, 0.16, 0.3, 5000), 0.2), -13.0


def on_metal():
	"""Plate and girders: a hard spank and a short ring."""
	struck = ["metalwood/metal_hit_01.ogg", "metalwood/metal_hit_04.ogg", "metalwood/metal_hit_05.ogg", "breaking/bfh1_metal_hit_01.ogg", "breaking/bfh1_metal_hit_03.ogg", "metalwood/hammer_01.ogg"]
	for k, metal in enumerate(struck):
		rng = random("hit_metal", k)
		x = drive(mix((snap(rng, 3500), 0.9), (hit(metal, length=0.4, fade=0.25), 1.0), (ring(rng, rng.uniform(900, 1500), 0.09), 0.22), (thump(220, 0.014), 0.35)), 2.2)
		yield ends(room(x, rng, 0.2, 0.34, 6500), 0.2), -13.0


def on_sheet():
	"""Shutters, drums, ducts: thin, with a hollow behind it."""
	struck = ["metalwood/metal_sheet_01.ogg", "metalwood/metal_sheet_02.ogg", "metalwood/metal_sheet_04.ogg", "metalwood/metal_sheet_05.ogg", "breaking/bfh1_metal_hit_02.ogg", "breaking/bfh1_metal_falling_03.ogg"]
	for k, metal in enumerate(struck):
		rng = random("hit_sheet", k)
		x = drive(mix((snap(rng, 3000), 0.7), (hit(metal, length=0.45, fade=0.3), 1.0), (ring(rng, rng.uniform(210, 330), 0.12, (1, 1.59, 2.14, 2.65, 3.5)), 0.3)), 2.2)
		yield ends(room(x, rng, 0.2, 0.34, 4500), 0.2), -13.0


def on_wood():
	struck = [("metalwood/wood_hit_02.ogg", "metalwood/wood_cracking_04.ogg"), ("metalwood/wood_hit_04.ogg", "metalwood/wood_breaking_02.ogg"), ("metalwood/wood_hit_01.ogg", "metalwood/wood_cracking_02.ogg"),
		("impact/qubodupImpactWood.flac", "metalwood/wood_cracking_03.ogg"), ("metalwood/wood_hit_08.ogg", "breaking/bfh1_wood_breaking_02.ogg")]
	for k, (knock, split) in enumerate(struck):
		rng = random("hit_wood", k)
		x = drive(mix((snap(rng, 1800), 0.6), (hit(knock, length=0.3, fade=0.15), 1.0), (hit(split, length=0.3, fade=0.2), 0.55, 0.003), (thump(160, 0.02), 0.4)), 2.2)
		yield ends(room(x, rng, 0.14, 0.26, 4000), 0.15), -13.5


def on_glass():
	for k, pane in enumerate(["breaking/bfh1_glass_breaking_01.ogg", "breaking/bfh1_glass_breaking_03.ogg", "breaking/bfh1_glass_breaking_04.ogg", "breaking/bfh1_glass_breaking_05.ogg"]):
		rng = random("hit_glass", k)
		x = mix((snap(rng, 3000), 0.6), (hit(pane, length=0.75, fade=0.3), 1.0), (hit("breaking/bfh1_glass_falling_0%d.ogg" % (k % 3 + 1), length=0.45, fade=0.3), 0.4, 0.12))
		yield ends(room(x, rng, 0.16, 0.26, 7000), 0.2), -15.0


def on_soft():
	"""Sandbags, sacks, cushions, rubbish: it goes in and stays there."""
	for k, knock in enumerate(["punch/qubodupPunch02.flac", "punch/qubodupPunch04.flac", "punch/qubodupPunch05.flac", "breaking/bfh1_hit_07.ogg", "breaking/bfh1_hit_02.ogg"]):
		rng = random("hit_soft", k)
		t = t_of(0.22)
		sand = band(rng.standard_normal(len(t)), 1400, 5200) * np.exp(-t / 0.05) * np.minimum(t / 0.006, 1)
		x = drive(mix((low(hit(knock, length=0.25, fade=0.15), 1500), 1.0), (thump(120, 0.03), 0.7), (level(sand), 0.16, 0.004), (snap(rng, 1200), 0.16)), 1.8)
		yield ends(x, 0.1), -14.5


MEAT = ["impact/qubodupImpactMeat01.flac", "impact/qubodupImpactMeat02.flac"]
WET = ["squish/squish_02.mp3", "squish/squish_04.mp3", "squish/squishsplat_impact.mp3", "squish/squish_01_0.mp3", "squish/squish_06.mp3"]
PUNCH = ["punch/qubodupPunch0%d.flac" % k for k in range(1, 6)]


def on_flesh():
	for k in range(6):
		rng = random("hit_flesh", k)
		x = drive(mix((snap(rng, 1500), 0.35), (low(pitch(hit(MEAT[k % 2], length=0.3, fade=0.15), rng.uniform(0.85, 1.12)), 5500), 0.8),
			(hit(PUNCH[k % 5], length=0.2, fade=0.12), 0.7), (hit(WET[k % 5], length=0.3), 0.5, 0.012), (thump(105, 0.035), 0.7)), 2.0)
		yield ends(x, 0.1), -12.0


def on_head():
	"""The one you meant: bone as well."""
	for k, (crack, at) in enumerate([("splatter/crack11.mp3.flac", 0.5), ("splatter/crack11.mp3.flac", 5.29), ("splatter/crack12.mp3.flac", 0.15), ("splatter/crack12.mp3.flac", 0.87)]):
		rng = random("hit_head", k)
		x = drive(mix((snap(rng, 2200), 0.5), (high(hit(crack, at, 0.16, 0.1, 0.06), 500), 0.75), (hit(MEAT[k % 2], length=0.3, fade=0.15), 0.6), (hit(WET[k % 5], length=0.3), 0.5, 0.02), (thump(130, 0.03), 0.7)), 2.2)
		yield ends(x, 0.1), -11.5


def on_plate():
	"""Armour taking it: steel with somebody behind it."""
	struck = ["breaking/bfh1_metal_hit_04.ogg", "breaking/bfh1_metal_hit_06.ogg", "metalwood/hammer_04.ogg", "metalwood/metal_hit_02.ogg", "impact/qubodupImpactMetal.flac"]
	for k, metal in enumerate(struck):
		rng = random("hit_plate", k)
		x = drive(mix((snap(rng, 3200), 0.7), (hit(metal, length=0.28, fade=0.2), 1.0), (ring(rng, rng.uniform(1500, 2300), 0.05), 0.3), (hit(PUNCH[k], length=0.2, fade=0.12), 0.5), (thump(125, 0.03), 0.6)), 2.2)
		yield ends(room(x, rng, 0.12, 0.2, 6500), 0.12), -12.0


def on_vest():
	"""Padding stopping it: a slap and the wind going out of them."""
	for k in range(5):
		rng = random("hit_vest", k)
		slap = band(hit(PUNCH[(k + 2) % 5], length=0.2, fade=0.12), 300, 3600)
		x = drive(mix((snap(rng, 1400), 0.3), (level(slap), 1.0), (low(hit("breaking/bfh1_hit_07.ogg", length=0.2), 900), 0.5), (thump(92, 0.045), 0.9)), 2.2)
		yield ends(x, 0.1), -12.5


# --- Working them ----------------------------------------------------------------------------

def handling(name, *layers, loud=-20.0):
	x = mix(*layers)
	return [(ends(room(high(x, 110), random(name, 0), 0.1, 0.16, 6000), 0.08), loud)]


def workings():
	gun = "handgun/reload.wav"
	pack = "shotgun/"
	return {
		"dry": lambda: handling("dry", (hit("clip/clipload2.wav", length=0.14), 0.8), (high(cut("clicks/equipment_clicks3.wav", 10.5, 0.16), 700), 0.35, 0.012), loud=-23.0),
		"magazine_out": lambda: handling("magazine_out", (cut(gun, 0.08, 0.26), 1.0), (hit("airsoft/gunreload1.wav", 0.64, 0.14), 0.3, 0.05)),
		"magazine_in": lambda: handling("magazine_in", (cut(gun, 0.54, 0.34), 1.0)),
		"slide": lambda: handling("slide", (cut(gun, 1.02, 0.44), 1.0), loud=-18.5),
		"smg_out": lambda: handling("smg_out", (cut("airsoft/assaultriflereload1_0.wav", 0.1, 0.3), 1.0), (pitch(cut(gun, 0.08, 0.26), 0.85), 0.6, 0.06)),
		"smg_in": lambda: handling("smg_in", (pitch(cut(gun, 0.54, 0.34), 0.82), 1.0), (hit("clip/clipload1.wav", length=0.16), 0.5, 0.11)),
		"smg_bolt": lambda: handling("smg_bolt", (cut("airsoft/assaultriflereload1_0.wav", 1.0, 0.5), 1.0), loud=-18.5),
		# A round pushed into a pipe, and the whole thing knocked shut.
		"pipe_open": lambda: handling("pipe_open", (hit("metalwood/lock_open_01.ogg", 0.0, 0.3), 0.7), (hit("metalwood/metal_hit_03.ogg", length=0.3), 0.6, 0.1)),
		"pipe_load": lambda: handling("pipe_load", (hit("clip/singlebullet1.wav", length=0.16), 1.0), (hit("metalwood/keys_01.ogg", length=0.2), 0.3)),
		"pipe_shut": lambda: handling("pipe_shut", (hit("metalwood/hammer_03.ogg", length=0.2), 0.8), (hit("airsoft/shotguncock_0.wav", length=0.4), 0.7, 0.03), loud=-18.5),
		"shell": lambda: [handling("shell%d" % k, (cut(pack + name, at, 0.62), 1.0))[0] for k, (name, at) in enumerate([("4 Shell Reload.mp3", 1.12), ("4 Shell Reload.mp3", 2.18), ("4 Shell Reload.mp3", 3.23), ("5 Shell Reload.mp3", 4.09)])],
		"pump": lambda: handling("pump", (cut(pack + "Rack.mp3", 0.58, 0.5), 1.0), loud=-17.0),
		"rivets_out": lambda: handling("rivets_out", (hit("metalwood/metal_open_01.ogg", length=0.7), 0.8), (hit("metalwood/keys_06.ogg", length=0.5), 0.4, 0.2)),
		"rivets_in": lambda: handling("rivets_in", (hit("metalwood/metal_falling_02.ogg", length=0.7), 0.6), (hit("metalwood/tools_09.ogg", 0.28, 0.3), 0.8, 0.15)),
		"rivets_shut": lambda: handling("rivets_shut", (pitch(hit("metalwood/metal_slam_01.ogg", length=0.5), 0.9), 1.0), (pitch(cut(pack + "Rack.mp3", 0.58, 0.5), 0.8), 0.5, 0.14), loud=-17.5),
	}


def brass():
	"""An empty case on the floor: a few bounces, each sooner than the last."""
	for k in range(5):
		rng = random("casing", k)
		layers, at, gap = [], 0.0, rng.uniform(0.11, 0.16)
		for bounce in range(5):
			clink = pitch(hit("clinks/clink%s.wav" % ["1_0", "2", "3"][(k + bounce) % 3], length=0.2, fade=0.12), rng.uniform(1.5, 1.9))
			layers += [(high(clink, 2000), 0.5 * 0.6 ** bounce, at), (ring(rng, rng.uniform(4200, 5600), 0.035, (1, 1.52, 2.3)), 0.35 * 0.6 ** bounce, at)]
			at += gap
			gap *= rng.uniform(0.55, 0.75)
		yield ends(room(mix(*layers), rng, 0.12, 0.25, 8000), 0.1), -25.0


def hulls():
	"""A shotgun shell: plastic, with a brass end."""
	for k in range(4):
		rng = random("hull", k)
		layers, at, gap = [], 0.0, rng.uniform(0.12, 0.17)
		for bounce in range(4):
			tock = pitch(hit("metalwood/wood_hit_0%d.ogg" % [6, 1, 4][(k + bounce) % 3], length=0.12), rng.uniform(1.5, 1.9))
			layers += [(band(tock, 700, 7000), 0.6 ** bounce, at), (ring(rng, rng.uniform(2600, 3200), 0.02, (1, 1.52, 2.3)), 0.25 * 0.6 ** bounce, at)]
			at += gap
			gap *= rng.uniform(0.55, 0.75)
		yield ends(room(mix(*layers), rng, 0.12, 0.25, 6000), 0.1), -25.0


# --- Hand to hand ------------------------------------------------------------------------------

def blows(name):
	"""Fists and weapons landing: as CombatSounds had them, with real ones on top."""
	for k in range(5):
		rng = random(name, k)
		fist = pitch(hit(PUNCH[k], length=0.35, fade=0.2), rng.uniform(0.94, 1.06))
		meat = low(pitch(hit(MEAT[k % 2], length=0.35, fade=0.2), rng.uniform(0.8, 1.0)), 4500)
		wet = hit(WET[k], length=0.3)
		if name == "blow_light":
			yield ends(drive(mix((fist, 1.0), (thump(140, 0.035), 0.5), (snap(rng, 1500, 0.002), 0.15)), 1.6), 0.1), -14.5
		elif name == "blow_heavy":
			yield ends(drive(mix((pitch(fist, 0.85), 1.0), (meat, 0.45), (thump(95, 0.06), 0.9)), 2.0), 0.1), -12.0
		elif name == "blow_blade":
			rip = passing(rng, 0.2, 6000, 2200, 0.8, 0.2)
			yield ends(drive(mix((rip, 0.35), (meat, 0.7, 0.01), (wet, 0.8, 0.02), (thump(120, 0.03), 0.4)), 1.8), 0.1), -14.0
		elif name == "blow_blunt":
			pipe = hit(["metalwood/hammer_02.ogg", "metalwood/metal_hit_01.ogg", "breaking/bfh1_metal_hit_06.ogg", "metalwood/hammer_04.ogg", "breaking/bfh1_metal_hit_04.ogg"][k], length=0.3, fade=0.2)
			yield ends(drive(mix((fist, 0.9), (pipe, 0.42), (ring(rng, rng.uniform(620, 760), 0.08), 0.16), (thump(105, 0.055), 0.8)), 1.9), 0.12), -12.5
		else:
			bone = high(hit("splatter/crack1%d.mp3.flac" % (1 + k % 2), [0.5, 0.15, 5.29, 0.87, 1.8][k], 0.2, 0.12, 0.06), 300)
			wood = hit("metalwood/wood_hit_0%d.ogg" % [3, 5, 7, 8, 9][k], length=0.3, fade=0.2)
			yield ends(drive(mix((pitch(fist, 0.8), 1.0), (wood, 0.5), (bone, 0.4, 0.004), (thump(78, 0.08), 1.0)), 2.1), 0.12), -11.5


# --- -----------------------------------------------------------------------------------------------

def random(name, take):
	return np.random.default_rng(zlib.crc32(f"{name}{take}".encode()))


def sounds():
	made = {name: (lambda n=name: near_shots(n)) for name in NEAR}
	made |= {name: (lambda n=name: far_shots(n)) for name in FAR}
	made |= {"shot_rivet": rivet_shots, "crack": cracks, "whizz": whizzes, "ricochet": ricochets,
		"hit_concrete": on_concrete, "hit_metal": on_metal, "hit_sheet": on_sheet, "hit_wood": on_wood, "hit_glass": on_glass, "hit_soft": on_soft,
		"hit_flesh": on_flesh, "hit_head": on_head, "hit_plate": on_plate, "hit_vest": on_vest, "casing": brass, "hull": hulls}
	made |= {name: (lambda n=name: blows(n)) for name in ("blow_light", "blow_heavy", "blow_blade", "blow_blunt", "blow_crush")}
	return made | workings()


def main():
	global SOURCES
	SOURCES = Path(sys.argv[1])
	out = Path(sys.argv[2])
	out.mkdir(parents=True, exist_ok=True)
	only = sys.argv[3:]
	for name, build in sounds().items():
		if only and not any(name.startswith(o) for o in only):
			continue
		takes = list(build())
		for k, (x, loud) in enumerate(takes):
			x = limit(x, loud)
			# Nothing below this is heard; don't ship it.
			heard = np.nonzero(np.abs(x) > 10 ** (-58 / 20))[0]
			x = ends(x[:heard[-1] + 1], 0.02)
			subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
				"-c:a", "libvorbis", "-q:a", "5", str(out / f"{name}_{k + 1}.ogg")], check=True, input=x.astype(np.float32).tobytes())
		print(name, len(takes), "%.2fs" % (len(x) / SR))


if __name__ == "__main__":
	main()

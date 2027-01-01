"""The noises Floor 4's mutants make (NightShift, scripts/world/floor_four).

    scream_1..4    being killed by clean air
    rush_1..4      it's heard you
    listen_1..4    it's stopped, and it's working out where you are
    breath_loop    air through something that used to be lungs, loops
    give_up        and it doesn't know any more
    slap_1..5      a bare hand or foot coming down, and the nails after it
    bones_1..3     joints going where they don't
    gurgle_1..2    the last of it
    drop_1..2      a body letting go, on a hard floor
    far_howl       one of them, floors away
    filter_change  a respirator's filter, out and in
    mask_loop      breathing in a respirator, loops
    choke          without one

The voices start from recordings made at ElevenLabs (elevenlabs.io, sound
effects), kept in tools/audio/recordings/mutants; the rest is synthesised.

    pip install numpy scipy      (and ffmpeg)
    python3 tools/audio/mutant_sounds.py assets/audio/floor_four [name ...]
"""

import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.signal import resample

sys.path.insert(0, str(Path(__file__).parent))
from sewer_sounds import looped, swell  # noqa: E402
from boozer_sounds import write_loop  # noqa: E402
from world_sounds import SR, bandpass, fade_out, highpass, lowpass, noise, place, room, secs, thump, trim, voice, write  # noqa: E402

RNG = np.random.default_rng(77)
TAKES = Path(__file__).parent / "recordings" / "mutants"


def span(length: float) -> np.ndarray:
	return secs(int(length * SR))


def take(called: str, pitch: float = 1.0) -> np.ndarray:
	"""A recording, `pitch` times as high (and as quick)."""
	raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(TAKES / (called + ".mp3")), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
	x = trim(np.frombuffer(raw, "<f4").astype(float), -50.0)
	x = x / np.max(np.abs(x))
	return x if pitch == 1.0 else resample(x, int(len(x) / pitch))


def both(a: np.ndarray, b: np.ndarray, gain: float) -> np.ndarray:
	out = np.zeros(max(len(a), len(b)))
	out[: len(a)] += a
	out[: len(b)] += b * gain
	return out


def scream(k: int) -> np.ndarray:
	# Two voices in the one throat, and neither of them right.
	name = "scream_%d" % (k + 1)
	x = both(take(name, (0.92, 1.04, 0.86, 0.98)[k]), take(name, 0.56), 0.5)
	x = np.tanh(x * 1.7)
	return room(x, 2.4, 0.7, 0.4, 120, 5200)


def rush(k: int) -> np.ndarray:
	name = "shriek_%d" % (k + 1)
	x = both(take(name, (0.9, 0.97, 0.84, 1.03)[k]), take(name, 0.5), 0.55)
	return room(np.tanh(x * 1.9), 1.8, 0.45, 0.35, 140, 5200)


def listen(k: int) -> np.ndarray:
	x = take("croak_%d" % (k + 1), (0.8, 0.88, 0.7, 0.95)[k])
	x = x[: int(2.6 * SR)]
	# It slows, as if it were thinking.
	t = np.linspace(0, 1, int(len(x) * 1.25))
	x = np.interp((t ** 0.8) * (len(x) - 1), np.arange(len(x)), x)
	return room(fade_out(np.tanh(x * 2.2), 0.3), 1.2, 0.3, 0.3, 120, 5000)


def wet(length: float, count: int, lo: float = 260, hi: float = 1100) -> np.ndarray:
	"""Bubbles coming up through something thick."""
	out = np.zeros(int(length * SR))
	for _ in range(count):
		n = RNG.uniform(0.015, 0.06)
		t = span(n)
		f = RNG.uniform(lo, hi)
		place(out, np.sin(2 * np.pi * (f * t + f * 1.4 * t * t / n / 2)) * np.sin(np.pi * t / n) ** 2, RNG.uniform(0, length - 0.07), RNG.uniform(0.2, 1.0))
	return out


def breath(length: float, inwards: bool, count: int) -> np.ndarray:
	t = span(length)
	env = np.sin(np.pi * np.clip(t / length, 0, 1)) ** 1.3
	x = bandpass(noise(length), 380 if inwards else 240, 1900 if inwards else 1200) * env
	x += bandpass(noise(length), 2200, 4200) * env * 0.16
	rattle = take("croak_3", 0.6)
	x[: min(len(x), len(rattle))] += rattle[: len(x)] * env[: len(rattle)] * (0.25 if inwards else 0.6)
	return x * 0.8 + wet(length, count)[: len(x)] * env * 0.35


def breath_loop() -> np.ndarray:
	out = np.zeros(int(7.4 * SR))
	for at, length, inwards in ((0.1, 1.3, True), (1.5, 1.9, False), (3.9, 1.0, True), (5.0, 1.7, False)):
		place(out, breath(length, inwards, 10 if inwards else 26), at)
	return looped(np.tanh(out * 1.4), 0.5)


def give_up() -> np.ndarray:
	out = np.zeros(int(3.0 * SR))
	place(out, breath(2.0, False, 30), 0.0, 0.8)
	x = voice(1.7, [(0, 92), (0.9, 70), (1.7, 48)], [(0, "uh"), (1.7, "oh")], [(0, 0), (0.25, 0.6), (1.7, 0)], 0.6, [(0, 0.6), (1.7, 1.0)], 0.05)
	place(out, x, 0.15, 0.55)
	return room(out, 1.0, 0.3, 0.3, 120, 3000)


def slap(k: int) -> np.ndarray:
	out = np.zeros(int(0.3 * SR))
	t = span(0.07)
	place(out, bandpass(noise(0.07), 500, 3200) * np.exp(-t / 0.011), 0.0, 1.1)
	place(out, thump(0.12, 105 + 12 * k, 0.022), 0.0, 0.9)
	t = span(0.09)
	place(out, bandpass(noise(0.09), 250, 900) * np.exp(-t / 0.03), 0.004, 0.5)
	for n in range(3 + k % 3):
		tick = np.exp(-span(0.02) / 0.0016) * np.sin(2 * np.pi * RNG.uniform(2300, 4600) * span(0.02))
		place(out, tick, 0.012 + n * RNG.uniform(0.008, 0.02), RNG.uniform(0.15, 0.4))
	return room(out, 0.6, 0.16, 0.25, 200, 6000)


def bones(k: int) -> np.ndarray:
	out = np.zeros(int(1.6 * SR))
	at = 0.02
	while at < 1.1:
		n = span(0.03)
		f = RNG.uniform(500, 1900)
		place(out, (np.sin(2 * np.pi * f * n) + 0.8 * np.sign(np.sin(2 * np.pi * f * 1.7 * n))) * np.exp(-n / RNG.uniform(0.002, 0.006)), at, RNG.uniform(0.35, 1.0))
		place(out, thump(0.08, 130, 0.015), at, RNG.uniform(0.2, 0.7))
		at += RNG.exponential(0.075) + (0.28 if RNG.random() < 0.12 else 0.012)
	t = span(1.2)
	place(out, bandpass(noise(1.2), 160, 620) * (0.4 + (np.sin(2 * np.pi * np.cumsum(19 + 11 * np.sin(4 * t)) / SR) > 0)) * np.sin(np.pi * t / 1.2), 0.0, 0.3)
	return room(out, 1.0, 0.25, 0.3, 150, 5000)


def gurgle(k: int) -> np.ndarray:
	out = np.zeros(int(3.6 * SR))
	tail = take("scream_%d" % (k + 1), 0.45)
	tail = lowpass(tail[len(tail) // 2 :], 900)[: int(1.9 * SR)]
	place(out, tail * np.linspace(1, 0, len(tail)) ** 1.5, 0.0, 0.7)
	t = span(3.2)
	place(out, wet(3.2, 90, 180, 760) * np.exp(-t / 1.5), 0.1, 0.5)
	rattle = take("croak_%d" % (k + 2), 0.62)[: int(3.0 * SR)]
	place(out, rattle * np.linspace(1, 0, len(rattle)) ** 1.2, 0.5, 0.9)
	return room(out, 1.4, 0.4, 0.3, 90, 3200)


def drop(k: int) -> np.ndarray:
	out = np.zeros(int(1.2 * SR))
	for at, gain, f in ((0.0, 1.0, 62), (0.13 + 0.05 * k, 0.7, 84), (0.3, 0.35, 120)):
		place(out, thump(0.35, f, 0.06), at, 1.5 * gain)
		t = span(0.12)
		place(out, bandpass(noise(0.12), 300, 2200) * np.exp(-t / 0.02), at, 0.6 * gain)
	return room(out, 1.4, 0.4, 0.4, 60, 3500)


def far_howl() -> np.ndarray:
	x = lowpass(both(take("scream_2", 0.62), take("scream_4", 0.5), 0.7), 900)
	return room(fade_out(x, 1.5), 4.0, 1.4, 0.9, 90, 1000)


def filter_change() -> np.ndarray:
	out = np.zeros(int(1.5 * SR))
	for at in (0.0, 0.14, 0.27):
		t = span(0.11)
		place(out, bandpass(noise(0.11), 900, 3800) * np.sin(np.pi * t / 0.11), at, 0.35)
	place(out, thump(0.1, 210, 0.02), 0.42, 0.9)
	for at in (0.62, 0.76, 0.9):
		t = span(0.12)
		place(out, bandpass(noise(0.12), 700, 3200) * np.sin(np.pi * t / 0.12), at, 0.4)
	click = np.exp(-span(0.03) / 0.003) * np.sin(2 * np.pi * 1500 * span(0.03))
	place(out, click, 1.05, 0.9)
	place(out, thump(0.1, 170, 0.02), 1.05, 0.8)
	return out


def mask_loop() -> np.ndarray:
	out = np.zeros(int(7.0 * SR))
	for at in (0.1, 3.5):
		t = span(1.25)
		env = np.sin(np.pi * t / 1.25) ** 1.2
		place(out, (bandpass(noise(1.25), 700, 1500) + 0.35 * bandpass(noise(1.25), 2400, 5200)) * env, at, 0.7)
		place(out, np.exp(-span(0.02) / 0.002) * bandpass(noise(0.02), 900, 4000), at + 1.33, 1.4)
		t = span(1.5)
		place(out, bandpass(noise(1.5), 180, 720) * np.sin(np.pi * np.sqrt(t / 1.5)) ** 1.1, at + 1.36, 1.3)
	return looped(out, 0.4)


def choke() -> np.ndarray:
	out = np.zeros(int(1.7 * SR))
	for at, gain in ((0.0, 1.0), (0.42, 0.8), (0.75, 0.9)):
		x = voice(0.3, [(0, 150), (0.3, 96)], [(0, "uh"), (0.3, "ae")], [(0, 0), (0.02, 1.0), (0.12, 0.35), (0.3, 0)], 0.9, [(0, 0.7), (0.3, 1.0)], 0.06)
		place(out, x, at, gain)
		t = span(0.16)
		place(out, bandpass(noise(0.16), 500, 2600) * np.exp(-t / 0.035), at, 0.9 * gain)
	return out


MAKES = {"breath_loop": breath_loop, "give_up": give_up, "far_howl": far_howl, "filter_change": filter_change, "mask_loop": mask_loop, "choke": choke}
for made, count in ((scream, 4), (rush, 4), (listen, 4), (slap, 5), (bones, 3), (gurgle, 2), (drop, 2)):
	for number in range(count):
		MAKES["%s_%d" % (made.__name__, number + 1)] = lambda make=made, n=number: make(n)


def main() -> None:
	out = Path(sys.argv[1])
	for name in sys.argv[2:] or MAKES:
		x = highpass(MAKES[name](), 35)
		(write_loop if name.endswith("_loop") else write)(out / (name + ".ogg"), x, 0.9 if name.startswith(("scream", "rush")) else 0.75)
		print(name, "%.1f s" % (len(x) / SR))


if __name__ == "__main__":
	main()

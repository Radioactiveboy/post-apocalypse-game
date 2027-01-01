"""Renders Floor 4's sounds (scripts/world/floor_four): the plant, and the
crew who never stopped working it.

    tap_1..4       a spanner on a pipe, some way off down a hall
    breath_loop    somebody breathing through a welding mask, loops
    listen         it's stopped, and it's working out where you are
    rush           it knows
    give_up        and it doesn't any more
    swing          a big spanner coming round
    knock          three on a steel door, unhurried, from the other side
    bar_drop       the bar going across behind you
    breaker        a breaker the size of a door
    lights_up      a long room's lamps coming on a bank at a time
    hum_loop       the switchroom, live, loops
    fan_crank      the fan shaft being turned by hand
    fan_start      twelve seconds from nothing to all of it
    fan_loop       all of it, loops
    pump_loop      the water side, loops
    phone_ring     an old wall telephone
    phone_voice    what's on it
    hooter         the shift hooter, a long way off
    tannoy         a call point's bell
    dread_loop     what's under everything else, loops
    sting_1..3     something you wish you hadn't seen
    sleepers_loop  a dormitory full of people asleep, loops
    drag           something heavy moved along a floor
    heart          a heartbeat, loops

    pip install numpy scipy
    python3 tools/audio/night_shift_sounds.py assets/audio/floor_four [name ...]
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from boozer_sounds import loop_room, write_loop  # noqa: E402
from sewer_sounds import looped, swell  # noqa: E402
from world_sounds import SR, bandpass, fade_out, formants, highpass, lowpass, noise, place, room, secs, thump, voice, write  # noqa: E402

RNG = np.random.default_rng(410)


def span(length: float) -> np.ndarray:
	return secs(int(length * SR))


def ring(freq: float, length: float, decay: float, partials=((1.0, 1.0), (2.76, 0.6), (5.4, 0.35), (8.93, 0.2))) -> np.ndarray:
	"""A bar or a pipe struck once."""
	t = span(length)
	return sum(np.sin(2 * np.pi * freq * ratio * t + ratio) * gain * np.exp(-t / (decay / ratio ** 0.6)) for ratio, gain in partials)


def tap(take: int) -> np.ndarray:
	out = np.zeros(int(1.4 * SR))
	base = (412.0, 388.0, 455.0, 397.0)[take]
	for at, gain in ((0.0, 1.0), (0.31, 0.7)) if take % 2 else ((0.0, 1.0),):
		place(out, ring(base, 1.0, 0.2), at, 0.5 * gain)
		place(out, bandpass(noise(0.04), 900, 6000) * np.exp(-span(0.04) / 0.006), at, 0.7 * gain)
	return room(out, 2.8, 0.75, 0.9, 200, 3600)


def breath(length: float, inward: bool) -> np.ndarray:
	"""Air dragged through a tin and a throat that's forgotten how."""
	n = int(length * SR)
	env = np.sin(np.pi * np.linspace(0, 1, n) ** (0.7 if inward else 0.5)) ** 1.3
	vowel = "er" if inward else "oh"
	x = formants(highpass(noise(length), 250) * env, [(0, vowel), (length, "uh")], length)
	# A wet catch in it: the flutter of something loose.
	flutter = 0.65 + 0.35 * np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(23, 15, n)) / SR))
	x *= np.where(np.linspace(0, 1, n) > 0.45, flutter, 1.0)
	x += bandpass(x, 480, 900) * 0.8
	return x / np.max(np.abs(x))


def breath_loop() -> np.ndarray:
	out = np.zeros(int(8.4 * SR))
	for at, length, inward, gain in ((0.1, 1.5, True, 0.8), (1.9, 1.7, False, 1.0), (4.2, 1.2, True, 0.7), (5.7, 2.2, False, 0.9)):
		place(out, breath(length, inward), at, gain)
	return loop_room(out, 0.25, 0.05, 0.3, 300, 2600)


def listen() -> np.ndarray:
	"""A breath stopped halfway, a click, and a low rising note like a question."""
	out = np.zeros(int(2.4 * SR))
	place(out, breath(0.5, True)[: int(0.36 * SR)], 0.0, 0.8)
	for k in range(7):
		place(out, bandpass(noise(0.02), 700, 2600) * np.exp(-span(0.02) / 0.003), 0.55 + k * 0.085 + k * k * 0.004, 0.5)
	x = voice(1.1, [(0, 58), (0.6, 64), (1.1, 92)], [(0, "oh"), (1.1, "er")], [(0, 0), (0.25, 0.8), (0.9, 0.7), (1.1, 0)], 0.5, [(0, 0.9), (1.1, 0.5)], 0.04)
	place(out, x, 1.05, 0.55)
	return room(out, 1.2, 0.3, 0.35, 150, 3000)


def rush() -> np.ndarray:
	"""Two throats out of tune with each other, and a pipe screaming."""
	length = 1.7
	t = span(length)
	out = np.zeros(int(2.0 * SR))
	for f, gain in ((1.0, 1.0), (1.47, 0.75), (0.51, 0.9)):
		x = voice(length, [(0, 130 * f), (0.12, 330 * f), (0.8, 290 * f), (length, 120 * f)], [(0, "uh"), (0.15, "ae"), (1.1, "a"), (length, "er")], [(0, 0), (0.05, 1), (1.1, 0.9), (length, 0)], 0.8, [(0, 0.2), (0.7, 0.5), (length, 1.0)], 0.07)
		place(out, x, RNG.uniform(0, 0.03), gain * 0.5)
	screech = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.03 * np.sin(2 * np.pi * r * t))) / SR) for f, r in ((1710, 31), (1830, 27), (2590, 39)))
	place(out, screech * np.exp(-t / 0.5) * np.minimum(t / 0.03, 1), 0.02, 0.1)
	out = np.tanh(out * 2.2)
	return room(out, 1.8, 0.4, 0.45, 180, 4500)


def give_up() -> np.ndarray:
	out = np.zeros(int(2.6 * SR))
	place(out, breath(1.9, False), 0.0, 0.8)
	x = voice(1.5, [(0, 84), (1.5, 52)], [(0, "uh"), (1.5, "oh")], [(0, 0), (0.2, 0.6), (1.5, 0)], 0.6, [(0, 0.5), (1.5, 1.0)], 0.04)
	place(out, x, 0.15, 0.5)
	return room(out, 1.0, 0.3, 0.3, 150, 2800)


def swing() -> np.ndarray:
	t = span(0.5)
	x = bandpass(noise(0.5), 240, 1500) * np.sin(np.pi * t / 0.5) ** 3
	return x


def knock() -> np.ndarray:
	out = np.zeros(int(4.2 * SR))
	for k, at in enumerate((0.0, 0.92, 1.9)):
		place(out, thump(0.5, 74 - k * 2, 0.12), at, 1.3)
		place(out, ring(121 - k * 3, 1.4, 0.35, ((1, 1), (1.72, 0.7), (2.9, 0.4), (4.4, 0.3))), at, 0.4)
		place(out, bandpass(noise(0.05), 200, 1400) * np.exp(-span(0.05) / 0.01), at, 0.5)
	return room(out, 3.0, 0.8, 0.7, 60, 1800)


def bar_drop() -> np.ndarray:
	out = np.zeros(int(2.2 * SR))
	t = span(0.55)
	place(out, bandpass(noise(0.55), 300, 2600) * np.sin(np.pi * t / 0.55) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 34 * t))), 0.0, 0.35)
	for at, gain in ((0.6, 1.0), (0.74, 0.4)):
		place(out, thump(0.5, 62, 0.14), at, 1.6 * gain)
		place(out, ring(196, 1.2, 0.3), at, 0.45 * gain)
	return room(out, 2.6, 0.7, 0.6, 80, 2600)


def breaker() -> np.ndarray:
	out = np.zeros(int(2.4 * SR))
	place(out, ring(260, 0.3, 0.05), 0.0, 0.4)
	place(out, thump(0.7, 48, 0.2), 0.12, 2.4)
	place(out, ring(143, 1.6, 0.4, ((1, 1), (2.3, 0.8), (3.9, 0.5), (7.1, 0.3))), 0.12, 0.55)
	zap = bandpass(noise(0.5), 1800, 9000) * (np.sin(2 * np.pi * 100 * span(0.5)) > 0.2) * np.exp(-span(0.5) / 0.12)
	place(out, zap, 0.14, 0.7)
	return room(out, 3.0, 0.9, 0.6, 50, 4000)


def mains(length: float, base: float = 50.0) -> np.ndarray:
	t = span(length)
	return sum(np.sin(2 * np.pi * base * h * t + h) * gain for h, gain in ((1, 0.5), (2, 1.0), (3, 0.3), (4, 0.55), (6, 0.35), (8, 0.18), (12, 0.1)))


def lights_up() -> np.ndarray:
	out = np.zeros(int(6.0 * SR))
	for k in range(6):
		at = 0.1 + k * 0.72
		place(out, thump(0.4, 66 + k * 3, 0.1), at, 1.3)
		place(out, ring(310 + 22 * k, 0.7, 0.12), at, 0.3)
		for blink in range(3):
			place(out, highpass(noise(0.05), 2500) * np.exp(-span(0.05) / 0.01), at + 0.06 + blink * RNG.uniform(0.05, 0.11), 0.16)
	n = len(out)
	out += mains(6.0)[:n] * np.linspace(0, 0.22, n) * np.minimum((6.0 - secs(n)) / 0.8, 1)
	return room(out, 2.4, 0.7, 0.5, 70, 4500)


def hum_loop() -> np.ndarray:
	length = 8.0
	x = np.tanh(mains(length + 1.0)[: int((length + 1) * SR)] * 0.8) * swell(int((length + 1) * SR), 1.5, 0.15)
	x += bandpass(noise(length + 1.0), 1500, 5200) * 0.05 * swell(len(x), 9.0, 0.8)
	return looped(x, 1.0)


def fan_crank() -> np.ndarray:
	out = np.zeros(int(2.4 * SR))
	t = span(1.7)
	jerks = np.sin(2 * np.pi * np.cumsum(26 + 9 * np.sin(3.3 * t)) / SR) > 0.3
	groan = np.sin(2 * np.pi * np.cumsum(118 + 26 * np.sin(2.1 * t)) / SR) + 0.5 * np.sin(2 * np.pi * np.cumsum(331 + 70 * np.sin(2.1 * t)) / SR)
	place(out, groan * (0.3 + jerks) * np.sin(np.pi * t / 1.7) ** 0.5, 0.0, 0.5)
	place(out, bandpass(noise(1.7), 300, 2400) * jerks * np.sin(np.pi * t / 1.7), 0.0, 0.35)
	place(out, thump(0.5, 50, 0.18), 1.72, 1.8)
	return room(out, 3.0, 0.9, 0.6, 60, 2600)


def fan(length: float, speed: np.ndarray, level: np.ndarray) -> np.ndarray:
	"""Blades past a strut: `speed` in blades a second, over `length`."""
	phase = np.cumsum(speed) / SR
	chop = (0.5 + 0.5 * np.cos(2 * np.pi * phase)) ** 3
	x = lowpass(noise(length), 420)[: len(phase)] * (0.35 + chop) * 2.4
	x += bandpass(noise(length), 500, 2600)[: len(phase)] * (0.2 + 0.5 * chop) * 0.5 * level
	x += np.sin(2 * np.pi * phase * 4) * 0.25 + np.sin(2 * np.pi * phase * 7.02) * 0.12
	x += np.sin(2 * np.pi * phase * 2) * 0.3
	return np.tanh(x * 0.9) * level


def fan_start() -> np.ndarray:
	length = 12.0
	t = span(length)
	level = np.clip((t / length) ** 1.5, 0, 1)
	x = fan(length, 0.7 + 12.8 * (t / length) ** 1.4, level)
	place(x, breaker()[: int(2.5 * SR)], 0.0, 0.5)
	# Everything that had settled on the blades.
	for _ in range(40):
		at = RNG.uniform(0.5, 7)
		place(x, ring(RNG.uniform(180, 700), 0.4, 0.08), at, RNG.uniform(0.02, 0.1))
	return x


def fan_loop() -> np.ndarray:
	n = int(9.0 * SR)
	return looped(fan(9.0, np.full(n, 13.5), np.ones(n)), 1.0)


def pump_loop() -> np.ndarray:
	out = np.zeros(int(6.4 * SR))
	for k in range(8):
		at = k * 0.8
		place(out, thump(0.5, 46, 0.15), at, 1.5)
		place(out, thump(0.3, 72, 0.08), at + 0.4, 0.8)
		place(out, bandpass(noise(0.45), 260, 1500) * np.sin(np.pi * span(0.45) / 0.45) ** 2, at + 0.18, 0.28)
		place(out, ring(228, 0.5, 0.07), at + 0.4, 0.1)
	return loop_room(out, 1.0, 0.25, 0.4, 60, 2500)


def phone_ring() -> np.ndarray:
	out = np.zeros(int(3.4 * SR))
	for start in (0.0, 1.0):
		for k in range(15):
			place(out, ring(1290 if k % 2 else 1480, 0.5, 0.16, ((1, 1), (2.4, 0.5), (4.1, 0.25))), start + k * 0.045, 0.3)
	return room(out, 2.2, 0.55, 0.5, 300, 5000)


def phone_voice() -> np.ndarray:
	"""Someone counting people in, a long time ago, and then somebody now."""
	out = np.zeros(int(9.5 * SR))
	at = 0.5
	for k in range(13):
		length = RNG.uniform(0.14, 0.3)
		f = RNG.uniform(96, 122)
		x = voice(length, [(0, f * 1.1), (length, f * 0.9)], [(0, str(RNG.choice(["a", "oh", "er", "uh"]))), (length, str(RNG.choice(["ae", "oh", "uh"])))], [(0, 0), (0.03, 1), (length * 0.7, 0.7), (length, 0)], 0.5)
		place(out, x, at, 0.5)
		at += length + RNG.choice([0.05, 0.09, 0.4], p=[0.5, 0.35, 0.15])
	place(out, breath(1.6, True), 6.0, 0.5)
	place(out, breath(1.5, False), 7.7, 0.6)
	out += noise(9.5) * 0.02 * swell(len(out), 6.0, 0.9)
	out = bandpass(np.tanh(out * 2.2), 380, 2700, 3)
	place(out, bandpass(noise(0.05), 600, 3000), 9.3, 0.8)
	return out


def hooter() -> np.ndarray:
	length = 5.0
	t = span(length)
	glide = np.interp(t, (0, 0.5, 4.2, 5.0), (0.72, 1.0, 1.0, 0.55))
	x = sum(np.tanh(2.5 * np.sin(2 * np.pi * np.cumsum(f * glide * (1 + 0.004 * np.sin(2 * np.pi * 5.1 * t))) / SR)) for f in (146.0, 155.5, 73.4))
	x *= np.interp(t, (0, 0.35, 4.2, 5.0), (0, 1, 0.9, 0))
	return lowpass(room(lowpass(x, 1500), 4.5, 1.4, 1.4, 90, 1300), 1700)


def tannoy() -> np.ndarray:
	out = np.zeros(int(4.0 * SR))
	for k in range(26):
		place(out, ring(830, 0.35, 0.1, ((1, 1), (2.1, 0.7), (3.3, 0.5))), 0.05 + k * 0.105, 0.35)
	out += bandpass(noise(4.0), 900, 4000) * 0.03
	return room(bandpass(np.tanh(out * 1.6), 420, 4200), 2.0, 0.6, 0.5, 300, 4000)


def dread_loop() -> np.ndarray:
	length = 26.0
	n = int(length * SR)
	t = secs(n)
	x = np.zeros(n)
	for f, rate, gain in ((36.7, 0.05, 1.0), (38.9, 0.08, 0.8), (55.3, 0.06, 0.45), (73.6, 0.11, 0.25), (103.9, 0.07, 0.13), (110.2, 0.09, 0.12)):
		x += np.sin(2 * np.pi * f * t + RNG.uniform(0, 6)) * gain * (0.55 + 0.45 * np.sin(2 * np.pi * rate * t + RNG.uniform(0, 6)))
	x += lowpass(noise(length), 130) * 2.2 * swell(n, 0.4, 0.6)
	# Bowed metal, far off: it comes and goes and never lands on a note.
	for start, f in ((3.0, 311.0), (11.0, 329.0), (18.5, 294.0)):
		m = int(5.5 * SR)
		tt = secs(m)
		bow = sum(np.sin(2 * np.pi * np.cumsum(f * r * (1 + 0.012 * np.sin(2 * np.pi * 0.31 * tt + r))) / SR) / r for r in (1.0, 1.503, 2.76))
		place(x, bow * np.sin(np.pi * tt / 5.5) ** 2 * (0.7 + 0.3 * lowpass(noise(5.5), 9) / 0.02 * 0.02), start, 0.09)
	return looped(x, 3.0)


def sting(take: int) -> np.ndarray:
	"""A handful of strings, each a quarter tone off the next, all at once."""
	length = (2.6, 1.8, 3.4)[take]
	t = span(length)
	root = (466.0, 622.0, 349.0)[take]
	x = np.zeros(len(t))
	for k in range(7):
		f = root * 2 ** (k * 0.5 / 12 * (1 + 0.3 * take)) * (1 if k % 3 else 2)
		glide = 1 + (0.06 if take != 1 else -0.08) * (t / length) ** 2
		phase = np.cumsum(f * glide * (1 + 0.006 * np.sin(2 * np.pi * RNG.uniform(6, 8) * t))) / SR
		x += (2 * (phase % 1) - 1) * RNG.uniform(0.5, 1)
	x = bandpass(x, 300, 5200) * np.exp(-t / (length * 0.4)) * np.minimum(t / 0.006, 1)
	out = np.zeros(len(t) + SR)
	place(out, x, 0.0, 0.3)
	place(out, thump(1.2, 41, 0.45), 0.0, 2.6)
	return room(out, 3.0, 0.9, 0.5, 90, 5000)


def sleepers_loop() -> np.ndarray:
	length = 15.0
	out = np.zeros(int(length * SR))
	from boozer_sounds import add_wrapped
	for sleeper in range(8):
		period = RNG.choice([3.0, 3.75, 5.0])
		at = RNG.uniform(0, period)
		far = RNG.uniform(0.15, 0.6)
		for k in range(int(length / period)):
			add_wrapped(out, breath(period * 0.36, True), at + k * period, far * 0.5)
			add_wrapped(out, breath(period * 0.42, False), at + k * period + period * 0.42, far)
	return loop_room(lowpass(out, 1900), 0.8, 0.2, 0.4, 200, 1900)


def drag() -> np.ndarray:
	length = 2.6
	t = span(length)
	env = np.interp(t, (0, 0.2, 1.0, 1.15, 1.3, 2.4, 2.6), (0, 1, 0.9, 0.05, 1, 0.8, 0))
	x = bandpass(noise(length), 110, 900) * env * (0.7 + 0.3 * swell(len(t), 20, 0.9))
	x += bandpass(noise(length), 1400, 3000) * env * 0.12
	place(x, thump(0.4, 60, 0.1), 2.3, 0.8)
	return room(x, 1.8, 0.5, 0.5, 80, 2200)


def heart() -> np.ndarray:
	out = np.zeros(int(1.7 * SR))
	for at, gain in ((0.0, 1.0), (0.28, 0.7), (0.85, 1.0), (1.13, 0.7)):
		place(out, thump(0.3, 47, 0.07), at, gain)
	return lowpass(out, 190)


LOOPS = {"breath_loop": (breath_loop, 0.7), "hum_loop": (hum_loop, 0.7), "fan_loop": (fan_loop, 0.85), "pump_loop": (pump_loop, 0.8), "dread_loop": (dread_loop, 0.85), "sleepers_loop": (sleepers_loop, 0.7), "heart": (heart, 0.85)}
SHOTS = {
	"listen": (listen, 0.8), "rush": (rush, 0.92), "give_up": (give_up, 0.7), "swing": (swing, 0.7), "knock": (knock, 0.9), "bar_drop": (bar_drop, 0.9),
	"breaker": (breaker, 0.92), "lights_up": (lights_up, 0.9), "fan_crank": (fan_crank, 0.85), "fan_start": (fan_start, 0.9), "phone_ring": (phone_ring, 0.8),
	"phone_voice": (phone_voice, 0.75), "hooter": (hooter, 0.85), "tannoy": (tannoy, 0.8), "drag": (drag, 0.8),
}
SHOTS.update({f"tap_{k + 1}": (lambda k=k: tap(k), 0.7) for k in range(4)})
SHOTS.update({f"sting_{k + 1}": (lambda k=k: sting(k), 0.9) for k in range(3)})


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	wanted = sys.argv[2:] or [*LOOPS, *SHOTS]
	for name in wanted:
		made, peak = (LOOPS.get(name) or SHOTS.get(name))
		(write_loop if name in LOOPS else write)(out / f"{name}.ogg", made(), peak)


if __name__ == "__main__":
	main()

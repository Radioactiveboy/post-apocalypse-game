"""Renders the Kawaraban's sounds (scripts/news) to Ogg Vorbis files. (The
newsreel's words are news_reel.py's.)

    core_loop      Granny: fans, transformers, two tape drums winding on in
                   fits, and her relays talking to themselves (loops)
    tile_on        the tile waking up; tile_off, going back in your pocket
    tile_page_1..3 going from one page to another on it
    tile_pay       two Kin in the slot, and the edition coming down

    pip install numpy scipy
    python3 tools/audio/news_sounds.py assets/audio/news
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from boozer_sounds import add_wrapped, loop_room, ring, write_loop  # noqa: E402
from world_sounds import SR, bandpass, highpass, lowpass, noise, place, room, secs, write  # noqa: E402

RNG = np.random.default_rng(4118)


def swell(length: float, power: float = 1.0) -> np.ndarray:
	return np.sin(np.pi * np.linspace(0, 1, int(length * SR))) ** power


def tick(freq: float, decay: float) -> np.ndarray:
	return ring([freq, freq * 1.73, freq * 2.9], [decay, decay * 0.6, decay * 0.3], [1.0, 0.5, 0.3], decay * 6)


def blip(freq: float, length: float, to: float | None = None) -> np.ndarray:
	"""A cheap square-wave voice, with its corners off."""
	n = int(length * SR)
	f = np.linspace(freq, to or freq, n)
	x = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) + 0.4 * np.sin(4 * np.pi * np.cumsum(f) / SR)
	return lowpass(x, 3800.0) * np.minimum(1, secs(n) / 0.004) * np.exp(-secs(n) / (length * 0.45))


def core_loop(length: float = 16.0) -> np.ndarray:
	n = int(length * SR)
	t = secs(n)
	out = np.zeros(n)
	# Mains and fans: whole cycles, so it joins up.
	for freq, gain in ((50, 0.16), (100, 0.13), (150, 0.05), (212.5, 0.035), (425, 0.02)):
		out += gain * np.sin(2 * np.pi * freq * t) * (1 + 0.15 * np.sin(2 * np.pi * t * 3 / length))
	air = np.fft.rfft(RNG.standard_normal(n))
	f = np.fft.rfftfreq(n, 1 / SR)
	air *= np.exp(-((np.log(f + 1) - np.log(420)) / 0.9) ** 2)
	air = np.fft.irfft(air, n)
	out += 0.11 * air / np.std(air) * 0.5
	# The drums: a whirr that winds up and lets go, five times round.
	for k in range(5):
		run = 1.5
		m = int(run * SR)
		f0 = 240 + 170 * np.sin(np.pi * np.linspace(0, 1, m)) ** 0.7
		whirr = np.sin(2 * np.pi * np.cumsum(f0) / SR) + 0.5 * np.sin(4.02 * np.pi * np.cumsum(f0) / SR)
		add_wrapped(out, whirr * swell(run, 1.2), k * length / 5 + 0.4, 0.05)
		add_wrapped(out, tick(520, 0.03), k * length / 5 + 0.38, 0.3)
		add_wrapped(out, tick(430, 0.04), k * length / 5 + 1.92, 0.34)
	# Relays, in bursts, as if somebody were being told something.
	for _ in range(9):
		at = RNG.uniform(0, length)
		for k in range(int(RNG.integers(3, 11))):
			add_wrapped(out, tick(RNG.choice([1500, 1900, 2400]), 0.006), at + k * 0.07, RNG.uniform(0.05, 0.16))
	return loop_room(out, 0.5, 0.13, 0.18, 120.0, 5000.0)


def tile_on() -> np.ndarray:
	out = np.zeros(int(0.9 * SR))
	place(out, tick(900, 0.012), 0.0, 0.5)
	place(out, highpass(noise(0.25), 3000.0) * swell(0.25, 2.0), 0.02, 0.05)
	for k, f in enumerate((587.3, 698.5, 880.0)):
		place(out, blip(f, 0.16), 0.1 + k * 0.075, 0.2)
	return room(out, 0.25, 0.06, 0.12, 300.0, 6000.0)


def tile_off() -> np.ndarray:
	out = np.zeros(int(0.6 * SR))
	place(out, blip(700.0, 0.16, 260.0), 0.0, 0.2)
	place(out, tick(700, 0.012), 0.13, 0.45)
	return room(out, 0.25, 0.06, 0.12, 300.0, 6000.0)


def tile_page(take: int) -> np.ndarray:
	out = np.zeros(int(0.35 * SR))
	place(out, tick((1300, 1450, 1200)[take], 0.008), 0.0, 0.4)
	place(out, blip((740.0, 830.6, 659.3)[take], 0.07), 0.012, 0.16)
	place(out, bandpass(noise(0.05), 2500.0, 7000.0) * swell(0.05), 0.02, 0.08)
	return room(out, 0.2, 0.05, 0.1, 300.0, 6000.0)


def tile_pay() -> np.ndarray:
	out = np.zeros(int(2.0 * SR))
	for at in (0.0, 0.24):
		# A coin on the lip, down the chute, and home.
		place(out, ring([3150, 4720, 6900], [0.09, 0.06, 0.03], [1.0, 0.7, 0.4], 0.35), at, 0.35)
		for k in range(4):
			place(out, tick(2300 - k * 260, 0.012), at + 0.06 + k * 0.032, 0.2)
		place(out, tick(420, 0.03), at + 0.2, 0.45)
	# Then the news, a line at a time.
	for k in range(14):
		place(out, blip(float(RNG.choice([1046.5, 1174.7, 1396.9, 880.0])), 0.035), 0.62 + k * 0.042, 0.1)
	place(out, blip(880.0, 0.2), 1.26, 0.2)
	place(out, blip(1174.7, 0.35), 1.36, 0.22)
	return room(out, 0.3, 0.07, 0.14, 300.0, 6500.0)


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	write_loop(out / "core_loop.ogg", core_loop(), 0.7)
	write(out / "tile_on.ogg", tile_on(), 0.6)
	write(out / "tile_off.ogg", tile_off(), 0.5)
	write(out / "tile_pay.ogg", tile_pay(), 0.7)
	for k in range(3):
		write(out / f"tile_page_{k + 1}.ogg", tile_page(k), 0.5)


if __name__ == "__main__":
	main()

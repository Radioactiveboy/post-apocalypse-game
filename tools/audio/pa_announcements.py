"""Renders the megablock's public address announcements to Ogg Vorbis files.

Each line is spoken by an offline neural text-to-speech voice (Piper, with
the LibriTTS model), then run through a channel vocoder and blended back
with the dry voice so it sounds part machine but stays clear. After that
it goes through a cheap, overdriven tannoy and the echo of a huge concrete
shaft, with a chime before it, a key click and a little mains hum.

    pip install numpy scipy piper-tts
    curl -LO https://github.com/rhasspy/piper/releases/download/v0.0.2/voice-en-us-libritts-high.tar.gz
    tar xzf voice-en-us-libritts-high.tar.gz
    python3 tools/audio/pa_announcements.py en-us-libritts-high.onnx assets/audio/pa
    # or only the event announcements (EVENT_LINES), leaving the rest as is:
    python3 tools/audio/pa_announcements.py en-us-libritts-high.onnx assets/audio/pa --events
    # or only the clips named:
    python3 tools/audio/pa_announcements.py en-us-libritts-high.onnx assets/audio/pa pa_19 pa_lockpick_1

The LibriTTS voices are trained on LibriTTS (CC BY 4.0, Zen et al. 2019,
from LibriVox recordings). Edit LINES and re-run to change what's said;
the game picks up pa_*.ogg by the count in scripts/audio/pa_system.gd.
"""

import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
try:
	from piper_tts import PiperVoice, SynthesisConfig
except ImportError:  # piper-tts before 1.9
	from piper import PiperVoice, SynthesisConfig
from scipy import signal

SR = 44100
RNG = np.random.default_rng(14)

# LibriTTS speakers: a low, flat man and a brisk woman.
MAN = {"speaker": 414, "carrier": 92.0}
WOMAN = {"speaker": 207, "carrier": 180.0}
# A bright, sing-song woman for the cheerful corporate slogans.
PERKY = {"speaker": 513, "carrier": 220.0}

# (voice, text[, flags...]). Text can also be a list of segments, each
# (text, semitones up, pause after, stretch, gain[, options]), for a delivery the TTS
# won't give on its own. Flags: "cut" (pulled mid-word), "jingle" (a
# cheery arpeggio instead of the chime), "siren" (the curfew klaxon instead
# of the chime). Happy Heights' PA still runs the corp's old recordings on a
# loop, long after Dagbore pulled its people out, so most of it is out of
# date, a bit threatening, or both.
LINES = [
	(WOMAN, "Attention, residents of Happy Heights. Obedience is safety. Safety is prosperity. Glory to House Takahashi."),
	(MAN, "Dagbore Industries thanks you for your labour. Shift change in ten minutes. Report to your assigned shaft."),
	(WOMAN, "Notice. The main transit gate is sealed by order of Sector Fourteen security. Do not approach the blast doors."),
	(MAN, "Hab lifts are temporarily out of service. Dagbore Industries apologises for any inconvenience."),
	(WOMAN, "Curfew is now in effect in Zone I twenty-two. Residents found on the concourse after curfew will be detained."),
	(MAN, "Report all gang activity to your nearest Dagbore security officer. Loyalty is rewarded."),
	(WOMAN, "Water rationing is in effect. Do not drink from the atrium fountain."),
	(MAN, "Air quality warning. Toxic fog is rising in the lower levels. Seal your hab and await the all clear."),
	(WOMAN, "Hungry? Synth Noodle. Real taste, straight from the vat. Now at the atrium stall."),
	(MAN, "Under the mandate of His Imperial Majesty, all residents will obey the lawful instructions of corporate security."),
	(WOMAN, "This is a test of the emergency broadcast system. This is only a test. Remain calm."),
	(MAN, "Kronos is a controlled substance. Possession of Kronos is punishable by labour."),
	(WOMAN, "Medicae hours are suspended until further notice. Injured workers should return to work."),
	(MAN, "Remember. Dagbore built this block for you. Be grateful."),
	(WOMAN, "Reminder. Gatherings of more than five residents are prohibited. Disperse and return to your hab."),
	(MAN, "The Mag Rail lines are protected by the Justicar, by the will of the Crown Prince. Trespassers will not be warned."),
	(WOMAN, "The law sees you. The law protects you. Obey, and you have nothing to fear."),
	(MAN, "Do not obstruct the Justicar. Do not address the Justicar. Kneel when the Justicar pass."),
	# Cut off mid-sentence by a burst of static, as if someone pulled the line.
	(WOMAN, "Ration rewards are available to citizens providing information on gang activity. Please report to", "cut"),
	# Sarcastically chirpy: "Happy Heights. A happy home for a... GRATEFUL WORKFORCE"
	(PERKY, [
		("Happy Heights!", 3.0, 0.3, 1.0, 1.0),
		("A happy home for a", 2.0, 0.55, 1.1, 1.0),
		# Then the flat man cuts in, slow and heavy.
		("Grateful workforce.", 0.0, 0.0, 1.4, 1.2, {"voice": MAN, "robot": 0.6}),
	], "jingle"),
]

# Announcements the game plays when something happens, not in the rotation:
# pa_<event>_N.ogg, one picked at random (see PaSystem.EVENTS).
EVENT_LINES = {
	"recyclers": [
		(MAN, "Attention. A Recycler Crew is operating in your area. Do not interfere. Interference may incur a Justicar incursion."),
		(WOMAN, "Recycler Crew on duty. Stand clear of the crew and their cart. Interference with a sanctioned work crew may incur a Justicar incursion."),
	],
	"lockpick": [
		(MAN, "Tampering with Dagbore property is a recyclable offence."),
		(WOMAN, "Reminder. Tampering with Dagbore property is a recyclable offence."),
	],
	# The day and night shifts (HiveClock): half an hour's warning, the
	# curfew itself behind a klaxon, and the morning all clear.
	"curfew_warning": [
		(WOMAN, "Attention. Curfew begins in thirty minutes. Traders will close their shutters. Residents will return to their habs."),
	],
	"curfew": [
		(MAN, "Curfew is now in effect. All trade is suspended. Residents found on the concourse after curfew will be detained.", "siren"),
		(WOMAN, "Curfew. Curfew. Shutters down. Return to your hab. Dagbore security accepts no responsibility for residents outside after curfew.", "siren"),
	],
	"curfew_end": [
		(WOMAN, "Good morning, Happy Heights. Curfew is lifted. Trade may resume. Report to your assigned shaft."),
		(MAN, "Curfew has ended. Dagbore Industries wishes you a productive shift."),
	],
	# Random events in the atrium (scripts/events): the lights about to go,
	# the lights back, and a crowd that's got too big.
	"blackout": [
		(WOMAN, "Attention. Power to Happy Heights will be withdrawn in ten seconds. Remain where you are. Dagbore Industries accepts no liability for the dark."),
		(MAN, "Warning. Grid demand exceeds your allocation. Lighting will now be suspended. Stay calm. Stay still."),
	],
	"blackout_end": [
		(WOMAN, "Power has been restored. The cost will be deducted from your wages."),
		(MAN, "Lighting has resumed. Residents still present may return to work."),
	],
	"gathering": [
		(WOMAN, "Unlicensed gathering detected in the atrium. More than five residents constitute a riot. Disperse."),
	],
	# Drax Industries let in by the transit gate (DraxVisit).
	"visitors": [
		(WOMAN, "Attention. A party from Drax Industries is arriving, by Transit Gate Fourteen South. Hive dwellers will steer clear of their party, to avoid repercussions."),
		(MAN, "Notice. Drax Industries has arrived. Hive dwellers are to steer clear of their party. Do not approach them. Do not speak to them. There will be repercussions."),
	],
	# The lift hall, for as long as the lifts are out (LiftCommotion).
	"lifts": [
		(MAN, "Attention, residents. Hab lifts one, two and three are out of service, due to a technical failure in the systems on Floor Four. Engineers have been informed."),
		(WOMAN, "Notice. The hab lifts remain out of service. Floor Four is not responding. This is a technical matter. Residents are reminded that stairs exist."),
	],
}

# --- Helpers --------------------------------------------------------------

def bandpass(x: np.ndarray, lo: float, hi: float, order: int = 2) -> np.ndarray:
	sos = signal.butter(order, [lo, min(hi, SR * 0.45)], "bandpass", fs=SR, output="sos")
	return signal.sosfilt(sos, x)


def lowpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
	return signal.sosfilt(signal.butter(order, cutoff, "lowpass", fs=SR, output="sos"), x)


def place(target: np.ndarray, x: np.ndarray, start: float, gain: float = 1.0) -> None:
	i = int(start * SR)
	end = min(len(target), i + len(x))
	target[i:end] += x[:end - i] * gain


def normalise(x: np.ndarray, peak: float = 0.8) -> np.ndarray:
	return x * (peak / max(1e-9, float(np.max(np.abs(x)))))


def write(path: Path, x: np.ndarray, peak: float = 0.85) -> None:
	pcm = (normalise(x, peak) * 32767).astype(np.int16)
	with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
		with wave.open(tmp.name, "wb") as w:
			w.setnchannels(1)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes(pcm.tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
			"-c:a", "libvorbis", "-q:a", "4", str(path)], check=True)


# --- Voice ----------------------------------------------------------------

def speak(tts: PiperVoice, voice: dict, text: str | list) -> np.ndarray:
	"""The line from the TTS, slowed a touch like a recorded announcement."""
	if isinstance(text, list):
		return speak_segments(tts, voice, text)
	config = SynthesisConfig(speaker_id=voice["speaker"], length_scale=1.2, noise_scale=0.5)
	audio = np.concatenate([c.audio_float_array for c in tts.synthesize(text, config)])
	return signal.resample_poly(audio, SR, tts.config.sample_rate)


def speak_segments(tts: PiperVoice, voice: dict, segments: list) -> np.ndarray:
	"""Each segment spoken separately, pitched up by its semitones (synthesised
	that much slower, then sped up, so its length holds), stretched, made
	louder or softer, and followed by its pause. Options: "voice", another
	voice to speak it; "robot", how much of it to vocode (0-1) on top of the
	usual blend."""
	parts = []
	for text, semitones, pause, stretch, gain, *other in segments:
		options: dict = other[0] if other else {}
		seg_voice: dict = options.get("voice", voice)
		speaker = seg_voice["speaker"]
		ratio = 2.0 ** (semitones / 12.0)
		config = SynthesisConfig(speaker_id=speaker, length_scale=1.05 * stretch * ratio,
			noise_scale=0.8, noise_w_scale=1.0)
		audio = np.concatenate([c.audio_float_array for c in tts.synthesize(text, config)])
		audio = signal.resample(audio, int(len(audio) * SR / tts.config.sample_rate / ratio))
		loud = np.nonzero(np.abs(audio) > 0.02 * np.max(np.abs(audio)))[0]
		audio = audio[max(0, loud[0] - 200):loud[-1] + 200]
		robot = float(options.get("robot", 0.0))
		if robot > 0.0:
			audio = normalise(audio, 1.0)
			audio = robot * normalise(vocode(audio, seg_voice["carrier"]), 1.0) + (1.0 - robot) * audio
		parts += [normalise(audio, gain), np.zeros(int(pause * SR))]
	return np.concatenate(parts)


def carrier(n: int, f0: float) -> np.ndarray:
	"""A buzzy, almost-monotone sawtooth with a slow wobble, plus hiss for
	the sibilants."""
	t = np.arange(n) / SR
	f = f0 * (1.0 + 0.012 * np.sin(2 * np.pi * 0.37 * t))
	phase = np.cumsum(f) / SR
	saw = 2.0 * (phase % 1.0) - 1.0
	return saw + 0.25 * RNG.standard_normal(n)


def vocode(x: np.ndarray, f0: float, bands: int = 22) -> np.ndarray:
	"""A channel vocoder: the speech's band envelopes imposed on the carrier."""
	c = carrier(len(x), f0)
	edges = np.geomspace(110.0, 7500.0, bands + 1)
	out = np.zeros_like(x)
	env_lp = signal.butter(2, 45.0, "lowpass", fs=SR, output="sos")
	for lo, hi in zip(edges[:-1], edges[1:]):
		env = signal.sosfilt(env_lp, np.abs(bandpass(x, lo, hi, 3)))
		band = bandpass(c, lo, hi, 3)
		band /= np.sqrt(np.mean(band ** 2)) + 1e-9
		out += band * env
	return out


def level(x: np.ndarray, amount: float = 0.3) -> np.ndarray:
	"""A slow compressor: lifts the quiet words so none get lost under the
	hive's noise."""
	env = np.sqrt(np.maximum(lowpass(x ** 2, 6.0, 2), 0.0))
	env /= np.max(env) + 1e-9
	gain = np.clip(np.maximum(env, 0.2) ** -amount, 1.0, 3.0)
	return x * gain


# --- Tannoy and shaft -----------------------------------------------------

def chime() -> np.ndarray:
	"""Two rising notes, the 'ding-dong' before an announcement."""
	out = np.zeros(int(1.3 * SR))
	for start, f in [(0.0, 523.3), (0.42, 784.0)]:
		t = np.arange(int(0.9 * SR)) / SR
		tone = (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(4 * np.pi * f * t) + 0.08 * np.sin(6 * np.pi * f * t))
		place(out, tone * np.exp(-t * 4.0), start, 0.5)
	return out


def jingle() -> np.ndarray:
	"""A bright, too-cheerful rising arpeggio for the slogans."""
	out = np.zeros(int(1.6 * SR))
	for start, f, length in [(0.0, 523.3, 0.5), (0.14, 659.3, 0.5), (0.28, 784.0, 0.5), (0.42, 1046.5, 1.1)]:
		t = np.arange(int(length * SR)) / SR
		tone = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) + 0.12 * np.sin(6 * np.pi * f * t)
		place(out, tone * np.exp(-t * 5.0), start, 0.45)
	return out


def siren() -> np.ndarray:
	"""The curfew klaxon: a rough two-tone wail, rising and falling twice,
	from a buzzy horn rather than a clean tone."""
	length = 3.2
	t = np.arange(int(length * SR)) / SR
	# Two slow sweeps between a low and a high pitch.
	f = 380.0 + 240.0 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 1.6))
	phase = np.cumsum(f) / SR
	saw = 2.0 * (phase % 1.0) - 1.0
	square = np.sign(np.sin(2 * np.pi * phase * 1.005))
	tone = 0.6 * saw + 0.4 * square
	env = np.minimum(1.0, t / 0.15) * np.minimum(1.0, (length - t) / 0.4)
	return lowpass(tone, 3500.0) * env


def key_click() -> np.ndarray:
	n = int(0.05 * SR)
	return RNG.standard_normal(n) * np.exp(-np.arange(n) / (0.006 * SR))


def tannoy(x: np.ndarray) -> np.ndarray:
	"""A small, overdriven horn speaker: thin, mid-heavy and a bit crunchy."""
	x = bandpass(x, 260.0, 5000.0, 3)
	x = np.tanh(normalise(x, 1.0) * 1.3)
	# A horn resonance around 2 kHz, where the consonants live.
	b, a = signal.iirpeak(2000.0, 1.8, fs=SR)
	x = x + 0.35 * signal.lfilter(b, a, x)
	return bandpass(x, 240.0, 5500.0, 2)


def shaft(x: np.ndarray) -> np.ndarray:
	"""The same speech from speakers on other floors, arriving late, and the
	shaft's long concrete tail."""
	tail = 3.5
	out = np.zeros(len(x) + int(tail * SR))
	out[:len(x)] += x
	for delay, gain, cutoff in [(0.13, 0.12, 3000.0), (0.29, 0.07, 2200.0), (0.52, 0.04, 1600.0)]:
		place(out, lowpass(x, cutoff), delay, gain)
	n = int(tail * SR)
	ir = RNG.standard_normal(n) * np.exp(-np.arange(n) / (0.6 * SR))
	ir = bandpass(ir, 200.0, 2500.0, 2)
	ir /= np.sqrt(np.sum(ir ** 2))
	place(out, signal.fftconvolve(x, ir), 0.0, 0.22)
	return out


def static_burst(length: float) -> np.ndarray:
	"""The line being pulled: a loud crackle that stutters and drops out."""
	n = int(length * SR)
	t = np.arange(n) / SR
	hiss = RNG.standard_normal(n)
	# Chopped into random bursts, getting sparser towards the end.
	gate = (RNG.random(n // 400 + 1) < np.linspace(0.9, 0.25, n // 400 + 1)).repeat(400)[:n]
	gate = lowpass(gate.astype(float), 300.0, 1)
	squeal = 0.4 * np.sin(2 * np.pi * (900.0 + 500.0 * t) * t)
	return (hiss + squeal) * gate * np.exp(-t / (length * 0.8))


def announcement(tts: PiperVoice, voice: dict, text: str | list, flags: tuple = ()) -> np.ndarray:
	return broadcast(speak(tts, voice, text), voice, "cut" in flags, "jingle" in flags, "siren" in flags)


def broadcast(dry: np.ndarray, voice: dict, cut: bool = False, cheery: bool = False, klaxon: bool = False) -> np.ndarray:
	"""The spoken line as it comes over the PA: chime, vocoder, tannoy, shaft.
	`cut` chops the end of the last word and drowns it in static, with no
	click to close the mic."""
	dry = normalise(dry, 1.0)
	if cut:
		end = int(np.nonzero(np.abs(dry) > 0.05)[0][-1])
		dry = dry[:max(0, end - int(0.07 * SR))]
	robot = normalise(vocode(dry, voice["carrier"]), 1.0)
	speech = level(0.22 * robot + 0.9 * dry)

	lead = 3.8 if klaxon else 1.5
	n = int((lead + 0.15) * SR) + len(speech) + int(0.4 * SR)
	mix = np.zeros(n)
	if klaxon:
		place(mix, siren(), 0.0, 0.22)
	else:
		place(mix, jingle() if cheery else chime(), 0.0, 0.6)
	place(mix, key_click(), lead - 0.1, 0.35)
	place(mix, speech, lead, 1.0)
	speech_end = lead + len(speech) / SR
	if cut:
		mix = np.concatenate([mix, np.zeros(int(1.0 * SR))])
		n = len(mix)
		place(mix, static_burst(1.3), speech_end - 0.02, 0.9)
		mic_off = speech_end + 1.2
	else:
		place(mix, key_click(), speech_end + 0.15, 0.3)
		mic_off = speech_end + 0.15
	# Mains hum and line hiss while the mic is open.
	t = np.arange(n) / SR
	open_mic = ((t > lead - 0.1) & (t < mic_off)).astype(float)
	open_mic = lowpass(open_mic, 30.0, 1)
	hum = 0.02 * (np.sin(2 * np.pi * 50 * t) + 0.5 * np.sin(2 * np.pi * 150 * t)) + 0.012 * RNG.standard_normal(n)
	mix += hum * open_mic
	out = shaft(tannoy(mix))
	fade = int(0.3 * SR)
	out[-fade:] *= np.linspace(1.0, 0.0, fade)
	return out


def main() -> None:
	if len(sys.argv) < 3:
		sys.exit(__doc__)
	only_events = sys.argv[3:] == ["--events"]
	only = set(sys.argv[3:]) - {"--events"}
	tts = PiperVoice.load(sys.argv[1])
	out_dir = Path(sys.argv[2])
	out_dir.mkdir(parents=True, exist_ok=True)
	jobs = [] if only_events else [(f"pa_{i:02d}", line) for i, line in enumerate(LINES, 1)]
	for event, lines in EVENT_LINES.items():
		jobs += [(f"pa_{event}_{i}", line) for i, line in enumerate(lines, 1)]
	for name, (voice, text, *flags) in jobs:
		if only and name not in only:
			continue
		path = out_dir / f"{name}.ogg"
		write(path, announcement(tts, voice, text, tuple(flags)))
		print(path, "-", text if isinstance(text, str) else " ".join(seg[0] for seg in text))


if __name__ == "__main__":
	main()

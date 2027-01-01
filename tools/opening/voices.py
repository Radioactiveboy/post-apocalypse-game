#!/usr/bin/env python3
"""Puts the opening film's lines through what they're heard over, and writes
assets/audio/opening/<name>.ogg.

They're spoken by ElevenLabs voices (https://elevenlabs.io, model eleven_v4):
"Lily" is your mother, "George" the narrator and "Callum" the carrier's driver.
The recordings aren't in here. These are the prompts:

    mother   [a tired mother on the phone to her grown son, gentle, worried,
             natural] Are you nearly finished, son? It's been days. [pause]
             [softly] Come home. [pause] [quietly] We need you.
    planet   [grave, slow, cinematic narration] This is Ichiro Prime. [long pause]
             And you live in the Hives of the Jade Palace. The biggest city in the
             galaxy. [long pause] Run by House Takahashi... and the endlessly powerful
             Crown Prince Ichiro.
    home     [grave, slow, cinematic narration] Home is Happy Heights. Megablock One.
             Fifteen floors up. [long pause] [quietly] You need to get home.
    zone     [grave, slow, cinematic narration] This is Zone I-22. [pause] An
             industrial district, built for one purpose: to fill the coffers of the
             corporations... and of the House. [long pause] You are one such worker.
             One of billions.
    destiny  [grave, slow, cinematic narration] And yet, without knowing it, you
             carry a secret. [pause] Written in your genetic code... is the truth that
             will unravel the very existence of the Imperial dynasty. [long pause] One
             man's destiny, to change the future of the entire galaxy... [pause]
             [low, final] starts at rock bottom.
    driver   [gruff, shouting over an engine] Happy Heights! End of the line! [pause]
             [irritated] Come on, get a move on. I haven't got all night.

    python3 tools/opening/voices.py <folder of .mp3s>      # needs ffmpeg

When each sentence starts is in OpeningScript.LINES: change that too if a take changes.
"""

import subprocess
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets/audio/opening"
LEVEL = "loudnorm=I=-17:TP=-1.5:LRA=9,aresample=44100"
FX = {
	# Down a long line, into a speaker the size of a coin: pinched, and a bit
	# overdriven where she leans on it, but it's still her.
	"mother": "highpass=f=260,lowpass=f=4300,acompressor=threshold=-24dB:ratio=3:attack=6:release=110,volume=5dB,asoftclip=type=tanh:threshold=0.7,acrusher=bits=11:samples=2:mix=0.16:mode=log,equalizer=f=1800:t=q:w=1.0:g=2.5,highpass=f=240,lowpass=f=4600",
	# In no room at all, and then a very big one.
	"narrator": "highpass=f=60,equalizer=f=130:t=q:w=0.9:g=3.5,equalizer=f=3200:t=q:w=1.4:g=1.5,acompressor=threshold=-20dB:ratio=2.5:attack=12:release=160,aecho=0.9:0.5:61|97|173:0.10|0.07|0.05",
	# In the outer lock, over an engine.
	"driver": "highpass=f=130,acompressor=threshold=-20dB:ratio=3:attack=4:release=80,aecho=0.9:0.55:48|91|150:0.16|0.10|0.06",
}
# What's on the line with her: hiss, and a mains hum.
LINE = "anoisesrc=c=pink:a=0.55:r=44100:seed=7,highpass=f=900,lowpass=f=4200,tremolo=f=0.7:d=0.5,volume=-38dB[hiss];sine=f=100:r=44100,asoftclip=type=hard:threshold=0.2,highpass=f=280,volume=-35dB[hum]"
# Room to breathe, where a take hasn't left enough: [(when in it, how much more)].
PAUSES = {"mother": [(3.85, 0.55), (5.3, 0.5)]}
WHO = {"mother": "mother", "planet": "narrator", "zone": "narrator", "home": "narrator", "destiny": "narrator", "driver": "driver"}


def paced(name):
	"""The start of a filter graph: the take, with its pauses let out. Ends in [take]."""
	graph, cuts = "", [0.0] + [at for at, _ in PAUSES.get(name, [])]
	for k, start in enumerate(cuts):
		end = f":end={cuts[k + 1]}" if k + 1 < len(cuts) else ""
		more = f",apad=pad_dur={PAUSES[name][k][1]}" if end else ""
		graph += f"[t{k}]atrim=start={start}{end},asetpts=N/SR/TB{more}[p{k}];"
	split = "".join(f"[t{k}]" for k in range(len(cuts)))
	return f"[0:a]asplit={len(cuts)}{split};{graph}" + "".join(f"[p{k}]" for k in range(len(cuts))) + f"concat=n={len(cuts)}:v=0:a=1[take];"


def main():
	OUT.mkdir(parents=True, exist_ok=True)
	for name, who in WHO.items():
		take = Path(sys.argv[1]) / f"{name}.mp3"
		if take.exists():
			graph = paced(name) + f"[take]{FX[who]},apad=pad_dur=0.5,{LEVEL}[out]"
			if who == "mother":
				graph = paced(name) + f"[take]aformat=channel_layouts=mono:sample_rates=44100,{FX[who]},apad=pad_dur=0.5,{LEVEL}[her];{LINE};[her][hiss][hum]amix=inputs=3:duration=first:normalize=0[out]"
			subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(take), "-filter_complex", graph, "-map", "[out]", "-ac", "1", "-c:a", "libvorbis", "-q:a", "5", str(OUT / f"{name}.ogg")], check=True)
			print("wrote", name)


if __name__ == "__main__":
	main()

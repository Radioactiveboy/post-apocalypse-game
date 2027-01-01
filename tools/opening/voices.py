#!/usr/bin/env python3
"""Puts the opening film's lines through what they're heard over, and writes
assets/audio/opening/<name>.ogg.

They're spoken by ElevenLabs voices (https://elevenlabs.io, model eleven_v4):
"Yuki" is your mother, "George" the narrator and "Callum" the carrier's driver.
The recordings aren't in here. These are the prompts:

    mother   [worried, tired, tender] Are you nearly finished, son? It's been
             days. [long pause] [quietly, voice catching] Come home. [pause] We need you.
    planet   [grave, slow, cinematic narration] This is Ichiro Prime. [long pause]
             And you live in the Hives of the Jade Palace. The biggest city in the
             galaxy. [long pause] Run by House Takahashi... and the endlessly powerful
             Crown Prince Ichiro.
    home     [grave, slow, cinematic narration] Home is Happy Heights. Megablock One.
             Fifteen floors up. [long pause] [quietly] You need to get home.
    destiny  [grave, slow, cinematic narration] You are one of billions. [pause] And
             yet, without knowing it, your life is about to change. [long pause] One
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
	# Down a bad line, into a speaker the size of a coin: pinched, overdriven,
	# and not holding its pitch.
	"mother": "highpass=f=380,lowpass=f=3300,acompressor=threshold=-24dB:ratio=5:attack=4:release=80,volume=9dB,asoftclip=type=tanh:threshold=0.55,vibrato=f=5.3:d=0.07,tremolo=f=7.9:d=0.16,acrusher=bits=9:samples=3:mix=0.38:mode=log,equalizer=f=1700:t=q:w=1.1:g=4,highpass=f=330,lowpass=f=3900",
	# In no room at all, and then a very big one.
	"narrator": "highpass=f=60,equalizer=f=130:t=q:w=0.9:g=3.5,equalizer=f=3200:t=q:w=1.4:g=1.5,acompressor=threshold=-20dB:ratio=2.5:attack=12:release=160,aecho=0.9:0.5:61|97|173:0.10|0.07|0.05",
	# In the outer lock, over an engine.
	"driver": "highpass=f=130,acompressor=threshold=-20dB:ratio=3:attack=4:release=80,aecho=0.9:0.55:48|91|150:0.16|0.10|0.06",
}
# What's on the line with her: hiss, and a mains hum.
LINE = "anoisesrc=c=pink:a=0.55:r=44100:seed=7,highpass=f=900,lowpass=f=4200,tremolo=f=0.7:d=0.5,volume=-31dB[hiss];sine=f=100:r=44100,asoftclip=type=hard:threshold=0.2,highpass=f=280,volume=-27dB[hum]"
WHO = {"mother": "mother", "planet": "narrator", "home": "narrator", "destiny": "narrator", "driver": "driver"}


def main():
	OUT.mkdir(parents=True, exist_ok=True)
	for name, who in WHO.items():
		take = Path(sys.argv[1]) / f"{name}.mp3"
		if take.exists():
			graph = f"[0:a]{FX[who]},apad=pad_dur=0.5,{LEVEL}[out]"
			if who == "mother":
				graph = f"[0:a]aformat=channel_layouts=mono:sample_rates=44100,{FX[who]},apad=pad_dur=0.5,{LEVEL}[her];{LINE};[her][hiss][hum]amix=inputs=3:duration=first:normalize=0[out]"
			subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(take), "-filter_complex", graph, "-map", "[out]", "-ac", "1", "-c:a", "libvorbis", "-q:a", "5", str(OUT / f"{name}.ogg")], check=True)
			print("wrote", name)


if __name__ == "__main__":
	main()

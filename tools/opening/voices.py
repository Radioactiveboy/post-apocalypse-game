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
	# Down a bad line, into a speaker the size of a coin.
	"mother": "highpass=f=330,lowpass=f=3600,acompressor=threshold=-22dB:ratio=4:attack=5:release=90,acrusher=bits=11:mix=0.25:mode=log,equalizer=f=1700:t=q:w=1.1:g=5",
	# In no room at all, and then a very big one.
	"narrator": "highpass=f=60,equalizer=f=130:t=q:w=0.9:g=3.5,equalizer=f=3200:t=q:w=1.4:g=1.5,acompressor=threshold=-20dB:ratio=2.5:attack=12:release=160,aecho=0.9:0.5:61|97|173:0.10|0.07|0.05",
	# In the outer lock, over an engine.
	"driver": "highpass=f=130,acompressor=threshold=-20dB:ratio=3:attack=4:release=80,aecho=0.9:0.55:48|91|150:0.16|0.10|0.06",
}
WHO = {"mother": "mother", "planet": "narrator", "home": "narrator", "destiny": "narrator", "driver": "driver"}


def main():
	OUT.mkdir(parents=True, exist_ok=True)
	for name, who in WHO.items():
		take = Path(sys.argv[1]) / f"{name}.mp3"
		if take.exists():
			subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(take), "-af", f"{FX[who]},apad=pad_dur=0.5,{LEVEL}", "-ac", "1", "-c:a", "libvorbis", "-q:a", "5", str(OUT / f"{name}.ogg")], check=True)
			print("wrote", name)


if __name__ == "__main__":
	main()

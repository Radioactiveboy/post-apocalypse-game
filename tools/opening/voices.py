#!/usr/bin/env python3
"""Puts the opening film's lines through what they're heard over, and writes
assets/audio/opening/<name>.ogg.

They're spoken by ElevenLabs voices (https://elevenlabs.io, model eleven_v4):
"George" is the narrator and "Callum" the carrier's driver.
The recordings aren't in here. These are the prompts:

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
    shift    [grave, slow, cinematic narration] Four days on the line at Foundry Nine.
             [pause] You have breathed its smoke... and paid for the air.
    wall     [grave, slow, cinematic narration] Beyond the smog stands the Wall.
             [pause] Inside it, the Jade Palace, where the lamps never go out. [pause]
             Outside it... everyone else. [long pause] No one from Zone I-22 has ever
             seen the other side.
    calls    [grave, slow, cinematic narration] Your mother has called eleven times.
             [pause] [softly] Come home, she says. [pause] We need you.
    destiny  [grave, slow, cinematic narration] And yet, without knowing it, you
             carry a secret. [pause] Written in your genetic code... is the truth that
             will unravel the very existence of the Imperial dynasty. [long pause] One
             man's destiny, to change the future of the entire galaxy... [pause]
             [low, final] starts at rock bottom.
    driver   [gruff, shouting over an engine] Happy Heights! End of the line! [pause]
             [irritated] Come on, get a move on. I haven't got all night.

    python3 tools/opening/voices.py <folder of .mp3s>      # needs ffmpeg

When each sentence starts is in OpeningScript.VOICES: change that too if a take changes.
"""

import subprocess
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets/audio/opening"
LEVEL = "loudnorm=I=-17:TP=-1.5:LRA=9,aresample=44100"
FX = {
	# In no room at all, and then a very big one.
	"narrator": "highpass=f=60,equalizer=f=130:t=q:w=0.9:g=3.5,equalizer=f=3200:t=q:w=1.4:g=1.5,acompressor=threshold=-20dB:ratio=2.5:attack=12:release=160,aecho=0.9:0.5:61|97|173:0.10|0.07|0.05",
	# In the outer lock, over an engine.
	"driver": "highpass=f=130,acompressor=threshold=-20dB:ratio=3:attack=4:release=80,aecho=0.9:0.55:48|91|150:0.16|0.10|0.06",
}
# Room to breathe, where a take hasn't left enough: [(when in it, how much more)].
PAUSES = {"wall": [(11.2, 0.8)]}
WHO = {"planet": "narrator", "zone": "narrator", "shift": "narrator", "wall": "narrator", "calls": "narrator", "home": "narrator", "destiny": "narrator", "driver": "driver"}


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
			subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(take), "-filter_complex", graph, "-map", "[out]", "-ac", "1", "-c:a", "libvorbis", "-q:a", "5", str(OUT / f"{name}.ogg")], check=True)
			print("wrote", name)


if __name__ == "__main__":
	main()

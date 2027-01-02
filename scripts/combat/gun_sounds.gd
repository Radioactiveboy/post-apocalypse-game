class_name GunSounds
extends RefCounted
## Gunfire, and the working of a gun: recordings, from CombatAudio. What the
## rounds do when they get there is CombatAudio's business.

## Per kind of gun (Guns.DEFS "sound"): up close, and from across the shaft.
const SHOTS := {
	"pistol": ["shot_pistol", "far_light"],
	"pipe": ["shot_pipe", "far_light"],
	"smg": ["shot_smg", "far_light"],
	"rattler": ["shot_rattler", "far_light"],
	# Through a can: a flat slap, and gas let go after it.
	"drax": ["shot_drax", "far_light"],
	"shotgun": ["shot_shotgun", "far_heavy"],
	"slam": ["shot_slam", "far_heavy"],
	# A ram, not a cartridge: a thud and air, and the steel ringing after.
	"rivet": ["shot_rivet", "far_heavy"],
}
## Further off than this (m) it's the second of those.
const FAR := 26.0
## Loading each sort ("works"): what's heard as it starts, as the new one goes
## in and as it's done. One that's fed by the shell has only the shell.
const WORKS := {
	"magazine": ["magazine_out", "magazine_in", "slide"],
	"smg": ["smg_out", "smg_in", "smg_bolt"],
	"drax": ["drax_out", "drax_in", "drax_bolt"],
	"pipe": ["pipe_open", "pipe_load", "pipe_shut"],
	"rivets": ["rivets_out", "rivets_in", "rivets_shut"],
	"shells": ["", "shell", ""],
}
## Seconds from the end of a reload that the last two start, so their click
## comes as the hands get there: [going in (from halfway), done].
const LEADS := {"magazine": [0.15, 0.2], "smg": [0.18, 0.28], "drax": [0.18, 0.28], "pipe": [0.0, 0.22], "rivets": [0.19, 0.1], "shells": [0.5, 0.0]}


static func shot(kind: String, distance := 0.0) -> AudioStream:
	return CombatAudio.takes(SHOTS[kind][1 if distance > FAR else 0], 1.04)


## "dry", "pump", or any of WORKS.
static func clatter(kind: String) -> AudioStream:
	return CombatAudio.takes(kind, 1.03)


## Loads everything a gun makes before it's needed.
static func warm(def: Dictionary) -> void:
	shot(def["sound"])
	for kind: String in ["dry", "pump"] + (WORKS[def["works"]] as Array):
		if kind != "":
			clatter(kind)
	CombatAudio.warm()

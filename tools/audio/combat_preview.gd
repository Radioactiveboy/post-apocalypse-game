extends SceneTree
## Renders a short fight to one WAV, timed and levelled as Fists plays it (a
## jab that misses, then a few jab-cross combos that land), to hear
## CombatSounds changes without starting a scrap in game.
##
##   godot --headless --script res://tools/audio/combat_preview.gd -- out.wav

const RATE := CombatSounds.RATE
## Matches the volume_db Fists gives each player.
const SWING_DB := -9.0
const HIT_DB := -1.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://combat_preview.wav"
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * 6.0))
	var cursor := 0.3
	var take := 0
	# A lone jab into thin air.
	cursor = _punch(mix, cursor, "punch_jab", false, take) + 0.6
	for combo in 3:
		var chain: float = Fists.MOVES["punch_jab"]["chain"] / Fists.PLAYBACK
		_punch(mix, cursor, "punch_jab", true, take)
		cursor = _punch(mix, cursor + chain, "punch_cross", true, take + 1) + 0.5
		take += 1
	var data := PackedByteArray()
	data.resize(mix.size() * 2)
	for i in mix.size():
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	wav.save_to_wav(out_path)
	print("Wrote ", out_path)
	quit()


## Mixes one punch in from `at`; returns when its swing is over.
func _punch(mix: PackedFloat32Array, at: float, move: String, lands: bool, take: int) -> float:
	var timing: Dictionary = Fists.MOVES[move]
	var impact: float = timing["impact"] / Fists.PLAYBACK
	_mix_in(mix, at, CombatSounds.take(CombatSounds.swing(impact), take), SWING_DB)
	if lands:
		_mix_in(mix, at + impact, CombatSounds.take(CombatSounds.hit(move == "punch_cross"), take), HIT_DB)
	return at + timing["length"] / Fists.PLAYBACK


func _mix_in(mix: PackedFloat32Array, at: float, stream: AudioStreamWAV, volume_db: float) -> void:
	var gain := db_to_linear(volume_db)
	var start := int(at * RATE)
	var data := stream.data
	for i in data.size() / 2:
		if start + i >= mix.size():
			break
		mix[start + i] += data.decode_s16(i * 2) / 32768.0 * gain

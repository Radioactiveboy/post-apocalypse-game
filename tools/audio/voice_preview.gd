extends SceneTree
## Renders each of the atrium cast saying a line or two to one WAV, timed and
## pitched as the dialogue box would play them, to hear DialogueVoice changes
## without walking round the game.
##
##   godot --headless --script res://tools/audio/voice_preview.gd -- out.wav

const LINES := [
	"Noodles! Hot noodles! Two scrip a bowl, and don't ask what's in the broth.",
	"You new? I can tell. You still look at the ceiling like it's going to be there tomorrow...",
	"Pass me that spanner. No, the other one. The one that isn't broken.",
	"The Emperor sees all, child. Even down here, in the dark. Do you believe that?",
	"Get out of my sight. NOW.",
]
const GAP := 0.7
const RATE := DialogueVoice.MIX_RATE


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://voice_preview.wav"
	var mix := PackedFloat32Array()
	var cursor := 0.0
	var people: Array = NpcCast.ATRIUM
	var built_ms := 0.0
	var built := 0
	for i in people.size():
		var voice: Dictionary = people[i]["voice"]
		var start := Time.get_ticks_usec()
		while DialogueVoice._bank(voice).size() < DialogueVoice.SYLLABLES:
			DialogueVoice._grow(voice)
			built += 1
		built_ms += (Time.get_ticks_usec() - start) / 1000.0
		var text: String = LINES[i % LINES.size()]
		cursor = _render_line(mix, cursor, text, voice) + GAP
	print("built %d syllables, %.2f ms each" % [built, built_ms / maxi(built, 1)])
	var data := PackedByteArray()
	data.resize(mix.size() * 2)
	for n in mix.size():
		data.encode_s16(n * 2, int(clampf(mix[n], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	wav.save_to_wav(out_path)
	print("wrote %s (%.1f s)" % [out_path, mix.size() / float(RATE)])
	quit()


## Steps through the line like DialogueBox._process does, at 60 fps.
func _render_line(mix: PackedFloat32Array, at: float, text: String, voice: Dictionary) -> float:
	var speech := DialogueVoice.plan(text, voice)
	var next := 0
	var shown := 0
	var reveal := 0.0
	var t := at
	var dt := 1.0 / 60.0
	while shown < text.length():
		reveal += DialogueVoice.chars_per_second(voice) * dt
		var now := mini(int(reveal), text.length())
		for i in range(shown, now):
			if text[i] in ".!?" and (i + 1 >= text.length() or not text[i + 1] in ".!?"):
				reveal -= DialogueBox.SENTENCE_PAUSE
			elif text[i] in ",;:":
				reveal -= DialogueBox.COMMA_PAUSE
		shown = maxi(shown, now)
		while next < speech.size() and int(speech[next]["at"]) < shown:
			var syllable: Dictionary = speech[next]
			var bank := DialogueVoice._bank(voice)
			var stream: AudioStreamWAV = bank[absi(int(syllable["id"])) % bank.size()]
			_mix_in(mix, t, stream, syllable["pitch"], db_to_linear(DialogueBox.VOICE_DB + float(syllable["db"])))
			next += 1
		t += dt
	return t + 0.3


func _mix_in(mix: PackedFloat32Array, at: float, stream: AudioStreamWAV, pitch: float, gain: float) -> void:
	var data := stream.data
	var count := data.size() / 2
	var length := int(count / pitch)
	var start := int(at * RATE)
	if mix.size() < start + length + 1:
		mix.resize(start + length + RATE)
	for n in length:
		var pos := n * pitch
		var i := int(pos)
		if i + 1 >= count:
			break
		var a := data.decode_s16(i * 2) / 32768.0
		var b := data.decode_s16(i * 2 + 2) / 32768.0
		mix[start + n] += lerpf(a, b, pos - i) * gain

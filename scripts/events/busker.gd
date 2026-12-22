extends AtriumEvent
## Lode plays the mouth organ by the fountain with his hat on the floor. A few
## people stop; tip him, and it goes on the right side of the scales.

const STAY := 78.0
const CROWD := 4
const VOLUME := 2.0

var _spot := Vector3.INF
var _lode: Npc
var _music: AudioStreamPlayer3D
var _pose: BuskerPose
var _tips := 0


func can_start() -> bool:
	_spot = stage(2.8)
	return _spot != Vector3.INF


func on_action(action: String) -> String:
	if action.begins_with("tip_"):
		var amount := int(action.trim_prefix("tip_"))
		sound(CLINK, _spot + Vector3.UP * 0.3, -2.0)
		# Generosity counts once a tune; the rest is just appreciated.
		if _tips < 5:
			deed("Tipped a busker", 3 if amount >= 5 else 1, {"heights_dwellers": 1})
		_tips += amount
	return ""


func run() -> void:
	_lode = spawn(EventLines.BUSKER, entrance(_spot))
	await walk(_lode, _spot)
	if not alive(_lode):
		return
	var hat := _put_hat_down()
	_lode.face(player.global_position)
	await line(_lode, EventLines.LINES["busker_start"].pick_random(), 2.0)
	_start_playing()
	gather(_spot, 2.9, CROWD)
	var left := STAY
	var next := 14.0
	while left > 0.0:
		await wait(0.2)
		if not alive(_lode):
			return
		_pose.playing = not _lode.in_conversation
		_music.stream_paused = _lode.in_conversation
		if _lode.in_conversation:
			continue
		left -= 0.2
		next -= 0.2
		if next <= 0.0:
			next = _rng.randf_range(16.0, 26.0)
			heckle(EventLines.LINES["busker_crowd"])
	var fade := create_tween()
	fade.tween_property(_music, "volume_db", -40.0, 1.6)
	await wait(1.6)
	_music.stop()
	_pose.playing = false
	react("res://assets/audio/boozer/cheer.ogg", _spot, 0.8, -8.0)
	await line(_lode, EventLines.LINES["busker_end"].pick_random())
	_lode.play_action("pick_up")
	await wait(0.8)
	hat.queue_free()
	leave(_lode)


func _start_playing() -> void:
	_music = AudioStreamPlayer3D.new()
	_music.name = "MouthOrgan"
	var tune := (load(SOUNDS % "mouth_organ") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	tune.loop = true
	_music.stream = tune
	_music.bus = &"SFX"
	_music.volume_db = VOLUME
	_music.unit_size = 5.0
	_music.max_distance = 45.0
	_music.position.y = 1.6
	_lode.add_child(_music)
	_music.play()
	_pose = BuskerPose.new()
	_pose.name = "BuskerPose"
	_pose.character = _lode.model
	_pose.harp = _build_harp()
	_lode.add_child(_pose.harp)
	_lode.model.get_skeleton().add_child(_pose)


func _build_harp() -> Node3D:
	var harp := Node3D.new()
	harp.name = "MouthOrgan"
	var batch := MeshBatch.new()
	batch.box(BoozerKit.brass(), Vector3(0.11, 0.024, 0.026), Transform3D.IDENTITY, false)
	batch.box(MegablockKit.flat(Color(0.12, 0.06, 0.03), 0.6), Vector3(0.112, 0.008, 0.028), Transform3D.IDENTITY, false)
	batch.build(harp, "Mesh", false)
	return harp


## An upturned cap with a few chits in it.
func _put_hat_down() -> Node3D:
	var hat := Node3D.new()
	hat.name = "Hat"
	add_child(hat)
	var toward := (player.global_position - _spot)
	toward.y = 0.0
	hat.global_position = _spot + toward.normalized() * 0.85
	var batch := MeshBatch.new()
	var felt := MegablockKit.flat(Color(0.16, 0.13, 0.12), 0.95)
	batch.cylinder(felt, 0.17, 0.015, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, 0.0)), true)
	for k in 14:
		var turn := Basis(Vector3.UP, TAU * k / 14.0)
		batch.box(felt, Vector3(0.075, 0.09, 0.012), Transform3D(turn, turn * Vector3(0.0, 0.055, 0.155)), false)
	for k in 5:
		batch.cylinder(BoozerKit.brass(), 0.02, 0.006, Transform3D(Basis(Vector3.RIGHT, 0.2 * (k - 2)), Vector3(0.07 * sin(k * 2.3), 0.03, 0.07 * cos(k * 1.7))), true)
	batch.build(hat, "Mesh", false)
	return hat

class_name BoozerPatron
extends Npc
## Somebody in the Baseline Boozer: an Npc who can sit down and drink
## (DrinkerPose), says things now and then, and can be examined as well as
## talked to (NpcActionMenu). Goro behind the bar and the people who come
## in and out for BoozerEvents are patrons too, without a seat.
##
## Someone on a bar stool swivels to face whoever they're talking to, with
## the glass held in front of them, and turns back afterwards. Someone in a
## booth only turns their head.

## Seconds between sips, and how long one takes.
const SIP_GAP := Vector2(9.0, 24.0)
const SIP_TIME := 1.1

var examine := ""
## Things they say to nobody in particular.
var lines: Array = []
## Height of what they're sitting on (m), or below 0 when standing.
var seat := -1.0
## On a stool: can turn round.
var swivels := false
## What's in their glass (BoozerKit.POURS), "" for none.
var drink := ""
## Where the glass stands, in the parent's space.
var glass_spot := Vector3.ZERO
## Where the left hand lies, or INF.
var hand_spot := Vector3.INF
## The way they face when nobody's bothering them (a point, parent's space).
var home_look := Vector3.ZERO

var pose: DrinkerPose
var _sip_in := 0.0
var _sipping: Tween


func _ready() -> void:
	super._ready()
	if seat < 0.0 and drink == "":
		return
	pose = DrinkerPose.new()
	pose.name = "DrinkerPose"
	pose.character = model
	pose.seat = seat
	pose.lean = 0.16 if seat >= 0.0 else 0.0
	var home := get_parent() as Node3D
	if drink != "":
		pose.drinking = true
		pose.glass_rest = home.to_global(glass_spot)
		pose.glass = BoozerKit.glass(drink)
		pose.glass.top_level = true
		add_child(pose.glass)
	if hand_spot != Vector3.INF:
		pose.left_rest = home.to_global(hand_spot)
	var skeleton := model.get_skeleton()
	if skeleton:
		skeleton.add_child(pose)
	_sip_in = randf_range(1.0, SIP_GAP.y)


func examine_text() -> String:
	return examine


## Faces them the way they sit, at once.
func settle() -> void:
	var home := (get_parent() as Node3D).to_global(home_look)
	var way := home - global_position
	model.snap_facing(Vector3(way.x, 0.0, way.z).normalized())
	super.face(home)


## Turns them back to it in their own time.
func settle_gently() -> void:
	super.face((get_parent() as Node3D).to_global(home_look))


func face(point: Vector3) -> void:
	if seat < 0.0 or swivels:
		super.face(point)


## Something to say while nobody's asking. False if they've nothing.
func remark() -> bool:
	if lines.is_empty() or in_conversation:
		return false
	say(lines.pick_random())
	return true


## Lifts the glass to the lips and puts it down again.
func take_sip() -> void:
	if pose == null or not pose.drinking or (_sipping and _sipping.is_running()):
		return
	_sipping = create_tween().set_trans(Tween.TRANS_SINE)
	_sipping.tween_property(pose, "sip", 1.0, 0.9)
	_sipping.tween_interval(SIP_TIME)
	_sipping.tween_property(pose, "sip", 0.0, 0.9)


## Holds the glass up to the room for `seconds`.
func raise_glass(seconds := 2.0) -> void:
	if pose == null or not pose.drinking:
		return
	if _sipping:
		_sipping.kill()
	_sipping = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sipping.tween_property(pose, "sip", 0.0, 0.2)
	_sipping.tween_property(pose, "toast", 1.0, 0.45)
	_sipping.tween_interval(seconds)
	_sipping.set_trans(Tween.TRANS_SINE)
	_sipping.tween_property(pose, "toast", 0.0, 0.5)
	_sipping.tween_property(pose, "sip", 1.0, 0.8)
	_sipping.tween_interval(SIP_TIME)
	_sipping.tween_property(pose, "sip", 0.0, 0.8)


## Up with a glass to somebody, from empty hands and back to them.
func drink_to(what: String, seconds: float) -> void:
	var skeleton := model.get_skeleton()
	if pose or skeleton == null:
		return
	var up := DrinkerPose.new()
	up.name = "Toast"
	up.character = model
	up.lean = 0.0
	up.drinking = true
	up.held = 1.0
	up.glass = BoozerKit.glass(what)
	up.glass.top_level = true
	up.influence = 0.0
	add_child(up.glass)
	skeleton.add_child(up)
	pose = up
	_sip_in = INF
	_sipping = create_tween().set_trans(Tween.TRANS_SINE)
	_sipping.tween_property(up, "influence", 1.0, 0.35)
	_sipping.tween_property(up, "toast", 1.0, 0.45)
	_sipping.tween_interval(seconds)
	_sipping.tween_property(up, "toast", 0.0, 0.5)
	_sipping.tween_property(up, "sip", 1.0, 0.8)
	_sipping.tween_interval(SIP_TIME)
	_sipping.tween_property(up, "sip", 0.0, 0.8)
	_sipping.tween_property(up, "influence", 0.0, 0.4)
	_sipping.tween_callback(func() -> void:
		pose = null
		up.glass.queue_free()
		up.queue_free())


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if pose == null:
		return
	if swivels:
		var home := (get_parent() as Node3D).to_global(home_look)
		if not in_conversation:
			super.face(home)
		# Turned away from the bar the glass comes with them.
		var way := home - global_position
		var facing := -model.global_basis.z
		var turned := Vector2(way.x, way.z).angle_to(Vector2(facing.x, facing.z))
		pose.held = smoothstep(0.35, 0.8, absf(turned))
		pose.left_rest = (get_parent() as Node3D).to_global(hand_spot) if pose.held < 0.3 and hand_spot != Vector3.INF else Vector3.INF
	if not in_conversation:
		_sip_in -= delta
		if _sip_in <= 0.0:
			_sip_in = randf_range(SIP_GAP.x, SIP_GAP.y)
			take_sip()

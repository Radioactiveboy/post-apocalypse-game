class_name PayPhones
extends Node3D
## The Civic Line: four pay phones on the wall of the Wesland landing
## (EastStair), on the right as you come up. Three are past using and say how.
## The fourth gets through (PayPhone, PhoneScreen), and once Mum and Dad have
## been spoken to they ring it when there's news (HomeCall.news), or if they
## were cut off.
##
## Its own frame: along the wall is X, +Z is out from it, and the landing's
## at 0. Whether they've been rung is HomeCall's flags, which are saved.

const GROUP := "pay_phones"
const BOOTH := 0.84
const COUNT := 4
const WORKING := 2
const WIDE := BOOTH * COUNT
const LOW := 0.45
const TOP := 2.2
## How long it rings for, and how long they leave it, in seconds.
const RINGS := 16.0
const RESTS := 26.0
const HEARD := 24.0
## What's wrong with the others, by booth.
const DEAD := {
	0: "The receiver's been torn off. There's a tag on the end of the cord: PROPERTY OF THE HOUSE. IF FOUND, CONFESS.",
	1: "OUT OF ORDER, the card says. SINCE: 11th. Somebody's added a year, and somebody else has added a question mark.",
	3: "Burnt out from the inside. Whatever was said on this one, somebody didn't want it said again.",
}

var ringing := false

var _bulb: StandardMaterial3D
var _light: OmniLight3D
var _bell: AudioStreamPlayer3D
var _clock := 0.0
var _enamel: Material
var _gold: Material
var _dark: Material


func _ready() -> void:
	add_to_group(GROUP)
	_enamel = MegablockKit.metal_panel(Color(0.36, 0.045, 0.04))
	_gold = MegablockKit.metal_panel(Color(0.62, 0.45, 0.17))
	_dark = MegablockKit.metal_panel(Color(0.12, 0.11, 0.11))
	_build_bank()
	for k in COUNT:
		_build_phone(k)
	_bell = WorldSounds.emitter(self, -3.0, 1.5, HEARD)
	_bell.position.x = _x(WORKING)
	_bell.stream = PhoneSounds.bell()


static func find(tree: SceneTree) -> PayPhones:
	return tree.get_first_node_in_group(GROUP) as PayPhones


func _process(delta: float) -> void:
	_clock += delta
	var wanted := HomeCall.wants_you() and get_tree().get_first_node_in_group(MachineScreen.GROUP) == null
	if ringing:
		if not wanted or _clock > RINGS:
			hush()
	elif wanted and _clock > RESTS:
		ringing = true
		_clock = 0.0
		_bell.play()
		_reprompt()
	# The bulb goes with the bell.
	var lit := ringing and fmod(_clock, 0.24) < 0.14
	LiftKit.light_bulb(_bulb, lit)
	_light.light_energy = 1.5 if lit else 0.0


func hush() -> void:
	ringing = false
	_clock = 0.0
	_bell.stop()
	_reprompt()


## What you're being asked to do changes while you're stood there.
func _reprompt() -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP)
	if player and not player.get("input_locked"):
		player.call("refresh_prompt")


static func _x(k: int) -> float:
	return (k - (COUNT - 1) / 2.0) * BOOTH


func _build_bank() -> void:
	var batch := MeshBatch.new()
	var mid := (LOW + TOP) / 2.0
	batch.bevel_box(_enamel, Vector3(WIDE + 0.1, TOP - LOW, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, mid, 0.025)), 0.012, false)
	for y: float in [LOW, TOP]:
		batch.box_at(_gold, Vector3(WIDE + 0.14, 0.03, 0.07), Vector3(0.0, y, 0.035), false)
	# It stands off the floor on pipes, which is where the wires come up.
	for x: float in [-WIDE / 2.0 + 0.1, WIDE / 2.0 - 0.1]:
		batch.rod(_dark, 0.03, Vector3(x, 0.0, 0.05), Vector3(x, LOW, 0.05))
	# Fins between, cut away at the bottom, with a gold edge.
	var fin := PackedVector2Array([Vector2(0.0, 0.75), Vector2(0.16, 0.75), Vector2(0.44, 1.05), Vector2(0.44, TOP), Vector2(0.0, TOP)])
	for k in COUNT + 1:
		var x := (k - COUNT / 2.0) * BOOTH
		batch.prism(_enamel, fin, 0.03, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x, 0.0, 0.0)), false)
		batch.box_at(_gold, Vector3(0.04, TOP - 1.05, 0.02), Vector3(x, (TOP + 1.05) / 2.0, 0.445), false)
	# The hood, and the sign along the front of it.
	batch.box_at(_enamel, Vector3(WIDE + 0.1, 0.05, 0.5), Vector3(0.0, TOP + 0.02, 0.25), false)
	var head := TOP + 0.25
	batch.bevel_box(_dark, Vector3(WIDE + 0.14, 0.42, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, head, 0.26)), 0.02, false)
	batch.box_at(MegablockKit.glow(Color(0.32, 0.018, 0.014), 0.9), Vector3(WIDE, 0.32, 0.01), Vector3(0.0, head, 0.512), false)
	for y: float in [-0.18, 0.18]:
		batch.box_at(_gold, Vector3(WIDE + 0.06, 0.02, 0.02), Vector3(0.0, head + y, 0.516), false)
	# The light under the hood: on over the ones that still draw current.
	for k in COUNT:
		var on := k in [1, WORKING]
		var tube: Material = MegablockKit.glow(Color(0.5, 1.0, 0.86), 1.8 if k == WORKING else 0.7) if on else MegablockKit.flat(Color(0.12, 0.13, 0.12))
		batch.box_at(tube, Vector3(BOOTH * 0.7, 0.025, 0.05), Vector3(_x(k), TOP - 0.02, 0.3), false)
	# Conduit away up the wall.
	for k in 3:
		batch.rod(_dark, 0.022, Vector3(-WIDE / 2.0 + 0.3 + k * 0.07, head + 0.2, 0.06), Vector3(-WIDE / 2.0 + 0.3 + k * 0.07, 4.5, 0.06))
	batch.box_at(_dark, Vector3(0.34, 0.26, 0.14), Vector3(-WIDE / 2.0 + 0.37, 3.2, 0.07), false)
	batch.add_solid(Vector3(WIDE + 0.1, TOP + 0.4, 0.26), Transform3D(Basis.IDENTITY, Vector3(0.0, (TOP + 0.4) / 2.0, 0.13)))
	batch.build(self, "Bank")
	PhoneKit.lettering(self, "公衆電話", Vector3(-0.78, head, 0.519), 0.0, 0.25, PhoneKit.GOLD, true)
	PhoneKit.lettering(self, "CIVIC LINE", Vector3(0.62, head + 0.045, 0.519), 0.0, 0.15, PhoneKit.GOLD, true)
	var small := BoozerKit.text(self, "HOUSE TAKAHASHI LISTENS", Vector3(0.62, head - 0.085, 0.519), 0.0, 40, Color(PhoneKit.GOLD, 0.8), true, 0.0014)
	small.font = MenuStyle.font(700, 3)
	# A lamp over the one that works, for when it rings.
	_bulb = LiftKit.bulb(PhoneKit.RED, false, 4.0)
	var lamp := MeshBatch.new()
	lamp.cylinder(_gold, 0.06, 0.03, Transform3D(Basis.IDENTITY, Vector3(_x(WORKING), head + 0.225, 0.36)))
	lamp.cylinder(_bulb, 0.042, 0.09, Transform3D(Basis.IDENTITY, Vector3(_x(WORKING), head + 0.28, 0.36)))
	lamp.build(self, "Bulb", false)
	_light = OmniLight3D.new()
	_light.position = Vector3(_x(WORKING), head + 0.35, 0.65)
	_light.light_color = PhoneKit.RED
	_light.light_energy = 0.0
	_light.omni_range = 4.0
	_light.set_meta(&"atmo_driven", true)
	add_child(_light)
	var glow := OmniLight3D.new()
	glow.position = Vector3(_x(WORKING), 1.85, 0.62)
	glow.light_color = Color(0.6, 1.0, 0.88)
	glow.light_energy = 1.15
	glow.omni_range = 2.6
	add_child(PracticalLight.make(glow, PracticalLight.Kind.STEADY))
	LiftKit.notice(self, Vector3(WIDE / 2.0 + 0.36, 1.62, 0.006), 0.0, -1.5, "", "CIVIC LINE\n2 Kin a call.\n\nThis line is heard.\nSpeak well of the House.\n\nCalls about the lifts are about the lifts. Do not cry on the receiver.", Vector2(0.44, 0.6))
	FloorGrime.strew_under(self, Rect2(-WIDE / 2.0, 0.12, WIDE, 0.6), 16, 7403, 0.022, 18.0)


func _build_phone(k: int) -> void:
	var at := Vector3(_x(k), 1.42, 0.05)
	var batch := MeshBatch.new()
	var works := k == WORKING
	var burnt := k == 3
	var body: Material = MegablockKit.flat(Color(0.035, 0.03, 0.03), 1.0) if burnt else MegablockKit.metal_panel(Color(0.42, 0.06, 0.05))
	batch.bevel_box(body, Vector3(0.4, 0.58, 0.14), Transform3D(Basis.IDENTITY, at + Vector3(0.03, 0.0, 0.07)), 0.025, false)
	# A shelf for the book nobody's left there.
	batch.box_at(_enamel, Vector3(BOOTH - 0.08, 0.025, 0.24), Vector3(at.x, 0.98, 0.17), false)
	var face := at + Vector3(0.03, 0.0, 0.142)
	# The screen: what it says tells you which to try.
	batch.box_at(MegablockKit.flat(Color(0.008, 0.02, 0.018), 0.2), Vector3(0.32, 0.15, 0.008), face + Vector3(0.0, 0.19, 0.0), false)
	# Coin slot, keys, and the cup it all comes back out of.
	batch.box_at(_gold, Vector3(0.06, 0.09, 0.012), face + Vector3(0.13, 0.05, 0.0), false)
	batch.box_at(MegablockKit.flat(Color.BLACK), Vector3(0.008, 0.06, 0.004), face + Vector3(0.13, 0.05, 0.007), false)
	var key: Material = MegablockKit.flat(Color(0.05, 0.045, 0.04)) if burnt else MegablockKit.metal_panel(Color(0.5, 0.48, 0.42))
	for i in 12:
		if k == 1 and i in [4, 7]:
			continue
		batch.box_at(key, Vector3(0.042, 0.034, 0.014), face + Vector3(-0.055 + (i % 3) * 0.052, 0.07 - (i / 3) * 0.045, 0.005), false)
	batch.box_at(_dark, Vector3(0.14, 0.07, 0.012), face + Vector3(0.06, -0.215, 0.0), false)
	_sun(batch, face + Vector3(-0.09, -0.205, 0.002), 0.045)
	# The receiver on its hook, or not.
	var hook := at + Vector3(-0.245, 0.06, 0.08)
	batch.box_at(_gold, Vector3(0.07, 0.03, 0.06), hook + Vector3(0.0, 0.1, 0.0), false)
	batch.box_at(_gold, Vector3(0.07, 0.03, 0.06), hook + Vector3(0.0, -0.12, 0.0), false)
	var black := MegablockKit.flat(Color(0.03, 0.028, 0.03), 0.35)
	var root := Vector3(at.x - 0.13, at.y - 0.27, 0.1)
	var cord: Array[Vector3] = []
	if k == 0:
		cord = [root, root + Vector3(-0.03, -0.3, 0.08), root + Vector3(0.05, -0.56, 0.12)]
		for wire: float in [-0.02, 0.0, 0.02]:
			batch.rod(MegablockKit.metal_panel(Color(0.6, 0.35, 0.15)), 0.003, cord[2], cord[2] + Vector3(wire, -0.05, wire * 0.6))
		_tag(batch, cord[2] + Vector3(0.0, 0.05, 0.02))
	else:
		# One's been left hanging, by whoever was last on it.
		var hang := Transform3D(Basis.IDENTITY, hook + Vector3(0.0, 0.0, 0.055))
		if k == 1:
			hang = Transform3D(Basis(Vector3.BACK, 0.25), Vector3(at.x - 0.2, 0.62, 0.3))
		batch.bevel_box(black, Vector3(0.042, 0.2, 0.035), hang, 0.012, false)
		for y: float in [-0.1, 0.1]:
			batch.cylinder(black, 0.034, 0.045, hang * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, y, -0.012)), true, false, 12)
		var foot := hang * Vector3(0.0, -0.13, 0.0)
		if k == 1:
			foot = hang * Vector3(0.0, 0.13, 0.0)
		cord = [root, root.lerp(foot, 0.35) + Vector3(0.0, -0.17, 0.05), root.lerp(foot, 0.75) + Vector3(0.0, -0.13 if k != 1 else 0.02, 0.05), foot]
	var curve := Curve3D.new()
	for i in cord.size():
		var run := (cord[mini(i + 1, cord.size() - 1)] - cord[maxi(i - 1, 0)]) * 0.18
		curve.add_point(cord[i], -run, run)
	var points := curve.tessellate_even_length(4, 0.05)
	for i in points.size() - 1:
		batch.rod(_dark, 0.008, points[i], points[i + 1])
	batch.build(self, "Phone%d" % (k + 1))
	var says: String = {0: "", 1: "FAULT", WORKING: "LIFT RECEIVER", 3: ""}[k]
	if says != "":
		PhoneKit.lettering(self, says, face + Vector3(0.0, 0.19, 0.006), 0.0, 0.034, PhoneKit.INK if works else PhoneKit.RED, true, PhoneKit.LED_FONT)
	if k == 1:
		LiftKit.notice(self, face + Vector3(0.0, -0.05, 0.02), 0.0, 7.0, "", "OUT OF\nORDER\nsince: 11th", Vector2(0.2, 0.18))
	if burnt:
		GrimeKit.decal(self, "scorch", Vector3(at.x, 1.72, 0.056), Vector2(0.78, 0.95), 0.0, true)
	if works:
		var phone := PayPhone.new()
		phone.name = "PayPhone"
		phone.bank = self
		phone.position = Vector3(at.x, 0.0, 0.55)
		add_child(phone)
	else:
		var spot := AreaDoor.new()
		spot.name = "DeadPhone%d" % (k + 1)
		spot.label = "Try the pay phone"
		spot.locked_message = DEAD[k]
		spot.position = Vector3(at.x, 0.0, 0.55)
		spot.size = PayPhone.REACH
		add_child(spot)


func _tag(batch: MeshBatch, at: Vector3) -> void:
	batch.box(MegablockKit.flat(Color(0.66, 0.6, 0.44)), Vector3(0.05, 0.08, 0.003), Transform3D(Basis(Vector3.BACK, 0.2), at), false)


func _sun(batch: MeshBatch, at: Vector3, r: float) -> void:
	for k in 12:
		var out := Basis(Vector3.BACK, TAU * k / 12.0)
		batch.box(_gold, Vector3(r * 0.16, r * 0.5, 0.004), Transform3D(out, at + out * Vector3(0.0, r * 0.7, 0.0)), false)
	batch.cylinder(_gold, r * 0.3, 0.004, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at), true, false, 12)

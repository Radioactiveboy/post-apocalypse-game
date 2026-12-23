class_name TrappedHand
extends Area3D
## Somebody from the last shift, under half the roof. STRIKES with the pick
## and they're out. The node sits on the floor where they're pinned.

signal freed(hand: TrappedHand)

const STRIKES := 3
const STAMINA := 7.0
const SOUNDS := "res://assets/audio/dagbore/"
const CALLS: Array[String] = ["Hello? Is that a pick? Please be a pick.", "Over here. Under the rocks. The talking ones.", "I can see a lamp. Tell me that's a lamp."]
const THANKS: Array[String] = ["I'd stopped counting. Thank you. Here, take this, I've gone off it.", "Two shifts under there. They'll have docked me for both. Take this, go on.", "You came down here and stopped for somebody. Nobody does that. Have this."]

@export var rng_seed := 1
var is_free := false
var can_dig := false
var person: Npc

var _struck := 0
var _busy := false
var _call_in := 2.0
var _layers: Array[MeshInstance3D] = []
var _dust: CPUParticles3D
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 2.0, 2.4)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.0
	add_child(collision)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	person = Npc.new()
	person.name = "TrappedHand"
	person.npc_id = "shaft_trapped"
	person.display_name = "Trapped hand"
	person.role = "Shaft hand"
	person.faction = "heights_dwellers"
	person.anchored = true
	person.look = NpcCast.random_look(rng)
	person.look["face"] = NpcCast.face_for({"seed": rng_seed, "age": rng.randf()})
	person.look["outfit"] = ["male_worksuit01", "toigo_ankle_boots_male"]
	person.look["top"] = Color(0.45, 0.4, 0.34)
	person.voice = {"pitch": rng.randf_range(92.0, 140.0), "vowels": "aeo", "rasp": 0.5, "rate": 1.0}
	add_child(person)
	person.face(to_global(Vector3(0.0, 1.5, 4.0)))
	if is_free:
		return
	person.play_action("crouch")
	for layer in STRIKES:
		var rocks: Array = []
		for i in 6:
			var a := TAU * (i + layer * 0.4) / 6.0
			rocks.append([Vector3(cos(a) * 0.62, 0.25 + layer * 0.27, sin(a) * 0.62), rng.randf_range(0.22, 0.38)])
		_layers.push_front(RockKit.boulders(self, "Rocks%d" % layer, rocks, rng))
	_dust = ShiftFx.dust_burst(24, 0.6)
	_dust.position.y = 0.6
	add_child(_dust)
	_sound = WorldSounds.emitter(self, 2.0, 1.2, 45.0)


func _process(delta: float) -> void:
	if is_free or _busy:
		return
	_call_in -= delta
	if _call_in > 0.0:
		return
	_call_in = 1.0
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player and player.global_position.distance_to(global_position) < 16.0:
		person.say(CALLS.pick_random(), 3.5)
		_call_in = randf_range(9.0, 14.0)


func prompt() -> String:
	return "" if is_free or _busy else "[E] Dig them out"


func prompt_info() -> Dictionary:
	return {"verb": "Dig out", "name": "Trapped hand", "tag": "%d%%" % roundi(100.0 * _struck / STRIKES) if _struck > 0 else "", "tag_color": DagboreEmblem.EMBER}


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, 1.3, 0.0))


func interact(player: Node) -> void:
	if is_free or _busy:
		return
	if not can_dig:
		player.message.emit("Not with your hands.")
		return
	if not (player.stats as SurvivalStats).use_stamina(STAMINA):
		player.message.emit("Your arms won't lift it. Get your breath back.")
		return
	_busy = true
	await PickWork.strike(player, global_position, func() -> void:
		_sound.stream = load(SOUNDS + "pick_%d.ogg" % randi_range(1, 4))
		_sound.play()
		_dust.restart()
		_layers[_struck].visible = false
		_struck += 1)
	_busy = false
	if _struck >= STRIKES and not is_free:
		is_free = true
		person.stop_action()
		person.say(THANKS.pick_random(), 5.0)
		freed.emit(self)

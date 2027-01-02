class_name DraxRep
extends BoozerPatron
## Julian Ashgrove, who looks after Drax Industries' customers in the lower
## hives: charming, spotless, and not wearing a mask. What he says is
## DraxLines "drax_rep"; who he brings with him is DraxVisit's business.

signal led

const ID := "drax_rep"

## Stopped where he is, while his people see to something.
var waiting := false

var _route: Array[Vector3] = []


func _init() -> void:
	npc_id = ID
	display_name = "Julian Ashgrove"
	role = "Drax sales representative"
	dialogue_id = ID
	faction = "drax"
	idle = "Idle_Hands_Behind"
	voice = {"pitch": 132.0, "vowels": "aei", "rasp": 0.02, "rate": 1.15}
	look = {
		"outfit": ["toigo_male_suit_3", "shoes03"], "top": Color(1.9, 1.92, 1.82), "boots": Color(0.9, 0.9, 0.86),
		"hair": Color(1.5, 1.35, 1.0), "height": 1.02, "build": 0.94,
		"face": NpcCast.face_for({"seed": 4141, "race": "caucasian", "age": 0.3}),
	}
	examine = "A white suit, on Floor Nought of a hab block, without a mark on it. He's had his teeth done. There's a six-sided pin on his lapel, white, with one green drop getting out of the bottom. He's the only person you've ever seen down here who looks as if he slept well, and he's smiling at you as though you'd already agreed to something."
	lines = ["Lovely acoustics, these old blocks.", "And everybody here's a resident? Marvellous.", "Do they always look this tired?", "No, no. Don't get up. Stay just like that."]


func _ready() -> void:
	super._ready()
	var skeleton := model.get_skeleton()
	if skeleton:
		var suit := skeleton.get_node_or_null(MoramiDress.SUIT) as MeshInstance3D
		if suit:
			# The wardrobe's is navy. His isn't.
			var white := (suit.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
			white.albedo_texture = null
			white.albedo_color = Color(0.66, 0.68, 0.62)
			white.roughness = 0.8
			suit.set_surface_override_material(0, white)
		# The badge on his lapel.
		var pin := Node3D.new()
		DraxKit.show(pin, "badge_two.png", Vector3(0.08, 1.4, 0.168), 12.0, Vector2(0.05, 0.05), 0.5)
		SecurityArmour._fix(skeleton, "spine_03", [pin])

# --- Getting about ----------------------------------------------------------------

## Stands where he's put, in nobody's way, or goes about on his own feet.
func stand(on: bool) -> void:
	_route.clear()
	stop()
	anchored = on
	agent.avoidance_enabled = not on
	collision_mask = 0 if on else 1


## Walks to each point in turn (world space), mesh or no mesh, then says so
## with `led`.
func lead(points: Array[Vector3]) -> void:
	_route = points.duplicate()


func _physics_process(delta: float) -> void:
	if waiting and not anchored:
		velocity = Vector3.ZERO
		_turn_and_animate(Vector3.ZERO, delta)
		return
	if _route.is_empty() or in_conversation:
		super._physics_process(delta)
		return
	var to_next := _route[0] - global_position
	to_next.y = 0.0
	if to_next.length() < 0.3:
		_route.pop_front()
		if _route.is_empty():
			led.emit()
		return
	var way := to_next.normalized()
	# Round whoever's stood in front of him. He'd never ask.
	if _player:
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		if to_player.length() < 1.5 and to_player.normalized().dot(way) > 0.35:
			way = way.rotated(Vector3.UP, 1.2 if way.cross(to_player).y < 0.0 else -1.2)
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	velocity.x = move_toward(velocity.x, way.x * pace(), ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, way.z * pace(), ACCELERATION * delta)
	move_and_slide()
	_turn_and_animate(Vector3(velocity.x, 0.0, velocity.z), delta)

class_name RockFall
extends Area3D
## A heap of broken rock right across the drive. With a pick, each go at it
## brings some down; STRIKES of them and there's a way through. The node
## sits on the floor in the middle of the heap, across local X.

signal cleared

const STRIKES := 5
const STAMINA := 9.0
const SOUNDS := "res://assets/audio/dagbore/"

@export var half_width := 2.4
@export var height := 3.0
@export var rng_seed := 1
@export var label := "rockfall"
## Set by DeepShaft: whether there's a pick to hand, and whether this one is
## meant to come down. `refusal` is said instead.
var can_dig := false
var refusal := "You'd need a pick for that."

var is_clear := false
var _struck := 0
var _busy := false
var _layers: Array[MeshInstance3D] = []
var _blocker: StaticBody3D
var _dust: CPUParticles3D
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(half_width * 2.0, 2.2, 3.6)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.1
	add_child(collision)
	_blocker = StaticBody3D.new()
	_blocker.name = "Blocker"
	var wall := BoxShape3D.new()
	wall.size = Vector3(half_width * 2.0 + 2.0, height + 1.5, 1.7)
	var block := CollisionShape3D.new()
	block.shape = wall
	block.position.y = (height + 1.5) / 2.0
	_blocker.add_child(block)
	add_child(_blocker)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	# What each blow brings down, top first; then what's left at the sides.
	for layer in STRIKES + 1:
		var rocks: Array = []
		var left := layer == STRIKES
		var y := height * (1.0 - (layer + 0.5) / STRIKES)
		for i in 10 if not left else 12:
			var radius := rng.randf_range(0.34, 0.7) if not left else rng.randf_range(0.14, 0.4)
			var x := rng.randf_range(-half_width, half_width)
			if left:
				x = signf(x) * rng.randf_range(half_width * 0.72, half_width)
				y = radius * 0.4
			else:
				x = lerpf(-half_width, half_width, (i + rng.randf()) / 10.0)
			rocks.append([Vector3(x, maxf(y + rng.randf_range(-0.25, 0.25), radius * 0.4), rng.randf_range(-0.75, 0.75) * (1.25 - y / height * 0.6)), radius])
		_layers.append(RockKit.boulders(self, "Rocks%d" % layer, rocks, rng))
	_dust = ShiftFx.dust_burst(36, half_width * 0.5)
	_dust.position.y = height * 0.4
	add_child(_dust)
	_sound = WorldSounds.emitter(self, 2.0, 1.2, 45.0)


func prompt() -> String:
	return "" if is_clear or _busy else "[E] %s the %s" % ["Dig at" if can_dig else "Look at", label]


func prompt_info() -> Dictionary:
	return {"verb": "Dig" if can_dig else "Examine", "name": label.capitalize(), "tag": "%d%%" % roundi(100.0 * _struck / STRIKES) if _struck > 0 else "", "tag_color": DagboreEmblem.EMBER}


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, 1.2, 0.9))


func interact(player: Node) -> void:
	if is_clear or _busy:
		return
	if not can_dig:
		player.message.emit(refusal)
		return
	var stats: SurvivalStats = player.stats
	if not stats.use_stamina(STAMINA):
		player.message.emit("Your arms won't lift it. Get your breath back.")
		return
	_strike(player)


func _strike(player: Node) -> void:
	_busy = true
	player.input_locked = true
	var body := player as Node3D
	var to_rock := global_position - body.global_position
	to_rock.x *= 0.3
	to_rock.y = 0.0
	(player.get_node("Model") as CharacterModel).snap_facing(to_rock.normalized())
	var pick := PickWork.of(player)
	if pick:
		await pick.swing(player)
	_sound.stream = load(SOUNDS + "pick_%d.ogg" % randi_range(1, 4))
	_sound.play()
	_dust.restart()
	_layers[_struck].visible = false
	_struck += 1
	if _struck >= STRIKES:
		_give_way()
	await get_tree().create_timer((PickWork.LENGTH - PickWork.IMPACT) / PickWork.SPEED * 0.8).timeout
	if pick:
		pick.stow()
	_busy = false
	# Not if something else (a death, a menu) has taken over since.
	if not (player.stats as SurvivalStats).dead:
		player.input_locked = false
	if is_clear:
		cleared.emit()


func _give_way() -> void:
	is_clear = true
	_blocker.queue_free()
	var crash := WorldSounds.emitter(self, 4.0, 1.0, 60.0)
	crash.stream = load(SOUNDS + "rockfall_%d.ogg" % randi_range(1, 2))
	crash.play()


## Already dug out, on an earlier visit: no noise about it.
func set_clear() -> void:
	is_clear = true
	_struck = STRIKES
	for i in STRIKES:
		_layers[i].visible = false
	_blocker.queue_free()

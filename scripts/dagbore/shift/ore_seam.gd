class_name OreSeam
extends Area3D
## A patch of ore showing in the wall of a drive. STRIKES with the issue pick
## (fewer with your own, see PickWork.bite) and it comes away: `pieces` of `ore` into the player's pack. The node sits on the
## rock with +Z out into the drive (RockKit.Dug.wall()).

## All of it's out: how many pieces, and how many were left for want of room.
signal mined(seam: OreSeam)

const STRIKES := 3
const STAMINA := 7.0
const SOUNDS := "res://assets/audio/dagbore/"

@export var ore := "iron_ore"
@export var pieces := 1
@export var rng_seed := 1
var can_dig := false
var is_mined := false
## Which one it is, for DagboreShift to remember.
var index := 0

var _struck := 0
var _busy := false
var _layers: Array[MeshInstance3D] = []
var _dust: CPUParticles3D
var _chips: CPUParticles3D
var _sound: AudioStreamPlayer3D
var _glow: OmniLight3D


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 2.4, 2.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, -0.2, 0.7)
	add_child(collision)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var rich := pieces > 1
	# A dark scab of host rock, with the ore coming through it.
	var host: Array = []
	for i in 7:
		var a := TAU * i / 7.0
		host.append([Vector3(cos(a) * 0.45, sin(a) * 0.32, -0.12), rng.randf_range(0.2, 0.32)])
	RockKit.boulders(self, "Host", host, rng, MegablockKit.flat(Color(0.1, 0.085, 0.08), 0.95))
	for layer in STRIKES:
		_layers.append(Ores.growth(self, ore, 7 if rich else 5, 0.62 if rich else 0.48, 0.19 if rich else 0.15, rng))
		_layers[layer].position.z = 0.07
	# The surveyor's peg: a lamp the size of a thumb, so it's found in the dark.
	var peg := MeshBatch.new()
	peg.rod(MegablockKit.metal_panel(Color(0.5, 0.48, 0.44)), 0.018, Vector3(0.0, 0.78, -0.2), Vector3(0.0, 0.78, 0.2))
	peg.box(MegablockKit.glow(DagboreEmblem.EMBER, 5.0), Vector3(0.09, 0.05, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.78, 0.22)), false)
	peg.build(self, "Peg", false)
	_dust = ShiftFx.dust_burst(16, 0.3)
	add_child(_dust)
	_chips = ShiftFx.chips(34, Ores.color(ore), Ores.is_alien(ore))
	_chips.position.z = 0.2
	add_child(_chips)
	_sound = WorldSounds.emitter(self, 2.0, 1.2, 40.0)
	_glow = OmniLight3D.new()
	_glow.light_color = Ores.color(ore) if Ores.is_alien(ore) else DagboreEmblem.EMBER.lerp(Color.WHITE, 0.4)
	_glow.light_energy = 1.1
	_glow.omni_range = 3.0
	_glow.position = Vector3(0.0, 0.3, 0.9)
	add_child(_glow)


func prompt() -> String:
	return "" if is_mined or _busy else "[E] %s the %s" % ["Mine" if can_dig else "Look at", label().to_lower()]


func prompt_info() -> Dictionary:
	var tag := "%d%%" % roundi(100.0 * _struck / STRIKES) if _struck > 0 else ("RICH SEAM" if pieces > 1 else "")
	return {"verb": "Mine" if can_dig else "Examine", "name": label(), "tag": tag, "tag_color": Ores.color(ore).lightened(0.35)}


func label() -> String:
	return String(Items.DEFS[ore]["name"])


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, 0.1, 0.35))


func interact(player: Node) -> void:
	if is_mined or _busy:
		return
	if not can_dig:
		player.message.emit("%s. You'd need a pick to have it out." % label())
		return
	if (player.inventory as Inventory).how_many_fit(ore, pieces) < pieces:
		player.message.emit("You can't carry any more. Take the cage up, or put something down")
		return
	if not (player.stats as SurvivalStats).use_stamina(STAMINA):
		player.message.emit("Your arms won't lift it. Get your breath back.")
		return
	_busy = true
	await PickWork.strike(player, global_position, func() -> void: _hit(player))
	_busy = false


func _hit(player: Node) -> void:
	var before := _struck
	_struck = mini(_struck + PickWork.bite(player), STRIKES)
	var out := _struck >= STRIKES
	_sound.stream = load(SOUNDS + ("ore_%d.ogg" % randi_range(1, 3) if out else "pick_%d.ogg" % randi_range(1, 4)))
	_sound.play()
	_dust.restart()
	_chips.restart()
	player.shake(0.4)
	for i in range(before, _struck):
		_layers[i].visible = false
	if out:
		is_mined = true
		_go_dark()
		(player.inventory as Inventory).add(ore, pieces)
		mined.emit(self)


func _go_dark() -> void:
	if _glow:
		_glow.queue_free()
		_glow = null


## Had out on an earlier visit: no noise about it.
func set_mined() -> void:
	is_mined = true
	_struck = STRIKES
	for layer in _layers:
		layer.visible = false
	_go_dark()

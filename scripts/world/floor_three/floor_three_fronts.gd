class_name FloorThreeFronts
extends Node3D
## Floor 3 as the rest of the block sees it while it isn't loaded: fires and
## shapes through the holes in its fronts, each side's paint where the real
## ones are (WarGallery.MARKS), and now and then the flash of a gun. FloorThree
## hides it while the real thing's there. Like FloorTwoFronts, next floor up.

const GROUP := "floor_three_fronts"
const DEEP := 2.6
const FIRELIGHT := Color(1.0, 0.42, 0.13)
const GREENLIGHT := Color(0.25, 0.7, 0.52)
const REDLIGHT := Color(0.9, 0.12, 0.06)
const SEEN_FROM := 85.0
const FLASH_GAP := Vector2(0.09, 0.4)
const LULL := Vector2(9.0, 26.0)
## Further than this from the atrium, nobody's looking.
const FAR := 70.0

var _flashes: Array[OmniLight3D] = []
var _bang: AudioStreamPlayer3D
var _next := 5.0
var _left := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(GROUP)
	_bang = AudioStreamPlayer3D.new()
	_bang.bus = &"SFX"
	_bang.volume_db = -12.0
	_bang.unit_size = 6.0
	_bang.max_distance = 60.0
	_bang.max_polyphony = 4
	add_child(_bang)
	for side in 4:
		var root := Node3D.new()
		root.name = "Fronts" + Megablock.SIDE_NAMES[side].capitalize()
		root.transform = Megablock.side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(0.0, ThirdFloor.FLOOR_Y, 0.0))
		add_child(root)
		var batch := MeshBatch.new()
		var gaps := ThirdFloor.openings(side)
		for k in gaps.size():
			var glow := FIRELIGHT * 0.55 if k % 2 == 0 else (REDLIGHT if side == 0 else GREENLIGHT) * 0.4
			_room(batch, gaps[k], glow, 60 + side * 10 + k)
		batch.build(root, "Gaps", false)
		for entry: Array in WarGallery.MARKS[side]:
			MegablockKit.wall_decal(root, entry[0], Vector3(entry[1], entry[2], ThirdFloor.FACADE_Z - 0.014), RoomGrid.painted_size(entry[0], entry[3]), 180.0)
		for node in root.find_children("Decal_*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).visibility_range_end = SEEN_FROM
		if side % 2 == 0:
			var light := OmniLight3D.new()
			light.name = "Muzzle"
			light.light_color = Color(1.0, 0.75, 0.4)
			light.light_energy = 0.0
			light.omni_range = 11.0
			light.visible = false
			light.position = Vector3(5.0, 1.4, ThirdFloor.EDGE_Z + 1.4)
			root.add_child(light)
			_flashes.append(light)


## Somebody's always shooting up there.
func _process(delta: float) -> void:
	for light in _flashes:
		if light.visible:
			light.light_energy = move_toward(light.light_energy, 0.0, delta * 60.0)
			light.visible = light.light_energy > 0.0
	_next -= delta
	if _next > 0.0 or not is_visible_in_tree():
		return
	var eye := get_viewport().get_camera_3d()
	if eye == null or Vector2(eye.global_position.x, eye.global_position.z).length() > FAR:
		_next = 3.0
		return
	if _left <= 0:
		_left = _rng.randi_range(4, 14)
	_left -= 1
	_next = _rng.randf_range(FLASH_GAP.x, FLASH_GAP.y) if _left > 0 else _rng.randf_range(LULL.x, LULL.y)
	var light := _flashes[_rng.randi() % _flashes.size()]
	light.position.x = _rng.randf_range(-13.0, 15.0)
	light.light_energy = 5.0
	light.visible = true
	_bang.stream = GunSounds.shot(["pipe", "rattler", "pistol", "slam"][_rng.randi() % 4], INF)
	_bang.pitch_scale = _rng.randf_range(0.8, 1.1)
	_bang.global_position = light.global_position
	_bang.play()


## A shallow box behind a gap with a lit back wall, and things in the way.
func _room(batch: MeshBatch, gap: Vector2, glow: Color, rng_seed: int) -> void:
	var near := ThirdFloor.FACADE_Z + SecondFloor.FACADE_THICKNESS
	var far := near + DEEP
	var tall := ThirdFloor.UPPER_Y - ThirdFloor.FLOOR_Y
	var mid := (gap.x + gap.y) / 2.0
	var wide := gap.y - gap.x + 2.0
	var dark := MegablockKit.flat(Color(0.035, 0.03, 0.028))
	for k in 5:
		batch.quad(MegablockKit.window_glow(), Vector2(wide, tall / 5.0), Transform3D(Basis(Vector3.UP, PI), Vector3(mid, tall / 5.0 * (k + 0.5), far)), glow * lerpf(1.0, 0.16, k / 4.0))
	for s: float in [-1.0, 1.0]:
		batch.box_at(dark, Vector3(0.05, tall, DEEP), Vector3(mid + s * wide / 2.0, tall / 2.0, (near + far) / 2.0), false)
	batch.box_at(dark, Vector3(wide, 0.05, DEEP), Vector3(mid, tall, (near + far) / 2.0), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	BrutalistKit.sandbags(batch, Vector3(gap.x, 0.0, near + 1.0), Vector3(lerpf(gap.x, gap.y, 0.6), 0.0, near + 1.0), 4, false)
	for k in 4:
		var foot := Vector3(rng.randf_range(gap.x - 0.6, gap.y + 0.6), 0.0, far - 0.4)
		batch.rod(dark, 0.06, foot, foot + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(1.4, tall), 0.1))
	WarDamage.breach(batch, gap, near, rng)

class_name MaskWall
extends Node3D
## The wall of masks at the back of Men-ya, all of them looking at the door.
## Each time you come back, one of them isn't how you left it: turned over,
## looking the other way, weeping, repainted, or gone. Look closely at the
## right one and it counts; Isamu Kure takes an interest at three.
##
## The node is on the floor at the foot of the wall, facing +Z into the room.
## Which one has changed, and how, comes from how many times you've been, so
## it's the same after loading. DialogueState flags: "masks_visit" (visits
## finished), "masks_spotted_on" (the visit you last found it on) and
## "masks_spotted" (how many times you have).

const COLUMNS := 11
const ROWS := 5
const PITCH := Vector2(0.44, 0.58)
const LOWEST := 1.12
const ENOUGH := 3
## How far away you have to go before it counts as having left, in metres.
const AWAY := 13.0
const CHANGES: Array[String] = ["turned", "aside", "weeping", "repainted", "gone"]
## How often each carving is hung.
const MIX: Array[String] = ["fox", "demon", "old_man", "maiden", "blank", "fool", "fox", "tengu", "maiden", "demon", "old_man"]
const CALLED := {
	"blank": "A face with nothing on it. It's looking at you anyway.",
	"fox": "A fox. It knows something and it's enjoying that.",
	"demon": "A demon with a mouthful of gold. The eyes were done last.",
	"old_man": "An old man, laughing. You'd like to know what at.",
	"fool": "A fool, whistling at the ceiling.",
	"maiden": "A young woman. She's nearly smiling, or she's just stopped.",
	"tengu": "A mountain goblin. The nose arrives first.",
}
const FOUND := {
	"turned": "This one's upside down. It wasn't, last time.",
	"aside": "This one was looking at the door. Now it's looking at its neighbour.",
	"weeping": "Her face was dry the last time you were in. The paint's still wet.",
	"repainted": "Same face, same crack in the same place. It used to be another colour.",
	"gone": "There's a clean patch, a nail, and no mask. You remember there being one.",
}

## One for each mask: {carving, finish, at, size, hung}.
var masks: Array[Dictionary] = []
## The one that's different, or -1 on a first visit, and how.
var changed := -1
var change := ""
var spot: DagboreSpot

var _rack := MaskRack.new()
var _odd: Node3D
var _aimed := -1
var _was_in := false
var _player: Node3D


static func visit() -> int:
	return int(DialogueState.flags.get("masks_visit", 0))


static func spotted() -> int:
	return int(DialogueState.flags.get("masks_spotted", 0))


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	for row in ROWS:
		for column in COLUMNS:
			var carving := MIX[(column * 3 + row * 4) % MIX.size()]
			var finishes: Array = MaskKit.FINISHES[carving]
			# Bare wood and tears are rarer: they mean something here.
			var finish: String = finishes[rng.randi() % (finishes.size() - 1)]
			if finish == "crying":
				finish = "white"
			if rng.randf() < 0.08:
				finish = "wood"
			var pos := Vector3((column - (COLUMNS - 1) / 2.0) * PITCH.x, LOWEST + row * PITCH.y + (0.09 if column % 2 else 0.0), 0.12)
			pos += Vector3(rng.randf_range(-0.025, 0.025), rng.randf_range(-0.03, 0.03), 0.0)
			# Turned to the door, as far as the nail allows.
			var look := Vector3(-pos.x * 0.11, (pos.y - 1.6) * 0.13, rng.randf_range(-0.05, 0.05))
			var at := Transform3D(Basis.from_euler(Vector3(look.y, look.x, look.z)), pos)
			var size := rng.randf_range(1.22, 1.42) * (0.9 if carving in ["fox", "demon"] else 1.0)
			masks.append({"carving": carving, "finish": finish, "at": at, "size": size, "hung": _rack.add(carving, finish, at, size)})
	_rack.build(self, "Masks")
	spot = DagboreSpot.new()
	spot.name = "LookCloser"
	spot.verb = "Look at"
	spot.label = "Masks"
	spot.size = Vector3(COLUMNS * PITCH.x, 2.0, 1.5)
	spot.position.z = 1.15
	spot.use = look_at_mask
	add_child(spot)
	arrange()


## Hangs the wall as it should be on this visit.
func arrange() -> void:
	if changed >= 0:
		_rack.hide(masks[changed]["hung"], false)
	if _odd:
		_odd.queue_free()
		_odd = null
	changed = -1
	change = ""
	if visit() == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("men-ya %d" % visit())
	change = CHANGES[(visit() - 1) % CHANGES.size()]
	# Within a person's sight, and one it can happen to.
	var able: Array[int] = []
	for i in masks.size():
		if i / COLUMNS < 4 and (change != "weeping" or (masks[i]["carving"] == "maiden" and masks[i]["finish"] == "white")):
			able.append(i)
	changed = able[rng.randi() % able.size()]
	var mask := masks[changed]
	_rack.hide(mask["hung"], true)
	var carving: String = mask["carving"]
	var finish: String = mask["finish"]
	var at: Transform3D = mask["at"]
	match change:
		"turned":
			at.basis = at.basis * Basis(Vector3.BACK, PI)
		"aside":
			at.basis = at.basis * Basis(Vector3.UP, 0.85 if at.origin.x < 0.0 else -0.85)
			at.origin.z += 0.05
		"weeping":
			finish = "crying"
		"repainted":
			var others := (MaskKit.FINISHES[carving] as Array).filter(func(other: String) -> bool: return other != mask["finish"] and other != "crying")
			finish = others[rng.randi() % others.size()]
	if change == "gone":
		_odd = _bare_patch(at)
	else:
		_odd = MaskKit.hang(self, carving, finish, at, mask["size"])


## Where a mask has been: paler lacquer, and its nail.
func _bare_patch(at: Transform3D) -> Node3D:
	var batch := MeshBatch.new()
	var middle := Vector3(at.origin.x, at.origin.y, 0.012)
	batch.cylinder(MegablockKit.flat(Color(0.36, 0.06, 0.045), 0.5), 0.13, 0.006, Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3(0.85, 1.15, 1.0)), middle))
	batch.rod(FurnitureKit.bright_metal(), 0.006, middle + Vector3.UP * 0.08, middle + Vector3(0.0, 0.095, 0.05), true)
	var holder := Node3D.new()
	holder.name = "BarePatch"
	add_child(holder)
	batch.build(holder, "Patch", false)
	return holder


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		return
	var local := to_local(_player.global_position)
	if absf(local.x) < 2.6 and local.z > 0.0 and local.z < 7.6:
		_was_in = true
	elif _was_in and local.length() > AWAY:
		_was_in = false
		DialogueState.flags["masks_visit"] = visit() + 1
		arrange()
	if local.z > 0.0 and local.z < 3.0 and absf(local.x) < 3.0:
		_aim()


## The marker goes to whichever mask you're looking at.
func _aim() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := to_local(camera.global_position)
	var along := global_basis.inverse() * -camera.global_basis.z
	if along.z > -0.05:
		return
	var hit := from + along * ((0.15 - from.z) / along.z)
	aim_at(hit)


func aim_at(hit: Vector3) -> void:
	var best := INF
	for i in masks.size():
		var off := (masks[i]["at"] as Transform3D).origin - hit
		var far := Vector2(off.x, off.y).length_squared()
		if far < best:
			best = far
			_aimed = i
	spot.marker = (masks[_aimed]["at"] as Transform3D).origin + Vector3(0.0, 0.0, 0.2) - spot.position


func look_at_mask(player: Node) -> void:
	if _aimed < 0:
		return
	if _aimed != changed:
		player.emit_signal("message", CALLED[masks[_aimed]["carving"]])
		return
	player.emit_signal("message", FOUND[change])
	if int(DialogueState.flags.get("masks_spotted_on", 0)) == visit():
		return
	DialogueState.flags["masks_spotted_on"] = visit()
	DialogueState.flags["masks_spotted"] = spotted() + 1
	DialogueState.set_flag("masks_noticed")
	if spotted() >= ENOUGH and not DialogueState.has_flag("masks_gifted"):
		DialogueState.set_flag("masks_gift")

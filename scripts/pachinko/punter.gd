class_name Punter
extends Npc
## Somebody sat at one of Tengoku's machines, one hand on the dial and the
## other in the tray (PunterPose). They talk without looking round, and mutter
## at it now and then. TengokuLines.REGULARS says who they are; one of them
## only comes in once it's too late to go home.

const REMARK_GAP := Vector2(16.0, 42.0)
const EARSHOT := 7.0
const SEAT_BACK := 0.58

var number := 8
var night_only := false
var lines: Array = []
var _place := Transform3D.IDENTITY
var _parlour: TengokuParlour
var _remark_in := 0.0
var _clock: HiveClock


## Fills them in from one of TengokuLines.REGULARS, before they're added to
## the parlour.
func take_seat(spec: Dictionary, parlour: TengokuParlour) -> void:
	_parlour = parlour
	name = String(spec["id"]).to_pascal_case()
	npc_id = spec["id"]
	display_name = spec["name"]
	role = spec["role"]
	faction = spec.get("faction", "heights_dwellers")
	dialogue_id = spec["dialogue"]
	voice = spec["voice"]
	lines = spec["lines"]
	number = spec["machine"]
	night_only = spec.get("night_only", false)
	var worn := (spec["look"] as Dictionary).duplicate(true)
	worn["face"] = NpcCast.face_for(spec["face"])
	look = worn
	anchored = true
	_place = TengokuParlour.machine_at(number)
	position = _place * Vector3(0.0, 0.02, SEAT_BACK)
	_remark_in = randf_range(4.0, REMARK_GAP.y)


func _ready() -> void:
	super()
	var pose := PunterPose.new()
	pose.name = "PunterPose"
	pose.character = model
	pose.seat = TengokuKit.SEAT
	pose.lean = 0.2
	var foot := TengokuKit.MACHINE_FOOT
	pose.right_rest = _parlour.to_global(_place * Vector3(0.235, foot + 0.1, 0.19))
	pose.left_rest = _parlour.to_global(_place * Vector3(-0.16, foot + 0.09, 0.17))
	var skeleton := model.get_skeleton()
	if skeleton:
		skeleton.add_child(pose)
	var ahead := (_parlour.global_basis * _place.basis * Vector3.FORWARD).normalized()
	model.snap_facing(ahead)
	super.face(global_position + ahead * 2.0)
	_clock = HiveClock.find(get_tree())
	_keep_hours()


## They don't turn round. They might miss something.
func face(_point: Vector3) -> void:
	pass


func _keep_hours() -> void:
	if not night_only:
		return
	var here := _clock != null and _clock.curfew
	visible = here
	process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
	if _clock and not _clock.curfew_changed.is_connected(_on_curfew):
		_clock.curfew_changed.connect(_on_curfew)


func _on_curfew(_on: bool) -> void:
	_keep_hours()


func _physics_process(delta: float) -> void:
	super(delta)
	_remark_in -= delta
	if _remark_in > 0.0:
		return
	_remark_in = randf_range(REMARK_GAP.x, REMARK_GAP.y)
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if in_conversation or player == null or player.global_position.distance_to(global_position) > EARSHOT:
		return
	say(lines.pick_random() if _parlour.has_power() else "No. No no no. I was IN it.")

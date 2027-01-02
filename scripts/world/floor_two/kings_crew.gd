class_name KingsCrew
extends Node3D
## Everybody on Floor 2 (FloorTwo): the King and his security, the cooks,
## Tally over the books, Kings off shift, the junkies, and old Osk who still
## lives here. Also what they put up with:
##
## - The gallery, the barrack and the corridors are open to anyone who's
##   paid the toll.
## - The distillery isn't. Be seen in there without a pass (PASS_FLAG, from
##   the man on the gate) and you get one warning and WARNING_TIME to go.
##   Before any of that Slate stops you at the gate and says so (_hold_at_the_gate):
##   the first time you step up to it without a pass, and every time after
##   until you've got one or told him you're going in anyway.
## - Nobody takes the Kings' things: that post goes for you, there and then
##   or once it's been missed (KingsTheft).
##
## Fighting them, however it starts, costs you with the Kings once a visit
## and loses you the pass. Each post is a group, so a fight in the barrack
## doesn't bring the distillery.
##
## Positions are in KingsQuarter's space (FloorThreeStair's for its two), and
## people stand straight under here, as they turn to face world directions.

const GROUP := "kings_crew"
const FACTION := "kronos_kings"
const PASS_FLAG := "kings_still_pass"
## The Kings like you well enough to let you see the King for nothing.
const LIKED_FLAG := "kings_two_liked"
## Only set while Slate's stopping you, to pick what he opens with.
const HELD_FLAG := "kings_gate_held"
const LIKED := 15
const FIGHT_STANDING := -12
const WARNING_TIME := 5.0
const LOOK_EVERY := 0.2
## Stepping past `z` between these `x`s is walking up to the King's gate.
const GATE_X := Vector2(-3.2, 2.0)
const GATE_Z := Vector2(20.25, 24.5)
## Where Slate puts you back to, and how far you go before a dare's forgotten.
const GATE_BACK := 19.5
const GATE_FORGET := 8.0
const REMARK_GAP := Vector2(5.0, 12.0)
const REMARK_RANGE := 13.0
## People further off than this aren't drawn or run.
const FAR := 42.0

const BARRACK := "kings_two_barrack"
const HALLS := "kings_two_halls"
const STILL := "kings_two_still"
const STAIR := "kings_two_stair"
const LANDING := "kings_two_landing"
## On the lift toll, and round the south side (both SouthFolk).
const LIFTS := "kings_two_lifts"
const SOUTH := "kings_two_south"

const JUNKIE_OUTFITS: Array = [
	["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"],
	["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes02"],
	["male_worksuit01", "toigo_ankle_boots_male"],
	["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02", "wdg_scruffy_beard"],
]

## [post, name, at, looks at, armed, face seed].
const GUARDS: Array = [
	# Outside the stair doors, the first you see of them (KingsLanding).
	[LANDING, "LandingMan", Vector3(-0.9, 0.0, -18.42), Vector3(-3.6, 0.0, -19.4), true, 6012],
	[LANDING, "LandingFire", Vector3(1.3, 0.0, -18.72), Vector3(-2.6, 0.0, -19.4), false, 6023],
	# On the corner, and by the fire outside the barrack.
	[LANDING, "CornerMan", Vector3(20.5, 0.0, -20.5), Vector3(12.0, 0.0, -18.4), true, 6034],
	[BARRACK, "BreachFire", Vector3(18.6, 0.0, -10.75), Vector3(17.4, 0.0, -9.6), false, 6045],
	# On the distillery's gate, out on the gallery.
	[STILL, "GateLeft", Vector3(-3.5, 0.0, 20.2), Vector3(-3.5, 0.0, 10.0), true, 6101],
	[STILL, "GateRight", Vector3(2.3, 0.0, 20.2), Vector3(2.3, 0.0, 10.0), true, 6112],
	# Inside it.
	[STILL, "SandbagsLeft", Vector3(-3.3, 0.0, 25.7), Vector3(-1.2, 0.0, 20.0), true, 6123],
	[STILL, "SandbagsRight", Vector3(2.1, 0.0, 25.7), Vector3(0.4, 0.0, 20.0), true, 6134],
	[STILL, "StillsMan", Vector3(-10.7, 0.0, 34.4), Vector3(-10.4, 0.0, 24.0), true, 6145],
	[STILL, "LabMinder", Vector3(2.9, 0.0, 35.7), Vector3(1.6, 0.0, 28.0), true, 6156],
	[STILL, "KingsLeft", Vector3(-3.7, 0.0, 38.9), Vector3(-2.4, 0.0, 24.0), true, 6167],
	[STILL, "KingsRight", Vector3(2.5, 0.0, 38.9), Vector3(1.2, 0.0, 24.0), true, 6178],
	# In the barrack.
	[BARRACK, "BreachMan", Vector3(23.0, 0.0, -3.9), Vector3(18.0, 0.0, -7.0), true, 6201],
	[BARRACK, "PinMan", Vector3(35.8, 0.0, -16.0), Vector3(30.0, 0.0, -15.6), true, 6212],
	[BARRACK, "RepBench", Vector3(24.4, 0.0, -1.0), Vector3(24.4, 0.0, 3.0), false, 6223],
	[BARRACK, "RepWeights", Vector3(28.4, 0.0, -0.4), Vector3(26.0, 0.0, 0.4), false, 6234],
	# Along the corridors and on the flats that matter.
	[HALLS, "HallMan", Vector3(28.7, 0.0, 17.0), Vector3(26.0, 0.0, 12.0), true, 6301],
	[HALLS, "StoreMan", Vector3(31.0, 0.0, 14.6), Vector3(29.6, 0.0, 13.2), false, 6312],
	[HALLS, "TallysMan", Vector3(30.5, 0.0, 17.3), Vector3(30.2, 0.0, 20.0), true, 6323],
	[HALLS, "BackHallMan", Vector3(14.6, 0.0, 29.8), Vector3(20.0, 0.0, 28.4), true, 6334],
]
## On the stair to Floor 3, in FloorThreeStair's space.
const STAIR_GUARDS: Array = [
	[STAIR, "StairLeft", Vector3(-3.3, 0.0, 22.2), Vector3(-0.6, 0.0, 20.5), true, 6401],
	[STAIR, "StairRight", Vector3(2.3, 0.0, 22.2), Vector3(-0.6, 0.0, 19.0), true, 6412],
]
const WARM := "npc/Warm_Hands"
const LOOK_ROUND := "npc/Idle_Look_Around"
const WEARY := "npc/Idle_Weary"
## Who doesn't just stand there: name -> places after his post, each [at, looks at,
## seconds, how he stands]. The ones by the stair doors go no further than
## you'd see them.
const BEATS := {
	"LandingMan": [[Vector3(7.4, 0.0, -18.75), Vector3(7.4, 0.0, -10.0), Vector2(9.0, 16.0), ""], [Vector3(1.6, 0.0, -20.1), Vector3(-3.0, 0.0, -19.2), Vector2(6.0, 12.0), ""]],
	"LandingFire": [[Vector3(2.15, 0.0, -18.85), Vector3(2.95, 0.0, -18.5), Vector2(12.0, 22.0), WARM], [Vector3(-1.9, 0.0, -20.3), Vector3(-3.6, 0.0, -20.6), Vector2(6.0, 12.0), LOOK_ROUND], [Vector3(6.2, 0.0, -18.7), Vector3(6.2, 0.0, -10.0), Vector2(7.0, 13.0), "npc/Idle_Wait"]],
	"CornerMan": [[Vector3(12.4, 0.0, -18.8), Vector3(12.4, 0.0, -10.0), Vector2(8.0, 15.0), ""], [Vector3(18.8, 0.0, -14.6), Vector3(10.0, 0.0, -14.0), Vector2(8.0, 15.0), ""]],
	"BreachFire": [[Vector3(18.8, 0.0, -4.0), Vector3(10.0, 0.0, -4.0), Vector2(7.0, 14.0), LOOK_ROUND], [Vector3(20.3, 0.0, -6.6), Vector3(26.0, 0.0, -7.4), Vector2(6.0, 12.0), "npc/Idle_Wait"]],
	"StillsMan": [[Vector3(-10.5, 0.0, 25.6), Vector3(-7.6, 0.0, 27.4), Vector2(8.0, 14.0), ""], [Vector3(-10.6, 0.0, 40.2), Vector3(-13.6, 0.0, 38.0), Vector2(8.0, 14.0), ""]],
	"LabMinder": [[Vector3(2.4, 0.0, 29.6), Vector3(6.0, 0.0, 29.4), Vector2(8.0, 14.0), ""], [Vector3(2.4, 0.0, 33.4), Vector3(6.0, 0.0, 33.0), Vector2(8.0, 14.0), ""]],
	"King": [[Vector3(-2.9, KingsDistillery.DAIS_Y, 40.7), Vector3(-7.6, 0.0, 36.0), Vector2(8.0, 16.0), ""], [Vector3(1.2, KingsDistillery.DAIS_Y, 40.7), Vector3(5.0, 0.0, 34.0), Vector2(8.0, 16.0), ""]],
	"BreachMan": [[Vector3(23.0, 0.0, 5.6), Vector3(28.0, 0.0, 4.0), Vector2(8.0, 14.0), ""], [Vector3(28.6, 0.0, -4.6), Vector3(26.0, 0.0, -9.0), Vector2(8.0, 14.0), ""]],
	"HallMan": [[Vector3(27.5, 0.0, 11.4), Vector3(27.9, 0.0, 4.0), Vector2(8.0, 14.0), ""], [Vector3(27.4, 0.0, 20.6), Vector3(27.9, 0.0, 27.0), Vector2(8.0, 14.0), ""]],
	"BackHallMan": [[Vector3(25.6, 0.0, 28.7), Vector3(27.9, 0.0, 20.0), Vector2(8.0, 14.0), LOOK_ROUND], [Vector3(12.4, 0.0, 28.4), Vector3(12.9, 0.0, 20.0), Vector2(8.0, 14.0), "npc/Idle_Wait"]],
}
## How long they're at their posts between times.
const AT_POST := Vector2(12.0, 24.0)
## The cooks' bunks, by the still: the middle of each. Heads to the wall.
const COOKS_BUNKS: Array[Vector3] = [Vector3(-10.4, 0.0, 43.1), Vector3(-9.1, 0.0, 43.1), Vector3(-7.8, 0.0, 43.1), Vector3(-6.5, 0.0, 43.1)]
const BUNK_TOP := 0.5
const GUARD_LINES := {
	STILL: ["Hands where I can count 'em.", "King's in.", "Don't breathe the steam. That's ours.", "Doc says don't touch the glass. So don't.", "Two hundred pins by shift end. Or eleventy. Whatever's more."],
	BARRACK: ["Kings' floor. Walk small.", "You lift, bro?", "Nobody touch my bunk.", "Whose turn is it on the bench? Mine. It's mine.", "Skinny on the floor."],
	HALLS: ["Rents are due.", "Keep walking.", "Seen Tannis? Nobody's seen Tannis.", "Doors stay open. King's rule.", "Don't lean on the boards. They're busy."],
	LANDING: ["You're on two now. Two's ours.", "Court's across the way. Don't go in the Court.", "Bunks are straight round. Wipe your feet. Joke. Don't.", "Toll's downstairs. Up here you just behave.", "Boards are up. Jakob can't shoot wood. Well, he can. That's all he can shoot."],
	STAIR: ["Hear that? That's three.", "Hold it. Hold it... nah. Pipes.", "They were on the landing again last night.", "King says it'll be done by tomorrow. He said that yesterday."],
	LIFTS: ["Lift's twenty.", "No lift yet. Still twenty.", "I heard it move. Did you hear it move?", "Nobody goes round the barrier. AROUND it. Not round it.", "First one out of that lift gets the pole."],
	SOUTH: ["Rents Friday. It's always Friday.", "That door's held. So's that one.", "Sabo's is protected. By me. From me.", "Tenants' side. Don't get comfy.", "Keep your face out of the looking hole. It's for looking.", "Something's knocking in the pipes. I don't do pipes."],
}
const JUNKIE_LINES: Array = ["Got a pin? Half a pin?", "It's loud. Is it loud?", "I used to lift. I did.", "Just till Friday.", "He said if I carry the crates. He said.", "Cold. Cold, cold, cold."]

var quarter: KingsQuarter
var stair: FloorThreeStair
var south: SouthRows
var king: TheKing
var theft: KingsTheft
var guards: Array[KingsSentry] = []
var people: Array[Npc] = []

var _player: Node3D
var _map := RID()
var _region := RID()
var _look_in := 0.0
var _remark_in := 6.0
var _warned := -1.0
var _fought := false
## On the gallery's side of the King's gate, so the next step is through it.
var _outside_gate := true
## You've told Slate you're going in whatever he says.
var _dared := false


static func find(tree: SceneTree) -> KingsCrew:
	return tree.get_first_node_in_group(GROUP) as KingsCrew if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	_size_up()
	for entry: Array in GUARDS:
		_guard(entry, quarter.transform)
	for entry: Array in STAIR_GUARDS:
		_guard(entry, stair.transform)
	_named_guards()
	_add_king()
	_walk_beats()
	_add_cooks()
	_add_residents()
	_add_off_shift()
	_add_junkies()
	theft = KingsTheft.new()
	theft.name = "Theft"
	theft.crew = self
	add_child(theft)


func _exit_tree() -> void:
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)
	_region = RID()
	_map = RID()


## Bakes the one navigation mesh everyone up here uses, from all of Floor 2's
## collision. Called once it's all standing (FloorTwo).
func bake() -> void:
	var from := Vector3(-24.0, SecondFloor.FLOOR_Y - 0.5, -48.0)
	var to := Vector3(56.0, SecondFloor.FLOOR_Y + 2.6, 43.0)
	var mesh := NpcNavigation.bake_mesh(get_parent(), AABB(from, to - from), 0.5)
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_region, _map)
	NavigationServer3D.region_set_navigation_mesh(_region, mesh)
	for guard in guards:
		guard._build_navigation()


func nav_map() -> RID:
	return _map


## How to walk from one place to another up here (world), ending exactly at
## `to`. The labs are too tight for the navigation mesh, so it's by their
## doors in and out of those; and round the end of the vats to the bunks.
func way(from: Vector3, to: Vector3) -> Array[Vector3]:
	var here := quarter.to_local(from)
	var there := quarter.to_local(to)
	var out: Array[Vector3] = []
	var lab := _lab_at(here)
	var other := _lab_at(there)
	if lab == other and lab >= 0:
		return [to]
	if lab >= 0:
		out.append_array(_through(lab, false))
	var into: Array[Vector3] = []
	if other >= 0:
		into = _through(other, true)
	var legs: Array[Vector3] = []
	if _by_the_bunks(here) and here.y < 0.2:
		legs.append(ROUND_VATS)
	elif _by_the_bunks(there):
		legs.append(ROUND_VATS)
	if not into.is_empty():
		legs.append(into[0])
	var points: Array[Vector3] = []
	for point in out:
		points.append(quarter.to_global(point))
	var last := points[-1] if not points.is_empty() else from
	for k in legs.size() + (1 if into.is_empty() else 0):
		var next := quarter.to_global(legs[k]) if k < legs.size() else to
		var path := NavigationServer3D.map_get_path(_map, last, next, true) if _map.is_valid() else PackedVector3Array()
		for n in path.size():
			# Its ends only count if they're a step off where it's really from and to.
			var end := last if n == 0 else next if n == path.size() - 1 else Vector3.INF
			if end == Vector3.INF or Vector2(path[n].x - end.x, path[n].z - end.z).length() > 0.2:
				points.append(Vector3(path[n].x, next.y, path[n].z))
		points.append(next)
		last = next
	if not into.is_empty():
		points.append(quarter.to_global(into[1]))
		points.append(to)
	return points


const ROUND_VATS := Vector3(-5.8, 0.0, 38.4)


static func _by_the_bunks(at: Vector3) -> bool:
	return at.z > 40.0 and at.x < -4.8 and at.x > -11.6


static func _lab_at(at: Vector3) -> int:
	if at.x < KingsDistillery.LAB_X:
		return -1
	for k in KingsDistillery.LABS.size():
		if at.z > KingsDistillery.LABS[k] and at.z < KingsDistillery.LABS[k] + KingsDistillery.LAB.y:
			return k
	return -1


## Either side of a lab's curtain, in the order you'd pass them.
static func _through(k: int, inward: bool) -> Array[Vector3]:
	var along := KingsDistillery.LABS[k] + (KingsLabs.DOOR.x + KingsLabs.DOOR.y) / 2.0
	var outside := Vector3(KingsDistillery.LAB_X - 0.9, 0.0, along)
	var inside := Vector3(KingsDistillery.LAB_X + 0.8, 0.0, along)
	if inward:
		return [outside, inside]
	return [inside, outside]


# --- Watching ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_hold_at_the_gate()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_draw_near()
		_size_up()
		_mind_the_still(LOOK_EVERY)
		theft.look(LOOK_EVERY)
	_remark_in -= delta
	if _remark_in <= 0.0:
		_remark_in = randf_range(REMARK_GAP.x, REMARK_GAP.y)
		_somebody_speaks()


func _draw_near() -> void:
	var eye := _player.global_position
	for person: Node3D in (guards as Array) + (people as Array):
		# Anyone in a fight is in it however far off he is.
		var near := person.global_position.distance_to(eye) < FAR or (person is KingsSentry and (person as KingsSentry).is_engaged())
		if person.visible != near:
			person.visible = near
			person.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED


## Keeps LIKED_FLAG in step with where you stand with the Kings, for the
## conversations.
func _size_up() -> void:
	var relations := _player.get("relations") as Relations if _player else null
	if relations and relations.standing(FACTION) >= LIKED:
		DialogueState.set_flag(LIKED_FLAG)
	else:
		DialogueState.clear_flag(LIKED_FLAG)


## The player's inside the distillery's walls.
func in_distillery() -> bool:
	var at := quarter.global_transform.affine_inverse() * _player.global_position
	return KingsQuarter.DISTILLERY.has_point(Vector2(at.x, at.z)) and at.y > -1.0


## Slate steps in front of anyone going in to the King without a pass, and
## they hear what happens to people who do before they can.
func _hold_at_the_gate() -> void:
	var at := quarter.global_transform.affine_inverse() * _player.global_position
	if absf(at.y) > 2.0:
		return
	if at.z < GATE_Z.x or at.z > GATE_Z.y or at.x < GATE_X.x or at.x > GATE_X.y:
		# In by the back way, or well inside: it's too late to be stopped.
		_outside_gate = at.z < GATE_Z.x
		if _dared and _outside_gate and Vector2(at.x + 0.6, at.z - KingsQuarter.DISTILLERY.position.y).length() > GATE_FORGET:
			_dared = false
		return
	if not _outside_gate or _dared or DialogueState.has_flag(PASS_FLAG) or _player.get("input_locked") or _player.get("stats").dead:
		return
	var slate := get_node_or_null("F2GateLeft") as KingsSentry
	if slate == null or not slate.is_up() or slate.in_conversation or guards.any(func(guard: KingsSentry) -> bool: return guard.is_engaged()):
		return
	# A hand in the chest, back to where he wants them.
	var back := quarter.to_global(Vector3(clampf(at.x, GATE_X.x + 0.9, GATE_X.y), at.y, GATE_BACK))
	_player.set("velocity", Vector3.ZERO)
	DialogueState.set_flag(HELD_FLAG)
	DialogueBox.open_for(slate, _player)
	DialogueState.clear_flag(HELD_FLAG)
	create_tween().tween_property(_player, "global_position", back, 0.25)


func _mind_the_still(step: float) -> void:
	if not in_distillery() or DialogueState.has_flag(PASS_FLAG):
		_warned = -1.0
		return
	if _player.get("input_locked") or is_fighting(STILL):
		return
	var witness := _seen_by(STILL)
	if _warned >= 0.0:
		_warned -= step
		if _warned <= 0.0 and witness:
			witness.provoke()
			_warned = -1.0
		elif _warned < 0.0:
			_warned = 0.0  # Lost sight of you: the next one to see you goes for you.
		return
	if witness:
		_warned = WARNING_TIME
		witness.warn(["Oi. Nobody sees the King without asking. OUT.", "Who let the skinny in? Out. Now.", "You're not on the list. There's no list. OUT."].pick_random())


## Every box the Kings call theirs is watched from now on (FloorTwo).
func settle_boxes() -> void:
	theft.settle()


func player() -> Node3D:
	return _player


## A kindness, or not (FloorTwoLines).
func dialogue_action(action: String, player: Node) -> String:
	var karma: Karma = player.get("karma")
	match action:
		"osk_rent":
			karma.record("Paid old Osk Tamm's rent to the Kings", 4)
		"wren_food":
			karma.record("Fed a junkie in the Kings' barrack", 3)
		"wren_pin":
			karma.record("Gave a junkie another pin", -3)
		"gate_dare":
			_dared = true
		"theft_pay", "theft_deny":
			return theft.answer(action)
	return ""


## How many things are in a box (SouthFolk, Sabos, WarCrew).
static func _count(box: Stash) -> int:
	var total := 0
	for id: String in box.contents:
		total += int(box.contents[id])
	return total


func _seen_by(post: String) -> KingsSentry:
	for guard in guards:
		if guard.crew == post and guard.sees_player():
			return guard
	return null


## Whether there's a fight on, with one post or any of them.
func is_fighting(post := "") -> bool:
	return guards.any(func(guard: KingsSentry) -> bool: return post in ["", guard.crew] and guard.is_engaged())


## The nearest of a post still standing, or null.
func nearest_guard(post: String) -> KingsSentry:
	var best: KingsSentry = null
	var near := INF
	for guard in guards:
		var distance := guard.global_position.distance_to(_player.global_position)
		if guard.crew == post and guard.is_up() and distance < near:
			best = guard
			near = distance
	return best


## Everyone up here and the player, for looking past.
func bodies() -> Array[RID]:
	var result: Array[RID] = [(_player as CollisionObject3D).get_rid()]
	for person: CollisionObject3D in (guards as Array) + (people as Array):
		result.append(person.get_rid())
	return result


func _on_engaged(engaged: bool) -> void:
	if not engaged:
		return
	DialogueState.clear_flag(PASS_FLAG)
	if _fought:
		return
	_fought = true
	var relations := _player.get("relations") as Relations
	if relations:
		relations.change(FACTION, FIGHT_STANDING)


func _somebody_speaks() -> void:
	if _player.get("input_locked") or guards.any(func(guard: KingsSentry) -> bool: return guard.is_engaged()):
		return
	var near: Array = []
	for person: Node3D in (guards as Array) + (people as Array):
		if person.global_position.distance_to(_player.global_position) < REMARK_RANGE:
			near.append(person)
	near.shuffle()
	for person: Node3D in near:
		if person.call("remark"):
			return


# --- Who's here --------------------------------------------------------------------------

func _guard(entry: Array, frame: Transform3D) -> KingsSentry:
	var guard := KingsSentry.new()
	if not entry[4]:
		guard.make_rep()
	var seeded: int = entry[5]
	var tall := 1.06 + 0.012 * (seeded % 7)
	var body := {
		"height": tall if entry[4] else tall - 0.05, "build": 1.24 + 0.02 * (seeded % 6) if entry[4] else 1.14,
		"face": NpcCast.face_for({"seed": seeded, "race": ["caucasian", "african", "asian"][seeded % 3], "age": 0.25 + 0.05 * (seeded % 5)}),
	}
	# Counted along, so nobody matches the man next to him.
	var k := guards.size()
	guard.look = KingsLook.guard(k, body) if entry[4] else KingsLook.gym(k, body)
	guard.voice = {"pitch": 76.0 + seeded % 23, "vowels": ["aou", "aoe"][seeded % 2], "rasp": 0.45, "rate": 0.9}
	guard.lines.assign(GUARD_LINES[entry[0]])
	guard.examine = "One of the Kings' own, taped, strapped and about twice as wide as he needs to be."
	_post(guard, entry[0], entry[1], frame * (entry[2] as Vector3), frame * (entry[3] as Vector3))
	return guard


## Stands `guard` at `at` looking toward `toward` (world space).
func _post(guard: KingsSentry, post: String, node_name: String, at: Vector3, toward: Vector3) -> void:
	guard.name = "F2" + node_name
	guard.crew = post
	guard.home = at
	guard.position = at
	guard.lurk_facing = (toward - at).normalized()
	guard.ground = nav_map
	guard.add_to_group(GameMusic.ENEMY_GROUP)
	add_child(guard)
	guard.engaged_changed.connect(_on_engaged)
	if _player:
		guard.bind(_player, _player.get("stats"))
	guards.append(guard)


## The ones with names and something to say. Set after they're up, so they're
## given their talk zones here.
func _named_guards() -> void:
	_give_talk("F2GateLeft", "kings_two_slate", "Slate", "Doorman", "kings_two_gate", "Slate by name. He's got a list in his fist, folded small. It's a shopping list. He holds it up to people's faces and looks from one to the other, and it seems to work.")
	_give_talk("F2PinMan", "kings_two_ounce", "Ounce", "Pin man", "kings_two_pins", "A King with a table, which makes him important. He moves the pins from the left rack to the right one, counting under his breath, and then he moves them back.")
	_give_talk("F2StairLeft", "kings_two_brick", "Brick", "Stair guard", "kings_two_stair", "There's plaster dust in his hair and a dent in his pauldron the size of a fist. He sits down when he thinks nobody's looking, and gets up again whenever something goes bang.")


func _walk_beats() -> void:
	for guard_name: String in BEATS:
		var guard := get_node("F2" + guard_name) as KingsSentry
		var stops: Array = [[guard.home, guard.home + guard.lurk_facing * 4.0, AT_POST, ""]]
		for stop: Array in BEATS[guard_name]:
			stops.append([quarter.transform * (stop[0] as Vector3), quarter.transform * (stop[1] as Vector3), stop[2], stop[3]])
		guard.walk_beat(stops, way)


func _give_talk(node_name: String, id: String, called: String, role: String, dialogue: String, examine: String) -> void:
	var guard := get_node(node_name) as KingsSentry
	guard.npc_id = id
	guard.display_name = called
	guard.role = role
	guard.dialogue_id = dialogue
	guard.examine = examine
	var zone := NpcTalkZone.new()
	zone.name = "TalkZone"
	zone.npc = guard
	zone.radius = KingsEnforcer.TALK_RADIUS
	zone.marker_height = KingsEnforcer.TALK_MARKER_HEIGHT
	guard.add_child(zone)


func _add_king() -> void:
	king = TheKing.new()
	_post(king, STILL, "King", quarter.transform * KingsDistillery.KING_AT, quarter.transform * Vector3(-0.6, 0.0, 20.0))


func _add_cooks() -> void:
	var bench := func(k: int) -> Vector3: return Vector3(6.95, 0.0, KingsDistillery.LABS[k] + 2.0)
	for k in 3:
		var at: Vector3 = bench.call(k)
		var cook := _person({
			"id": "kings_cook_%d" % k, "role": "Cook", "faction": FACTION, "rounds": _cooking(k), "idle": ["Idle", "Idle_Hands_On_Hips", "Idle"][k],
			"look": {
				"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "boots": Color(0.35, 0.34, 0.32),
				"top": [Color(0.6, 0.58, 0.5), Color(0.45, 0.5, 0.48), Color(0.55, 0.48, 0.4)][k], "bald": k == 1,
				"height": 0.96 + 0.02 * k, "build": 0.94,
				"gear": [["respirator", Color(0.9, 0.55, 0.15)], ["goggles", Color(1.0, 0.6, 0.2)], ["apron", Color(0.16, 0.15, 0.14)]],
			},
			"face": {"seed": 6501 + k * 7, "age": 0.3 + 0.15 * k},
			"voice": {"pitch": 128.0 + k * 14.0, "vowels": "eia", "rasp": 0.25, "rate": 1.1},
			"examine": "A cook in a rubber apron, eyes on the flask. The back of the respirator's been signed by everybody who wore it before.",
			"lines": ["That was all my work in that flask. All of it!", "Is it the fuse? Tell me it's the fuse.", "King's going to want somebody's arms for this.", "It sets, when it's cold. We'll have to CHIP it out."] if KingsLabs.is_dark() else ["Just a bit warmer. Just a BIT.", "Don't bump the bench. Please don't bump the bench.", "That's cloudy. Doc? It's cloudy.", "Mask on or get out."],
		}, at, at + Vector3(2.0, 0.0, 0.1))
		_give_bed(cook as KingsHand, k)
	var pell: Vector3 = bench.call(3)
	var doc := _person({
		"rounds": _cooking(3), "id": "kings_doc_pell", "name": "Doc Pell", "role": "Head cook", "dialogue": "kings_two_pell", "idle": "Idle_Hands_Behind", "faction": FACTION,
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "boots": Color(0.35, 0.34, 0.32),
			"top": Color(0.72, 0.7, 0.62), "hair": Color(1.5, 1.45, 1.4), "height": 0.97, "build": 0.84,
			"gear": [["goggles", Color(0.6, 0.8, 0.9)], ["apron", Color(0.12, 0.12, 0.13)]],
		},
		"face": {"seed": 6531, "race": "caucasian", "age": 0.9},
		"voice": {"pitch": 118.0, "vowels": "eai", "rasp": 0.3, "rate": 1.0},
		"examine": "Thin, old and upright, in a rubber apron somebody's hosed down. Shiny scars run up both hands and under the cuffs. The only person on this floor who's looked at a clock today.",
		"lines": ["I can't distil in the dark. Nobody can distil in the dark.", "There's about a week of it left in the block. Then we'll all see.", "I had a pension."] if KingsLabs.is_dark() else ["Not that one. The other one. The one that ISN'T on fire.", "I had a pension.", "Lab two, that's boiling. It should not be boiling."],
	}, pell, pell + Vector3(2.0, 0.0, 0.0))
	_give_bed(doc as KingsHand, 3)


## A cook's day: the first is what they do at the middle of the bench, and
## the rest their other stops (KingsHand). Each batch is carried on to the next
## lab along, and Doc Pell looks in on all three.
static func _cooking(k: int) -> Array:
	var z := KingsDistillery.LABS[k]
	var stop := func(x: float, along: float, look_x: float, look_along: float, holds: Array, more := {}) -> Dictionary:
		var made := {"at": Vector3(x, 0.0, z + along), "look": Vector3(look_x, 0.0, z + look_along), "do": holds}
		made.merge(more)
		return made
	var carried := {"time": Vector2(3.0, 5.0), "with": true}
	if KingsLabs.is_dark():
		# Nothing to stir. They stand about in what light there is, and have it out.
		return [
			["", "argue"],
			stop.call(5.3, 2.2, 7.0, 2.2, ["", "explain"], {"time": Vector2(9.0, 16.0)}),
			stop.call(6.95, 2.95, 8.0, 3.05, ["counter", ""], {"time": Vector2(8.0, 14.0)}),
		]
	match k:
		0:
			return [
				["screw", "counter", ""],
				stop.call(6.95, 1.35, 8.0, 1.35, ["counter", "screw"]),
				stop.call(6.95, 2.95, 8.0, 3.05, ["counter", ""]),
				stop.call(5.3, 1.35, 5.3, 0.4, ["counter", "chop"]),
				stop.call(5.3, 2.9, 5.2, 3.7, ["rummage", "screw"], {"time": Vector2(6.0, 11.0), "take": "crate", "then": 5}),
				stop.call(5.2, 4.5 + 1.75, 5.3, 4.5 + 0.4, ["pick_up"], carried),
			]
		1:
			return [
				["stir", "stir", "counter"],
				stop.call(6.95, 1.35, 7.8, 0.95, ["stir", ""]),
				stop.call(6.95, 2.95, 8.0, 2.99, ["stir", "counter"]),
				stop.call(5.6, 1.35, 5.4, 0.4, ["chop", "counter"]),
				stop.call(5.75, 2.8, 5.9, 3.7, ["screw"], {"time": Vector2(6.0, 11.0), "take": "crate", "then": 5}),
				stop.call(5.2, 4.5 + 1.75, 5.3, 4.5 + 0.4, ["pick_up"], carried),
			]
		2:
			return [
				["chop", "counter", ""],
				stop.call(6.95, 1.2, 8.0, 1.0, ["chop", "counter"]),
				stop.call(6.95, 2.75, 8.0, 3.05, ["hammer", "chop"]),
				stop.call(5.3, 1.35, 5.3, 0.4, ["counter"]),
				stop.call(6.6, 2.9, 6.9, 3.7, ["counter", ""], {"time": Vector2(6.0, 11.0), "take": "crate", "then": 5}),
				stop.call(5.2, 4.5 + 1.75, 5.3, 4.5 + 0.4, ["pick_up"], carried),
			]
	return [
		["counter", "type", ""],
		stop.call(6.95, 1.0, 8.0, 0.75, ["counter", ""]),
		stop.call(5.3, 1.35, 5.3, 0.4, ["counter", "type"]),
		stop.call(5.5, 2.95, 6.4, 3.1, ["pick_up", "counter"], {"time": Vector2(6.0, 11.0)}),
		# Out to see what the others are doing wrong.
		stop.call(5.3, 2.2 - 4.5, 7.6, 2.0 - 4.5, ["", "explain"], {"time": Vector2(8.0, 14.0)}),
		stop.call(5.3, 2.2 - 9.0, 7.6, 2.0 - 9.0, ["explain", ""], {"time": Vector2(8.0, 14.0)}),
		stop.call(5.3, 2.2 - 13.5, 7.6, 2.0 - 13.5, ["", "argue"], {"time": Vector2(8.0, 14.0)}),
	]


func _add_residents() -> void:
	_person({
		"id": "kings_tally", "name": "Tally", "role": "Bookkeeper", "dialogue": "kings_two_tally", "idle": "Idle_Arms_Crossed",
		"look": {
			"outfit": ["toigo_male_suit_3", "shoes03"], "top": Color(0.62, 0.5, 0.42), "hair": Color(0.2, 0.16, 0.14), "height": 0.88, "build": 0.86,
			"gear": [["scarf", BrutalistKit.KINGS_RED]],
		},
		"face": {"seed": 6601, "race": "asian", "age": 0.45},
		"voice": {"pitch": 164.0, "vowels": "eia", "rasp": 0.05, "rate": 1.15},
		"examine": "Small, neat and dry in a room built for people twice the size. The ledger's in ink. Every other number on this floor is a guess, and Tally knows by how much.",
		"lines": ["Kin, Kin, Kin... no, that's a button.", "There is no such number as eleventy.", "Late, late, paid, late."],
	}, Vector3(36.1, 0.0, 19.4), Vector3(32.0, 0.0, 19.4))
	_person({
		"id": "floor_two_osk", "name": "Osk Tamm", "role": "Old tenant", "dialogue": "kings_two_osk", "faction": "heights_dwellers", "idle": "Idle_Hands_Behind",
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03", "rehmanpolanski_beard_viking"], "top": Color(0.42, 0.44, 0.36), "hair": Color(1.5, 1.5, 1.5), "height": 0.94, "build": 0.95},
		"face": {"seed": 6611, "race": "caucasian", "age": 0.95},
		"voice": {"pitch": 104.0, "vowels": "oua", "rasp": 0.35, "rate": 0.8},
		"examine": "Eighty if he's a day, in a jumper that's more darn than jumper. His floor's swept. It's the only one up here that is.",
		"lines": ["Mind the rug.", "They've had the door off again.", "I like my window. They can't have my window."],
	}, Vector3(24.3, 0.0, 19.0), Vector3(27.0, 0.0, 19.4))
	_person({
		"id": "kings_mess_cook", "role": "Kings' cook", "idle": "Idle_Hands_On_Hips",
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "toigo_ankle_boots_male"], "top": Color(0.6, 0.57, 0.5), "bald": true, "height": 1.05, "build": 1.36, "gear": [["apron", Color(0.55, 0.5, 0.42)]]},
		"face": {"seed": 6621, "age": 0.5}, "voice": {"pitch": 92.0, "vowels": "oau", "rasp": 0.4, "rate": 0.9},
		"examine": "The Kings' cook, the other sort of cook. He's stirring something grey into something greyer and he's clearly proud of it.",
		"lines": ["It's got protein in. Don't ask whose.", "One scoop. ONE scoop.", "You lifted today? Then you can wait."],
	}, Vector3(20.4, 0.0, 35.95), Vector3(20.6, 0.0, 40.0))


func _add_off_shift() -> void:
	var chat: Array = ["Racked eleventy this morning.", "Spot me later?", "King looked right at me. Right AT me.", "I knew those lads who went up with Tannis. I KNEW them.", "You eating that?"]
	# The ones who mind the sleep pods and Tengoku, and aren't at it, have seats at the cards.
	var resting := PodGuard.off_shift(get_tree())
	# Round the fire, at the cards and on the sofa by the set.
	for entry: Array in [
		[Vector3(26.0, 0.0, -11.35), Vector3(26.1, 0.0, -6.0), 0.42], [Vector3(26.9, 0.0, -11.3), Vector3(26.4, 0.0, -6.0), 0.42], [Vector3(23.65, 0.0, -9.6), Vector3(30.0, 0.0, -9.4), 0.42],
		[Vector3(36.46, 0.0, -6.75), Vector3(35.4, 0.0, -7.2), 0.46], [Vector3(34.4, 0.0, -6.6), Vector3(35.4, 0.0, -7.2), 0.44],
		[Vector3(36.0, 0.0, 6.5), Vector3(32.0, 0.0, 6.2), 0.42],
		[Vector3(28.0, 0.0, -7.6), Vector3(26.2, 0.0, -9.4), -1.0], [Vector3(38.2, 0.0, -10.0), Vector3(34.0, 0.0, -8.0), -1.0],
		[Vector3(22.0, 0.0, 33.35), Vector3(22.0, 0.0, 31.0), 0.48], [Vector3(27.0, 0.0, 24.1), Vector3(31.0, 0.0, 23.8), 0.42],
	]:
		var k := people.size()
		if not resting.is_empty() and entry[0].z > -7.0:
			_pod_guard_resting(resting.pop_back(), entry)
			continue
		_person({
			"id": "kings_off_%d" % k, "name": "King", "role": "Kronos King", "idle": ["Idle_Tough", "Idle_Smoke", "Idle_Arms_Crossed"][k % 3], "seat": entry[2],
			"look": KingsLook.gym(k, {"height": 1.02 + 0.015 * (k % 5), "build": 1.12 + 0.03 * (k % 5)}, false),
			"face": {"seed": 6700 + k * 11, "age": 0.25 + 0.06 * (k % 6)}, "voice": {"pitch": 82.0 + k * 3.0, "vowels": "aoe", "rasp": 0.45, "rate": 1.0},
			"examine": "A King off shift. He's got the look of a man waiting for his arms to be useful again.", "lines": chat,
		}, entry[0], entry[1])


## One of the shops' guards with his feet up: the same man, out of his
## helmet and pauldron. As of when you came up; they come and go while you're out.
func _pod_guard_resting(man: PodGuard, entry: Array) -> void:
	var look := man.look.duplicate(true)
	look["gear"] = (look.get("gear", []) as Array).filter(func(item: Array) -> bool: return not item[0] in ["pauldron", "strap_helmet", "pot_helmet"])
	(look["outfit"] as Array).erase("scrap_helm")
	var face := look["face"] as Dictionary
	var person := _person({
		"id": man.npc_id, "name": man.display_name, "role": "King off shift", "seat": entry[2], "look": look, "voice": man.voice, "dialogue": man.rest_dialogue,
		"examine": man.rest_examine % man.display_name, "lines": man.rest_lines,
	}, entry[0], entry[1], face)
	person.name = "Resting" + man.display_name


func _add_junkies() -> void:
	var stove := Vector3(25.8, 0.0, -14.8)
	var pins := Vector3(34.9, 0.0, -16.2)
	var wren := _junkie(0, Vector3(31.0, 0.0, -16.0), Vector3(35.0, 0.0, -16.2), -1.0, {
		"id": "floor_two_wren", "name": "Wren", "role": "Kronos junkie", "dialogue": "kings_two_wren",
		"examine": "She was strong once and not long ago: the shoulders are still there, with nothing hanging off them. She keeps one hand over the port in her arm as if it might get cold.",
		"rounds": [["", "warm_rub"], _stop(Vector3(32.4, 0.0, -17.0), pins, ["", "warm_rub"]), _stop(Vector3(27.0, 0.0, -14.4), stove, ["warm", "warm_rub"])],
	})
	wren.look["hair"] = Color(1.2, 0.8, 0.5)
	_junkie(1, Vector3(24.6, 0.0, -15.9), Vector3(25.8, 0.0, -14.8), 0.0, {
		"rounds": [["crouch", "warm_rub"], _stop(Vector3(24.5, 0.0, -14.2), stove, ["warm", "warm_rub", "warm_blow"]), _stop(Vector3(24.4, 0.0, -13.9), Vector3(24.0, 0.0, -13.2), ["rummage"])],
	})
	_junkie(2, Vector3(27.1, 0.0, -15.2), Vector3(25.8, 0.0, -14.8), 0.0, {
		"rounds": [["warm_rub", "crouch"], _stop(Vector3(29.4, 0.0, -13.6), Vector3(30.2, 0.0, -13.4), ["rummage"]), _stop(Vector3(30.2, 0.0, -16.6), Vector3(35.0, 0.0, -16.2), ["", "warm_rub"])],
	})
	_junkie(3, Vector3(33.0, 0.0, -14.2), Vector3(34.6, 0.0, -16.2), -1.0, {
		"rounds": [["", "warm_rub"], _stop(Vector3(32.3, 0.0, -15.4), pins, ["", "argue"]), _stop(Vector3(30.6, 0.0, -14.8), stove, ["sit_ground"])],
	})
	_junkie(4, Vector3(11.5, 0.0, 34.6), Vector3(13.0, 0.0, 34.6), 0.0, {
		"straight": true, "rounds": [["sit_ground", "crouch"], _stop(Vector3(12.3, 0.0, 32.6), Vector3(11.0, 0.0, 32.0), ["rummage"]), _stop(Vector3(12.4, 0.0, 38.8), Vector3(11.7, 0.0, 44.0), ["", "warm_rub"])],
	})
	# Hanging about outside the stair doors for somebody to be generous, till
	# the Kings' fire's free or there's something in the rubbish.
	var fire := Vector3(2.95, 0.0, -18.5)
	_junkie(5, Vector3(-6.7, 0.0, -20.1), Vector3(-7.6, 0.0, -20.6), 0.0, {
		"rounds": [["rummage", "crouch"], _stop(Vector3(-5.6, 0.0, -18.7), Vector3(-5.6, 0.0, -10.0), ["", "warm_rub"]), _stop(Vector3(-10.4, 0.0, -19.4), Vector3(-6.0, 0.0, -19.4), ["sit_ground"])],
	})
	_junkie(6, Vector3(-7.9, 0.0, -18.6), Vector3(-4.0, 0.0, -19.0), -1.0, {
		"rounds": [["warm_rub", ""], _stop(Vector3(3.5, 0.0, -19.5), fire, ["warm", "warm_blow"]), _stop(Vector3(-9.2, 0.0, -19.7), Vector3(-7.6, 0.0, -20.6), ["rummage"]), _stop(Vector3(-5.6, 0.0, -19.7), Vector3(-3.6, 0.0, -19.4), ["", "argue"])],
	})
	# And the ones who've had theirs. The last three are Kings.
	for entry: Array in [[Vector3(22.6, 0.2, -17.4), 0.1], [Vector3(27.6, 0.2, -17.2), 0.2], [Vector3(29.6, 0.2, -14.4), 1.2], [Vector3(22.72, 0.2, 11.8), PI / 2.0], [Vector3(22.72, 0.2, 14.8), PI / 2.0]]:
		var k := people.size()
		var is_king: bool = entry[0].z > 0.0
		var sleeper := _person({
			"id": "floor_two_down_%d" % k, "role": "Crashed King" if is_king else "Kronos junkie", "faction": FACTION if is_king else "heights_dwellers",
			"look": {
				"outfit": ["gym_singlet" if k % 2 else "gym_stringer", "joggers", "trainers"] if is_king else JUNKIE_OUTFITS[k % JUNKIE_OUTFITS.size()], "skin": Color(0.86, 0.9, 0.96),
				"top": KingsLook.RED if is_king else Color.WHITE, "legs": KingsLook.CHARCOAL if is_king else Color.WHITE,
				"height": 1.05 if is_king else 0.97, "build": 1.22 if is_king else 0.84,
			},
			"face": {"seed": 6900 + k * 5, "age": 0.3},
		}, entry[0], entry[0] + Vector3(1.0, 0.0, 0.0))
		_lay_down(sleeper, quarter.transform.basis * (Basis(Vector3.UP, entry[1]) * Vector3.FORWARD))


## Somebody on Kronos and not much else. `down` 0.0 has them hunched on the
## floor.
func _junkie(k: int, at: Vector3, toward: Vector3, down: float, more := {}) -> BoozerPatron:
	var spec := {
		"walk": ["Walk_Limp", "Walk_Drunk", "Walk_Weary"][k % 3],
		"id": "floor_two_junkie_%d" % k, "role": "Kronos junkie", "faction": "heights_dwellers", "idle": ["Idle", "Idle_Arms_Crossed", "Idle_Check_Watch"][k % 3],
		"look": {
			"outfit": JUNKIE_OUTFITS[k % JUNKIE_OUTFITS.size()], "top": [Color(0.5, 0.42, 0.36), Color(0.4, 0.44, 0.42), Color(0.46, 0.4, 0.44)][k % 3],
			"skin": Color(0.88, 0.9, 0.94), "height": 0.95 + 0.015 * (k % 4), "build": 0.84,
		},
		"face": {"seed": 6810 + k * 13, "age": 0.2 + 0.12 * k}, "voice": {"pitch": 130.0 + k * 13.0, "vowels": "uoa", "rasp": 0.3, "rate": 1.25},
		"examine": "Skin and wire, with a brass port at the elbow gone green round the edge. Can't keep still and can't get up.",
		"lines": JUNKIE_LINES,
	}
	spec.merge(more, true)
	var person := _person(spec, at, toward)
	if down == 0.0:
		person.play_action("crouch")
	return person


static func _stop(at: Vector3, look: Vector3, holds: Array) -> Dictionary:
	return {"at": at, "look": look, "do": holds, "time": Vector2(9.0, 22.0)}


## `face` is one already made up (NpcCast.face_for), instead of the spec's.
func _person(spec: Dictionary, at: Vector3, toward: Vector3, face := {}) -> BoozerPatron:
	var person := KingsHand.new() if spec.has("rounds") else BoozerPatron.new()
	person.name = String(spec["id"]).to_pascal_case()
	person.npc_id = spec["id"]
	person.display_name = spec.get("name", spec["role"])
	person.role = spec["role"]
	person.faction = spec.get("faction", FACTION)
	person.dialogue_id = spec.get("dialogue", "")
	person.idle = spec.get("idle", "Idle")
	person.voice = spec.get("voice", {})
	person.examine = spec.get("examine", "")
	person.lines = spec.get("lines", [])
	person.seat = spec.get("seat", -1.0)
	person.walk = spec.get("walk", "")
	var look: Dictionary = spec["look"]
	look["face"] = NpcCast.face_for(spec.get("face", {})) if face.is_empty() else face
	person.look = look
	person.anchored = true
	person.position = quarter.transform * at
	person.home_look = quarter.transform * toward
	add_child(person)
	person.settle()
	if person is KingsHand:
		_give_rounds(person as KingsHand, spec["rounds"], at, toward)
		if spec.has("straight"):
			(person as KingsHand).way = func(_from: Vector3, to: Vector3) -> Array[Vector3]: return [to]
	people.append(person)
	return person


## Where they are now is the first of their stops. See KingsHand.
func _give_rounds(hand: KingsHand, stops: Array, at: Vector3, toward: Vector3) -> void:
	hand.way = way
	for stop: Dictionary in [{"at": at, "look": toward, "do": stops[0]}] + stops.slice(1):
		var placed := stop.duplicate()
		placed["at"] = quarter.transform * (stop["at"] as Vector3)
		placed["look"] = quarter.transform * (stop["look"] as Vector3)
		hand.rounds.append(placed)


## The cooks' own beds. They turn in one after another once curfew's on.
func _give_bed(hand: KingsHand, k: int) -> void:
	var middle := COOKS_BUNKS[k]
	hand.bed = {
		"at": quarter.transform * (middle + Vector3(0.0, 0.0, -1.5)),
		"lie": quarter.transform * (middle + Vector3(0.0, BUNK_TOP, 0.0)),
		"head": quarter.transform.basis * Vector3.BACK,
	}
	hand.bedtime = 22.1 + 0.25 * k
	hand.rises = 5.6 - 0.2 * k


## Flat out in the middle of a mattress, head toward `head_way`, and past talking to.
func _lay_down(person: Npc, head_way: Vector3) -> void:
	person.collision_layer = 0
	person.remove_from_group(Nameplates.GROUP)
	person.set_physics_process(false)
	# The body ends up behind where they were stood (KingsHand.FEET).
	person.position -= head_way.normalized() * KingsHand.FEET * person.model.scale.y
	person.model.snap_facing(-head_way)
	person.model.play_action_smooth("death", 0.0, true)

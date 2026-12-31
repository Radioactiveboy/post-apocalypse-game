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
## - Nobody takes the Kings' things. Be seen doing it (_watched) and that
##   post goes for you. Unseen, it's nobody's business.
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
const GUARD_LINES := {
	STILL: ["Hands where I can count 'em.", "King's in.", "Don't breathe the steam. That's ours.", "Doc says don't touch the glass. So don't.", "Two hundred pins by shift end. Or eleventy. Whatever's more."],
	BARRACK: ["Kings' floor. Walk small.", "You lift, bro?", "Nobody touch my bunk.", "Whose turn is it on the bench? Mine. It's mine.", "Skinny on the floor."],
	HALLS: ["Rents are due.", "Keep walking.", "Seen Tannis? Nobody's seen Tannis.", "Doors stay open. King's rule."],
	LANDING: ["You're on two now. Two's ours.", "Court's across the way. Don't go in the Court.", "Bunks are straight round. Wipe your feet. Joke. Don't.", "Toll's downstairs. Up here you just behave."],
	STAIR: ["Hear that? That's three.", "Hold it. Hold it... nah. Pipes.", "They were on the landing again last night.", "King says a week. King said a week last week."],
	LIFTS: ["Lift's twenty.", "No lift yet. Still twenty.", "I heard it move. Did you hear it move?", "Nobody goes round the barrier. AROUND it. Not round it.", "First one out of that lift gets the pole."],
	SOUTH: ["Rents Friday. It's always Friday.", "That door's held. So's that one.", "Sabo's is protected. By me. From me.", "Tenants' side. Don't get comfy.", "Something's knocking in the pipes. I don't do pipes."],
}
const JUNKIE_LINES: Array = ["Got a pin? Half a pin?", "It's loud. Is it loud?", "I used to lift. I did.", "Just till Friday.", "He said if I carry the crates. He said.", "Cold. Cold, cold, cold."]

var quarter: KingsQuarter
var stair: FloorThreeStair
var king: TheKing
var guards: Array[KingsSentry] = []
var people: Array[Npc] = []

var _player: Node3D
var _map := RID()
var _region := RID()
## [stash, how much was in it, post it belongs to].
var _watched: Array = []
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
	_add_cooks()
	_add_residents()
	_add_off_shift()
	_add_junkies()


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
		_mind_the_boxes()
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
	if _player.get("input_locked") or _engaged(STILL):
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


func _mind_the_boxes() -> void:
	for entry: Array in _watched:
		var box: Stash = entry[0]
		var left := _count(box)
		var before: int = entry[1]
		entry[1] = left
		if left >= before or _engaged(entry[2]):
			continue
		var witness := _seen_by(entry[2])
		if witness:
			witness.warn(["THIEF! That's the KINGS'!", "He's got his hand in the box!", "Put it BACK!"].pick_random())
			witness.provoke()


## Every box the Kings call theirs, by whose post it's on, once they're as
## they were left (FloorTwo).
func settle_boxes() -> void:
	for node in quarter.find_children("*", "Area3D", true, false):
		var box := node as KingsStash
		if box == null or not box.is_theirs:
			continue
		var at := Vector2(box.position.x, box.position.z)
		var post := STILL if KingsQuarter.DISTILLERY.has_point(at) else BARRACK if KingsQuarter.BARRACK.has_point(at) else HALLS
		_watched.append([box, _count(box), post])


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
	return ""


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


func _engaged(post: String) -> bool:
	return guards.any(func(guard: KingsSentry) -> bool: return guard.crew == post and guard.is_engaged())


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
		_person({
			"id": "kings_cook_%d" % k, "role": "Cook", "idle": ["Idle", "Idle_Hands_On_Hips", "Idle"][k],
			"look": {
				"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "boots": Color(0.35, 0.34, 0.32),
				"top": [Color(0.6, 0.58, 0.5), Color(0.45, 0.5, 0.48), Color(0.55, 0.48, 0.4)][k], "bald": k == 1,
				"height": 0.96 + 0.02 * k, "build": 0.94,
				"gear": [["respirator", Color(0.9, 0.55, 0.15)], ["goggles", Color(1.0, 0.6, 0.2)], ["apron", Color(0.16, 0.15, 0.14)]],
			},
			"face": {"seed": 6501 + k * 7, "age": 0.3 + 0.15 * k},
			"voice": {"pitch": 128.0 + k * 14.0, "vowels": "eia", "rasp": 0.25, "rate": 1.1},
			"examine": "A cook in a rubber apron, eyes on the flask. The back of the respirator's been signed by everybody who wore it before.",
			"lines": ["Two more degrees. Two.", "Don't bump the bench. Please don't bump the bench.", "That's cloudy. Doc? It's cloudy.", "Mask on or get out."],
		}, at, at + Vector3(2.0, 0.0, 0.1))
	var pell: Vector3 = bench.call(3)
	_person({
		"id": "kings_doc_pell", "name": "Doc Pell", "role": "Head cook", "dialogue": "kings_two_pell", "idle": "Idle_Hands_Behind", "faction": FACTION,
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "boots": Color(0.35, 0.34, 0.32),
			"top": Color(0.72, 0.7, 0.62), "hair": Color(1.5, 1.45, 1.4), "height": 0.97, "build": 0.84,
			"gear": [["goggles", Color(0.6, 0.8, 0.9)], ["apron", Color(0.12, 0.12, 0.13)]],
		},
		"face": {"seed": 6531, "race": "caucasian", "age": 0.9},
		"voice": {"pitch": 118.0, "vowels": "eai", "rasp": 0.3, "rate": 1.0},
		"examine": "Thin, old and upright, in a rubber apron somebody's hosed down. Shiny scars run up both hands and under the cuffs. The only person on this floor who's looked at a clock today.",
		"lines": ["Not that one. The other one. The one that ISN'T on fire.", "I had a pension.", "Lab two, that's boiling. It should not be boiling."],
	}, pell + Vector3(-0.5, 0.0, 0.2), Vector3(3.0, 0.0, pell.z - 0.4))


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
		"lines": ["Forty-one. Forty-two. No, that's a button.", "There is no such number as eleventy.", "Late, late, paid, late."],
	}, Vector3(36.1, 0.0, 19.4), Vector3(32.0, 0.0, 19.4))
	_person({
		"id": "floor_two_osk", "name": "Osk Tamm", "role": "Old tenant", "dialogue": "kings_two_osk", "faction": "heights_dwellers", "idle": "Idle_Hands_Behind",
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03", "rehmanpolanski_beard_viking"], "top": Color(0.42, 0.44, 0.36), "hair": Color(1.5, 1.5, 1.5), "height": 0.94, "build": 0.95},
		"face": {"seed": 6611, "race": "caucasian", "age": 0.95},
		"voice": {"pitch": 104.0, "vowels": "oua", "rasp": 0.35, "rate": 0.8},
		"examine": "Eighty if he's a day, in a jumper that's more darn than jumper. His floor's swept. It's the only one up here that is.",
		"lines": ["Mind the rug.", "They've had the door off again.", "Forty-four years. Same window."],
	}, Vector3(24.3, 0.0, 19.0), Vector3(27.0, 0.0, 19.4))
	_person({
		"id": "kings_mess_cook", "role": "Kings' cook", "idle": "Idle_Hands_On_Hips",
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "toigo_ankle_boots_male"], "top": Color(0.6, 0.57, 0.5), "bald": true, "height": 1.05, "build": 1.36, "gear": [["apron", Color(0.55, 0.5, 0.42)]]},
		"face": {"seed": 6621, "age": 0.5}, "voice": {"pitch": 92.0, "vowels": "oau", "rasp": 0.4, "rate": 0.9},
		"examine": "The Kings' cook, the other sort of cook. He's stirring something grey into something greyer and he's clearly proud of it.",
		"lines": ["It's got protein in. Don't ask whose.", "One scoop. ONE scoop.", "You lifted today? Then you can wait."],
	}, Vector3(20.4, 0.0, 35.95), Vector3(20.6, 0.0, 40.0))


func _add_off_shift() -> void:
	var chat: Array = ["Racked eleventy this morning.", "Spot me later?", "King looked right at me. Right AT me.", "Tannis went up with nine. Four came down.", "You eating that?"]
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
	var wren := _junkie(0, Vector3(31.0, 0.0, -16.0), Vector3(35.0, 0.0, -16.2), -1.0, {
		"id": "floor_two_wren", "name": "Wren", "role": "Kronos junkie", "dialogue": "kings_two_wren",
		"examine": "She was strong once and not long ago: the shoulders are still there, with nothing hanging off them. She keeps one hand over the port in her arm as if it might get cold.",
	})
	wren.look["hair"] = Color(1.2, 0.8, 0.5)
	_junkie(1, Vector3(24.6, 0.0, -15.9), Vector3(25.8, 0.0, -14.8), 0.0)
	_junkie(2, Vector3(27.1, 0.0, -15.2), Vector3(25.8, 0.0, -14.8), 0.0)
	_junkie(3, Vector3(33.0, 0.0, -14.2), Vector3(34.6, 0.0, -16.2), -1.0)
	_junkie(4, Vector3(11.1, 0.0, 34.6), Vector3(13.0, 0.0, 34.6), 0.0)
	# Waiting outside the stair doors for somebody to be generous.
	_junkie(5, Vector3(-6.9, 0.0, -20.6), Vector3(-6.4, 0.0, -17.0), 0.0)
	_junkie(6, Vector3(-7.9, 0.0, -18.6), Vector3(-4.0, 0.0, -19.0), -1.0)
	# And the ones who've had theirs. The last three are Kings.
	for entry: Array in [[Vector3(22.6, 0.2, -17.4), 0.1], [Vector3(27.6, 0.2, -17.2), 0.2], [Vector3(29.6, 0.2, -14.4), 1.2], [Vector3(22.3, 0.2, 11.8), PI / 2.0], [Vector3(22.3, 0.2, 14.8), PI / 2.0]]:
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


## `face` is one already made up (NpcCast.face_for), instead of the spec's.
func _person(spec: Dictionary, at: Vector3, toward: Vector3, face := {}) -> BoozerPatron:
	var person := BoozerPatron.new()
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
	var look: Dictionary = spec["look"]
	look["face"] = NpcCast.face_for(spec.get("face", {})) if face.is_empty() else face
	person.look = look
	person.anchored = true
	person.position = quarter.transform * at
	person.home_look = quarter.transform * toward
	add_child(person)
	person.settle()
	people.append(person)
	return person


## Flat out on a mattress, head toward `head_way`, and past talking to.
func _lay_down(person: Npc, head_way: Vector3) -> void:
	person.collision_layer = 0
	person.remove_from_group(Nameplates.GROUP)
	person.set_physics_process(false)
	person.model.snap_facing(-head_way)
	person.model.play_action_smooth("death", 0.0, true)

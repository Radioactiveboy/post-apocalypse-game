class_name WarCrew
extends Node3D
## Everybody on Floor 3 (FloorThree), and the fight. The Kronos Kings hold
## the south side and Jakob's Boyz the north; the gallery between them, and
## the shaft, are what they shoot across.
##
## The war goes round and round (Phase): a lull, when people talk and patch
## themselves up; a firefight, everybody with a gun up and down behind his
## cover; and most times a push, two or three from each side meeting on the
## east or west gallery with poles and blades. Whoever's killed lies there a
## while, and somebody comes out of the back to take his place. Nobody wins.
##
## Every two or three times round there's a truce: somebody rings the bell for
## the kettle, both sides put the guns down for a minute and a half, and it's
## rung again when time's up.
##
## They'll let the player walk about in it. Hurting one side sets that side
## on them and costs them its good opinion, for a little of the other's; and
## a side that thinks badly enough of them (HATED) starts on sight.
##
## The named ones (Tannis, Jakob and the people who aren't fighting) are to
## talk to: FloorThreeLines. Dead, they stay dead.

const GROUP := "war_crew"
const KINGS := WarFighter.KINGS
const BOYZ := WarFighter.BOYZ
## Flags. The chair of the floor committee's been let out of the Boyz' store.
const FREED := "three_chair_freed"
const TANNIS_DEAD := "tannis_dead"
const JAKOB_DEAD := "jakob_dead"
## Somebody saw you let him out.
const FREED_SEEN := "three_chair_seen"
## The war's finished, for good: they've been told who it was did for Floor 4,
## and it was neither of them (docs/lore.md, Drax Industries). Set it and they
## stand down here, and the shooting seen from the other floors (FarFire)
## stops there and then, and stays stopped in the save.
const WAR_OVER := "three_war_over"

enum Phase { LULL, FIREFIGHT, PUSH, TRUCE, PEACE }

const LULL_TIME := Vector2(10.0, 16.0)
## How long a truce is, how many rounds of fighting come between, and how long
## before it's over they're told.
const TRUCE_TIME := Vector2(80.0, 110.0)
const ROUNDS := Vector2i(2, 3)
const LAST_ORDERS := 10.0
const FIRE_TIME := Vector2(14.0, 22.0)
const PUSH_TIME := 26.0
## A push follows this many firefights in ten.
const PUSH_CHANCE := 0.75
const PUSHERS := 3
## Where they meet: the west gallery and the east (world x, z).
const CONTESTED: Array[Vector2] = [Vector2(-19.3, 1.2), Vector2(19.3, 0.6)]
const MEET_GAP := 4.5
## How long a post's empty, and how long the man who had it lies there.
const REPLACE_AFTER := Vector2(20.0, 38.0)
const CLEAR_AFTER := 45.0
const MOST_DEAD := 7
## Not in front of the player, unless they're this far off.
const UNSEEN_FROM := 30.0
const LOOK_EVERY := 0.25
const FAR := 52.0
const HATED := -15
const FIGHT_STANDING := -10
const RIVAL_STANDING := 3
const REMARK_GAP := Vector2(5.0, 11.0)
const REMARK_RANGE := 13.0
const SHOUT_GAP := Vector2(3.0, 7.0)
const MEND := 3.0
## Further than this from Jakob's chair, nobody sees who opened the store.
const CHAIR_SEEN := 9.0

## [name, x, z, looks at x, z, gun ("" a pole), behind cover], in the Kings'
## own frame, which is the world's.
const KING_POSTS: Array = [
	["RailRight", 6.3, 19.25, 6.3, 0.0, "rattler", true],
	["RailCorner", 15.3, 19.25, 10.0, 0.0, "pipe_pistol", true],
	["RailLeft", -11.7, 19.25, -8.0, 0.0, "slam_gun", true],
	["RailGate", -4.1, 19.25, -2.0, 0.0, "pipe_pistol", true],
	["Redoubt", 5.6, 23.75, 5.6, 0.0, "slam_gun", true],
	["Flat", 15.8, 23.95, 15.4, 0.0, "rattler", true],
	["GateLeft", -3.2, 24.4, -1.0, 18.0, "", false],
	["GateRight", 1.7, 24.4, -0.4, 18.0, "", false],
	["Reserve", 10.6, 26.0, 9.0, 21.0, "", false],
	["BackHall", 5.6, 33.4, 0.0, 32.6, "", false],
]
## The same for the Boyz, in theirs (BoyzFront): a gun or a blade.
const BOY_POSTS: Array = [
	["RailMiddle", 4.9, 19.25, 4.9, 0.0, "rattler", true],
	["RailEast", -11.7, 19.25, -8.0, 0.0, "pipe_pistol", true],
	["RailWest", 12.9, 19.25, 9.0, 0.0, "slam_gun", true],
	["RailGate", -2.3, 19.25, -2.0, 0.0, "pipe_pistol", true],
	["Line", 5.0, 23.75, 5.0, 0.0, "rattler", true],
	["BunksWindow", -11.6, 23.75, -11.0, 0.0, "pipe_pistol", true],
	["GateLeft", -3.4, 25.2, -1.0, 18.0, "meat_cleaver", false],
	["GateRight", 1.6, 25.6, -0.4, 18.0, "shiv", false],
	["Bunks", -13.6, 25.4, -11.0, 21.0, "shiv", false],
	["Workshop", 13.6, 23.2, 13.4, 18.0, "meat_cleaver", false],
	["StairMan", 23.2, 12.2, 20.0, 11.9, "slam_gun", false],
]
## Where whoever's next comes from: the back hall, and the armoury.
const KINGS_BACK := Vector2(-3.0, 32.9)
const BOYZ_BACK := Vector2(10.0, 34.6)
const KING_REMARKS: Array = ["Hold the line. Which one's the line?", "Who've we got left? ...Is that it? Is that all of us?", "King says a week. It's always a week.", "Don't look over it. LISTEN over it.", "I miss the bench.", "They stopped. I hate it when they stop."]
const BOY_REMARKS: Array = ["Is it loaded? Look down it. Is it?", "We only came down to ask.", "Who's had me good spanner?", "That's not a rattle, that's a bearing.", "Best years of my life, I gave that boiler. Not a thank you.", "Kings are easy. No moving parts."]
const KING_SHOUTS: Array = ["Put the PIPE down!", "KINGS' THREE!", "Come and LIFT something!", "Eleventy of us up here! ELEVENTY!", "You shoot like you squat!"]
const BOY_SHOUTS: Array = ["Who turned your lights on? WE did!", "BOYZ!", "You're all OUT OF ORDER!", "We ASKED you! We asked you NICELY!", "Come and get SERVICED!"]

const KING_TRUCE: Array = ["Kettle's on. Nobody say anything clever.", "You can hear the pipes when it stops.", "Two sugars. There isn't any. Two anyway.", "I can see one of them waving. Do I wave?", "Stretch. STRETCH. You'll seize up."]
const BOY_TRUCE: Array = ["That's me break. That's a legal break.", "Who's got the biscuits? We had biscuits.", "Listen to that. That's a healthy boiler, that is.", "I don't mind them, when they're quiet.", "Put it down before it goes off. It's on its break too."]
const KING_PEACE: Array = ["So it was never them. It was never US, either.", "A crate. All this for somebody's CRATE.", "He's showing me how the boiler works. I'm showing him squats.", "I've been shooting at that one since I got here. His name's Colin.", "King'll want to know who to hit, then.", "It's so quiet. Is it always this quiet?"]
const BOY_PEACE: Array = ["We ran from a gas bottle with a badge on it. Best of the trade.", "I knew every one of them on that deck. Every one.", "They're not bad, the Kings. They hold the ladder.", "I'll have those holes plugged by Friday. Which Friday? A Friday.", "Drax. I'll remember that. I'll have it TATTOOED.", "First thing anybody's asked me to mend in ages."]
const CALL_PEACE: Array = ["STAND DOWN!", "It wasn't them! IT WASN'T THEM!", "That's it! That's the lot! Guns DOWN!"]
## Round the kettle on the west gallery, once it's over: who comes from his
## post, and where he stands by it.
const KETTLE := Vector2(-19.3, 1.2)
const ROUND_IT := {"KGateLeft": 0.3, "KReserve": 1.5, "KGateRight": 2.5, "BGateLeft": 3.6, "BGateRight": 4.6, "BWorkshop": 5.6}
const CALL_TRUCE: Array = ["KETTLE!", "Hold it! HOLD IT! Kettle!", "That's the bell! Guns DOWN!"]
const CALL_TIME: Array = ["That's TIME!", "Drink up! DRINK UP!", "Last mouthful! Get your heads down!"]

var kings: KingsFront
var boyz: BoyzFront
var east: EastRows
var west: WestRows
var fighters: Array[WarFighter] = []
var people: Array[Npc] = []
var tannis: WarFighter
var jakob: WarFighter
var phase := Phase.LULL

var _fx: WarFx
var _player: Node3D
var _map := RID()
var _region := RID()
var _phase_left := 5.0
## Rounds till the next truce.
var _rounds := ROUNDS.x
var _warned := false
var _bell: AudioStreamPlayer3D
var _look_in := 0.0
var _mark_in := 0.0
var _remark_in := 5.0
var _shout_in := 3.0
var _made := 0
## [post, side, seconds until somebody takes it].
var _empty: Array = []
var _pushing: Array[WarFighter] = []
var _met := false
## Sides the player's fallen out with this visit.
var _fought := {}
## [stash, how much was in it, whose].
var _watched: Array = []
var _chair: BoozerPatron


static func find(tree: SceneTree) -> WarCrew:
	return tree.get_first_node_in_group(GROUP) as WarCrew if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	_fx = WarFx.new()
	_fx.name = "Fx"
	add_child(_fx)
	_bell = AudioStreamPlayer3D.new()
	_bell.name = "Bell"
	_bell.stream = load("res://assets/audio/events/pit_bell.ogg")
	_bell.bus = &"SFX"
	_bell.unit_size = 14.0
	_bell.max_distance = 110.0
	_bell.position = Vector3(0.0, ThirdFloor.FLOOR_Y + 2.0, 0.0)
	add_child(_bell)
	for post: Array in KING_POSTS:
		_enlist(post, KINGS)
	for post: Array in BOY_POSTS:
		_enlist(post, BOYZ)
	_add_leaders()
	_add_people()
	if DialogueState.has_flag(WAR_OVER):
		_stand_down(true)


func _exit_tree() -> void:
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)
	_region = RID()
	_map = RID()


## One navigation mesh for everybody, over the whole floor.
func bake() -> void:
	var from := Vector3(-44.0, ThirdFloor.FLOOR_Y - 0.5, -46.0)
	var to := Vector3(43.0, ThirdFloor.FLOOR_Y + 2.6, 42.5)
	var mesh := NpcNavigation.bake_mesh(get_parent(), AABB(from, to - from), 0.5)
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_region, _map)
	NavigationServer3D.region_set_navigation_mesh(_region, mesh)
	for fighter in fighters:
		fighter._build_navigation()


func nav_map() -> RID:
	return _map


# --- The war ------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_phase_left -= delta
	if phase != Phase.PEACE and DialogueState.has_flag(WAR_OVER):
		_stand_down(false)
	match phase:
		Phase.LULL:
			if _phase_left <= 0.0:
				open_fire()
		Phase.FIREFIGHT:
			if _phase_left <= 0.0:
				if randf() < PUSH_CHANCE:
					push()
				else:
					_round_over()
		Phase.PUSH:
			_run_push()
		Phase.TRUCE:
			if not _warned and _phase_left < LAST_ORDERS:
				_warned = true
				_ring(CALL_TIME)
			if _phase_left <= 0.0:
				open_fire()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_draw_near()
		_mind_the_player()
		_mind_the_boxes()
		_see_to_the_dead(LOOK_EVERY)
		_see_to_the_chair()
		if is_quiet():
			for fighter in fighters:
				fighter.patch_up(MEND * LOOK_EVERY)
	_mark_in -= delta
	if _mark_in <= 0.0 and not is_quiet():
		_mark_in = randf_range(2.0, 4.0)
		_pick_targets()
	_remark_in -= delta
	if _remark_in <= 0.0:
		_remark_in = randf_range(REMARK_GAP.x, REMARK_GAP.y)
		_somebody_speaks()
	if phase == Phase.FIREFIGHT:
		_shout_in -= delta
		if _shout_in <= 0.0:
			_shout_in = randf_range(SHOUT_GAP.x, SHOUT_GAP.y)
			_somebody_shouts()


func open_fire() -> void:
	phase = Phase.FIREFIGHT
	_phase_left = randf_range(FIRE_TIME.x, FIRE_TIME.y)
	_mark_in = 0.0
	for fighter in fighters:
		fighter.firing = fighter.piece != ""
		if not fighter.is_named:
			fighter.lines.assign(KING_REMARKS if fighter.faction == KINGS else BOY_REMARKS)


## Nobody's shooting at anybody.
func is_quiet() -> bool:
	return phase == Phase.LULL or phase == Phase.TRUCE or phase == Phase.PEACE


## It's over. Everybody puts it down for good, and some of each side go and
## stand round the same kettle; `already` if that was a while ago.
func _stand_down(already: bool) -> void:
	cease_fire()
	phase = Phase.PEACE
	_pushing.clear()
	_fought.clear()
	var middle := Vector3(KETTLE.x, ThirdFloor.FLOOR_Y, KETTLE.y)
	_put_kettle_on(middle)
	for fighter in fighters:
		_make_peace(fighter)
		if fighter.is_named:
			continue
		var turn: float = ROUND_IT.get(("K" if fighter.faction == KINGS else "B") + String((fighter.get_meta("post") as Array)[0]), -1.0)
		if turn < 0.0:
			fighter.recall()
			continue
		var at := middle + Vector3(cos(turn), 0.0, sin(turn)) * 1.15
		fighter.post = at
		fighter.post_facing = (middle - at).normalized()
		# Anybody too far off to be seen is asleep, and would never get there.
		if already or not (_in_sight(fighter.global_position) or _in_sight(at)):
			fighter.position = at
			fighter.recall()
		else:
			fighter.advance(at)
	if not already:
		_ring(CALL_PEACE)


func _make_peace(fighter: WarFighter) -> void:
	if not fighter.is_named:
		fighter.lines.assign(KING_PEACE if fighter.faction == KINGS else BOY_PEACE)


## On an ammunition box, on a ring somebody's taken off a cooker.
func _put_kettle_on(at: Vector3) -> void:
	var batch := MeshBatch.new()
	batch.bevel_box(GrimeMaterials.rusted_metal(Color(0.4, 0.46, 0.36)), Vector3(0.62, 0.34, 0.4), Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.0, 0.17, 0.0)), 0.02)
	batch.cylinder(FurnitureKit.black_iron(), 0.14, 0.05, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.365, 0.0)), true, false, 18)
	batch.cylinder(MegablockKit.glow(Color(0.35, 0.6, 1.0), 3.0), 0.09, 0.012, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.395, 0.0)), true, false, 18)
	batch.lathe(FurnitureKit.bright_metal(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.135, 0.05), Vector2(0.1, 0.15), Vector2(0.045, 0.19), Vector2(0.0, 0.2)]), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.41, 0.0)))
	batch.rod(FurnitureKit.bright_metal(), 0.014, Vector3(0.1, 0.48, 0.0), Vector3(0.2, 0.58, 0.0))
	for k in 5:
		var turn := k * 1.3
		batch.cylinder(FurnitureKit.bright_metal(), 0.04, 0.09, Transform3D(Basis.IDENTITY, Vector3(cos(turn) * 0.46, 0.045, sin(turn) * 0.44)), true, false, 12)
	var stove := Node3D.new()
	stove.name = "Kettle"
	stove.position = at
	add_child(stove)
	batch.build(stove, "Kettle")
	var glow := OmniLight3D.new()
	glow.position = Vector3(0.0, 1.5, 0.0)
	glow.light_color = Color(1.0, 0.74, 0.46)
	glow.light_energy = 1.3
	glow.omni_range = 4.5
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 22.0
	glow.distance_fade_length = 5.0
	stove.add_child(glow)


## Everybody stops, for long enough to have a look round.
func call_truce() -> void:
	cease_fire()
	phase = Phase.TRUCE
	_phase_left = randf_range(TRUCE_TIME.x, TRUCE_TIME.y)
	_rounds = randi_range(ROUNDS.x, ROUNDS.y)
	_warned = false
	for fighter in fighters:
		if not fighter.is_named:
			fighter.lines.assign(KING_TRUCE if fighter.faction == KINGS else BOY_TRUCE)
	_ring(CALL_TRUCE)


func _ring(words: Array) -> void:
	_bell.play()
	for side: String in [KINGS, BOYZ]:
		var up := side_of(side).filter(func(fighter: WarFighter) -> bool: return not fighter.is_named and fighter.is_free())
		if not up.is_empty():
			(up.pick_random() as WarFighter)._say(_strings(words))


func _round_over() -> void:
	_rounds -= 1
	if _rounds <= 0:
		call_truce()
	else:
		cease_fire()


func cease_fire() -> void:
	phase = Phase.LULL
	_phase_left = randf_range(LULL_TIME.x, LULL_TIME.y)
	for fighter in fighters:
		fighter.firing = false


## Two or three from each side go over the top, for whichever gallery
## there's most going on in.
func push() -> void:
	phase = Phase.PUSH
	_phase_left = PUSH_TIME
	_met = false
	_pushing.clear()
	var spot := CONTESTED[randi() % 2]
	if _player and _player.global_position.y > ThirdFloor.FLOOR_Y - 1.0 and randf() < 0.65:
		# Usually where the player might see it.
		spot = CONTESTED[0] if absf(_player.global_position.x - CONTESTED[0].x) < absf(_player.global_position.x - CONTESTED[1].x) else CONTESTED[1]
	for side: String in [KINGS, BOYZ]:
		var south := 1.0 if side == KINGS else -1.0
		var going := side_of(side).filter(func(fighter: WarFighter) -> bool: return fighter.piece == "" and not fighter.is_named and fighter.is_free())
		going.sort_custom(func(a: WarFighter, b: WarFighter) -> bool: return a.global_position.distance_squared_to(Vector3(spot.x, a.global_position.y, spot.y)) < b.global_position.distance_squared_to(Vector3(spot.x, b.global_position.y, spot.y)))
		for k in mini(going.size(), PUSHERS):
			var fighter: WarFighter = going[k]
			fighter.advance(Vector3(spot.x + [0.0, -0.8, 0.8][k], ThirdFloor.FLOOR_Y, spot.y + south * (MEET_GAP / 2.0 + 0.7 * k)))
			_pushing.append(fighter)
		if not going.is_empty():
			(going[0] as WarFighter)._say(_strings(KING_SHOUTS if side == KINGS else BOY_SHOUTS))


func _run_push() -> void:
	_pushing.assign(_pushing.filter(func(fighter: WarFighter) -> bool: return is_instance_valid(fighter) and fighter.is_up()))
	var theirs := {KINGS: [], BOYZ: []}
	for fighter in _pushing:
		theirs[fighter.faction].append(fighter)
	var over: bool = theirs[KINGS].is_empty() or theirs[BOYZ].is_empty() or _phase_left <= 0.0
	if over:
		for fighter in _pushing:
			if fighter.is_brawling() and not fighter.is_engaged():
				fighter._disengage()
			fighter.recall()
		_pushing.clear()
		_round_over()
		return
	# They pile in as soon as they're near enough, and pick on the next one.
	for fighter in _pushing:
		if fighter.is_brawling() or not (fighter.state in [Thug.State.LURK, Thug.State.RETURN]):
			continue
		var foe := _nearest(fighter, theirs[BOYZ if fighter.faction == KINGS else KINGS])
		var gap := foe.global_position.distance_to(fighter.global_position)
		if gap < MEET_GAP + 3.0 or (_met and gap < 12.0) or (fighter.has_arrived() and gap < 16.0):
			fighter._going = Vector3.INF
			fighter.go_for(foe)
			if not _met:
				_met = true
				_phase_left = maxf(_phase_left, 18.0)


static func _nearest(who: Node3D, among: Array) -> Node3D:
	var best: Node3D = null
	for each: Node3D in among:
		if best == null or each.global_position.distance_squared_to(who.global_position) < best.global_position.distance_squared_to(who.global_position):
			best = each
	return best


## Everybody with a gun has somebody on the other side to use it on; now and
## then two or three of them pick the same one.
func _pick_targets() -> void:
	var marks := {KINGS: [], BOYZ: []}
	for fighter in fighters:
		if fighter.is_up() and fighter.visible:
			var worth := 3 if fighter.piece != "" and fighter.has_cover else 1
			for k in worth if not fighter in _pushing else 0:
				marks[fighter.faction].append(fighter)
	for fighter in fighters:
		if fighter.piece == "":
			continue
		var them: Array = marks[BOYZ if fighter.faction == KINGS else KINGS]
		fighter.target = them.pick_random() if not them.is_empty() else null
		if fighter.target and fighter.target.global_position.distance_to(fighter.global_position) < 9.0:
			fighter.target = null


func side_of(side: String) -> Array[WarFighter]:
	var result: Array[WarFighter] = []
	for fighter in fighters:
		if fighter.faction == side and fighter.is_up():
			result.append(fighter)
	return result


## Carries off whoever's been lying about, and sends out whoever's next,
## where the player won't see either of them do it.
func _see_to_the_dead(step: float) -> void:
	var down := fighters.filter(func(fighter: WarFighter) -> bool: return not fighter.is_up() and not fighter.is_named)
	for fighter: WarFighter in down:
		if not fighter.has_meta("replaced"):
			fighter.set_meta("replaced", true)
			_empty.append([fighter.get_meta("post"), fighter.faction, randf_range(REPLACE_AFTER.x, REPLACE_AFTER.y)])
		if (fighter.dead_for() > CLEAR_AFTER or down.size() > MOST_DEAD) and not _in_sight(fighter.global_position):
			fighters.erase(fighter)
			fighter.queue_free()
			break
	# Nobody else comes, once it's over.
	if phase == Phase.PEACE:
		return
	for entry: Array in _empty:
		entry[2] = float(entry[2]) - step
		if float(entry[2]) > 0.0:
			continue
		var back := _back_of(entry[1])
		if _in_sight(back):
			continue
		_empty.erase(entry)
		var next := _enlist(entry[0], entry[1])
		next.global_position = back
		next.state = Thug.State.RETURN
		break


func _back_of(side: String) -> Vector3:
	return kings.to_global(Vector3(KINGS_BACK.x, 0.0, KINGS_BACK.y)) if side == KINGS else boyz.to_global(Vector3(BOYZ_BACK.x, 0.0, BOYZ_BACK.y))


## The player could be looking at it.
func _in_sight(at: Vector3) -> bool:
	var eye := _player.global_position + Vector3.UP * 1.6
	var chest := at + Vector3.UP * 1.0
	if eye.distance_to(chest) > UNSEEN_FROM * 1.6:
		return false
	var query := PhysicsRayQueryParameters3D.create(eye, chest, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _draw_near() -> void:
	var eye := _player.global_position
	for person: Node3D in (fighters as Array) + (people as Array):
		# Whoever's on his way somewhere gets there, seen or not.
		var busy := person is WarFighter and (person in _pushing or (person as WarFighter).state == Thug.State.RETURN)
		var near := busy or person.global_position.distance_to(eye) < FAR
		if person.visible != near:
			person.visible = near
			person.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED


# --- The player ----------------------------------------------------------------------------

func _relations() -> Relations:
	return _player.get("relations") as Relations if _player else null


func _mind_the_player() -> void:
	var relations := _relations()
	if relations == null or _player.get("input_locked"):
		return
	for side: String in [KINGS, BOYZ]:
		if not _fought.has(side) and relations.standing(side) > HATED:
			continue
		for fighter in side_of(side):
			if not fighter.is_brawling() and fighter.is_free() and fighter.sees_player():
				fighter.provoke()
				break


func _on_engaged(engaged: bool, fighter: WarFighter) -> void:
	if not engaged or not fighter.is_engaged() or _fought.has(fighter.faction):
		return
	_fought[fighter.faction] = true
	var relations := _relations()
	if relations:
		relations.change(fighter.faction, FIGHT_STANDING)
		relations.change(BOYZ if fighter.faction == KINGS else KINGS, RIVAL_STANDING)


func _mind_the_boxes() -> void:
	for entry: Array in _watched:
		var box: Stash = entry[0]
		var left := KingsCrew._count(box)
		var before: int = entry[1]
		entry[1] = left
		if left >= before:
			continue
		for fighter in side_of(entry[2]):
			if fighter.is_free() and fighter.sees_player():
				fighter.warn("That's OURS! Drop it!" if entry[2] == KINGS else "Thief! Oi! THIEF! I'm the thief here!")
				fighter.provoke()
				break


## Something's gone off Jakob's wall: whoever saw it go has a view on it.
func missed_something(player: Node3D) -> void:
	for fighter in side_of(BOYZ):
		if fighter.is_free() and fighter.sees_player() and fighter.global_position.distance_to(player.global_position) < CHAIR_SEEN:
			fighter.warn("Oi! That's off the WALL! Put it back!")
			if phase != Phase.PEACE:
				fighter.provoke()
			return


## Whose is whose, once everything's as it was left (FloorThree). The boxes
## that were somebody's home before all this are nobody's now.
func settle_boxes() -> void:
	for node in kings.find_children("*", "Area3D", true, false):
		if node is KingsStash and (node as KingsStash).is_theirs:
			_watched.append([node, KingsCrew._count(node), KINGS])
	for node in boyz.find_children("*", "Area3D", true, false):
		var box := node as KingsStash
		if box and box.position.x > 7.4 and box.position.x < 17.4:
			_watched.append([box, KingsCrew._count(box), BOYZ])


## Things people do for you, or to you, in conversation (FloorThreeLines).
func dialogue_action(action: String, player: Node) -> String:
	var karma: Karma = player.get("karma")
	match action:
		"three_free_chair":
			karma.record("Let the floor committee's chair out of the Boyz' store", 8)
			for fighter in side_of(BOYZ):
				if fighter.global_position.distance_to(player.global_position) < CHAIR_SEEN and fighter.sees_player():
					DialogueState.set_flag(FREED_SEEN)
					fighter.warn("Oi! OI! He's letting the chair out!")
					fighter.provoke()
					break
		"three_bandage":
			karma.record("Gave bandages to the sick bay on three", 5)
	return ""


## Once he's been let out he waits till you've gone round the corner, and
## then he's in with the last tenants on the south side.
func _see_to_the_chair() -> void:
	if _chair == null or not DialogueState.has_flag(FREED) or _chair.has_meta("moved"):
		return
	if _chair.in_conversation or _chair.global_position.distance_to(_player.global_position) < 12.0:
		return
	_seat_the_chair()


func _seat_the_chair() -> void:
	_chair.set_meta("moved", true)
	_chair.position = kings.transform * Vector3(11.7, 0.0, 37.4)
	_chair.home_look = kings.transform * Vector3(13.8, 0.0, 38.4)
	_chair.reset_physics_interpolation()
	_chair.settle()


func _somebody_speaks() -> void:
	if _player.get("input_locked"):
		return
	var near: Array = []
	near.append_array(people)
	if is_quiet():
		near.append_array(fighters)
	near = near.filter(func(person: Node3D) -> bool: return person.global_position.distance_to(_player.global_position) < REMARK_RANGE)
	near.shuffle()
	for person: Node3D in near:
		if person.call("remark"):
			return


## Across the shaft, at the tops of their voices.
func _somebody_shouts() -> void:
	var loud := fighters.filter(func(fighter: WarFighter) -> bool: return fighter.is_free() and fighter.has_cover and fighter.visible)
	if not loud.is_empty():
		var fighter: WarFighter = loud.pick_random()
		fighter._say(_strings(KING_SHOUTS if fighter.faction == KINGS else BOY_SHOUTS))


static func _strings(from: Array) -> Array[String]:
	var result: Array[String] = []
	result.assign(from)
	return result


# --- Who's here ------------------------------------------------------------------------------

func _enlist(post: Array, side: String) -> WarFighter:
	var frame := kings.transform if side == KINGS else boyz.transform
	var fighter := WarFighter.new()
	var k := _made
	_made += 1
	if side == KINGS:
		fighter.make_king(post[5])
		var body := {"height": 1.03 + 0.012 * (k * 5 % 6), "build": 1.12 + 0.02 * (k * 3 % 5), "face": NpcCast.face_for({"seed": 7100 + k * 11, "race": BoyzLook.RACES[k % 3], "age": 0.25 + 0.05 * (k % 6)})}
		fighter.look = KingsLook.guard(k, body) if post[5] == "" else KingsLook.gym(k, body)
		fighter.voice = {"pitch": 80.0 + k * 7 % 23, "vowels": ["aou", "aoe"][k % 2], "rasp": 0.45, "rate": 0.95}
		fighter.lines.assign(KING_REMARKS)
	else:
		fighter.make_boy(post[5])
		fighter.look = BoyzLook.boy(k)
		fighter.voice = {"pitch": 108.0 + k * 7 % 35, "vowels": ["eia", "aei"][k % 2], "rasp": 0.35, "rate": 1.25}
		fighter.lines.assign(BOY_REMARKS)
	fighter.set_meta("post", post)
	_station(fighter, "F3%s%s%d" % ["King" if side == KINGS else "Boy", post[0], k], frame * Vector3(post[1], 0.0, post[2]), frame * Vector3(post[3], 0.0, post[4]), post[6])
	return fighter


func _station(fighter: WarFighter, node_name: String, at: Vector3, toward: Vector3, cover: bool) -> void:
	fighter.name = node_name
	fighter.crew = "three_" + fighter.faction
	fighter.home = at
	fighter.position = at
	fighter.lurk_facing = Thug._flat(toward - at).normalized()
	fighter.has_cover = cover
	fighter.ground = nav_map
	fighter.fx = _fx
	fighter.firing = fighter.piece != "" and not is_quiet()
	fighter.add_to_group(GameMusic.ENEMY_GROUP)
	add_child(fighter)
	fighter.engaged_changed.connect(_on_engaged.bind(fighter))
	if _player:
		fighter.bind(_player, _player.get("stats"))
	fighters.append(fighter)


func _add_leaders() -> void:
	tannis = WarFighter.new()
	tannis.make_king("")
	tannis.level = 14
	tannis.health_build = 1.9
	tannis.damage_build = 1.35
	tannis.look = KingsLook.guard(2, {
		"height": 1.12, "build": 1.3, "face": NpcCast.face_for({"seed": 7011, "race": "african", "age": 0.55}), "scars": 2,
		"outfit": ["cutoff_sweatshirt", "joggers", "trainers", "learning_mma_fighting_gloves"], "top": KingsLook.RED, "prints": {"cutoff_sweatshirt": "crown", "joggers": "stripes"},
		"gear": [["pauldron", BrutalistKit.KINGS_RED], ["weight_belt", KingsLook.LEATHER], ["headband", KingsLook.BONE]],
	})
	_name(tannis, "three_tannis", "Tannis", "Crown", "three_tannis", TANNIS_DEAD, {"imperial_kin": 60, "scaffold_pole": 1, "kronos": 2, "bandage_roll": 1})
	tannis.voice = {"pitch": 74.0, "vowels": "oau", "rasp": 0.5, "rate": 0.8}
	tannis.examine = "The biggest King on the floor and the only one sat still. There's a bandage round one hand gone brown, and a map in front of them drawn from memory, with small crosses on it. They've stopped adding names."
	_station(tannis, "F3Tannis", kings.transform * Vector3(8.8, 0.0, 28.6), kings.transform * Vector3(8.2, 0.0, 20.0), false)
	_give_talk(tannis)
	jakob = WarFighter.new()
	jakob.make_boy("final_notice")
	jakob.level = 16
	jakob.health_build = 1.9
	jakob.damage_build = 1.45
	jakob.look = BoyzLook.jakob()
	_name(jakob, "three_jakob", "Jakob", "Warlord of three", "three_jakob", JAKOB_DEAD, {"imperial_kin": 85, "final_notice": 1, "rivets": 24, "data_slate": 1, MotorRoom.KEY: 1})
	jakob.voice = {"pitch": 66.0, "vowels": "oau", "rasp": 0.65, "rate": 0.82}
	jakob.body_description = "Jakob, with the boiler gone out. It takes a while to find the man in it. He's about fifty, with a burn down one side of his face and all ten fingers, and MECHANICATOR FIRST CLASS tattooed over his heart, with FIRST scratched out."
	jakob.examine = "Black plate, an inch of it, riveted shut. There's a boiler on his back to carry the weight and half a saw blade let into his helmet, and something green burning behind the slits. He hasn't moved. The boiler's ticking."
	jakob.ambush_lines = ["This is your FINAL NOTICE.", "Condemned.", "I'll do this one myself."]
	jakob.hurt_lines = ["Hm.", "That's a scratch in my paint.", "Noted."]
	jakob.armor_lines = ["That's inch plate.", "Rated for boilers.", "Again. Harder. I want to log it."]
	jakob.taunt_lines = ["I kept you all WARM.", "Everything comes apart. I know where the bolts are.", "Stand still. It's only a rivet."]
	jakob.win_lines = ["Decommissioned. Sweep that up.", "Next item."]
	jakob.give_up_lines = ["Run it off. I'll have you on the list."]
	_station(jakob, "F3Jakob", boyz.transform * Vector3(-1.4, 0.0, 37.4), boyz.transform * Vector3(-0.6, 0.0, 28.0), false)
	_give_talk(jakob)


func _name(fighter: WarFighter, id: String, called: String, role: String, dialogue: String, dead: String, pockets: Dictionary) -> void:
	fighter.is_named = true
	fighter.npc_id = id
	fighter.display_name = called
	fighter.role = role
	fighter.dialogue_id = ""
	fighter.nameplate_detail = "Holding three" if fighter.faction == KINGS else "Jakob's Boyz"
	fighter.loot = pockets
	fighter.set_meta("talk", dialogue)
	fighter.defeated.connect(func() -> void: DialogueState.set_flag(dead))


func _give_talk(fighter: WarFighter) -> void:
	fighter.dialogue_id = fighter.get_meta("talk")
	var zone := NpcTalkZone.new()
	zone.name = "TalkZone"
	zone.npc = fighter
	zone.radius = KingsEnforcer.TALK_RADIUS
	zone.marker_height = KingsEnforcer.TALK_MARKER_HEIGHT
	fighter.add_child(zone)


func _add_people() -> void:
	# The gunsmith, who's the only one up here enjoying it.
	_person(boyz, {
		"id": "three_spanner", "name": "Ma Spanner", "role": "Gunsmith", "dialogue": "three_spanner", "idle": "Idle_Hands_On_Hips", "faction": BOYZ,
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": Color(0.4, 0.5, 0.45), "hair": Color(1.5, 1.45, 1.4), "height": 0.9, "build": 0.98, "gear": [["goggles", Color(1.0, 0.7, 0.3)], ["apron", Color(0.22, 0.16, 0.1)], ["scarf", BoyzLook.VERDIGRIS]]},
		"face": {"seed": 7031, "race": "caucasian", "age": 0.92}, "voice": {"pitch": 172.0, "vowels": "eai", "rasp": 0.35, "rate": 1.05},
		"examine": "The oldest Mechanicator there is. Seventy at least, in an apron with a burn in it the shape of a trigger guard. She's listening to a length of pipe the way other people listen to a baby.",
		"lines": ["Bang it. No, not on the BENCH.", "That one'll go off in somebody's hand. Start again.", "Who's been putting pistol rounds in the kettle?"],
	}, Vector3(12.3, 0.0, 27.1), Vector3(12.3, 0.0, 22.0))
	# The committee's chair, in the armoury with a chain on him.
	_chair = _person(boyz, {
		"id": "three_chair", "name": "Orrin Vale", "role": "Prisoner", "dialogue": "three_chair", "idle": "Idle_Weary", "faction": "heights_dwellers",
		"look": {"outfit": ["male_casualsuit05", "shoes03", "rehmanpolanski_beard_viking"], "top": Color(0.5, 0.46, 0.42), "hair": Color(1.4, 1.4, 1.45), "height": 0.95, "build": 0.92},
		"face": {"seed": 7041, "race": "asian", "age": 0.85}, "voice": {"pitch": 110.0, "vowels": "eoa", "rasp": 0.25, "rate": 0.85},
		"examine": "In a cardigan and one shoe, wired by the ankle to a gas main. The badge on his chest says CHAIR, RESIDENTS' COMMITTEE, 3 AND 4. He's polished it.",
		"lines": ["Point of order.", "Is there a quorum? There's not a quorum.", "All my minutes. They're lighting FIRES with them."],
	}, Vector3(8.7, 0.0, 30.6), Vector3(12.0, 0.0, 32.4))
	if DialogueState.has_flag(FREED):
		_seat_the_chair()
	# In the sick bay: whoever used to be a school nurse, and what they've got to do it with.
	_person(kings, {
		"id": "three_nurse", "name": "Nurse Abara", "role": "Medic", "dialogue": "three_nurse", "idle": "Idle_Hands_Behind", "faction": "heights_dwellers",
		"look": {"outfit": ["male_worksuit01", "shoes03", "toigo_gloves_short"], "top": Color(0.7, 0.76, 0.74), "hair": Color(0.2, 0.18, 0.16), "height": 0.94, "build": 0.95, "wraps": Color(0.5, 0.12, 0.1), "gear": [["apron", Color(0.62, 0.56, 0.5)], ["headband", KingsLook.BONE]]},
		"face": {"seed": 7051, "race": "african", "age": 0.6}, "voice": {"pitch": 158.0, "vowels": "eao", "rasp": 0.1, "rate": 1.0},
		"examine": "She did head lice and grazed knees on this floor for twenty years. Her apron's been white. She takes a pulse without looking up, writes it on the wall, and moves along.",
		"lines": ["Press there. Harder. That's you holding you in.", "Next. No, he can wait. He's stopped bleeding.", "Whoever's shouting, shout quieter."],
	}, Vector3(-8.7, 0.0, 27.2), Vector3(-11.4, 0.0, 26.7))
	for k in 2:
		# He goes over backwards from where his feet are, so they're at the foot of it.
		var spot := Vector3(-10.55, 0.62, 24.2 + k * 2.5)
		var hurt := _person(kings, {
			"id": "three_hurt_%d" % k, "name": "King", "role": "Wounded King", "faction": KINGS,
			"look": KingsLook.gym(k + 3, {"height": 1.04, "build": 1.14, "skin": Color(0.88, 0.9, 0.96)}, false), "face": {"seed": 7061 + k * 9, "age": 0.35},
		}, spot, spot + Vector3(1.0, 0.0, 0.0))
		_lay_down(hurt, Vector3.LEFT)
	# The last tenants on the south side.
	_person(kings, {
		"id": "three_mirel", "name": "Mirel Sand", "role": "Tenant", "dialogue": "three_mirel", "idle": "Idle_Arms_Crossed", "faction": "heights_dwellers",
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], "top": Color(0.62, 0.42, 0.36), "hair": Color(0.3, 0.2, 0.15), "height": 0.93, "build": 0.88, "gear": [["scarf", Color(0.5, 0.46, 0.38)]]},
		"face": {"seed": 7071, "race": "asian", "age": 0.4}, "voice": {"pitch": 168.0, "vowels": "eia", "rasp": 0.05, "rate": 1.05},
		"examine": "Sleeves rolled, a kitchen knife through her belt, stood where she can see the door and both of the others. She hasn't unpacked. She hasn't left, either.",
		"lines": ["That was the Boyz. That was a King. That was a wall.", "Shoes on. Always shoes on.", "Eat it while it's quiet."],
	}, Vector3(12.6, 0.0, 36.0), Vector3(13.4, 0.0, 34.0))
	_person(kings, {
		"id": "three_teo", "name": "Old Teo", "role": "Tenant", "idle": "Idle", "faction": "heights_dwellers", "seat": 0.46,
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03", "wdg_scruffy_beard"], "top": Color(0.6, 0.58, 0.5), "hair": Color(1.5, 1.5, 1.5), "height": 0.92, "build": 0.9},
		"face": {"seed": 7081, "race": "caucasian", "age": 0.95}, "voice": {"pitch": 98.0, "vowels": "oua", "rasp": 0.4, "rate": 0.75},
		"examine": "He's got a hand cupped to one ear and a pencil in the other. He's keeping score of something, in fives, down the edge of a newspaper.",
		"lines": ["Shotgun. That's a shotgun.", "That's gunfire. You stop hearing it. That's the worst bit.", "Quieter than Tuesday."],
	}, Vector3(14.85, 0.0, 38.85), Vector3(13.8, 0.0, 38.4))
	_add_hiders()


## The ones in the flats and behind them, out of the way of it.
func _add_hiders() -> void:
	_person(east, {
		"id": "three_odile", "name": "Odile Marsh", "role": "Tenant, 3-22", "idle": "Idle_Arms_Crossed", "faction": "heights_dwellers",
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"], "top": Color(0.34, 0.42, 0.5), "hair": Color(1.3, 1.28, 1.25), "height": 0.9, "build": 0.95, "gear": [["scarf", Color(0.55, 0.2, 0.16)]]},
		"face": {"seed": 7101, "race": "african", "age": 0.8}, "voice": {"pitch": 150.0, "vowels": "oea", "rasp": 0.2, "rate": 0.9},
		"examine": "She's swept. There's a hole in her wall you could drive a cart through and a war on the other side of it, and she's swept up to the edge.",
		"lines": ["Wipe your feet. I don't care what's on them.", "This is my home. They can go round.", "That hole's new. I'm having that off the committee."],
	}, Vector3(-4.6, 0.0, 26.6), Vector3(-6.6, 0.0, 22.0))
	_person(east, {
		"id": "three_bram", "name": "Bram Teller", "role": "Hiding", "idle": "Idle_Weary", "faction": "heights_dwellers",
		"look": {"outfit": ["male_worksuit01", "shoes03", "wdg_scruffy_beard"], "top": Color(0.36, 0.34, 0.28), "hair": Color(0.3, 0.24, 0.2), "height": 0.98, "build": 1.0},
		"face": {"seed": 7111, "race": "caucasian", "age": 0.5}, "voice": {"pitch": 112.0, "vowels": "aoe", "rasp": 0.2, "rate": 0.95},
		"examine": "He's got a torch in one hand and the other flat on the wall, feeling for the next one.",
		"lines": ["That was the east side. That was us, yesterday.", "Use the tunnels. Nobody shoots at a pipe.", "When the bell goes, that's when you run for water."],
	}, Vector3(-9.2, 0.0, 32.6), Vector3(-11.0, 0.0, 30.6))
	_person(east, {
		"id": "three_sunniva", "name": "Sunniva Lind", "role": "Hiding", "idle": "Idle", "faction": "heights_dwellers", "seat": 0.46,
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "shoes02"], "top": Color(0.5, 0.34, 0.4), "hair": Color(0.5, 0.32, 0.18), "height": 0.94, "build": 0.88},
		"face": {"seed": 7121, "race": "caucasian", "age": 0.3}, "voice": {"pitch": 184.0, "vowels": "iea", "rasp": 0.05, "rate": 1.05},
		"examine": "She's darning a sock by a lantern. It isn't her sock. She's done the whole bag.",
		"lines": ["Is it stopped or is it just stopped here?", "Count the tins again. Slower.", "I was going to paint that flat."],
	}, Vector3(-12.15, 0.0, 34.0), Vector3(-10.9, 0.0, 33.6))
	# One of each, who've both had enough.
	_person(west, {
		"id": "three_pell", "name": "Pell", "role": "Was a King", "idle": "Idle", "faction": "heights_dwellers", "seat": 0.46,
		"look": KingsLook.gym(5, {"height": 1.04, "build": 1.16}, false), "face": {"seed": 7131, "race": "african", "age": 0.3}, "voice": {"pitch": 84.0, "vowels": "aou", "rasp": 0.4, "rate": 0.9},
		"examine": "He's turned his vest inside out. You can still see the crown through it.",
		"lines": ["I went to find a toilet. Then I just kept walking.", "Don't tell Tannis. Tell Tannis I was brave.", "He cheats. I don't mind it."],
	}, Vector3(24.05, 0.0, 33.9), Vector3(25.0, 0.0, 33.6))
	_person(west, {
		"id": "three_ratch", "name": "Ratch", "role": "Was one of the Boyz", "idle": "Idle", "faction": "heights_dwellers", "seat": 0.46,
		"look": BoyzLook.boy(4), "face": {"seed": 7141, "race": "caucasian", "age": 0.35}, "voice": {"pitch": 124.0, "vowels": "eia", "rasp": 0.3, "rate": 1.15},
		"examine": "He's unscrewed every bolt off his coat and he's playing cards with them for stakes. He's winning.",
		"lines": ["Jakob thinks I'm a casualty. I AM a casualty.", "I only came for the boilers.", "Whose go is it? It's always my go."],
	}, Vector3(25.95, 0.0, 33.3), Vector3(25.0, 0.0, 33.6))


## As KingsCrew's, in either side's frame.
func _person(front: RoomGrid, spec: Dictionary, at: Vector3, toward: Vector3) -> BoozerPatron:
	var person := BoozerPatron.new()
	person.name = String(spec["id"]).to_pascal_case()
	person.npc_id = spec["id"]
	person.display_name = spec.get("name", spec["role"])
	person.role = spec["role"]
	person.faction = spec["faction"]
	person.dialogue_id = spec.get("dialogue", "")
	person.idle = spec.get("idle", "Idle")
	person.voice = spec.get("voice", {})
	person.examine = spec.get("examine", "")
	person.lines = spec.get("lines", [])
	person.seat = spec.get("seat", -1.0)
	var look: Dictionary = spec["look"]
	look["face"] = NpcCast.face_for(spec.get("face", {}))
	person.look = look
	person.anchored = true
	person.position = front.transform * at
	person.home_look = front.transform * toward
	add_child(person)
	person.settle()
	people.append(person)
	return person


func _lay_down(person: Npc, head_way: Vector3) -> void:
	person.collision_layer = 0
	person.remove_from_group(Nameplates.GROUP)
	person.set_physics_process(false)
	person.model.snap_facing(-head_way)
	person.model.play_action_smooth("death", 0.0, true)

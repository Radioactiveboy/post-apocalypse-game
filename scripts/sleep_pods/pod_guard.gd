class_name PodGuard
extends KingsEnforcer
## One of the Kronos Kings Crake pays to stand outside the sleep pod shop
## (SleepPods) with a bat, so nobody robs people with their boots off. The toll gate's
## fighting brain in a leaner body: he hits hard but he can be beaten, if
## you're ready for him.
##
## He sees off ruffians: any of the local thugs (Thug) who come within
## WATCH_RANGE of his post where he can see them, and any StreetFighter of
## theirs who's having a go at you there. They can wear him down but not put
## him away; only you can do that. While he's at it his bat goes round you, and
## he'll put up with being clipped by you CLIPS times. PodRaid sends him some
## every night.
##
## There are three of them (PEOPLE) and they take it in turns (GuardRota): Dozer
## has the nights. Off shift they walk back to the Kings' stair, which is
## opened for them, and up to Floor 2, where KingsCrew has them sat about.
##
## The bat is brandished: held up in front of him, tapping, off guard; swung
## round at you in a fight. Press the interact key to talk to him, look him over
## or pick a fight (NpcActionMenu; his lines are "pod_guard" in DialogueLibrary).

## 230 health and 1.45 times Fists.MOVES' damage (EnemyLevel).
const GUARD_LEVEL := 8
const GUARD_HEALTH_BUILD := 1.53
const GUARD_DAMAGE_BUILD := 1.38
const BAT_REACH := 0.95
const BAT_RADIUS := 0.55
## What the Kings think of you for starting on him.
const FIGHT_STANDING := -10
const NAME := "Dozer"
const EXAMINE := "Shoulders like a doorframe, Kings' red on one of them, eyes half shut. The bat never stops moving, and somebody's taken care over the nails. He might be bored. He's not asleep."

const WATCH_RANGE := 10.0
const WATCH_TIME := 0.3
## He won't be led further than this from the door.
const STRAY := 13.0
## Thugs can't take him below this much of his health.
const LAST_LEGS := 0.25
const CLIPS := 2
## The others besides Dozer, by what's different about them, and when each
## starts. The names are the nodes', which saves know the dead by.
const PEOPLE: Array[Dictionary] = [
	{
		"node": "PodGuard", "from": 19.0, "kit": 3,
		"look": {"hair": Color(0.16, 0.13, 0.12), "height": 1.06, "build": 1.22}, "face": {"seed": 73, "race": "african", "age": 0.35},
	},
	{
		"node": "PodGuardRivet", "from": 3.0, "kit": 5,
		"look": {"hair": Color(0.45, 0.24, 0.12), "height": 1.0, "build": 1.3}, "face": {"seed": 5209, "race": "caucasian", "age": 0.3},
		"set": {
			"display_name": "Rivet", "npc_id": "pod_rivet", "dialogue_id": "pod_guard_rivet",
			"examine": "Short for a King, which nobody mentions twice. As wide as he's tall, near enough, and he bounces on his toes while he stands there. The bat's got a new nail in it. He put it in himself and he'd like you to notice.",
			"voice": {"pitch": 104.0, "vowels": "eai", "rasp": 0.35, "rate": 1.15}, "voice_pitch": 0.86,
			"body_description": "Rivet, the Kronos King who had the early shift at the sleep pods. He's stopped bouncing.",
			"taunt_lines": ["Come on, come ON!", "I've been stood still for HOURS!", "This is the best bit!"],
			"win_lines": ["Did you see that? Did anyone see that?", "Told them I could do it."],
		},
	},
	{
		"node": "PodGuardGantry", "from": 11.0, "kit": 6,
		"look": {"hair": Color(0.5, 0.48, 0.45), "height": 1.13, "build": 1.16}, "face": {"seed": 5342, "race": "asian", "age": 0.62},
		"set": {
			"display_name": "Gantry", "npc_id": "pod_gantry", "dialogue_id": "pod_guard_gantry",
			"examine": "The oldest King you've seen still on his feet, and the tallest. Long arms, bad knees, a bat he leans on when he thinks the street's empty. He's looked at everybody who's gone past today and he could tell you what they had on.",
			"voice": {"pitch": 72.0, "vowels": "oau", "rasp": 0.65, "rate": 0.75}, "voice_pitch": 0.7,
			"body_description": "Gantry, the Kronos King who had the day shift at the sleep pods. He'd have been the first King to retire.",
			"taunt_lines": ["I was doing this before you were born.", "Mind my knees.", "You'll want to sit down after."],
			"win_lines": ["Every time.", "Now I've got to stand up straight again."],
		},
	},
]
const RUFFIAN_LINES: Array[String] = ["Not at MY pods.", "Oi! People are SLEEPING!", "Wrong door, lads. Matron says hello.", "Keep it down. I'll help you."]
const CLIP_LINES: Array[String] = ["Mind it! Other side!", "Him, not me!", "Watch where you're swinging."]

## The Kings' stair, which is his way home.
var stair: KingsStair

## What another post's guard changes (TengokuMinder), before he's added.
var weapon := "nail_bat"
var ruffian_lines := RUFFIAN_LINES
var clip_lines := CLIP_LINES
## How he is upstairs, off shift (KingsCrew).
var rest_dialogue := "pod_guard_resting"
var rest_examine := "%s, off shift. Boots undone, bat under the seat, eyes shut. Not asleep. Well. Not very asleep."
var rest_lines: Array = ["Eight hours on my feet.", "Nobody talk to me about beds.", "Wake me when it's my turn.", "Who's on the pods? Not me. Good."]

var _watch := 0.0
var _clipped := 0
var _slap := 0.0
var _grip: BatGrip


func _init() -> void:
	super._init()
	level = GUARD_LEVEL
	health_build = GUARD_HEALTH_BUILD
	damage_build = GUARD_DAMAGE_BUILD
	nameplate_detail = "Minding the pods"
	display_name = NAME
	npc_id = "dozer"
	role = "Sleep pod guard"
	dialogue_id = "pod_guard"
	examine = EXAMINE
	# Low and half asleep.
	voice = {"pitch": 84.0, "vowels": "oua", "rasp": 0.4, "rate": 0.8}
	crew = "sleep_pod_guard"
	body_description = "Dozer, the Kronos King who minded the sleep pods, flat on his back outside them. First proper lie down he's had all week."
	loot = {"imperial_kin": 14, "canned_food": 1, "nail_bat": 1}
	voice_pitch = 0.74
	ambush_lines = ["Wrong shop, rat.", "People are SLEEPING.", "Bedtime."]
	hurt_lines = ["Oof.", "Cheeky.", "I felt that one."]
	armor_lines = ["Batter up.", "ENOUGH.", "Right."]
	taunt_lines = ["I'll tuck you in.", "Lie down. Go on.", "Need a pod? I'll fold you to fit.", "Shh. You'll wake them."]
	dodge_lines = ["Strike one.", "Nope.", "Swing and a miss."]
	haymaker_lines = ["LIGHTS OUT!", "NIGHTY NIGHT!"]
	win_lines = ["Sweet dreams.", "Put it on Crake's tab.", "Out like a light."]
	give_up_lines = ["Yeah, off you trot.", "Don't wake them on the way out."]


## The rota for the post by the shop's door: `at` and `facing` in the shop's
## frame. Null outside a Megablock. Add it to the tree once it's been listened to.
static func post(shop: Node3D, at: Vector3, facing: Vector3) -> GuardRota:
	var men: Array[PodGuard] = []
	var hours: Array[float] = []
	for who in PEOPLE:
		var man := PodGuard.new()
		man.name = who["node"]
		var look: Dictionary = (who["look"] as Dictionary).duplicate()
		look["face"] = NpcCast.face_for(who["face"])
		man.look = KingsLook.guard(who["kit"], look)
		GuardCast.recast(man, who.get("set", {}))
		men.append(man)
		hours.append(who["from"])
	var rota := take_turns("sleep_pods", shop, at, facing, men, hours)
	if rota:
		rota.name = "PodGuardRota"
		rota.note_on = "On his way to the pods"
	return rota


## Puts `men`, who aren't in the tree yet, on a post by turns: Kings who live up
## on Floor 2. Frees them and returns null if `shop` isn't in a Megablock.
static func take_turns(id: String, shop: Node3D, at: Vector3, facing: Vector3, men: Array[PodGuard], hours: Array[float]) -> GuardRota:
	var level := shop.get_parent()
	while level and not level is Megablock:
		level = level.get_parent()
	if level == null:
		for man in men:
			man.free()
		return null
	var rota := GuardRota.new()
	rota.id = id
	rota.post = shop.to_global(at)
	rota.facing = (shop.global_basis * facing).normalized()
	rota.hours = hours
	rota.grumbles = GuardLines.KINGS_GRUMBLES
	rota.handovers = GuardLines.KINGS_HANDOVERS
	rota.note_off = "Off shift, going up"
	var player := shop.get_tree().get_first_node_in_group("player") as Node3D
	# They all walk the same block, so one mesh does for every post's.
	var first: PodGuard
	for node in level.get_children():
		if node is PodGuard:
			first = node
			break
	for man in men:
		man.home = rota.post
		man.lurk_facing = rota.facing
		man.position = man.home
		man.mate = first
		man.stair = level.get_node_or_null("KingsStair") as KingsStair
		level.add_child(man)
		if player:
			man.bind(player, player.get("stats"))
		if first == null:
			first = man
		rota.members.append(man)
	return rota


## Works out a rota's way home, once the navigation its men share is baked and
## in use. For one that's in the tree.
static func lead_home(rota: GuardRota) -> void:
	var one := rota.members[0] as PodGuard
	while rota.way_home.is_empty():
		await rota.get_tree().physics_frame
		if not is_instance_valid(rota) or not rota.is_inside_tree() or not is_instance_valid(one):
			return
		if one.knows_the_way():
			rota.way_home = one.way_home()
			return


## The ones who are up on Floor 2 with their feet up.
static func off_shift(tree: SceneTree) -> Array[PodGuard]:
	var resting: Array[PodGuard] = []
	for node in tree.get_nodes_in_group(Nameplates.GROUP):
		var man := node as PodGuard
		if man and man.state != State.DOWN and man.process_mode == PROCESS_MODE_DISABLED:
			resting.append(man)
	return resting


## The way from the post to the doors out onto Floor 2: by the east stair and
## the first-floor gallery to the Kings' gate, along his navigation mesh, then
## up their own stair. Ask once he knows_the_way().
func way_home() -> Array[Vector3]:
	var way: Array[Vector3] = []
	if stair == null:
		return way
	var up := stair.way_up()
	var path := NavigationServer3D.map_get_path(_nav_map, home, up[0], true)
	if path.is_empty() or _flat(path[-1] - up[0]).length() > 1.0:
		push_warning("No way from %s's post to the Kings' stair" % display_name)
		return way
	for i in range(1, path.size()):
		if way.is_empty() or _flat(path[i] - way[-1]).length() > 0.4 or i == path.size() - 1:
			way.append(path[i])
	way.append_array(up)
	return way


## His navigation's ready to be asked.
func knows_the_way() -> bool:
	return _nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(_nav_map) > 0 and not NavigationServer3D.map_get_path(_nav_map, home, home + Vector3.FORWARD, true).is_empty()


## All the way to the Kings' stair, as he walks it.
func _bake() -> NavigationMesh:
	var half := Megablock.OUTER + 1.0
	return NpcNavigation.bake_mesh(get_parent(), AABB(Vector3(-half, -0.5, -half), Vector3(half * 2.0, KingsStair.FLOOR_Y + 4.0, half * 2.0)))


## The Kings' gate opens for their own.
func _way_is_clear() -> bool:
	return stair == null or stair.let_by(self)


func _ready() -> void:
	super._ready()
	_fists.reach = BAT_REACH
	_fists.hit_radius = BAT_RADIUS


func prompt_tag() -> Array:
	return ["KINGS", BrutalistKit.KINGS_RED]


# --- Ruffians -----------------------------------------------------------------------

func _lurk() -> Vector3:
	return Vector3.ZERO if _look_out() else super._lurk()


func _return_home(delta: float) -> Vector3:
	return Vector3.ZERO if _look_out() else super._return_home(delta)


## Goes for the nearest ruffian in sight of the door, if there is one.
func _look_out() -> bool:
	_watch -= get_physics_process_delta_time()
	if _watch > 0.0 or in_conversation or is_on_the_way():
		return false
	_watch = WATCH_TIME
	var nearest: Node3D = null
	var nearest_distance := WATCH_RANGE
	for node in get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if not _is_ruffian(node):
			continue
		var away := (node as Node3D).global_position - home
		if absf(away.y) < 2.0 and _flat(away).length() < nearest_distance and _can_see(node):
			nearest = node
			nearest_distance = _flat(away).length()
	if nearest == null:
		return false
	go_for(nearest)
	return true


static func _is_ruffian(node: Node) -> bool:
	if node.get("faction") != "local_thugs" or not (node as Node3D).is_visible_in_tree():
		return false
	if node is StreetFighter:
		return (node as StreetFighter).is_engaged() and not (node as StreetFighter).is_beaten()
	return node is Thug and (node as Thug).state != State.DOWN


func go_for(foe: Node3D) -> void:
	_clipped = 0
	var lines := ambush_lines
	ambush_lines = ruffian_lines
	super.go_for(foe)
	ambush_lines = lines


func _take_on(rival: Node3D) -> void:
	super._take_on(rival)
	_fists.spare = _quarry


func _drop_rival() -> void:
	super._drop_rival()
	_fists.spare = null


## He lets them go sooner than he would you: it might be a trick.
func _check_chase(delta: float) -> bool:
	if _quarry and _flat(_player.global_position - home).length() > STRAY:
		_say(give_up_lines)
		_disengage()
		return false
	return super._check_chase(delta)


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if state == State.DOWN:
		return
	if attacker == null or not attacker.is_in_group("player"):
		var spare_health := stats.health - max_health * LAST_LEGS
		if spare_health > 0.0:
			super.take_hit(minf(damage, spare_health), attacker, direction)
		return
	var helping := _quarry != null
	if helping and _clipped < CLIPS:
		_clipped += 1
		_say(clip_lines)
		return
	super.take_hit(damage, attacker, direction)
	if helping:
		_offend()


## The first blow of a fight costs you with the Kings, whoever throws it. A
## fight with somebody else doesn't.
func _on_engaged_changed(engaged: bool) -> void:
	super._on_engaged_changed(engaged)
	if engaged and _quarry == null:
		_offend()


func _offend() -> void:
	if _player:
		var relations: Relations = _player.get("relations")
		if relations:
			relations.change("kronos_kings", FIGHT_STANDING)


## The nail bat (Weapons), which is his to lose: it's on him when you search
## him.
func _attach_pole(skeleton: Skeleton3D) -> void:
	super._attach_pole(skeleton)
	if _pole == null:
		return
	_pole.name = "Bat"
	_grip = BatGrip.new()
	_grip.name = "BatGrip"
	_grip.character = _model
	skeleton.add_child(_grip)
	_grip.gripped.connect(_hold_bat)
	for child in _pole.get_children():
		child.queue_free()
	_pole.add_child(Weapons.make_model(weapon))


## (Not a pole's: BatGrip's enough for a bat.)
func _add_fists(_skeleton_node: Skeleton3D) -> void:
	pass


## Says where the bat should point; BatGrip gets his arm and hand there, and
## _hold_bat() puts the bat in them.
func _aim_pole(delta: float) -> void:
	if _pole == null or _grip == null:
		return
	var facing := _pole_facing()
	var right := facing.cross(Vector3.UP).normalized()
	var fighting := _engaged and state != State.DOWN
	_guard_blend = move_toward(_guard_blend, 1.0 if fighting else 0.0, delta * 5.0)
	_slap += delta
	_grip.holding = state != State.DOWN
	_grip.raise = 1.0 - _guard_blend
	# Off guard it's up in front of him where you can see it, bobbing as he
	# weighs it in his hand.
	var bob := maxf(sin(_slap * 2.6), 0.0) * (0.5 + 0.5 * sin(_slap * 0.7))
	var ready := (Vector3.UP * (0.95 - 0.2 * bob) + facing * (0.42 + 0.3 * bob) + right * 0.22).normalized()
	# In a fight: cocked back over the shoulder, then through with the fist.
	var swing := 0.0
	if _fists and _fists.is_swinging():
		swing = smoothstep(0.02, 0.24, _fists._time)
	var cocked := (Vector3.UP * 0.8 - facing * 0.45 + right * 0.35).normalized()
	var through := (facing * 0.95 - right * 0.3 + Vector3.DOWN * 0.12).normalized()
	_grip.axis = ready.slerp(cocked.slerp(through, swing), smoothstep(0.0, 1.0, _guard_blend))


func _hold_bat(handle: Transform3D) -> void:
	if _pole == null:
		return
	if state == State.DOWN:
		# Out of his hand and flat on the floor beside it.
		handle.basis = _basis_along(_pole_facing())
		handle.origin.y = global_position.y + 0.045
	_pole.global_transform = handle

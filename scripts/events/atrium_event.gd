class_name AtriumEvent
extends Node3D
## One of the atrium's random events, from start to finish: AtriumEvents
## makes one, calls begin(), and clears it away once it's `over`. Each kind
## extends this and writes run() as a little script of waits, walks and
## lines, with the helpers below.
##
## Everybody it brings in is a child of it, so freeing it part way (you've
## gone indoors) clears the lot; what it borrowed from the level is given back
## in _exit_tree(). Waits are tweens of this node, so they go with it too.

const KIN := "imperial_kin"
const CLINK := "res://assets/audio/ui/kin_clink.ogg"
const SOUNDS := "res://assets/audio/events/%s.ogg"
## Where things can be staged: the open floor of the atrium, clear of the
## fountain (metres from the middle).
const FLOOR_HALF := 16.5
const FOUNTAIN_CLEAR := 9.5
## People come in from doors at least this far from you.
const ENTER_BEYOND := 13.0
## The spot at each shop's counter (its "task", see Townsfolk), by keeper.
const COUNTER_TASKS := {"ozzo": "eat", "grue": "pawn_counter", "crake": "pod_desk"}
## Near enough to a counter, if there's a queue.
const AT_COUNTER := 1.4
## Nobody waits longer than this for someone to get somewhere.
const WALK_LIMIT := 45.0
## Two people leaving together keep this near each other.
const BESIDE := 1.1

var director: AtriumEvents
var player: Node3D
var town: Townsfolk
var over := false
## The last thing you said that mattered: a choice's "do" without its "event_".
var answer := ""

var _crowd: Array[NpcRoutine] = []
var _leaving := 0
var _rng := RandomNumberGenerator.new()


## Whether it could happen here and now. Called once, just before begin(), so
## it can keep what it finds (the place to stage it).
func can_start() -> bool:
	return true


## What happens. Written by each event.
func run() -> void:
	pass


## Kin of yours that's in somebody else's hands for now (a stake, or what a
## thief's running off with). A save made now gives it back, as the event itself
## isn't saved.
func owed() -> int:
	return 0


## Whether it carries on when you go through a loading screen (the blackout).
## The rest are called off.
func goes_with_you() -> bool:
	return false


## The loading card's just gone up over everything (AreaLoader.moving).
func on_moving() -> void:
	pass


## You've got to `area`, still behind the card.
func on_area(_area: String) -> void:
	pass


func begin() -> void:
	_rng.randomize()
	await run()
	dismiss_crowd()
	while _leaving > 0:
		await wait(0.5)
	over = true


## A choice's "do" in one of this event's conversations. Returns the node to
## go to instead, or "".
func on_action(action: String) -> String:
	answer = action
	return ""


func _exit_tree() -> void:
	dismiss_crowd()


# --- Time and talk -----------------------------------------------------------------

func wait(seconds: float) -> void:
	var pause := create_tween()
	pause.tween_interval(maxf(seconds, 0.01))
	await pause.finished


## Someone says a line, and there's time to read it.
func line(who: Npc, text: String, pause := -1.0) -> void:
	if alive(who):
		while who.in_conversation:
			await wait(0.2)
		if alive(who):
			who.say(text, 4.0)
			town.hold_barks()
	await wait(pause if pause >= 0.0 else 1.4 + text.length() * 0.045)


func tell(text: String) -> void:
	player.message.emit(text)


## You're talking, trading or reading.
func busy() -> bool:
	return player.input_locked


func player_down() -> bool:
	return player.stats.dead


## Opens a conversation with `npc` and waits for it to end.
func talk(npc: Npc) -> void:
	while busy():
		await wait(0.2)
	if not alive(npc) or player_down():
		return
	DialogueBox.open_for(npc, player)
	while alive(npc) and npc.in_conversation:
		await wait(0.1)


## Nothing more to say to you.
func hush(npc: Npc) -> void:
	if not alive(npc):
		return
	npc.dialogue_id = ""
	var zone := npc.get_node_or_null("TalkZone")
	if zone:
		zone.queue_free()


func sound(file: String, at: Vector3, volume_db := 0.0, reach := 40.0) -> AudioStreamPlayer3D:
	var emitter := WorldSounds.emitter(self, volume_db, 0.0, reach)
	emitter.global_position = at
	emitter.stream = load(file if file.begins_with("res://") else SOUNDS % file)
	emitter.finished.connect(emitter.queue_free)
	emitter.play()
	return emitter


# --- Money and reputation ------------------------------------------------------------

func kin() -> int:
	return player.inventory.count(KIN)


func pay_player(amount: int) -> void:
	player.inventory.add(KIN, amount)
	sound(CLINK, player.global_position + Vector3.UP, -4.0)
	tell("Received %d Kin" % amount)


## Puts a deed on the scales, and moves your standing with whoever cares.
func deed(text: String, weight: int, standings := {}) -> void:
	player.karma.record(text, weight)
	for faction: String in standings:
		player.relations.change(faction, int(standings[faction]))


# --- Places --------------------------------------------------------------------------

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func to_player(from: Vector3) -> float:
	return flat(from, player.global_position)


## The nearest point people can stand on, or INF if it's not near.
func on_mesh(point: Vector3, slack := 0.6) -> Vector3:
	var found := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, point)
	return Vector3(found.x, 0.0, found.z) if flat(found, point) < slack and absf(found.y) < 1.2 else Vector3.INF


## Somewhere on the open floor with `radius` metres of room round it, not
## too near you nor too far, and in front of you if it can be; INF if there's
## nowhere (you're not in the atrium).
func stage(radius: float, near := 7.0, far := 20.0) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var ahead := -camera.global_basis.z if camera else Vector3.FORWARD
	var best := Vector3.INF
	var best_score := -INF
	for attempt in 40:
		var at := Vector3(randf_range(-FLOOR_HALF, FLOOR_HALF), 0.0, randf_range(-FLOOR_HALF, FLOOR_HALF))
		var distance := to_player(at)
		if Vector2(at.x, at.z).length() < FOUNTAIN_CLEAR or distance < near or distance > far:
			continue
		var clear := on_mesh(at, 0.3) != Vector3.INF
		for k in 8:
			if not clear:
				break
			clear = on_mesh(at + Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0) * radius, 0.45) != Vector3.INF
		if not clear:
			continue
		var way := at - player.global_position
		var score := ahead.dot(way.normalized()) * 4.0 - absf(distance - (near + 4.0)) * 0.3 + randf()
		if score > best_score:
			best_score = score
			best = at
	return best


## The way in for somebody heading to `target`: the nearest doorway to it
## that isn't right by you.
func entrance(target: Vector3) -> Vector3:
	var best := Townsfolk.HOME_DOORS[0]
	var best_distance := INF
	for door: Vector3 in Townsfolk.HOME_DOORS:
		if to_player(door) > ENTER_BEYOND and flat(door, target) < best_distance:
			best_distance = flat(door, target)
			best = door
	return best


## The doorway a thief makes for: a good run away, and not past you.
func bolt_hole(from: Vector3) -> Vector3:
	var best := Townsfolk.HOME_DOORS[0]
	var best_score := -INF
	for door: Vector3 in Townsfolk.HOME_DOORS:
		var away := (door - from).normalized().dot((from - player.global_position).normalized())
		var score := away * 14.0 + minf(flat(door, from), 30.0) * 0.4
		if score > best_score:
			best_score = score
			best = door
	return best


## As near as someone coming in at `from` can get to a shop's counter (stools
## and people's feet are in the way at the noodle stall), at a place nobody's
## using if there is one.
func counter(shop: String, from: Vector3) -> Vector3:
	var map := get_world_3d().navigation_map
	var best := town.person(shop).global_position
	var best_gap := INF
	for node in get_tree().get_nodes_in_group(Townsfolk.SPOT_GROUP):
		var spot := node as Marker3D
		if spot == null or spot.get_meta("task", "") != COUNTER_TASKS[shop]:
			continue
		var path := NavigationServer3D.map_get_path(map, from, spot.global_position, true)
		if path.is_empty():
			continue
		var gap := flat(path[-1], spot.global_position) + (1.0 if town.is_taken(spot) else 0.0)
		if gap < best_gap:
			best_gap = gap
			best = Vector3(path[-1].x, 0.0, path[-1].z)
	return best


# --- People --------------------------------------------------------------------------

func alive(npc: Variant) -> bool:
	return is_instance_valid(npc) and not (npc as Node).is_queued_for_deletion()


## Brings in somebody (an EventLines spec) at a point on the floor. `someone`
## is the body to use: an Npc, or a Runner.
func spawn(spec: Dictionary, at: Vector3, someone: Npc = null) -> Npc:
	var npc := someone if someone else Npc.new()
	npc.name = String(spec["id"]).to_pascal_case()
	npc.npc_id = "event_" + String(spec["id"])
	npc.display_name = spec["name"]
	npc.role = spec["role"]
	npc.dialogue_id = spec.get("dialogue", "")
	npc.faction = spec.get("faction", npc.faction)
	npc.idle = spec.get("idle", "")
	npc.voice = spec["voice"]
	var look: Dictionary = (spec["look"] as Dictionary).duplicate(true)
	look["face"] = NpcCast.face_for(spec["face"])
	npc.look = look
	npc.position = to_local(at + Vector3.UP * 0.05)
	add_child(npc, true)
	return npc


func spawn_fighter(spec: Dictionary, at: Vector3) -> StreetFighter:
	var fighter := StreetFighter.new(spec)
	fighter.name = String(spec["id"]).to_pascal_case()
	fighter.position = to_local(at + Vector3.UP * 0.05)
	add_child(fighter, true)
	return fighter


## Walks somebody to a point, trying again if they're stopped for a word.
## True once they're within `near` metres of it.
func walk(npc: Npc, to: Vector3, run := false, limit := WALK_LIMIT, near := 0.9) -> bool:
	if not alive(npc):
		return false
	npc.walk_to(to, run)
	var left := limit
	while left > 0.0:
		await wait(0.2)
		if not alive(npc):
			return false
		if npc is StreetFighter and (npc as StreetFighter).is_fighting():
			return false
		if npc.in_conversation:
			continue
		left -= 0.2
		if flat(npc.global_position, to) < near:
			npc.stop()
			return true
		if not npc.is_walking():
			npc.walk_to(to, run)
	return false


## Sends somebody off home, and doesn't wait: the event isn't over till
## they've gone.
func leave(npc: Npc, run := false) -> void:
	if not alive(npc):
		return
	hush(npc)
	_leaving += 1
	var door := town.nearest_door(npc.global_position)
	if to_player(door) < 5.0:
		door = bolt_hole(npc.global_position)
	await walk(npc, door, run)
	# Held up: once you're not near enough to see him go.
	for tick in 60:
		if not alive(npc) or flat(npc.global_position, door) < 1.2 or to_player(npc.global_position) > 18.0:
			break
		await wait(0.5)
	if alive(npc):
		npc.queue_free()
	_leaving -= 1


## Sends two people off home side by side: `leader` picks the way out, and
## `other` keeps up with them and goes when they do.
func leave_together(leader: Npc, other: Npc) -> void:
	if not alive(leader) or not alive(other):
		leave(leader)
		leave(other)
		return
	hush(other)
	_leaving += 1
	leave(leader)
	while alive(leader) and alive(other):
		var gap := flat(leader.global_position, other.global_position)
		if gap > BESIDE:
			other.walk_to(leader.global_position, gap > BESIDE * 2.0)
		elif other.is_walking() and not leader.is_walking():
			other.stop()
		await wait(0.2)
	if alive(other):
		other.queue_free()
	_leaving -= 1


# --- The crowd ------------------------------------------------------------------------

## Calls up to `count` townsfolk over to stand round `at` and watch. They
## drift in on their own time.
func gather(at: Vector3, radius: float, count: int, run := false, reach := 26.0) -> void:
	var people := town.onlookers(at, count, reach)
	var start := randf() * TAU
	for i in people.size():
		var spot := Vector3.INF
		for attempt in 5:
			var angle := start + TAU * (i + randf_range(-0.2, 0.2) + attempt * 0.37) / maxi(people.size(), 5)
			spot = on_mesh(at + Vector3(cos(angle), 0.0, sin(angle)) * radius * randf_range(0.95, 1.25))
			if spot != Vector3.INF and to_player(spot) > 0.9:
				break
		if spot != Vector3.INF:
			people[i].attend(spot, at + Vector3.UP * 1.2, run)
			_crowd.append(people[i])


## Those of the crowd who are still here (not gone home, not wandered off).
func crowd() -> Array[NpcRoutine]:
	_crowd.assign(_crowd.filter(func(who: Variant) -> bool: return is_instance_valid(who) and (who as NpcRoutine).is_attending()))
	return _crowd


## One of the crowd calls something out; "" if there's nobody.
func heckle(lines: Array, seconds := 3.0) -> void:
	var here := crowd().filter(func(who: NpcRoutine) -> bool: return who.has_joined() and not who.npc.in_conversation)
	if not here.is_empty() and not lines.is_empty():
		(here.pick_random() as NpcRoutine).npc.say(lines.pick_random(), seconds)
		town.hold_barks()


## The whole crowd makes a noise and throws its hands about.
func react(file: String, at: Vector3, share := 0.6, volume_db := 0.0) -> void:
	sound(file, at + Vector3.UP * 1.6, volume_db)
	for who in crowd():
		if who.has_joined() and randf() < share:
			who.npc.play_action("interact")


func dismiss_crowd() -> void:
	for who in crowd():
		who.dismiss()
	_crowd.clear()


# --- Chases and fights -------------------------------------------------------------------

## He runs for it. True if you catch him, false if he gets away.
func chase(thief: Runner) -> bool:
	var hole := bolt_hole(thief.global_position)
	thief.flee_to(hole)
	for tick in 400:
		await wait(0.15)
		if not alive(thief) or player_down():
			return false
		if thief.is_caught:
			return true
		if flat(thief.global_position, hole) < 1.5:
			return false
		if not thief.is_walking():
			thief.flee_to(hole)
	return false


## Has it out with a thief you've caught, in his `conversation`. The answer's
## in `answer`: "" if you just walked off.
func collar(thief: Runner, conversation: String) -> void:
	answer = ""
	thief.face(player.global_position)
	await wait(0.45)
	thief.dialogue_id = conversation
	await talk(thief)


## Waits out a fight between you and `fighters`. True if you beat them all;
## false if you went down or left.
func fight_it_out(fighters: Array[StreetFighter]) -> bool:
	for fighter in fighters:
		if alive(fighter) and not fighter.is_beaten():
			fighter.start_fight(player)
	while true:
		await wait(0.25)
		var standing := 0
		var fighting := 0
		for fighter in fighters:
			if alive(fighter) and not fighter.is_beaten():
				standing += 1
				if fighter.is_fighting():
					fighting += 1
		for fighter in fighters:
			if alive(fighter) and fighter.is_beaten() and not fighter.has_meta("sent_off"):
				fighter.set_meta("sent_off", true)
				leave(fighter, true)
		if standing == 0:
			return true
		if fighting == 0 or player_down():
			return false
	return false

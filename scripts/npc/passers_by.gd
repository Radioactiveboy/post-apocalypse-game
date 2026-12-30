class_name PassersBy
extends Node3D
## People on their way through: out of one of the doorways off the concourse
## (Townsfolk.HOME_DOORS), across the floor and off through another, alone or
## two together and talking. Some stop for a while to look at something.
## They've nothing to say to the player and nothing about them is saved: they
## only make the place look like more than the same few people live there.
##
## The same handful are used over and over, coming back out of some other
## door a while after they went in by one, and only when nobody's looking.
## After curfew nobody new comes out, and those still about go home.
##
## Townsfolk adds one. Its CrowdSense has everybody look round at each other.

const COUNT := 8
const COUNT_WEB := 4
## The first few go about in twos.
const PAIRS := 2
## Real seconds indoors before they come out again.
const INDOORS := Vector2(6.0, 45.0)
## Chance of stopping on the way, and for how long.
const STOPS := 0.45
const STOP_TIME := Vector2(7.0, 22.0)
## Side by side, and how far behind is too far.
const ABREAST := 0.95
const LAGGING := 1.7
const CATCH_UP := 1.3
const TALK_TURN := Vector2(3.0, 7.0)
const TALKING: Array[String] = ["talk", "explain", "talk", "argue"]
## Unseen from further away than this, whatever's in between.
const FAR_OFF := 26.0
## A trip that takes longer than this has gone wrong.
const TRIP_TIMEOUT := 120.0
const LOOK_SEED := 4242

var town: Townsfolk

var _groups: Array[Party] = []


## One person, or two going about together.
class Party:
	var people: Array[Npc] = []
	## "in", "walk", "stood" or "home".
	var state := "in"
	var timer := 0.0
	var trip := 0.0
	var door := Vector3.INF
	var stop := Vector3.INF
	var look := Vector3.INF
	var turn := 0
	var turn_time := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = LOOK_SEED
	var count := COUNT_WEB if OS.has_feature("web") else COUNT
	var pairs := mini(PAIRS, count / 4)
	while count > 0:
		var party := Party.new()
		for i in 2 if pairs > 0 else 1:
			party.people.append(_make(rng))
			count -= 1
		pairs -= 1
		if party.people.size() == 2:
			# In step with each other.
			var walk: String = ["Walk_Casual", "Walk_Easy"][_groups.size() % 2]
			for npc in party.people:
				npc.walk = walk
		party.timer = randf_range(0.0, INDOORS.y)
		_groups.append(party)
	for party in _groups:
		for npc in party.people:
			npc.position = Townsfolk.HOME_DOORS[0]
			add_child(npc)
			npc.arrived.connect(_on_arrived.bind(party, npc))
			npc.blocked.connect(_on_blocked.bind(party, npc))
			_put_away(npc)


func _make(rng: RandomNumberGenerator) -> Npc:
	var npc := Npc.new()
	npc.name = "PasserBy"
	npc.role = "Hab dweller"
	npc.display_name = npc.role
	npc.look = NpcCast.random_look(rng)
	npc.voice = {"pitch": rng.randf_range(95.0, 150.0), "vowels": "aeo", "rasp": rng.randf_range(0.05, 0.4), "rate": 1.0}
	# Everybody a gait of their own: Npc goes by the name when there's no id.
	npc.walk = NpcGait.pick("passer%d" % rng.randi(), npc.look, "heights_dwellers")
	return npc


## Half of them are already out and about when the level starts, by day.
func begin(night: bool) -> void:
	if night:
		return
	for i in _groups.size():
		if i % 2 == 0:
			_come_out(_groups[i], town.random_point())


## Everyone out on the floor now.
func out() -> Array[Npc]:
	var people: Array[Npc] = []
	for party in _groups:
		if party.state != "in":
			people.append_array(party.people.filter(func(npc: Npc) -> bool: return npc.visible))
	return people


func _process(delta: float) -> void:
	if town == null:
		return
	for party in _groups:
		_run(party, delta)


func _run(party: Party, delta: float) -> void:
	party.timer -= delta
	match party.state:
		"in":
			if party.timer > 0.0:
				return
			var from := town.any_door()
			if town.is_night() or not unseen(from):
				party.timer = 3.0
				return
			_come_out(party, from)
		"stood":
			_talk(party, delta)
			if party.timer <= 0.0 or town.is_night():
				_walk_on(party)
		_:
			party.trip += delta
			if party.people.size() == 2:
				_keep_together(party, delta)
			if party.state == "walk" and town.is_night():
				_walk_on(party)
			if party.trip > TRIP_TIMEOUT and party.people.all(func(npc: Npc) -> bool: return not npc.visible or unseen(npc.global_position)):
				for npc in party.people:
					_put_away(npc)
			if party.people.all(func(npc: Npc) -> bool: return not npc.visible):
				party.state = "in"
				party.timer = randf_range(INDOORS.x, INDOORS.y)


func _come_out(party: Party, from: Vector3) -> void:
	party.door = town.any_door(from)
	party.trip = 0.0
	party.stop = Vector3.INF
	if randf() < STOPS and not town.is_night():
		var spot := town.loiter_point(from)
		party.stop = spot["point"]
		party.look = spot["look"]
	var way := party.door - from
	way.y = 0.0
	var side := way.normalized().cross(Vector3.UP)
	for i in party.people.size():
		var npc := party.people[i]
		var at := from + side * ABREAST * i
		if i > 0:
			at = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, at)
		npc.global_position = at
		npc.velocity = Vector3.ZERO
		npc.model.snap_facing(way.normalized())
		npc.show()
		npc.process_mode = Node.PROCESS_MODE_INHERIT
	if party.stop == Vector3.INF:
		_walk_on(party)
		return
	party.state = "walk"
	_send(party, party.stop)


## Off to the door they're leaving by.
func _walk_on(party: Party) -> void:
	party.state = "home"
	party.stop = Vector3.INF
	if town.is_night():
		party.door = town.nearest_door(party.people[0].global_position)
	for npc in party.people:
		npc.attention = Vector3.INF
	_send(party, party.door)


func _send(party: Party, to: Vector3) -> void:
	for i in party.people.size():
		var npc := party.people[i]
		if not npc.visible:
			continue
		var target := to
		if i > 0:
			var way := to - party.people[0].global_position
			way.y = 0.0
			target = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, to + way.normalized().cross(Vector3.UP) * ABREAST)
		npc.walk_to(target)


func _on_arrived(party: Party, npc: Npc) -> void:
	if party.state == "home":
		_put_away(npc)
		return
	if party.state != "walk" or npc != party.people[0]:
		return
	party.state = "stood"
	party.timer = randf_range(STOP_TIME.x, STOP_TIME.y)
	party.turn_time = 0.0
	if party.people.size() == 1:
		npc.face(party.look)


func _on_blocked(party: Party, npc: Npc) -> void:
	if party.state == "home":
		npc.walk_to(party.door)
	elif party.state == "walk" and npc == party.people[0]:
		_walk_on(party)


## Whoever's fallen behind steps out a bit, and they turn to each other as
## they go.
func _keep_together(party: Party, delta: float) -> void:
	var first := party.people[0]
	var second := party.people[1]
	if not first.visible or not second.visible:
		first.hurry = 1.0
		second.hurry = 1.0
		return
	var apart := first.global_position - second.global_position
	var ahead := apart.dot(-first.model.global_basis.z)
	first.hurry = CATCH_UP if ahead < -LAGGING * 0.5 else (0.85 if ahead > LAGGING else 1.0)
	second.hurry = CATCH_UP if ahead > LAGGING * 0.5 else (0.85 if ahead < -LAGGING else 1.0)
	_take_turns(party, delta)


## Stood together: one talks, the other listens.
func _talk(party: Party, delta: float) -> void:
	if party.people.size() < 2:
		return
	for i in 2:
		var npc := party.people[i]
		if npc.is_walking() and npc.global_position.distance_to(party.people[1 - i].global_position) < 1.3:
			npc.stop()
		if not npc.is_walking():
			npc.face(party.people[1 - i].global_position)
	if _take_turns(party, delta):
		var speaker := party.people[party.turn]
		if not speaker.is_walking():
			speaker.play_action(TALKING.pick_random())
			party.people[1 - party.turn].stop_action()


## True when it's just become the other one's turn. The listener watches the
## one talking, who looks over now and then.
func _take_turns(party: Party, delta: float) -> bool:
	party.turn_time -= delta
	if party.turn_time > 0.0:
		return false
	party.turn_time = randf_range(TALK_TURN.x, TALK_TURN.y)
	party.turn = 1 - party.turn
	var speaker := party.people[party.turn]
	var listener := party.people[1 - party.turn]
	speaker.mutter(randi_range(4, 12))
	listener.glance_at(speaker, party.turn_time * 0.7)
	speaker.glance_at(listener, party.turn_time * 0.35)
	return true


## Nobody would see somebody step out of thin air here.
func unseen(point: Vector3) -> bool:
	var player := town.player
	if player == null or point.distance_to(player.global_position) > FAR_OFF:
		return true
	var query := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.6, point + Vector3.UP * 1.2, 1)
	if player is CollisionObject3D:
		query.exclude = [(player as CollisionObject3D).get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Indoors: hidden and costing nothing.
func _put_away(npc: Npc) -> void:
	npc.stop()
	npc.stop_action()
	npc.hurry = 1.0
	npc.hide()
	# Not at once: this can be in the middle of the Npc's own physics step.
	npc.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)

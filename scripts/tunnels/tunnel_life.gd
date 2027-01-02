class_name TunnelLife
extends Node3D
## Who and what goes on in the service ways behind Floor 1's flats
## (FirstFloorBackways): everybody in TunnelFolk, each with a day to get
## through (TunnelRoutine), what they say to each other (TunnelLines.CHATS),
## the night market and the patrols that come looking for it (TunnelMarket),
## the small stuff (TunnelVermin), and the things the quests are about
## (TunnelProps). Nobody's made, and no map of the floor for them to walk on,
## until you first come up here; while you're elsewhere it's all asleep.
##
## Everything's in the east side's frame, as FirstFloorBackways' plan is.

const GROUP := "tunnel_life"
## Seen from no further than this, whatever's between.
const FAR := 25.0
const CHAT_GAP := Vector2(5.0, 12.0)
const REMARK_GAP := Vector2(7.0, 15.0)
const EARSHOT := 12.0
## Whoever's behind Tile Street's shut hatch.
const VOICES := {"odo": Vector3(14.9, 1.4, 27.2), "fern": Vector3(15.9, 1.4, 27.2)}
## Wen, out of his wall (TunnelQuests' "Three knocks").
const FOLLOW_AT := 2.3
const SPOTTED_AT := 8.5
const WAYS_OUT: Array[Vector2] = [Vector2(7.9, 22.4), Vector2(22.4, 11.9)]

signal changed

var ways: FirstFloorBackways
var market: TunnelMarket
var props: TunnelProps
var vermin: TunnelVermin
var routines: Array[TunnelRoutine] = []
var walking := false

var _people: Node3D
var _player: Node3D
var _clock: HiveClock
var _awake := false
var _map := RID()
var _region := RID()
var _gap := RID()
var _waiting: Array = []
var _look_in := 0.0
var _chat: Array = []
var _chat_of: Dictionary = {}
var _chat_line := 0
var _chat_in := 4.0
var _chatted: Dictionary[int, float] = {}
var _remark_in := 5.0
var _voices: Dictionary[String, Node3D] = {}
var _walk_in := 0.0


static func find(tree: SceneTree) -> TunnelLife:
	return tree.get_first_node_in_group(GROUP) as TunnelLife


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_people = Node3D.new()
	_people.name = "People"
	# CharacterModel turns in its parent's space, and they're steered in the world's.
	_people.top_level = true
	add_child(_people)
	props = TunnelProps.new()
	props.name = "Props"
	props.life = self
	add_child(props)
	market = TunnelMarket.new()
	market.name = "Market"
	market.life = self
	add_child(market)
	vermin = TunnelVermin.new()
	vermin.name = "Vermin"
	vermin.life = self
	add_child(vermin)
	for id: String in VOICES:
		var voice := Node3D.new()
		voice.name = id.capitalize()
		voice.position = (VOICES[id] as Vector3) + Vector3.UP * TunnelLooks.Y
		add_child(voice)
		_voices[id] = voice
	_rest()


func _exit_tree() -> void:
	if _gap.is_valid():
		NavigationServer3D.free_rid(_gap)
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)
	_gap = RID()
	_region = RID()
	_map = RID()


func hour() -> float:
	return _clock.hour if _clock else 17.0


func world(local: Vector3) -> Vector3:
	return to_global(local)


func player() -> Node3D:
	return _player


## Where you are on the plan, or INF.
func player_at() -> Vector3:
	return to_local(_player.global_position) if is_instance_valid(_player) else Vector3.INF


func _is_here() -> bool:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
		if _player == null:
			return false
	var at := player_at()
	return at.y > TunnelLooks.Y - 1.5 and at.y < TunnelLooks.Y + 4.0 and Rect2(-2.0, -10.0, 62.0, 62.0).has_point(Vector2(at.x, at.z))


func _physics_process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.25
		var here := _is_here()
		if here != _awake:
			if here:
				_wake()
			else:
				_rest()
		if _awake:
			_look_round()
	if not _awake:
		return
	if not _waiting.is_empty():
		_bring_in(_waiting.pop_front())
		return
	for routine in routines:
		routine.tick(delta, hour(), routine.person.visible and _is_near(routine.person))
	_talk(delta)
	if walking:
		_walk_wen(delta)


func _wake() -> void:
	_awake = true
	_people.process_mode = Node.PROCESS_MODE_INHERIT
	_people.visible = true
	if not _map.is_valid():
		_clock = HiveClock.find(get_tree())
		_bake()
		_waiting = TunnelFolk.PEOPLE.keys()
	props.refresh()
	for part: Node in [market, vermin]:
		part.process_mode = Node.PROCESS_MODE_INHERIT
	var well := ways.find_child("DripWell", true, false) as Node3D
	if well:
		well.visible = true


func _rest() -> void:
	_awake = false
	if _map.is_valid():
		vermin.settle()
	if walking:
		lose_wen(false)
	_people.process_mode = Node.PROCESS_MODE_DISABLED
	_people.visible = false
	for part: Node in [market, vermin]:
		if part:
			part.process_mode = Node.PROCESS_MODE_DISABLED
	var well := ways.find_child("DripWell", true, false) as Node3D
	if well:
		well.visible = false


func is_awake() -> bool:
	return _awake


func _bake() -> void:
	# In the plan's own frame, and the region turned to match.
	var box := AABB(Vector3(0.0, TunnelLooks.Y - 0.5, -7.0), Vector3(59.0, 3.0, 59.0))
	props.solid(false)
	var mesh := NpcNavigation.bake_mesh(ways, box, 0.25)
	props.solid(true)
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_region, _map)
	NavigationServer3D.region_set_transform(_region, ways.global_transform)
	NavigationServer3D.region_set_navigation_mesh(_region, mesh)
	# Through the gap behind the shrine's panel: room for a person, but not for
	# the margin the map leaves round everything.
	_gap = NavigationServer3D.link_create()
	NavigationServer3D.link_set_map(_gap, _map)
	NavigationServer3D.link_set_start_position(_gap, to_global(TunnelProps.PANEL + Vector3(0.0, TunnelLooks.Y + 0.1, -0.7)))
	NavigationServer3D.link_set_end_position(_gap, to_global(TunnelProps.PANEL + Vector3(0.0, TunnelLooks.Y + 0.1, 0.75)))


func nav_map() -> RID:
	return _map


func _bring_in(id: String) -> void:
	var spec: Dictionary = TunnelFolk.PEOPLE[id]
	var who := TunnelFolk._make(id)
	who.anchored = spec.get("fixed", false)
	who.position = world(Vector3(31.0, TunnelLooks.Y + 0.05, -4.0))
	_people.add_child(who)
	who.agent.set_navigation_map(_map)
	if spec.get("child", false):
		who.model.get_skeleton().add_child(ChildProportions.new())
		(who.get_node("TalkZone") as NpcTalkZone).marker_height = 0.85
		who.hurry = 1.25
	if spec.get("kit", "") == "dagbore":
		SecurityArmour.apply(who.model, "dagbore")
	if spec.has("cart"):
		who.model.add_child(TunnelProps.cart(spec["cart"]))
	make_way(who)
	var routine := TunnelRoutine.new()
	routine.name = "%sDay" % who.name
	routine.person = who
	routine.life = self
	routine.spec = spec
	routine.plan = TunnelFolk.plan_of(id)
	add_child(routine)
	routines.append(routine)
	var free := routine.likes(hour()).filter(func(place: String) -> bool: return is_free(place, routine))
	routine.put_at(free.pick_random() if not free.is_empty() else "out_shelf")


## They go round each other if they can, and squeeze past if they can't. It's
## three metres wide, with people eating in it.
func make_way(who: PhysicsBody3D) -> void:
	for routine in routines:
		who.add_collision_exception_with(routine.person)
		routine.person.add_collision_exception_with(who)


func routine_of(id: String) -> TunnelRoutine:
	for routine in routines:
		if routine.person.npc_id == id:
			return routine
	return null


## Somebody who's only passing through.
func bring(who: Npc) -> void:
	_people.add_child(who)
	who.agent.set_navigation_map(_map)
	make_way(who)


func person(id: String) -> BoozerPatron:
	var routine := routine_of(id)
	return routine.person if routine else null


## Nobody else is there, or on their way. There's room out of sight for anybody.
func is_free(place: String, who: TunnelRoutine) -> bool:
	if (TunnelFolk.PLACES[place] as Dictionary).get("gone", false):
		return true
	return routines.all(func(other: TunnelRoutine) -> bool: return other == who or other.place != place)


## The market's places, if it's had to go somewhere else.
func moved(wanted: Array) -> Array:
	if not DialogueState.has_flag("tun_market_false"):
		return wanted
	return wanted.map(func(id: String) -> String: return id.replace("stall_", "sump_").replace("browse_", "wade_"))


## On the floor or off it, and nothing to walk into or talk to when they're not.
func put_about(who: BoozerPatron, on: bool) -> void:
	who.visible = on
	who.collision_layer = 1 if on else 0
	# Not at once: this may be their own step that's brought them here.
	who.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED)
	var zone := who.get_node_or_null("TalkZone") as Area3D
	if zone:
		zone.monitorable = on
	if not who.is_in_group(Nameplates.GROUP) and on:
		who.add_to_group(Nameplates.GROUP)
	elif not on:
		who.remove_from_group(Nameplates.GROUP)


func _is_near(who: Node3D) -> bool:
	return who.global_position.distance_to(_player.global_position) < FAR


func _look_round() -> void:
	for routine in routines:
		if routine.is_gone():
			continue
		var near := _is_near(routine.person)
		if routine.person.visible != near:
			put_about(routine.person, near)


# --- Talk ------------------------------------------------------------------------------------

func is_chatting(who: Node3D) -> bool:
	return who in _chat


func _speaker(id: String) -> Node3D:
	if _voices.has(id):
		return _voices[id] if hour() > 8.0 and hour() < 22.0 else null
	var routine := routine_of(id)
	if routine == null or not routine.is_there() or not routine.person.visible or routine.person.in_conversation:
		return null
	return routine.person


func _talk(delta: float) -> void:
	_chat_in -= delta
	if not _chat.is_empty():
		if _chat_in <= 0.0:
			_say_next()
		return
	_remark_in -= delta
	if _player.get("input_locked") or market.is_raided():
		return
	if _chat_in <= 0.0:
		_chat_in = 1.0
		_start_chat()
	if _chat.is_empty() and _remark_in <= 0.0:
		_remark_in = randf_range(REMARK_GAP.x, REMARK_GAP.y)
		var close := routines.filter(func(routine: TunnelRoutine) -> bool: return routine.person.visible and not routine.is_gone() and routine.person.global_position.distance_to(_player.global_position) < 9.0)
		close.shuffle()
		for routine: TunnelRoutine in close:
			if routine.person.remark():
				return


func _start_chat() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var order := range(TunnelLines.CHATS.size())
	order.shuffle()
	order.sort_custom(func(a: int, b: int) -> bool: return _chatted.get(a, -1.0) < _chatted.get(b, -1.0))
	for k: int in order:
		var chat: Dictionary = TunnelLines.CHATS[k]
		if now - _chatted.get(k, -INF) < 90.0 or not DialogueState.allows(chat):
			continue
		var who: Array = (chat["who"] as Array).map(_speaker)
		if null in who:
			continue
		var a: Node3D = who[0]
		var b: Node3D = who[1]
		if a.global_position.distance_to(b.global_position) > float(chat.get("close", 5.5)) or a.global_position.distance_to(_player.global_position) > EARSHOT:
			continue
		_chatted[k] = now
		_chat = who
		_chat_of = chat
		_chat_line = 0
		_chat_in = 0.0
		return


func _say_next() -> void:
	var lines: Array = _chat_of["lines"]
	if _chat_line >= lines.size() or _chat.any(func(who: Node3D) -> bool: return not is_instance_valid(who) or (who is Npc and ((who as Npc).in_conversation or not who.visible))):
		for who: Node3D in _chat:
			var one := who as BoozerPatron
			if is_instance_valid(one) and not one.is_perched():
				one.stop_action()
				if not one.in_conversation:
					one.settle_gently()
		_chat = []
		_chat_in = randf_range(CHAT_GAP.x, CHAT_GAP.y)
		return
	var line: Array = lines[_chat_line]
	var speaker: Node3D = _chat[line[0]]
	var other: Node3D = _chat[1 - int(line[0])]
	var text: String = line[1]
	var seconds := 1.6 + text.length() * 0.05
	if speaker is Npc:
		var npc := speaker as Npc
		npc.say(text, seconds)
		npc.glance_at(other, seconds)
		if not npc.is_perched():
			npc.face(other.global_position)
			npc.play_action("argue" if "!" in text else "talk")
	else:
		OverheardLines.hear(speaker, text, seconds)
	if other is Npc and not (other as Npc).is_perched():
		(other as Npc).face(speaker.global_position)
		(other as Npc).stop_action()
	_chat_line += 1
	_chat_in = seconds + 0.35


# --- What conversations do -----------------------------------------------------------------------

func dialogue_action(action: String, who: Node) -> String:
	match action:
		"tun_walk":
			_set_off.call_deferred()
		"tun_sell":
			_take_wen.call_deferred()
		"tun_panel_back":
			props.refresh.call_deferred()
		"tun_give_key":
			var bag := who.get("inventory") as Inventory
			if bag and bag.count(TunnelProps.KEY) > 0:
				bag.remove(TunnelProps.KEY, 1)
		"tun_dice":
			return "won" if randf() < 0.46 else "lost"
		"tun_abel_key":
			tell(["It's a small brass key, worn smooth. It doesn't open anything you've ever seen.", "The tag says PANTRY, in pencil.", "There's a bit of red ribbon through it. Somebody tied that on."].pick_random())
	return ""


func tell(text: String) -> void:
	if is_instance_valid(_player):
		(_player as Node).emit_signal("message", text)


func did(flag: String) -> void:
	if not DialogueState.has_flag(flag):
		DialogueState.set_flag(flag)
		changed.emit()


# --- Wen, out of his wall ---------------------------------------------------------------------------

func _set_off() -> void:
	var routine := routine_of("tun_wen")
	if routine == null:
		return
	walking = true
	routine.held = true
	routine.person.stop_action()
	routine.person.hurry = 1.15
	# He'd sooner squeeze past people than be steered into a counter by them.
	routine.person.agent.avoidance_mask = 0
	tell("Walk Wen out to the landing. Stay out of the Dagbore man's sight: he's on Tile Street by day, and the north door by night.")
	changed.emit()


func watcher() -> TunnelRoutine:
	return routine_of("tun_watcher")


## Which of WAYS_OUT nobody's standing at.
func clear_way() -> Vector2:
	var him := watcher()
	if him == null or him.is_gone():
		return WAYS_OUT[0]
	return WAYS_OUT[0] if him.place == "watch_north" else WAYS_OUT[1]


func _walk_wen(delta: float) -> void:
	_walk_in -= delta
	if _walk_in > 0.0:
		return
	_walk_in = 0.3
	var wen := person("tun_wen")
	if wen.in_conversation:
		return
	put_about(wen, true)
	var q := to_local(wen.global_position)
	var at := Vector2(q.x, q.z)
	for way in WAYS_OUT:
		if at.distance_to(way) < 2.6:
			_wen_is_out(wen)
			return
	var him := watcher()
	if him and not him.is_gone() and him.person.global_position.distance_to(wen.global_position) < SPOTTED_AT and _can_see(him.person, wen):
		him.person.face(wen.global_position)
		him.person.say("OI! Harrow! You stand STILL!", 3.0)
		lose_wen(true)
		return
	var gap := wen.global_position.distance_to(_player.global_position)
	if gap > FOLLOW_AT:
		wen.walk_to(_player.global_position, gap > 4.0)
	elif wen.is_walking():
		wen.stop()
		wen.face(_player.global_position)
	if randf() < 0.02:
		wen.say(["(Whispering.) Is that him? No. All right.", "(Whispering.) It's so WIDE out here.", "(Whispering.) I'm right behind you. I'm right behind you.", "(Whispering.) He said there'd be a lamp."].pick_random())


func _can_see(from: Node3D, to: Node3D) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from.global_position + Vector3.UP * 1.6, to.global_position + Vector3.UP * 1.3, 1, [(from as CollisionObject3D).get_rid(), (to as CollisionObject3D).get_rid(), (_player as CollisionObject3D).get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Back into the wall he goes. He isn't lost, only frightened.
func lose_wen(seen: bool) -> void:
	walking = false
	var routine := routine_of("tun_wen")
	if routine == null:
		return
	routine.held = false
	routine.person.hurry = 1.0
	routine.person.agent.avoidance_mask = 1
	routine.person.stop()
	routine.put_at("behind")
	if seen:
		tell("He saw Wen. Wen's bolted back behind the shrine wall. Go back for him, and try the other way out.")
	changed.emit()


func _wen_is_out(wen: BoozerPatron) -> void:
	walking = false
	var routine := routine_of("tun_wen")
	routine.held = false
	wen.stop()
	wen.say("There's a lamp. Look. There's a LAMP in the window.", 4.0)
	tell("Wen's out on the landing. He can find Harker Cole's door from here.")
	(_player.get("karma") as Karma).record("Walked Wen Harrow out of the wall and home", 14)
	(_player.get("relations") as Relations).change("heights_dwellers", 6)
	did("tun_wen_home")


func _take_wen() -> void:
	walking = false
	props.refresh()
	var him := watcher()
	if him:
		him.person.say("Two to the shrine. Bring the long stick.", 3.5)

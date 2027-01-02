class_name TunnelQuests
extends Node
## Runs the four quests in the service ways behind Floor 1's flats
## (QuestLog.QUESTS), which can be come at in any order:
##
##   do_not_feed      the rent-man in the refuse chute, and whose key he had
##   three_knocks     who's knocking inside the shrine's wall
##   the_whistle      who's telling Dagbore where the night market is
##   nobody_on_shift  where Boiler 1-NE's heat goes at night
##
## Like LiftQuest, everything done is a flag, and a quest's stage is the first
## thing that hasn't been. Conversations (TunnelLines) and things (TunnelProps)
## set them. The flags that end one say how it ended (ENDS), and last:
##
##   tun_nell_kept / _paid / _told       (with tun_nell_settled)
##   tun_wen_home / _sold / _kept
##   tun_market_free / _kings / _false   (with tun_market_done)
##   tun_tap_shut / _scribe / _books     (with tun_tap_done, then tun_coke_told)

const BODY := "do_not_feed"
const KNOCKS := "three_knocks"
const WHISTLE := "the_whistle"
const SHIFT := "nobody_on_shift"
## Quest -> [the flag that starts it, [stage, the flag that finishes it]...].
const STEPS := {
	BODY: ["tun_body_found", ["ticket", "tun_bett_told"], ["porter", "tun_rug"], ["door", "tun_nell_door"], ["nell", "tun_nell_confessed"], ["choose", "tun_nell_settled"]],
	KNOCKS: ["tun_ansel_told", ["knock", "tun_knocked"], ["panel", "tun_panel_off"], ["wen", "tun_wen_where"], ["choose", "tun_wen_settled"]],
	WHISTLE: ["tun_dolly_job", ["informer", "tun_pride_known"], ["choose", "tun_market_done"]],
	SHIFT: ["tun_coke_job", ["follow", "tun_tap_found"], ["choose", "tun_tap_done"], ["tell", "tun_coke_told"]],
}
const ENDS := {
	BODY: {"tun_nell_kept": "kept", "tun_nell_paid": "paid", "tun_nell_told": "told"},
	KNOCKS: {"tun_wen_home": "home", "tun_wen_sold": "sold", "tun_wen_kept": "kept"},
	WHISTLE: {"tun_market_free": "free", "tun_market_kings": "kings", "tun_market_false": "false"},
	SHIFT: {"tun_tap_shut": "shut", "tun_tap_scribe": "scribe", "tun_tap_books": "books"},
}
## Flag -> [what you did, and how it weighs (Karma)], once each. Walking Wen
## home is weighed as it happens (TunnelLife).
const DEEDS := {
	"tun_nell_kept": ["Gave Nell Arkin her key back", 10],
	"tun_nell_paid": ["Took Bett's savings to keep quiet", -12],
	"tun_nell_told": ["Gave Nell Arkin up", -6],
	"tun_wen_sold": ["Sold Wen Harrow back to Dagbore", -18],
	"tun_wen_kept": ["Kept the shrine its miracle", 2],
	"tun_cole_paid": ["Told Harker Cole his son wasn't alone", 6],
	"tun_market_free": ["Kept the night market free", 8],
	"tun_market_kings": ["Sold the night market to the Kings", -8],
	"tun_market_false": ["Sent Dagbore to wait by the wrong stairs", 8],
	"tun_tap_shut": ["Took the heat back off the Kings", 6],
	"tun_tap_scribe": ["Sent the cold to the scribe's instead", 3],
	"tun_tap_books": ["Got Coke put on the books", 6],
	"tun_bundle_paid": ["Carried Bett's bundle round", 1],
}
const WEIGHED := "weighed:"
const AREA := "megablock"

var _player: Node
var _quests: QuestLog
var _tracker: QuestTracker
var _loader: AreaLoader
var _look := 0.0


func bind(player: Node, quests: QuestLog, tracker: QuestTracker) -> void:
	_player = player
	_quests = quests
	_tracker = tracker
	quests.updated.connect(func(quest_id: String, _started: bool) -> void:
		if STEPS.has(quest_id):
			_point(quest_id))
	quests.restored.connect(_restored)
	_find_loader.call_deferred()


func _find_loader() -> void:
	_loader = get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	if _loader:
		_loader.area_changed.connect(func(_area: String) -> void: _point_all())
	_restored()


func _restored() -> void:
	var life := TunnelLife.find(get_tree())
	if life:
		life.props.refresh()
	_point_all()


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or _player == null:
		return
	_look = 0.4
	if (_player.get("inventory") as Inventory).count(TunnelProps.KEY) > 0 or (_player.get("inventory") as Inventory).count(TunnelProps.TICKET) > 0:
		DialogueState.set_flag("tun_body_found")
	# Wen's settled whichever way it went.
	if not DialogueState.has_flag("tun_wen_settled") and (ENDS[KNOCKS] as Dictionary).keys().any(DialogueState.has_flag):
		DialogueState.set_flag("tun_wen_settled")
	for flag: String in DEEDS:
		if DialogueState.has_flag(flag) and not DialogueState.has_flag(WEIGHED + flag):
			DialogueState.set_flag(WEIGHED + flag)
			(_player.get("karma") as Karma).record(DEEDS[flag][0], DEEDS[flag][1])
	for quest: String in STEPS:
		_move_on(quest)
		_point(quest)


static func stage_now(quest: String) -> String:
	var steps: Array = STEPS[quest]
	for k in range(1, steps.size()):
		if not DialogueState.has_flag(steps[k][1]):
			return steps[k][0]
	for flag: String in ENDS[quest]:
		if DialogueState.has_flag(flag):
			return ENDS[quest][flag]
	return ""


func _move_on(quest: String) -> void:
	if _quests.is_complete(quest):
		return
	var steps: Array = STEPS[quest]
	# Anything further on than the start of it counts as having started.
	var begun := DialogueState.has_flag(steps[0]) or (quest != WHISTLE and DialogueState.has_flag(steps[1][1])) or DialogueState.has_flag(steps[-1][1])
	var now := stage_now(quest)
	if not begun or now == "" or now == _quests.stage(quest):
		return
	_quests.set_stage(quest, now)
	var life := TunnelLife.find(get_tree())
	if life:
		life.props.refresh()


# --- Where to go -----------------------------------------------------------------------

func _point_all() -> void:
	for quest: String in STEPS:
		_point(quest)


func _point(quest: String) -> void:
	if _tracker == null or _loader == null or not _quests.is_active(quest):
		return
	var life := TunnelLife.find(get_tree())
	_tracker.set_choices(quest, _any_of(quest, life))
	var spot := _where(quest, _quests.stage(quest), life)
	_tracker.set_waypoint(quest, spot if _loader.current == AREA and spot != Vector3.INF else null, AREA)


static func _up(x: float, z: float, y := 1.4) -> Vector3:
	return Megablock.side_frame(FirstFloorBackways.SIDE) * Vector3(x, TunnelLooks.Y + y, z)


## Somebody, if they're about; else where they're usually to be found.
func _who(life: TunnelLife, id: String, otherwise: Vector3) -> Vector3:
	var routine := life.routine_of(id) if life and life.is_awake() else null
	return routine.person.global_position + Vector3.UP * 1.5 if routine and not routine.is_gone() else otherwise


func _where(quest: String, stage: String, life: TunnelLife) -> Vector3:
	match [quest, stage]:
		[BODY, "ticket"]:
			return _who(life, "tun_bett", _up(14.0, 35.0))
		[BODY, "porter"]:
			return _who(life, "tun_garrow", _up(31.4, 29.0))
		[BODY, "door"]:
			return _up(TunnelProps.NELLS_DOOR.x - 0.2, TunnelProps.NELLS_DOOR.z)
		[BODY, "nell"], [BODY, "choose"]:
			return _who(life, "tun_nell", _up(17.0, 36.0))
		[KNOCKS, "knock"], [KNOCKS, "panel"]:
			return _up(TunnelProps.PANEL.x, TunnelProps.PANEL.z - 0.3)
		[KNOCKS, "wen"]:
			return _who(life, "tun_wen", _up(24.9, 26.4))
		[KNOCKS, "choose"]:
			if life and life.walking:
				var way := life.clear_way()
				return _up(way.x, way.y)
			return _who(life, "tun_wen", _up(24.9, 26.4))
		[WHISTLE, "informer"]:
			return _who(life, "tun_wren", _up(27.4, 33.4))
		[WHISTLE, "choose"]:
			return Vector3.INF
		[SHIFT, "follow"]:
			return _up(42.4, 45.8)
		[SHIFT, "choose"], [SHIFT, "tell"]:
			return _who(life, "tun_coke", _up(37.0, 7.0))
	return Vector3.INF


## The ways it could go, for QuestTracker.set_choices().
func _any_of(quest: String, life: TunnelLife) -> Array:
	if _quests.stage(quest) != "choose" or quest == KNOCKS and life and life.walking:
		return []
	var result: Array = []
	for each: Dictionary in _quests.options(quest):
		var choice := {"name": each["who"], "area": each["area"], "at": null, "outcome": each["outcome"]}
		if _loader.current == each["area"]:
			if each.has("person"):
				var who := _find(each["person"])
				choice["at"] = who.global_position + Vector3.UP * 2.5 if who else (_up(each["spot"].x, each["spot"].y) if each.has("spot") else null)
			elif each.has("spot"):
				choice["at"] = _up(each["spot"].x, each["spot"].y, 1.9)
		result.append(choice)
	return result


func _find(id: String) -> Node3D:
	for node in get_tree().get_nodes_in_group(Nameplates.GROUP):
		if node.get("npc_id") == id:
			return node as Node3D
	return null

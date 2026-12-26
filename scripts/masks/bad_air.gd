class_name BadAir
extends Node
## The air in the Underhive's sewers, down Shaft 7 and on the floor of
## Foundry 9. You can breathe it, and people do, but with a filter over your
## mouth (Items "filter", 0 to 1) work down there takes less out of you and
## you get your breath back sooner (SurvivalStats.clean_air). A child of the
## player.

## Area (AreaLoader) -> what it's like without a filter, the first time.
const AREAS := {
	"underhive_sewers": "The air's wet and thick as soup. Something over your mouth would help.",
	"shaft_7": "Stone dust, in every breath. The miners who last wear filters.",
	"foundry_9": "Slag smoke. It gets down your throat and stays there. A filter would keep it out.",
}
const FILTERED := "The filter ticks as you breathe. The air tastes of nothing at all."

var _player: Node
var _loader: AreaLoader
var _air := ""


## How good a filter they have on, 0 to 1.
static func filter_of(player: Node) -> float:
	var worn: String = (player.get("equipment") as Equipment).get_item("face")
	return float(Items.DEFS.get(worn, {}).get("filter", 0.0))


func _ready() -> void:
	_player = get_parent()
	(_player.get("equipment") as Equipment).changed.connect(_breathe)
	_find_loader.call_deferred()


func _find_loader() -> void:
	_loader = get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader if is_inside_tree() else null
	if _loader:
		_loader.area_changed.connect(func(_area: String) -> void: _breathe())
		_breathe()


func _breathe() -> void:
	if _loader == null:
		return
	var filter := filter_of(_player) if AREAS.has(_loader.current) else 0.0
	(_player.get("stats") as SurvivalStats).clean_air = filter
	# Once each time you go in, or put one on in there.
	var air := "" if not AREAS.has(_loader.current) else "%s %s" % [_loader.current, filter > 0.0]
	if air == _air:
		return
	_air = air
	if air == "":
		return
	if filter > 0.0:
		_player.emit_signal("message", FILTERED)
	elif not DialogueState.has_flag("bad_air_" + _loader.current):
		DialogueState.set_flag("bad_air_" + _loader.current)
		_player.emit_signal("message", AREAS[_loader.current])

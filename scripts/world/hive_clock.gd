class_name HiveClock
extends Node
## The hive's day and night shifts. Happy Heights has no real sky to speak
## of, but the light down the atrium still goes amber, then grey, then black,
## and Dagbore's old curfew still runs on the PA:
##
##   18:00 - 22:00  dusk: the light drains out of the shaft (darkness 0 -> 1)
##   21:30          the PA warns that curfew is coming
##   22:00          curfew: a klaxon on the PA, shops pull their shutters down
##                  and stop trading (ShopHours), and the Kings' night crew
##                  come out to prowl the concourses (NightProwlers)
##   04:30 - 07:00  dawn: the light comes back
##   06:00          curfew lifts: shutters up, trade starts again, the
##                  prowlers slink off
##
## One in the world (World adds it); everything else asks it through the
## static helpers, which give a sensible daytime answer when there isn't one
## (the showcase scenes). A game hour lasts `seconds_per_hour` real seconds.
## In debug builds (running from the editor) F8 skips an hour.

## The hour (0-24, fractional) changed by at least a game minute.
signal time_changed(hour: float)
## Curfew started (true) or lifted (false).
signal curfew_changed(on: bool)

const GROUP := "hive_clock"
const CURFEW_START := 22.0
const CURFEW_END := 6.0
## How long before curfew the PA gives its warning.
const WARNING_LEAD := 0.5
const DUSK := Vector2(18.0, 22.0)
const DAWN := Vector2(4.5, 7.0)

## Real seconds per game hour: 90 makes a 36 minute day.
const SECONDS_PER_HOUR := 90.0

@export var seconds_per_hour := SECONDS_PER_HOUR
## Late afternoon, so the first night comes a few minutes in.
@export var start_hour := 17.0

var hour := 17.0
var curfew := false

var _last_minute := -1
var _warned := false
## Someone's asleep: what the clock passes isn't announced.
var _hushed := false


## The clock in this tree, or null.
static func find(tree: SceneTree) -> HiveClock:
	return tree.get_first_node_in_group(GROUP) as HiveClock if tree else null


## True while curfew is on (shops shut, prowlers out).
static func is_curfew(tree: SceneTree) -> bool:
	var clock := find(tree)
	return clock != null and clock.curfew


## How dark it is outdoors: 0 by day, 1 at dead of night.
static func darkness_at(h: float) -> float:
	if h >= DUSK.x and h < DUSK.y:
		return smoothstep(DUSK.x, DUSK.y, h)
	if h >= DAWN.x and h < DAWN.y:
		return 1.0 - smoothstep(DAWN.x, DAWN.y, h)
	if h >= DAWN.y and h < DUSK.x:
		return 0.0
	return 1.0


static func curfew_at(h: float) -> bool:
	return h >= CURFEW_START or h < CURFEW_END


## "21:40" for an hour like 21.67.
static func format(h: float) -> String:
	var minutes := int(floorf(fposmod(h, 24.0) * 60.0))
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _ready() -> void:
	add_to_group(GROUP)
	hour = fposmod(start_hour, 24.0)
	curfew = curfew_at(hour)
	# No warning for a curfew that's already past or already on.
	_warned = curfew or hour >= CURFEW_START - WARNING_LEAD


func darkness() -> float:
	return darkness_at(hour)


func _process(delta: float) -> void:
	advance(delta / maxf(seconds_per_hour, 0.01))


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event.is_action_pressed("debug_skip_hour"):
		advance(1.0)


## Moves the clock on by `hours`, firing whatever falls in between.
func advance(hours: float) -> void:
	var before := hour
	hour = fposmod(hour + hours, 24.0)
	var warn_at := CURFEW_START - WARNING_LEAD
	if not _warned and _crossed(before, hours, warn_at):
		_warned = true
		_announce("curfew_warning")
	var now_curfew := curfew_at(hour)
	if now_curfew != curfew:
		curfew = now_curfew
		if not curfew:
			_warned = false
		_announce("curfew" if curfew else "curfew_end")
		curfew_changed.emit(curfew)
	var minute := int(hour * 60.0)
	if minute != _last_minute:
		_last_minute = minute
		var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
		if atmosphere:
			atmosphere.set_night(darkness())
		time_changed.emit(hour)


## Moves the clock on through somebody's sleep: shops shut and prowlers come
## out as usual, but they don't hear the PA.
func sleep(hours: float) -> void:
	_hushed = true
	advance(hours)
	_hushed = false


func _announce(event: String) -> void:
	if not _hushed:
		PaSystem.announce_event(get_tree(), event)


## True if going from `from` on by `step` hours passed `mark` (wrapping at 24).
static func _crossed(from: float, step: float, mark: float) -> bool:
	var ahead := fposmod(mark - from, 24.0)
	return ahead > 0.0 and ahead <= step

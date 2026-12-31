class_name NewsStation
extends Node
## The one channel. It runs the newsreel (NewsReel) for every television in
## the place (NewsTv): one small picture, drawn a few times a second and only
## while there's a set in view, which all of them show. So it's the same
## moment on every set, and another set costs next to nothing.
##
## It comes on with the first television and goes off with the last.

const FRAMES := 14.0
## How often it looks for a new edition of the Tile, in seconds.
const LOOK := 0.5

static var _on_air: NewsStation

var reel: NewsReel
var clip: AudioStream

var _view: SubViewport
var _wait := 0.0
var _look := 0.0
var _behind := 0.0
var _sets: Array[NewsTv] = []


## The station, for `set`, which it'll play on until the set leaves the tree.
static func tune(tv: NewsTv) -> NewsStation:
	if not is_instance_valid(_on_air) or _on_air.is_queued_for_deletion():
		_on_air = NewsStation.new()
		_on_air.name = "NewsStation"
		_on_air.start()
		tv.get_tree().root.add_child.call_deferred(_on_air)
	_on_air._sets.append(tv)
	return _on_air


func start() -> void:
	_view = SubViewport.new()
	_view.name = "Picture"
	_view.size = Vector2i(NewsReel.SIZE)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	reel = NewsReel.new()
	_view.add_child(reel)
	reel.spoken.connect(_speak)


func leave(tv: NewsTv) -> void:
	_sets.erase(tv)
	if _sets.is_empty():
		queue_free()


func picture() -> Texture2D:
	return _view.get_texture()


func _speak(to: AudioStream) -> void:
	clip = to
	for tv in _sets:
		tv.speak()


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = LOOK
		var player := get_tree().get_first_node_in_group("player")
		if player:
			reel.start(NewsDesk.today(player))
	_behind += delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0 / FRAMES
	var camera := get_tree().root.get_camera_3d()
	var near := false
	var seen := false
	for tv in _sets:
		if tv.tend(camera):
			near = true
			seen = seen or tv.in_view()
	if near:
		reel.advance(_behind)
		# The sound keeps better time than a struggling computer does.
		for tv in _sets:
			var said := tv.said()
			if said >= 0.0 and absf(said - reel.time) > 0.15:
				reel.time = said
			if said >= 0.0:
				break
		if seen:
			_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_behind = 0.0

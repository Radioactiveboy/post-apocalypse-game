class_name FloorFour
extends Node3D
## Floor 4 of Happy Heights: the plant deck, which made the heat, light, water
## and air for the fifteen floors under it, and where Jakob's Boyz come from.
## Three nights ago somebody stopped the big fan and let something into the
## air, to see what it did. Everybody on the night crew got up wrong, and the
## Boyz welded the galleries shut on them. Loaded as its own area up the stair from Floor 3
## (FloorFourStair), in place over the block, as FloorThree is.
##
##   Gallery     FourthFloor's collision, and the weld (DarkGallery)
##   North       the Boyz' quarters, heat and the lift lobby, and behind the
##               shafts, the run and the switchroom (NorthDeck)
##   East        the big fan, and the stair to Floor 5 (EastDeck)
##   South       the Rows, where they slept, and the school (SouthDeck)
##   West        the stair down, two flats and the water (WestDeck)
##   Crew        whoever still lives here (FourCrew)
##   Watch       the night shift, the machinery and the frights (NightWatch)
##
## Rebuilt on every visit from `state` and from the flags in NightWatch.
## (Who did it nobody up here knows, and nothing up here says: docs/lore.md.)

## The rooms are past this, in any direction; the gallery's this side of it.
const WALL_AT := 21.6
const AREA := "floor_four"
const TITLE := "Happy Heights  //  Floor 4"
const SUBTITLE := "Plant deck"

## save_key() -> save_state() of everything up here that's changed. Saved and
## cleared for a new run by SaveGame.
static var state := {}

var gallery: DarkGallery
var north: NorthDeck
var east: EastDeck
var south: SouthDeck
var west: WestDeck
var crew: FourCrew
var watch: NightWatch

var _keepers := {}
## The block's lamps, and how far off each usually shows. Web only, where a set
## number are drawn at once, walls or no walls (max_renderable_lights).
var _outside: Dictionary[Light3D, Vector2] = {}
var _indoors := false


func _ready() -> void:
	add_to_group("saved_interior")
	# FloorGrime only darkens fronts near its own floor.
	FloorGrime.ground = FourthFloor.FLOOR_Y
	_add(FourthFloor.new(), "Deck")
	gallery = DarkGallery.new()
	_add(gallery, "Gallery")
	north = NorthDeck.new()
	_add(north, "North")
	east = EastDeck.new()
	_add(east, "East")
	south = SouthDeck.new()
	_add(south, "South")
	west = WestDeck.new()
	_add(west, "West")
	FloorGrime.ground = SecondFloor.FLOOR_Y
	watch = NightWatch.new()
	watch.floor_four = self
	_add(watch, "Watch")
	crew = FourCrew.new()
	crew.floor_four = self
	_add(crew, "Crew")
	for node in get_tree().get_nodes_in_group(SaveGame.GROUP):
		if is_ancestor_of(node):
			_keepers[node] = node.call("save_key")
	_put_back()
	watch.lay_them_out()
	get_tree().set_group(FloorFourFronts.GROUP, "visible", false)
	# Once the collision's all in the tree.
	watch.bake.call_deferred()
	crew.begin.call_deferred()
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	if atmosphere:
		atmosphere.populate()


	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_count_outside.call_deferred()
	else:
		set_process(false)


func _count_outside() -> void:
	for light: Node in get_parent().find_children("*", "Light3D", true, false):
		if light is DirectionalLight3D or is_ancestor_of(light) or light.find_parent("Player") or not (light as Light3D).distance_fade_enabled:
			continue
		_outside[light as Light3D] = Vector2((light as Light3D).distance_fade_begin, (light as Light3D).distance_fade_length)


## In a room there's nothing to see of the street, and its lamps would put
## out the ones in here.
func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := to_local(camera.global_position)
	var inside := maxf(absf(at.x), absf(at.z)) > WALL_AT
	if inside != _indoors:
		_indoors = inside
		_dim_outside()


func _dim_outside() -> void:
	for light: Light3D in _outside:
		if is_instance_valid(light):
			light.distance_fade_begin = minf(_outside[light].x, 10.0) if _indoors else _outside[light].x
			light.distance_fade_length = 2.0 if _indoors else _outside[light].y


func _add(node: Node3D, called: String) -> void:
	node.name = called
	add_child(node)


func _exit_tree() -> void:
	_indoors = false
	_dim_outside()
	remember()
	get_tree().set_group(FloorFourFronts.GROUP, "visible", true)


func in_place() -> bool:
	return true


## The floor itself: well below it and you've got out (AreaLoader).
func floor_y() -> float:
	return FourthFloor.FLOOR_Y


func loading_line() -> String:
	return "Mind the noise"


## At the top of the stair from three, looking out at the gallery.
func arrival() -> Transform3D:
	var spot := west.transform * Vector3(WestDeck.STAIR_X, 0.1, 22.9)
	return global_transform * Transform3D(Basis.looking_at(west.transform.basis * Vector3.FORWARD), spot)


## Writes what's changed up here to `state` (SaveGame, and on leaving).
func remember() -> void:
	for node: Node in _keepers:
		var kept: Dictionary = node.call("save_state") if is_instance_valid(node) else {}
		if not kept.is_empty():
			state[_keepers[node]] = kept


func _put_back() -> void:
	for node: Node in _keepers:
		if state.has(_keepers[node]):
			node.call("load_state", state[_keepers[node]])

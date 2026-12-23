class_name AlarmThug
extends NightThug
## One of the two Kronos Kings Arata pays to come running when his alarm goes
## (ArataDenki). The night crew's man, except that he starts down the service
## corridor and heads straight for the shop. If you've gone by the time he
## gets there he hangs about by the back door till curfew's over.
##
## He's built with the level and kept switched off till he's wanted (as
## NightProwlers does), so the navigation is baked at load. The two of them
## share one mesh.

const CREW_LEVEL := 3
## However well hidden you are, he keeps coming for this long.
const PURSUIT := 14.0
const LINES: Array[String] = ["That's Arata's bell! In there!", "Somebody's in the shop!", "Seventy Kin a month for this. Come here."]
const LEFT_LINES: Array[String] = ["Gone. Have a look round.", "Tell Arata we nearly had him."]
const BODY := "One of the Kings that Arata pays to answer his bell. He answered it."

## The other one's navigation mesh, if he's baked it already.
var mate: AlarmThug
## Takes the back door off for a moment while the mesh is baked, so there's
## a way through it: called with true, then false.
var hold_door: Callable
var navmesh: NavigationMesh

var _since_sent := INF


func _init() -> void:
	super._init()
	display_name = "Kings alarm crew"
	level = CREW_LEVEL
	body_description = BODY
	ambush_lines = LINES
	give_up_lines = LEFT_LINES


func _ready() -> void:
	super._ready()
	stand_down()


## Off down the corridor from `from`, at a run.
func send(from: Vector3) -> void:
	if state == State.DOWN:
		return
	process_mode = Node.PROCESS_MODE_INHERIT
	show()
	reset_to_home()
	global_position = from
	add_to_group(GameMusic.ENEMY_GROUP)
	_since_sent = 0.0
	provoke()


## Off duty: out of sight and out of the physics world.
func stand_down() -> void:
	remove_from_group(GameMusic.ENEMY_GROUP)
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED


func _check_chase(delta: float) -> bool:
	_since_sent += delta
	if _since_sent < PURSUIT:
		_unseen = 0.0
	return super(delta)


func _build_navigation() -> void:
	if mate and mate.navmesh:
		navmesh = mate.navmesh
	else:
		hold_door.call(true)
		var reach := LEASH + 4.0
		navmesh = NpcNavigation.bake_mesh(get_parent(), AABB(home - Vector3(reach, 0.5, reach), Vector3(reach * 2.0, 3.5, reach * 2.0)))
		hold_door.call(false)
	_nav_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_nav_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_nav_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_nav_map, true)
	_nav_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_nav_region, _nav_map)
	NavigationServer3D.region_set_navigation_mesh(_nav_region, navmesh)

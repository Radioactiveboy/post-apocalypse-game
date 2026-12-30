class_name ItemIcons
extends Node
## Item icons for backpack slots and the inspect panel. Add one to the tree,
## then read `icons`. Each item uses its artwork in assets/ui/items/<id>.png
## (rendered by tools/ui/item_icons/); an item without artwork yet falls back
## to a snapshot of its 3D placeholder model.

const ICON_SIZE := 96
const ART_PATH := "res://assets/ui/items/%s.png"
## Camera view size per item, in metres; larger zooms out.
const VIEW_SIZE := {"canned_food": 0.42, "water": 0.5, "medkit": 0.52, "scrap": 0.5, "straw_hat": 0.5, "lockpick": 0.42, "imperial_kin": 0.4}

static var icons := {}  # item id -> Texture2D


func _ready() -> void:
	for id: String in Items.DEFS:
		if Tailoring.is_made(id):
			icons[id] = Tailoring.icon(id)
			continue
		var path := ART_PATH % id
		icons[id] = load(path) as Texture2D if ResourceLoader.exists(path) else _render(id)


func _render(id: String) -> Texture2D:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(ICON_SIZE, ICON_SIZE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)

	var item := Pickup.build_visual(id)
	item.rotation_degrees = Vector3(0.0, 35.0, 0.0)
	viewport.add_child(item)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = VIEW_SIZE.get(id, 0.5)
	viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 0.55, 0.75), Vector3(0.0, 0.07, 0.0))

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-45.0, -35.0, 0.0)
	key.light_energy = 1.3
	viewport.add_child(key)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.7, 0.62)
	env.ambient_light_energy = 0.7
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	viewport.add_child(world_env)
	return viewport.get_texture()

class_name Pickup
extends Area3D
## A loot item lying in the world. The player picks it up with the interact key.
## Placeholder meshes for now; swap in .glb props by item later.

const SPIN_SPEED := 1.2
const BOB_HEIGHT := 0.08

@export var item_id := "canned_food"
@export var amount := 1

var _visual: Node3D
var _time := 0.0


func _ready() -> void:
	_time = randf() * TAU
	var shape := SphereShape3D.new()
	shape.radius = 0.5
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.4
	add_child(collision)
	_visual = build_visual(item_id)
	add_child(_visual)


func _process(delta: float) -> void:
	_time += delta
	_visual.rotation.y += SPIN_SPEED * delta
	_visual.position.y = 0.35 + sin(_time * 2.0) * BOB_HEIGHT


func prompt() -> String:
	var label := Items.display_name(item_id)
	if amount > 1:
		label += " x%d" % amount
	return "[E] Pick up %s" % label


## The placeholder mesh for an item, also used for backpack icons.
static func build_visual(item_id: String) -> Node3D:
	if item_id == "straw_hat":
		return GearVisuals.make_straw_hat()
	var def: Dictionary = Items.DEFS.get(item_id, {})
	var material := StandardMaterial3D.new()
	material.albedo_color = def.get("color", Color.WHITE)
	material.roughness = 0.5
	material.metallic = 0.4 if item_id in ["canned_food", "scrap"] else 0.0
	material.emission_enabled = true
	material.emission = material.albedo_color * 0.15

	var mesh: Mesh
	match item_id:
		"canned_food":
			var can := CylinderMesh.new()
			can.top_radius = 0.1
			can.bottom_radius = 0.1
			can.height = 0.22
			mesh = can
		"water":
			var bottle := CylinderMesh.new()
			bottle.top_radius = 0.05
			bottle.bottom_radius = 0.08
			bottle.height = 0.4
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color.a = 0.75
			mesh = bottle
		"medkit":
			var box := BoxMesh.new()
			box.size = Vector3(0.35, 0.18, 0.25)
			mesh = box
		_:
			var plate := BoxMesh.new()
			plate.size = Vector3(0.4, 0.05, 0.3)
			mesh = plate
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	return instance

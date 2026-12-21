class_name Corpse
extends Stash
## A body you can go through: its pockets (contents) and whatever it's still
## wearing (equipment), stripped off one piece at a time from the loot
## window. Sits on whoever owns it and only answers the interact key while
## `active` (set it when they go down).

## Who this was, for menu headings ("Back-alley thug").
var display_name := "Body"
var equipment := Equipment.new()
## The model to show on the loot window, and a call that dresses it up as
## this person: look.call(model: CharacterModel, equipment: Equipment).
var model_path := ""
var look: Callable
var active := false
## The body's model, so the marker can find where it actually fell.
var model: Node3D


func _ready() -> void:
	monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = 1.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.3
	add_child(collision)


func title() -> String:
	return display_name


func prompt() -> String:
	if not active:
		return ""
	return "[E] Body of the %s" % display_name.to_lower()


func prompt_info() -> Dictionary:
	var stripped := true
	for slot: String in Equipment.SLOTS:
		if equipment.get_item(slot) != "":
			stripped = false
	if stripped and contents.is_empty():
		return {"verb": "Search body", "name": display_name, "tag": "PICKED CLEAN", "tag_color": Color(0.6, 0.58, 0.52)}
	return {"verb": "Loot body", "name": display_name, "tag": "DEAD", "tag_color": Color(0.85, 0.12, 0.1)}


## Over the hips of the fallen model, wherever the death fall left them.
func marker_position() -> Vector3:
	var skeleton: Skeleton3D = null
	if is_instance_valid(model):
		var found := model.find_children("*", "Skeleton3D", true, false)
		if not found.is_empty():
			skeleton = found[0]
	if skeleton:
		for bone_name: String in ["pelvis", "Hips", "mixamorig:Hips", "spine_01"]:
			var bone := skeleton.find_bone(bone_name)
			if bone != -1:
				return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin + Vector3(0.0, 0.25, 0.0)
	return global_position + Vector3(0.0, 0.4, 0.0)


func marker_radius() -> float:
	return 1.1


func examine_text() -> String:
	var lines: PackedStringArray = [description if description != "" else "Dead. Nobody down here will come looking."]
	var worn := 0
	for slot: String in Equipment.SLOTS:
		if equipment.get_item(slot) != "":
			worn += 1
	if worn == 0:
		lines.append("Stripped to the skin. There's nothing left on him worth the taking.")
	elif searched and contents.is_empty():
		lines.append("His pockets are turned out. The clothes are still on him.")
	return "\n\n".join(lines)


## Takes a worn item off the body and into the backpack.
func strip(slot: String, inventory: Inventory) -> bool:
	var id := equipment.get_item(slot)
	if id == "" or inventory.add(id, 1) == 0:
		return false
	equipment.clear_slot(slot)
	return true

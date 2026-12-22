class_name NpcTalkZone
extends Area3D
## The area round an NPC where the player's interact key starts a
## conversation, or opens NpcActionMenu for someone who can also be examined
## or fought. The player finds it like a door or a stash: anything with
## prompt() and interact(player).

var npc: Npc


func _ready() -> void:
	monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = Npc.TALK_RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)


func prompt() -> String:
	if npc == null or npc.in_conversation or (npc.has_method("is_fighting") and npc.call("is_fighting")):
		return ""
	if _has_menu():
		return "[E] %s" % npc.shown_name()
	if DialogueState.knows(npc.npc_id):
		return "[E] Talk to %s" % npc.display_name
	return "[E] Talk to the %s" % npc.role.to_lower()


## Only the verb: their nameplate has the name (Nameplates).
func prompt_info() -> Dictionary:
	return {"verb": "Talk" if npc.dialogue_id != "" else "Approach", "name": "", "tag": "", "tag_color": Color.WHITE}


## The interact marker sits on their chest, clear of the nameplate, and walks
## with them.
func marker_position() -> Vector3:
	return (npc.global_position if npc else global_position) + Vector3(0.0, 1.2, 0.0)


func interact(player: Node) -> void:
	if npc == null or npc.in_conversation or prompt() == "":
		return
	if _has_menu():
		NpcActionMenu.open_for(npc, player)
	else:
		DialogueBox.open_for(npc, player)


## More to do with them than talk (and leave).
func _has_menu() -> bool:
	return NpcActionMenu.options_for(npc).size() > 2

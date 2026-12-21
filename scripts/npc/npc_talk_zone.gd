class_name NpcTalkZone
extends Area3D
## The area round an NPC where the player's interact key starts a
## conversation. The player finds it like a door or a stash: anything with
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
	if npc == null or npc.in_conversation:
		return ""
	if DialogueState.knows(npc.npc_id):
		return "[E] Talk to %s" % npc.display_name
	return "[E] Talk to the %s" % npc.role.to_lower()


## The interact marker hangs by their head and walks with them.
func marker_position() -> Vector3:
	return (npc.global_position if npc else global_position) + Vector3(0.0, 1.85, 0.0)


func interact(player: Node) -> void:
	if npc and not npc.in_conversation:
		DialogueBox.open_for(npc, player)

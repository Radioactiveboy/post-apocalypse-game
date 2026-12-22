class_name KingsToll
extends Area3D
## The Kronos Kings' toll at the foot of their stair (KingsStair). You pay
## the men, not the gate: either enforcer (TollEnforcer) takes the twenty
## Kin in conversation ("kings_enforcer" in DialogueLibrary), and this opens
## the gate for it. They're bigger and stronger than you and they swing metal
## poles: for now it's a fight to lose. Once you've paid, they send you up to
## see Brask in the gym. This area in front of the gate only does anything
## once nobody's left standing on it: then the gate can be hauled open by
## hand.

const TOLL := 20
const FACTION := "kronos_kings"
## Set once the toll's been paid (or the gate forced).
const PAID_FLAG := "kings_toll_paid"
## What paying is called in the conversation ("do").
const PAY_ACTION := "kings_toll_pay"
## What the Kings think of you for starting on their men.
const FIGHT_STANDING := -12

var stair: KingsStair
@export var size := Vector3(3.6, 2.4, 1.8)

var _fought := false


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)


func prompt() -> String:
	if stair == null or stair.is_open() or _anyone_standing():
		return ""
	return "[E] Haul the gate open"


func prompt_info() -> Dictionary:
	return {"verb": "Open", "name": "Kings' toll gate", "tag": "UNGUARDED", "tag_color": Color(0.95, 0.75, 0.3)}


func marker_position() -> Vector3:
	return global_position + Vector3(0.0, 2.2, 0.0)


func marker_radius() -> float:
	return 0.8


func save_key() -> String:
	return "kings_toll"


func save_state() -> Dictionary:
	return {"fought": true} if _fought else {}


func load_state(state: Dictionary) -> void:
	_fought = state.get("fought", false)


## True once the toll's been paid (this visit or an earlier one).
func is_paid() -> bool:
	return DialogueState.has_flag(PAID_FLAG)


## Only the gate, once the men on it are down.
func interact(player: Node) -> void:
	if stair == null or stair.is_open() or _anyone_standing():
		return
	_open(player, "You get your shoulder into the gate and drag it open, leaf by leaf. Nobody's left on the gate to stop you.")


## Called by DialogueBox when you hand one of the men the toll (it has
## already taken the Kin).
func dialogue_action(action: String, player: Node) -> String:
	if action == PAY_ACTION and stair:
		_open(player)
	return ""


## The toll's paid (or nobody's left to take it): open up for the day.
func _open(player: Node, text := "") -> void:
	DialogueState.set_flag(PAID_FLAG)
	stair.open_gate()
	if text != "" and player.has_signal("message"):
		player.emit_signal("message", text)
	if player.has_method("refresh_prompt"):
		player.call("refresh_prompt")


## Starting on the Kings' men costs you with the Kings, once a day.
func mark_fought(player: Node) -> void:
	if not _fought and player:
		_fought = true
		_relations(player, FIGHT_STANDING)


func _anyone_standing() -> bool:
	for guard in stair.guards():
		if is_instance_valid(guard) and guard.state != Thug.State.DOWN:
			return true
	return false


func _relations(player: Node, amount: int) -> void:
	var relations: Variant = player.get("relations")
	if relations is Relations:
		(relations as Relations).change(FACTION, amount)

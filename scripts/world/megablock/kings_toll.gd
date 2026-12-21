class_name KingsToll
extends Area3D
## The Kronos Kings' toll gate at the foot of their stair (KingsStair). The
## interact key opens a ChoiceMenu: pay the twenty Kin and the gate slides
## open for the rest of the day; ask what's up there; or tell them where to
## put their toll, and the enforcers on the gate (KingsEnforcer) come for
## you. They're bigger and stronger than you and they swing metal poles: for
## now it's a fight to lose. Should they ever end up on the floor, the gate
## can be hauled open by hand.

const TOLL := 20
const KIN := "imperial_kin"
const FACTION := "kronos_kings"
## Set once the toll's been paid (or the gate forced).
const PAID_FLAG := "kings_toll_paid"
## Paying the Kings' cut sits well with them; starting on their men doesn't.
const PAY_STANDING := 3
const FIGHT_STANDING := -12
const DESCRIPTION := "Two Kronos Kings fill the gallery in front of a steel gate, each the size of a door, in mail tunics and blood-red pauldrons, with a length of scaffold pole hanging from one fist. Amber glows at the ports in their shoulders. Behind them, sandbags, razor wire and a stair going up.\n\nThe sign over the gate says TOLL 20 KIN. Nobody's arguing with the sign."

var stair: KingsStair
@export var size := Vector3(3.6, 2.4, 1.8)

var _fought := false


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)


func prompt() -> String:
	if stair == null or stair.is_open():
		return ""
	if not _anyone_standing():
		return "[E] Haul the gate open"
	return "[E] Talk to the Kings  (toll %d Kin)" % TOLL


func prompt_info() -> Dictionary:
	return {"verb": "Talk", "name": "Kings' toll gate", "tag": "TOLL %d KIN" % TOLL, "tag_color": Color(0.95, 0.32, 0.22)}


func marker_position() -> Vector3:
	return global_position + Vector3(0.0, 2.2, 0.0)


func marker_radius() -> float:
	return 0.8


func interact(player: Node) -> void:
	if stair == null or stair.is_open():
		return
	if not _anyone_standing():
		_open(player, "You get your shoulder into the gate and drag it open, leaf by leaf. Nobody's left on the gate to stop you.")
		return
	var have: int = player.inventory.count(KIN)
	var can_pay := have >= TOLL
	_say("Twenty Kin. Stair's the Kings'.")
	ChoiceMenu.open_for(player, {
		"kicker": "Kronos Kings",
		"title": "The toll gate",
		"status": "Toll  ·  %d Kin  ·  you have %d" % [TOLL, have],
		"status_color": Color(0.95, 0.75, 0.3) if can_pay else Color(0.9, 0.4, 0.3),
		"options": [
			["pay", "Pay the toll  ·  %d Kin" % TOLL if can_pay else "Pay the toll  ·  you're %d Kin short" % (TOLL - have), can_pay],
			["ask", "What's up there?", true],
			["haggle", "Ten's all I've got.", true],
			["examine", "Examine", true],
			["fight", "Push past them", true],
			["leave", "Leave", true],
		],
		"on_choose": _on_choose.bind(player),
	})


func _on_choose(id: String, player: Node) -> Variant:
	match id:
		"pay":
			if not player.inventory.remove(KIN, TOLL):
				return "You count out what you've got. It isn't twenty."
			_relations(player, PAY_STANDING)
			_say("Pleasure. Hands to yourself up there.")
			_open(player, "You count twenty Kin into a calloused palm the size of a dinner plate. He doesn't bother checking it. The gate grinds open behind him.")
			return null
		"ask":
			_say("The gym.")
			return "\"The gym. Kings' gym.\" He jerks his head at the stair without looking round. \"Pits, iron, Kronos. You want to see it, it's twenty. You want to fight in it, that's a different conversation, and you'll lose it.\""
		"haggle":
			_say("Heh. No.")
			return "The bigger one laughs, a sound like a dropped weight. \"Ten gets you nothing. Twenty gets you up the stairs. Come back with twenty.\""
		"examine":
			return DESCRIPTION
		"fight":
			_start_fight(player)
			return null
	return null


## The toll's paid (or nobody's left to take it): open up for the day.
func _open(player: Node, text: String) -> void:
	DialogueState.set_flag(PAID_FLAG)
	stair.open_gate()
	if player.has_signal("message"):
		player.emit_signal("message", text)
	if player.has_method("refresh_prompt"):
		player.call("refresh_prompt")


## Starting on the Kings' men costs you with the Kings, once a day.
func mark_fought(player: Node) -> void:
	if not _fought and player:
		_fought = true
		_relations(player, FIGHT_STANDING)


func _start_fight(player: Node) -> void:
	mark_fought(player)
	if player.has_signal("message"):
		player.emit_signal("message", "You go for the gap between them. You don't get anywhere near it.")
	for guard in stair.guards():
		guard.provoke()


func _anyone_standing() -> bool:
	for guard in stair.guards():
		if is_instance_valid(guard) and guard.state != Thug.State.DOWN:
			return true
	return false


func _say(line: String) -> void:
	for guard in stair.guards():
		if is_instance_valid(guard) and guard.state != Thug.State.DOWN:
			CombatText.say(guard, line)
			return


func _relations(player: Node, amount: int) -> void:
	var relations: Variant = player.get("relations")
	if relations is Relations:
		(relations as Relations).change(FACTION, amount)

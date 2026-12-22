class_name KingsToll
extends Area3D
## The Kronos Kings' toll at the foot of their stair (KingsStair). You pay
## the men, not the gate: talking to either enforcer (KingsGuardTalk) opens
## a ChoiceMenu: pay the twenty Kin and the gate slides open; ask what's up
## there; or tell them where to put their toll, and the enforcers on the
## gate (KingsEnforcer) come for you. They're bigger and stronger than you
## and they swing metal poles: for now it's a fight to lose. Once you've
## paid, they send you up to see Brask in the gym. This area in front of
## the gate only does anything once nobody's left standing on it: then the
## gate can be hauled open by hand.

const TOLL := 20
const KIN := "imperial_kin"
const FACTION := "kronos_kings"
## Set once the toll's been paid (or the gate forced).
const PAID_FLAG := "kings_toll_paid"
## Set once the men on the gate have told you to go and see Brask.
const BRASK_FLAG := "kings_sent_to_brask"
## What they tell you about him, once you've paid.
const BRASK_LINES: Array[String] = [
	"Brask wants a look at you. Gym, top of the stairs.",
	"You paid. Now go see Brask. Gym doors, top of the stairs.",
	"Brask's in the gym. Don't keep him waiting.",
]
## Paying the Kings' cut sits well with them; starting on their men doesn't.
const PAY_STANDING := 3
const FIGHT_STANDING := -12
const DESCRIPTION := "Two Kronos Kings fill the gallery in front of a steel gate, each the size of a door, in mail tunics and blood-red pauldrons, with a length of scaffold pole hanging from one fist. Amber glows at the ports in their shoulders. Behind them, sandbags, razor wire and a stair going up.\n\nThe sign over the gate says TOLL 20 KIN. Nobody's arguing with the sign."

var stair: KingsStair
@export var size := Vector3(3.6, 2.4, 1.8)

var _fought := false
## The enforcer you're talking to, who does the talking back.
var _speaker: KingsEnforcer


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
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


## Talking to one of the men on the gate (KingsGuardTalk).
func talk(player: Node, guard: KingsEnforcer) -> void:
	if stair == null:
		return
	_speaker = guard
	guard.face_toward(player)
	if is_paid():
		_talk_paid(player)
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


## Once you've paid: they've nothing to say but go and see Brask.
func _talk_paid(player: Node) -> void:
	_send_to_brask()
	ChoiceMenu.open_for(player, {
		"kicker": "Kronos Kings",
		"title": "The toll gate",
		"status": "Toll paid",
		"status_color": Color(0.6, 0.85, 0.45),
		"options": [
			["brask", "Who's Brask?", true],
			["ask", "What's up there?", true],
			["examine", "Examine", true],
			["fight", "Start something", true],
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
			_open(player, "You count twenty Kin into a calloused palm the size of a dinner plate. He doesn't bother checking it. The gate grinds open behind him.")
			_send_to_brask(true)
			return "He pockets the Kin and jerks his head at the stair. \"Pleasure. Now: Brask wants a look at every new face that pays its way up. Gym, top of the stairs, the doors with the crown on. Go see him. Hands to yourself up there.\""
		"brask":
			_say("Brask runs Two.")
			return "\"Brask. Crown of Two.\" He says it like a rank. \"The King sits up on three. Down here, Brask's what passes for him. Anyone new comes up our stair, Brask wants to see them. Gym, top of the stairs. Don't keep him waiting.\""
		"ask":
			if is_paid():
				_say("Gym. Brask.")
				return "\"The gym. Pits, iron, Kronos.\" He thumbs at the stair. \"And Brask, who you're going to see. Top of the stairs.\""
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


## Points you at Brask: a bark from the man you're talking to, and a flag
## for Brask's side of it. `quiet` skips the bark (the menu says it).
func _send_to_brask(quiet := false) -> void:
	DialogueState.set_flag(BRASK_FLAG)
	if not quiet:
		_say(BRASK_LINES[randi() % BRASK_LINES.size()])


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
	if is_instance_valid(_speaker) and _speaker.state != Thug.State.DOWN:
		CombatText.say(_speaker, line)
		return
	for guard in stair.guards():
		if is_instance_valid(guard) and guard.state != Thug.State.DOWN:
			CombatText.say(guard, line)
			return


func _relations(player: Node, amount: int) -> void:
	var relations: Variant = player.get("relations")
	if relations is Relations:
		(relations as Relations).change(FACTION, amount)

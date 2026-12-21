class_name CardLockDoor
extends Area3D
## A door shut with a security card reader, like the Pawn Brokers' back door.
## The interact key opens a ChoiceMenu: swipe a key card (only with the
## card in your backpack, which nobody has yet), try the handle, look it
## over, or leave. The node sits on the floor in front of the door.

const DENIED_SOUND := "res://assets/audio/ui/card_denied.ogg"

## What it's called in prompts and the menu.
@export var label := "Staff door"
## Whose door it is, under the title.
@export var owner_name := ""
## The item that opens it, if anyone ever finds one.
@export var card_item := "pawn_keycard"
@export_multiline var description := "A slab of riveted plate steel set flush in the wall, no handle on this side, no keyhole, no gap at the frame to get a bar into. A card reader beside it blinks a patient red.\n\nWhoever carries the card for this, it isn't you."
@export var size := Vector3(1.4, 2.4, 1.2)

var _sound: AudioStreamPlayer3D


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)
	_sound = AudioStreamPlayer3D.new()
	_sound.bus = &"SFX"
	_sound.position = Vector3(0.0, 1.3, -0.5)
	add_child(_sound)


func prompt() -> String:
	return "[E] %s  (card lock)" % label


func prompt_info() -> Dictionary:
	return {"verb": "Examine", "name": label, "tag": "CARD LOCK", "tag_color": Color(0.95, 0.32, 0.22)}


func marker_position() -> Vector3:
	return global_position + Vector3(0.0, 1.4, -0.45)


func marker_radius() -> float:
	return 0.7


func interact(player: Node) -> void:
	var has_card: bool = player.inventory.count(card_item) > 0 if Items.DEFS.has(card_item) else false
	ChoiceMenu.open_for(player, {
		"kicker": "Door",
		"title": label,
		"status": "Locked  ·  security card reader" + ("  ·  " + owner_name if owner_name != "" else ""),
		"status_color": Color(0.9, 0.4, 0.3),
		"options": [
			["card", "Swipe a key card" if has_card else "Swipe a key card  ·  no card", has_card],
			["handle", "Try the door", true],
			["examine", "Examine", true],
			["leave", "Leave", true],
		],
		"on_choose": _on_choose.bind(player),
	})


func _on_choose(id: String, player: Node) -> Variant:
	match id:
		"examine":
			return description
		"handle":
			_buzz()
			return "You lean on it. It doesn't so much as rattle. The reader buzzes at you and goes back to blinking red."
		"card":
			_buzz()
			return "The reader thinks about it, then buzzes. Wrong card."
	return null


func _buzz() -> void:
	if ResourceLoader.exists(DENIED_SOUND):
		_sound.stream = load(DENIED_SOUND)
		_sound.play()

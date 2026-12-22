class_name PodGuardTalk
extends Area3D
## The zone round Dozer (PodGuard) where the interact key gets a word with
## him: ask him things, look him over, or pick a fight (ChoiceMenu).

const RADIUS := 1.9
const LINES := {
	"job": "\"Crake pays the Kings, the Kings send me. I stand here. Nobody goes through your pockets while you're snoring. That's the job.\"",
	"bat": "\"This? This is Matron.\" He turns the bat so you can count the nails. \"She does the rounds.\"",
	"lights": "\"Not my department. Something's scratching about in the maintenance bay behind the shop, and all. I'm not paid for behind the shop.\"",
	"lights_done": "\"Lights are back. I hear that was you. Rats that size, eh?\" He looks you up and down again, slower. \"Huh.\"",
}

var guard: PodGuard


func _ready() -> void:
	monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)


func prompt() -> String:
	return "[E] Talk to %s" % PodGuard.NAME if _can_talk() else ""


func prompt_info() -> Dictionary:
	return {"verb": "Talk", "name": "", "tag": "KINGS", "tag_color": BrutalistKit.KINGS_RED}


## On his chest, clear of his nameplate.
func marker_position() -> Vector3:
	return (guard.global_position if guard else global_position) + Vector3(0.0, 1.35, 0.0)


func marker_radius() -> float:
	return 0.6


func interact(player: Node) -> void:
	if not _can_talk():
		return
	if player is Node3D:
		guard.face_toward(player as Node3D)
	ChoiceMenu.open_for(player, {
		"kicker": "Kronos Kings",
		"title": "Dozer",
		"status": "Minding the sleep pods  ·  nailed bat",
		"status_color": Color(0.95, 0.45, 0.35),
		"options": [
			["job", "What's a King doing here?", true],
			["bat", "Nice bat.", true],
			["lights", "What's up with the lights?", true],
			["examine", "Look him over", true],
			["fight", "Swing at him", true],
			["leave", "Leave him to it", true],
		],
		"on_choose": _on_choose,
	})


func _on_choose(id: String) -> Variant:
	match id:
		"lights":
			var pods := SleepPods.find(get_tree())
			return LINES["lights_done" if pods and pods.lights_fixed else "lights"]
		"job", "bat":
			return LINES[id]
		"examine":
			return "Shoulders like a doorframe, Kings' red on one of them, eyes half shut. The bat never stops moving. He might be bored. He's not asleep."
		"fight":
			guard.provoke()
	return null


func _can_talk() -> bool:
	return guard != null and guard.state != Thug.State.DOWN and not guard.is_engaged()

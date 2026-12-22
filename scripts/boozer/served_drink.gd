class_name ServedDrink
extends Area3D
## A drink Goro's put on the bar for you: press E to down it. What each
## does is in EFFECTS; the alcohol goes to SurvivalStats.drunk (Tipsy).

signal drunk_up

const RADIUS := 0.35
## By drink (BoozerKit.POURS): its name, water and health it gives, how
## strong it is in drinks, and what the player notices.
const EFFECTS := {
	"draft": {"name": "Baseline Draft", "water": 18.0, "food": 3.0, "booze": 1.0, "taste": "Cold, thin and mostly foam. Tastes of pipes, in a good way."},
	"sake": {"name": "Vat Sake", "water": 12.0, "food": 9.0, "booze": 1.3, "taste": "Hot, cloudy and sweet. There's enough rice in it to count as dinner."},
	"shochu": {"name": "Foundry Shochu", "water": -8.0, "health": 10.0, "booze": 2.0, "taste": "It goes down like a hot rivet. Nothing hurts for a moment."},
	"water": {"name": "Reclaimed water", "water": 30.0, "booze": -0.6, "taste": "Clean, more or less. Your head clears a little."},
}

var drink := "draft"

var _glass: MeshInstance3D


func _ready() -> void:
	monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	_glass = BoozerKit.glass(drink)
	add_child(_glass)


func prompt() -> String:
	return "" if drink == "" else "[E] Drink the %s" % EFFECTS[drink]["name"]


func prompt_info() -> Dictionary:
	return {"verb": "Drink", "name": EFFECTS[drink]["name"] if drink != "" else "", "tag": "", "tag_color": Color.WHITE}


func marker_position() -> Vector3:
	return global_position + Vector3.UP * 0.1


func interact(player: Node) -> void:
	if drink == "":
		return
	var effect: Dictionary = EFFECTS[drink]
	var stats: SurvivalStats = player.get("stats")
	if stats:
		stats.drink(effect.get("water", 0.0))
		stats.eat(effect.get("food", 0.0))
		stats.heal(effect.get("health", 0.0))
		stats.booze(effect["booze"])
	if player.has_signal("message"):
		player.emit_signal("message", effect["taste"])
	drink = ""
	drunk_up.emit()
	BoozerKit.sound(get_parent() as Node3D, "gulp", position)
	_glass.queue_free()
	_glass = BoozerKit.glass("")
	add_child(_glass)
	# Goro takes the empty.
	create_tween().tween_callback(queue_free).set_delay(3.0)

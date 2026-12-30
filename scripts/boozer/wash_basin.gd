class_name WashBasin
extends Area3D
## A tap in the Boozer's toilets: press E to put your face under it, which
## sobers you up a little and gets the blood off. The node is on the floor in front of the basin.

const SOBERING := 0.8
const AGAIN := 6.0
const SIZE := Vector3(0.9, 1.8, 0.9)

var _wait := 0.0


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y / 2.0
	add_child(collision)


func _process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)


func prompt() -> String:
	return "" if _wait > 0.0 else "[E] Splash your face"


func interact(player: Node) -> void:
	if _wait > 0.0:
		return
	_wait = AGAIN
	BoozerKit.sound(self, "tap", Vector3(0.0, 1.0, 0.0))
	var stats: SurvivalStats = player.get("stats")
	var wounds := Wounds.find(player)
	var bloody := wounds != null and wounds.wash()
	var tipsy := stats != null and stats.drunk > 0.0
	if tipsy:
		stats.booze(-SOBERING)
	if player.has_signal("message"):
		player.emit_signal("message", "Cold, brown and bracing. Your head clears a little." if tipsy else ("The water runs pink, then brown again. That's the blood off." if bloody else "Cold, brown and bracing. You keep your mouth shut."))

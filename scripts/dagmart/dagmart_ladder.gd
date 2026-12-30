class_name DagMartLadder
extends Area3D
## One end of the ladder behind the Dag-Mart's staff door. Using it puts you
## at the other end, with a blink of the dark in between.

const FADE := 0.28
const SIZE := Vector3(1.1, 2.0, 1.1)

var label := "Climb up"
## Where you end up, in world space.
var exit := Vector3.ZERO


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SIZE.y / 2.0
	add_child(collision)


func prompt() -> String:
	return "[E] %s" % label


func interact(player: Node) -> void:
	var climber := player as CharacterBody3D
	if climber == null or climber.get("input_locked"):
		return
	climber.set("input_locked", true)
	var layer := CanvasLayer.new()
	layer.layer = 50
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	add_child(layer)
	var sound := WorldSounds.emitter(self, -8.0, 1.0, 12.0)
	sound.stream = WorldSounds.one("shutter_rattle")
	sound.play()
	var tween := create_tween()
	tween.tween_property(shade, "color:a", 1.0, FADE)
	tween.tween_callback(func() -> void:
		if is_instance_valid(climber):
			climber.velocity = Vector3.ZERO
			climber.global_position = exit)
	tween.tween_interval(0.25)
	tween.tween_property(shade, "color:a", 0.0, FADE)
	tween.tween_callback(func() -> void:
		layer.queue_free()
		sound.queue_free()
		if is_instance_valid(climber):
			climber.set("input_locked", false))

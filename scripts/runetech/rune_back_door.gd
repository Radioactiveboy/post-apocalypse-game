class_name RuneBackDoor
extends Area3D
## RuneTech's back door, on the service corridor: a vault door with nothing
## on the outside to open it by. You can look at it. That's the point of it.
## The node sits at the foot of the wall, facing +Z (the corridor).

const RADIUS := 0.95
const HEIGHT := 1.35
const LOOK := "A vault door, round, as thick as it's wide, set in more plate than wall. No handle, no lock, no hinges on this side. A sticker says DELIVERIES: PLEASE USE FRONT. Another says WE CAN SEE YOU READING THIS."


func _ready() -> void:
	monitoring = false
	var zone := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 2.0, 1.6)
	zone.shape = box
	zone.position = Vector3(0.0, 1.0, 0.7)
	add_child(zone)
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	var batch := MeshBatch.new()
	batch.bevel_box(RuneKit.shell(), Vector3(2.7, 2.7, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT, 0.06)), 0.03)
	batch.cylinder(FurnitureKit.steel(), RADIUS + 0.14, 0.12, Transform3D(flat, Vector3(0.0, HEIGHT, 0.14)), true, false, 40)
	batch.cylinder(RuneKit.plate(), RADIUS, 0.16, Transform3D(flat, Vector3(0.0, HEIGHT, 0.2)), true, false, 40)
	batch.cylinder(RuneKit.shell(), RADIUS * 0.62, 0.05, Transform3D(flat, Vector3(0.0, HEIGHT, 0.3)), true, false, 32)
	for k in 12:
		var out := Vector2.from_angle(TAU * k / 12.0) * (RADIUS + 0.07)
		batch.cylinder(FurnitureKit.gunmetal(), 0.045, 0.06, Transform3D(flat, Vector3(out.x, HEIGHT + out.y, 0.22)))
	RuneKit.rune(batch, "raido", RuneKit.light(1.1), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT, 0.33)), 0.62, 0.09)
	batch.box(MegablockKit.hazard_stripes(), Vector3(2.7, 0.012, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, 0.35)), false)
	batch.build(self, "Vault")
	BoozerKit.text(self, "RUNETECH\nDELIVERIES: PLEASE USE FRONT", Vector3(0.0, 2.85, 0.02), 0.0, 48, RuneKit.PALE, false, 0.0022)


func prompt() -> String:
	return "[E] Examine the vault door"


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, HEIGHT, 0.4))


func interact(player: Node) -> void:
	player.emit_signal("message", LOOK)

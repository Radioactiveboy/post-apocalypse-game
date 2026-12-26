class_name BlastFall
extends RockFall
## A fall too big for a pick. It wants a cutting charge (`has_charge`): set
## one, get clear, and FUSE seconds later there's a way through.

signal blown

const FUSE := 6.0
## Nearer than this when it goes and you'll know about it.
const REACH := 9.0
const HURT := 35.0

var has_charge := false
var is_lit := false

var _charge: Node3D
var _lamp: OmniLight3D


func prompt() -> String:
	return "" if is_clear or is_lit else "[E] %s the %s" % ["Set a charge on" if has_charge and can_dig else "Look at", label]


func prompt_info() -> Dictionary:
	return {"verb": "Set a charge" if has_charge and can_dig else "Examine", "name": label.capitalize(), "tag": "TOO BIG TO DIG", "tag_color": DagboreEmblem.EMBER}


func interact(player: Node) -> void:
	if is_clear or is_lit:
		return
	if not can_dig or not has_charge:
		player.message.emit(refusal)
		return
	_light(player)


func _light(player: Node) -> void:
	is_lit = true
	has_charge = false
	_charge = Node3D.new()
	_charge.position = to_local((player as Node3D).global_position) * Vector3(1.0, 0.0, 0.0) + Vector3(0.0, 1.0, 1.15)
	add_child(_charge)
	var batch := MeshBatch.new()
	charge_mesh(batch, Transform3D.IDENTITY)
	batch.build(_charge, "Charge", false)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.12, 0.05)
	_lamp.omni_range = 5.0
	_lamp.light_energy = 0.0
	_lamp.position.z = 0.4
	_charge.add_child(_lamp)
	_sound.stream = load(SOUNDS + "fuse.ogg")
	_sound.play()
	player.message.emit("It's ticking. Get well back!")
	var blinks := create_tween()
	var gap := 0.8
	var left := FUSE
	while left > 0.0:
		blinks.tween_property(_lamp, "light_energy", 5.0, 0.02)
		blinks.tween_property(_lamp, "light_energy", 0.0, maxf(gap - 0.02, 0.05))
		left -= gap
		gap = maxf(gap * 0.86, 0.09)
	await get_tree().create_timer(FUSE).timeout
	_blow(player)


func _blow(player: Node) -> void:
	_charge.queue_free()
	set_clear()
	is_lit = false
	var crash := WorldSounds.emitter(self, 10.0, 6.0, 160.0)
	crash.stream = load(SOUNDS + "blast.ogg")
	crash.play()
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.72, 0.4)
	flash.light_energy = 40.0
	flash.omni_range = 24.0
	flash.position = Vector3(0.0, 1.8, 1.4)
	add_child(flash)
	create_tween().tween_property(flash, "light_energy", 0.0, 0.45)
	var fire := CPUParticles3D.new()
	fire.emitting = false
	fire.one_shot = true
	fire.explosiveness = 1.0
	fire.amount = 26
	fire.lifetime = 0.7
	fire.direction = Vector3(0.0, 0.3, 1.0)
	fire.spread = 55.0
	fire.gravity = Vector3.ZERO
	fire.initial_velocity_min = 4.0
	fire.initial_velocity_max = 13.0
	fire.scale_amount_min = 1.0
	fire.scale_amount_max = 3.2
	fire.color = Color(1.0, 0.5, 0.16)
	fire.color_ramp = AtmosphereFx.fade_ramp(Color.WHITE, 0.02, 0.3)
	fire.mesh = ShiftFx.fire_mesh()
	fire.position = Vector3(0.0, 1.4, 0.6)
	add_child(fire)
	fire.restart()
	for burst: Array in [[90, 2.2], [70, 1.2]]:
		var dust := ShiftFx.dust_burst(burst[0], half_width * 0.8)
		dust.direction = Vector3(0.0, 0.15, 1.0)
		dust.spread = 40.0
		dust.initial_velocity_min = 2.0
		dust.initial_velocity_max = 9.0
		dust.damping_min = 1.5
		dust.damping_max = 3.0
		dust.lifetime = 3.0 + float(burst[1])
		dust.scale_amount_max = 3.6
		dust.position.y = 1.4
		add_child(dust)
		dust.restart()
	var rocks := ShiftFx.chips(60, Color(0.3, 0.25, 0.21))
	rocks.scale_amount_min = 1.5
	rocks.scale_amount_max = 6.0
	rocks.initial_velocity_max = 13.0
	rocks.lifetime = 1.4
	rocks.position = Vector3(0.0, 1.5, 0.8)
	add_child(rocks)
	rocks.restart()
	var away := global_position.distance_to((player as Node3D).global_position)
	player.shake(clampf(26.0 / maxf(away, 5.0), 1.0, 5.0))
	if away < REACH:
		# It hurts. It won't be what kills you.
		var stats := player.stats as SurvivalStats
		var hurt := minf(HURT * (1.2 - away / REACH), stats.health - 1.0)
		stats.damage(hurt)
		for i in 2:
			Wounds.mark(player as Node3D, hurt * 0.5, self, (player as Node3D).global_position - global_position, "graze")
		player.message.emit("That was well inside \"well back\"")
	blown.emit()
	cleared.emit()


## A cutting charge: a cased slab with a clock on it.
static func charge_mesh(batch: MeshBatch, frame: Transform3D) -> void:
	batch.box(MegablockKit.metal_panel(Color(0.62, 0.2, 0.08)), Vector3(0.36, 0.26, 0.12), frame, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(0.37, 0.06, 0.125), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.08, 0.0)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.16, 0.06), 4.0), Vector3(0.12, 0.05, 0.02), frame * Transform3D(Basis.IDENTITY, Vector3(-0.06, 0.05, 0.065)), false)
	batch.cylinder(MegablockKit.metal_panel(Color(0.5, 0.48, 0.44)), 0.03, 0.05, frame * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.1, 0.05, 0.07)), true, false, 10)

class_name FoundryKit
extends RefCounted
## What Foundry 9 is built from: molten metal, round things turned on a
## lathe, sparks, and the castings the line turns out.

const SOUNDS := "res://assets/audio/foundry/"
const HOT := Color(1.0, 0.45, 0.12)

## What a shift's castings are for: what's chalked on the order board, the
## size of one (m) and the colour it cools to.
const ORDERS: Array[Dictionary] = [
	{"name": "LIFT COUNTERWEIGHTS", "note": "HAPPY HEIGHTS. NO DATE GIVEN", "size": Vector3(0.95, 0.34, 0.5)},
	{"name": "HAB FLOOR GIRDERS", "note": "ONE MORE FLOOR. THERE IS ALWAYS ONE MORE", "size": Vector3(1.1, 0.3, 0.42)},
	{"name": "CELL DOOR HINGES", "note": "SITE WATCH. URGENT. DO NOT ASK", "size": Vector3(0.8, 0.36, 0.46)},
	{"name": "RAIL CHAIRS", "note": "CARGO SPINE. THE LAST LOT CRACKED", "size": Vector3(0.88, 0.32, 0.5)},
	{"name": "FURNACE LINING PLATE", "note": "FOR THIS FURNACE. POUR WELL", "size": Vector3(1.0, 0.28, 0.54)},
	{"name": "CUTTER TEETH, SHAFT 7", "note": "THEY COME BACK SHORTER", "size": Vector3(0.74, 0.38, 0.46)},
]

static var _molten: Shader


## Metal hot enough to run, as a material of its own so its "heat" (0 to 1,
## cold crust to white hot) can be changed. `flow` is how fast it runs, in
## metres a second along its UVs. "glare" turns it down where it has to be
## looked at close to, or the bloom hides what's in front of it.
static func molten(heat := 1.0, flow := Vector2.ZERO) -> ShaderMaterial:
	if _molten == null:
		_molten = Shader.new()
		_molten.code = """
shader_type spatial;
render_mode unshaded;

uniform float heat = 1.0;
uniform vec2 flow = vec2(0.0);
uniform float glare = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float blot(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV - flow * TIME;
	vec2 drift = vec2(TIME * 0.11, -TIME * 0.07);
	float n = blot(at * 4.0 + drift) * 0.6 + blot(at * 11.0 - drift * 2.0) * 0.4;
	float hot = clamp(heat * 1.25 - 0.35 + (n - 0.5) * 0.8, 0.0, 1.0);
	vec3 skin = mix(vec3(0.05, 0.022, 0.016), vec3(0.85, 0.09, 0.01), smoothstep(0.0, 0.3, hot));
	skin = mix(skin, vec3(1.9, 0.62, 0.08), smoothstep(0.25, 0.65, hot));
	ALBEDO = mix(skin, vec3(2.6, 1.7, 0.75), smoothstep(0.65, 1.0, hot)) * glare;
}
"""
	var material := ShaderMaterial.new()
	material.shader = _molten
	material.set_shader_parameter("heat", heat)
	material.set_shader_parameter("flow", flow)
	return material


## A round solid turned from `profile`: points of (radius, height), going up
## the outside. Carry on over the rim and down again for an inside.
static func lathe(batch: MeshBatch, material: Material, profile: PackedVector2Array, xform := Transform3D.IDENTITY, sides := 28) -> void:
	for i in profile.size() - 1:
		var low := profile[i]
		var high := profile[i + 1]
		for k in sides:
			var a := Vector3(cos(TAU * k / sides), 0.0, sin(TAU * k / sides))
			var b := Vector3(cos(TAU * (k + 1) / sides), 0.0, sin(TAU * (k + 1) / sides))
			var p0 := a * low.x + Vector3.UP * low.y
			var p1 := a * high.x + Vector3.UP * high.y
			var q0 := b * low.x + Vector3.UP * low.y
			var q1 := b * high.x + Vector3.UP * high.y
			batch.triangle(material, p0, p1, q0, xform)
			batch.triangle(material, q0, p1, q1, xform)


## A ring of pipe or strap round something, `radius` metres out.
static func hoop(batch: MeshBatch, material: Material, radius: float, thick: float, xform: Transform3D, sides := 28) -> void:
	for k in sides:
		var a := TAU * k / sides
		var b := TAU * (k + 1) / sides
		batch.rod(material, thick, xform * (Vector3(cos(a), 0.0, sin(a)) * radius), xform * (Vector3(cos(b), 0.0, sin(b)) * radius))


## Sparks off running metal, flying out along `way`. Steady: turn `emitting`
## on and off.
static func sparks(amount: int, way := Vector3.UP, speed := 3.0) -> CPUParticles3D:
	var out := CPUParticles3D.new()
	out.emitting = false
	out.amount = amount
	out.lifetime = 0.8
	out.randomness = 0.6
	out.direction = way
	out.spread = 55.0
	out.initial_velocity_min = speed * 0.4
	out.initial_velocity_max = speed
	out.gravity = Vector3(0.0, -8.0, 0.0)
	out.scale_amount_min = 0.25
	out.scale_amount_max = 0.9
	out.color = Color(1.0, 0.62, 0.2)
	out.color_ramp = AtmosphereFx.fade_ramp(Color.WHITE, 0.02, 0.5)
	var dot := ShiftFx.fire_mesh().duplicate() as QuadMesh
	dot.size = Vector2.ONE * 0.12
	out.mesh = dot
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## Fire licking out of something `wide` metres across.
static func flames(amount: int, wide: float, way := Vector3.UP, speed := 2.0) -> CPUParticles3D:
	var fire := CPUParticles3D.new()
	fire.amount = amount
	fire.lifetime = 0.9
	fire.preprocess = 0.9
	fire.randomness = 0.4
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = wide * 0.35
	fire.direction = way
	fire.spread = 16.0
	fire.gravity = Vector3(0.0, 1.4, 0.0)
	fire.initial_velocity_min = speed * 0.5
	fire.initial_velocity_max = speed
	fire.scale_amount_min = wide * 0.5
	fire.scale_amount_max = wide * 1.1
	fire.color = Color(1.0, 0.36, 0.08, 0.55)
	fire.color_ramp = AtmosphereFx.fade_ramp(Color.WHITE, 0.12, 0.35)
	fire.mesh = ShiftFx.fire_mesh()
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return fire


## One casting, `heat` hot, its middle at the node's origin.
static func casting(size: Vector3, heat := 0.6) -> MeshInstance3D:
	var batch := MeshBatch.new()
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.3, 0.27, 0.26)
	skin.metallic = 0.6
	skin.roughness = 0.55
	skin.emission_enabled = true
	batch.bevel_box(skin, size, Transform3D.IDENTITY, 0.05, false)
	# Ribs, so it's a casting and not a brick. They cool first.
	var rib := skin.duplicate() as StandardMaterial3D
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(rib, Vector3(size.x * 0.12, size.y * 0.72, size.z + 0.07), Transform3D(Basis.IDENTITY, Vector3(s * size.x * 0.3, 0.0, 0.0)), 0.02, false)
	var holder := Node3D.new()
	var made := batch.build(holder, "Casting", false)
	holder.remove_child(made)
	holder.free()
	made.set_meta("skin", skin)
	made.set_meta("rib", rib)
	warm(made, heat)
	return made


## How hot a casting() looks: 0 is cold iron.
static func warm(made: MeshInstance3D, heat: float) -> void:
	var skin := made.get_meta("skin") as StandardMaterial3D
	skin.emission = Color(1.0, 0.2, 0.03).lerp(Color(1.0, 0.55, 0.16), heat)
	skin.emission_energy_multiplier = 1.7 * heat * heat
	var rib := made.get_meta("rib") as StandardMaterial3D
	rib.emission = Color(1.0, 0.16, 0.02)
	rib.emission_energy_multiplier = 0.9 * heat * heat


## The sound `name`, once, from `pos` under `parent`.
static func play(parent: Node3D, name: String, pos: Vector3, volume := 0.0, pitch := 1.0) -> void:
	var sound := WorldSounds.emitter(parent, volume, 0.0, 60.0)
	sound.position = pos
	sound.pitch_scale = pitch
	sound.stream = load(SOUNDS + name + ".ogg")
	sound.finished.connect(sound.queue_free)
	sound.play()


## A looping sound at `pos`, silent until its volume's put up.
static func loop(parent: Node3D, name: String, pos: Vector3, volume := -60.0, reach := 45.0) -> AudioStreamPlayer3D:
	var sound := WorldSounds.emitter(parent, volume, 0.0, reach)
	sound.position = pos
	var stream := (load(SOUNDS + name + ".ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	sound.stream = stream
	sound.autoplay = true
	if sound.is_inside_tree():
		sound.play()
	return sound

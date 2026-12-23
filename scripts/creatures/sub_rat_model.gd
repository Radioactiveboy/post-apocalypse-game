class_name SubRatModel
extends Node3D
## The Sub-Rat's body and the way it moves (the mind is SubRat). The mesh and
## its joints come from tools/creatures/sub_rat.py; the fur and every
## movement are made here.
##
## Fur: the file's Fur mesh is copied outward in thin shells, and each shell
## keeps only the pixels inside a strand at its height, so together they read
## as thick hair on both renderers without any alpha blending.
##
## Movement: there are no clips. Its feet are placed by a gait that follows
## its real speed (a trot when it's slow, a bounding gallop when it isn't)
## and the legs are bent to reach them, so it never skates; the spine flexes
## with the gallop, the tail whips along behind, and gnawing, crouching to
## spring, biting, flinching and dying are blended over that. The joints have
## no rest rotation, so everything is in the model's own axes: -Z ahead.

const MODEL_PATH := "res://assets/creatures/sub_rat.glb"
const FUR_TEXTURE := preload("res://assets/creatures/sub_rat_fur.png")
## Copies of the fur mesh, inner to outer: fewer on the web build.
const SHELLS := 16
const SHELLS_WEB := 10
const FUR_DISTANCE := 28.0
const TAIL_JOINTS := 10
## Steps per second at a standstill and per m/s, and the most it manages.
const STRIDE_RATE := Vector3(1.7, 0.42, 4.4)
## Where trotting turns into galloping (m/s).
const GALLOP := Vector2(2.2, 3.6)
const BITE_TIME := 0.34
const FLINCH_TIME := 0.32
const DEATH_TIME := 0.55
## How far a fading body sinks (m).
const SETTLE := 0.08

const FUR_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D strands : filter_linear_mipmap, repeat_enable;
uniform float density = 7.5;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
varying vec3 rest;
varying float layer;

void vertex() {
	rest = vec3(UV, UV2.x);
	layer = COLOR.a;
	// Hair stands out, then lies back along the body as it gets longer.
	vec3 lie = vec3(0.0, -0.35, 0.9);
	VERTEX += (NORMAL * layer + lie * layer * layer * 0.65) * UV2.y;
	NORMAL = normalize(NORMAL + lie * layer * 0.35);
}

void fragment() {
	vec3 w = abs(normalize(cross(dFdx(rest), dFdy(rest))));
	w = pow(w, vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 p = rest * density;
	vec3 hair = texture(strands, p.zy).rgb * w.x + texture(strands, p.xz).rgb * w.y + texture(strands, p.xy).rgb * w.z;
	if (hair.r * (0.72 + 0.5 * hair.b) < layer * 0.92 + fade * 1.3) {
		discard;
	}
	// Dark at the roots, paler and blue at the tips.
	vec3 tint = COLOR.rgb * mix(0.22, 1.5, pow(layer, 0.8)) * (0.72 + 0.56 * hair.g);
	// Bluer than it's painted: the hive's lamps are all yellow.
	ALBEDO = tint * vec3(0.86, 0.98, 1.22) + vec3(0.02, 0.03, 0.05) * layer * hair.g;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	AO = mix(0.35, 1.0, layer);
	BACKLIGHT = vec3(0.05, 0.06, 0.08) * layer;
}
"""

static var _shell_mesh: ArrayMesh
static var _materials := {}
static var _skins := {}

## Ground speed (m/s), and how fast it's turning (radians/s, left positive).
var speed := 0.0
var turn := 0.0
## 0 to 1: teeth into something low in front; hunched to spring; in the air.
var gnaw := 0.0
var crouch := 0.0
var airborne := 0.0
## How wide the mouth hangs open, 0 to 1 (a hiss).
var gape := 0.0
var dead := false
## How far a dead one has wasted away, 0 to 1 (gone). The fur goes strand by
## strand, the rest goes see-through and settles into the floor.
var fade := 0.0:
	set(value):
		if value != fade:
			fade = value
			_show_fade()
## A point to look at in world space, or INF.
var look_goal := Vector3.INF

var _skeleton: Skeleton3D
var _parts: Array[MeshInstance3D] = []
## This rat's own copies of the shared materials, once it starts to fade.
var _fading: Array[Material] = []
var _bones := {}
var _rest := {}
## Bone name -> its pose in the model's space, filled as each is posed.
var _global := {}
var _phase := 0.0
var _time := 0.0
var _bite := 0.0
var _flinch := 0.0
var _flinch_side := 1.0
var _death := 0.0
var _death_side := 1.0
var _look := Vector2.ZERO
var _tail_swing: Array[float] = []
var _soft := {"gnaw": 0.0, "crouch": 0.0, "airborne": 0.0, "gape": 0.0, "speed": 0.0, "turn": 0.0}


func _ready() -> void:
	_time = randf() * 20.0
	_phase = randf()
	_tail_swing.resize(TAIL_JOINTS)
	_tail_swing.fill(0.0)
	var model := (load(MODEL_PATH) as PackedScene).instantiate() as Node3D
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in _skeleton.get_bone_count():
		var bone := _skeleton.get_bone_name(i)
		_bones[bone] = i
		_rest[bone] = _skeleton.get_bone_rest(i).origin
	for node in model.find_children("*", "MeshInstance3D", true, false):
		_dress(node as MeshInstance3D)
	_pose(0.0)


## Snaps its jaws shut on something.
func bite() -> void:
	_bite = BITE_TIME


func flinch() -> void:
	_flinch = FLINCH_TIME
	_flinch_side = 1.0 if randf() < 0.5 else -1.0


func die() -> void:
	dead = true
	_death_side = 1.0 if randf() < 0.5 else -1.0


## Dead for some time: straight to how it ends up.
func lie_dead() -> void:
	die()
	_pose(DEATH_TIME)


## Where its mouth is, in world space.
func mouth_position() -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_bones["head"]) * Vector3(0.0, -0.05, -0.22))


# --- Skin and fur -----------------------------------------------------------

func _dress(part: MeshInstance3D) -> void:
	part.layers = CharacterModel.RENDER_LAYER
	_parts.append(part)
	var kind := String(part.mesh.surface_get_material(0).resource_name)
	if kind == "Fur":
		part.mesh = _shells(part.mesh as ArrayMesh)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = FUR_DISTANCE
		return
	part.mesh = _skin(part.mesh as ArrayMesh, kind)
	part.set_surface_override_material(0, _material(kind))
	if kind == "Eyes":
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _show_fade() -> void:
	if _fading.is_empty():
		for part in _parts:
			var copy := part.get_active_material(0).duplicate() as Material
			if copy is StandardMaterial3D:
				(copy as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			part.set_surface_override_material(0, copy)
			_fading.append(copy)
	for i in _parts.size():
		if _fading[i] is ShaderMaterial:
			(_fading[i] as ShaderMaterial).set_shader_parameter("fade", fade)
		else:
			(_fading[i] as StandardMaterial3D).albedo_color.a = 1.0 - smoothstep(0.1, 1.0, fade)
			if fade > 0.5:
				_parts[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = -SETTLE * fade


static func _material(kind: String) -> Material:
	if _materials.has(kind):
		return _materials[kind]
	var material: Material
	if kind == "Fur":
		var shader := Shader.new()
		shader.code = FUR_SHADER
		var fur := ShaderMaterial.new()
		fur.shader = shader
		fur.set_shader_parameter("strands", FUR_TEXTURE)
		material = fur
	else:
		var plain := StandardMaterial3D.new()
		plain.vertex_color_use_as_albedo = true
		match kind:
			"Eyes":
				# Deep wet grey, with just enough of its own light to find
				# you in the dark, but not so shiny they turn white under a lamp.
				plain.albedo_color = Color(0.6, 0.62, 0.68)
				plain.roughness = 0.16
				plain.metallic_specular = 0.45
				plain.emission_enabled = true
				plain.emission = Color(0.30, 0.34, 0.38)
				plain.emission_energy_multiplier = 0.16
				plain.rim_enabled = true
				plain.rim = 0.6
			"Bristles":
				plain.roughness = 0.38
				plain.cull_mode = BaseMaterial3D.CULL_DISABLED
			_:
				plain.roughness = 0.52
				plain.metallic_specular = 0.45
		material = plain
	_materials[kind] = material
	return material


## The web renderer takes vertex colours to be sRGB and darkens them; the
## model's are linear, as Forward+ wants. This writes them the other way.
static func _colors_for_renderer(colors: PackedColorArray) -> PackedColorArray:
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return colors
	var result := PackedColorArray()
	for color in colors:
		result.append(color.linear_to_srgb())
	return result


## A skin mesh with its colours set for the renderer (one copy for all rats).
static func _skin(source: ArrayMesh, kind: String) -> ArrayMesh:
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		return source
	if not _skins.has(kind):
		var arrays := source.surface_get_arrays(0)
		arrays[Mesh.ARRAY_COLOR] = _colors_for_renderer(arrays[Mesh.ARRAY_COLOR])
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_skins[kind] = mesh
	return _skins[kind]


## The fur mesh copied SHELLS times, each copy's height (0 to 1) in COLOR.a.
static func _shells(source: ArrayMesh) -> ArrayMesh:
	if _shell_mesh:
		return _shell_mesh
	var count := SHELLS_WEB if OS.has_feature("web") else SHELLS
	var from := source.surface_get_arrays(0)
	var vertices: int = (from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var to := []
	to.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		var all: Variant = from[kind].duplicate()
		for s in count - 1:
			all.append_array(from[kind])
		to[kind] = all
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var base_colors: PackedColorArray = _colors_for_renderer(from[Mesh.ARRAY_COLOR])
	var base_indices: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	for s in count:
		var height := float(s + 1) / count
		for color in base_colors:
			colors.append(Color(color, height))
		for index in base_indices:
			indices.append(index + s * vertices)
	to[Mesh.ARRAY_COLOR] = colors
	to[Mesh.ARRAY_INDEX] = indices
	_shell_mesh = ArrayMesh.new()
	_shell_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, to)
	_shell_mesh.surface_set_material(0, _material("Fur"))
	return _shell_mesh


# --- Movement ----------------------------------------------------------------

func _process(delta: float) -> void:
	if dead and _death >= 1.0:
		return
	_pose(delta)


func _pose(delta: float) -> void:
	_time += delta
	var ease_in := 1.0 - exp(-delta * 12.0)
	for key: String in _soft:
		_soft[key] = lerpf(_soft[key], float(get(key)), ease_in)
	_bite = maxf(_bite - delta, 0.0)
	_flinch = maxf(_flinch - delta, 0.0)
	if dead:
		_death = minf(_death + delta / DEATH_TIME, 1.0)
	var pace: float = _soft["speed"] * (1.0 - _death)
	var rate := minf(STRIDE_RATE.x + pace * STRIDE_RATE.y, STRIDE_RATE.z)
	if pace > 0.08:
		_phase = fposmod(_phase + rate * delta, 1.0)
	var moving := smoothstep(0.05, 0.6, pace)
	var gallop := smoothstep(GALLOP.x, GALLOP.y, pace)
	var hunch: float = _soft["crouch"]
	var chew: float = _soft["gnaw"]
	var air: float = _soft["airborne"]
	var breath := sin(_time * (3.2 + pace)) * (1.0 - _death)
	var bite := sin(PI * (1.0 - _bite / BITE_TIME)) if _bite > 0.0 else 0.0
	var flinch := sin(PI * (1.0 - _flinch / FLINCH_TIME)) * _flinch_side if _flinch > 0.0 else 0.0

	# The body: bobbing with the gait, sunk when it hunches, and the spine
	# folding and stretching with each bound.
	var beat := TAU * _phase
	var bound := sin(beat) * gallop
	var height := -0.012 + 0.010 * absf(sin(beat)) * moving * (1.0 - gallop) + 0.045 * sin(beat + 0.9) * gallop
	height -= 0.10 * hunch + 0.05 * chew
	var root := Transform3D(Basis.IDENTITY, Vector3(0.0, height, 0.05 * hunch - 0.05 * bite))
	if _death > 0.0:
		var fall := _death * _death * (3.0 - 2.0 * _death)
		root.origin.y = lerpf(root.origin.y, 0.125, fall) + 0.12 * sin(PI * fall)
		root.origin.x -= 0.30 * fall * _death_side
		root.basis = Basis(Vector3.BACK, -_death_side * fall * deg_to_rad(94.0))
	root.basis = root.basis * Basis(Vector3.RIGHT, 0.10 * hunch + 0.42 * air) * Basis(Vector3.BACK, -_soft["turn"] * 0.05 * moving + flinch * 0.16)
	_joint("root", root.basis, root.origin)
	var bend: float = clampf(_soft["turn"], -4.0, 4.0) * 0.055
	var arch := 0.22 * bound - 0.10 * hunch - 0.16 * chew + 0.25 * air - 0.35 * _death
	_joint("hips", Basis.from_euler(Vector3(-arch * 0.7 - 0.10 * chew, -bend, 0.03 * sin(beat) * moving)))
	_joint("spine", Basis.from_euler(Vector3(arch, bend + flinch * 0.12, 0.0)) * Basis.from_scale(Vector3.ONE * (1.0 + 0.012 * breath)))
	_joint("chest", Basis.from_euler(Vector3(arch * 0.6 + 0.04 * hunch, bend + flinch * 0.18, -0.03 * sin(beat) * moving)).orthonormalized())

	# Head: steadied against the body, turned to what it's after, and down
	# with the teeth going when it has a cable.
	_aim_look(delta)
	var sniff := 0.035 * sin(_time * 11.0) * (1.0 - moving) * (1.0 - chew) * (1.0 - _death)
	var tug := chew * (0.10 * sin(_time * 9.0) + 0.05 * sin(_time * 3.7))
	var steady := -arch * 1.1 - 0.35 * air - 0.10 * hunch
	var nod := Vector3(steady * 0.5 + _look.y * 0.4 - 0.30 * chew + 0.25 * bite, _look.x * 0.45 + tug * 0.6, 0.0)
	_joint("neck", Basis.from_euler(nod))
	_joint("head", Basis.from_euler(Vector3(steady * 0.5 + _look.y * 0.6 + sniff - 0.38 * chew + 0.15 * _soft["gape"] - 0.2 * bite, _look.x * 0.55 + tug, tug * 1.6 + flinch * 0.3)))
	var chatter: float = chew * (0.16 + 0.15 * sin(_time * 34.0))
	var jaw: float = 0.55 * _soft["gape"] + chatter + 0.4 * air + 0.30 * _death
	if _bite > 0.0:
		jaw = 0.75 * smoothstep(0.35, 1.0, _bite / BITE_TIME)
	_joint("jaw", Basis(Vector3.RIGHT, -jaw))
	var pinned: float = maxf(maxf(gallop, hunch), maxf(_soft["gape"], _death))
	for side: float in [-1.0, 1.0]:
		var twitch := 0.25 * maxf(sin(_time * 1.7 + side * 2.0) - 0.86, 0.0) / 0.14
		_joint("ear_l" if side < 0.0 else "ear_r", Basis.from_euler(Vector3(0.7 * pinned + twitch * 0.4, side * 0.3 * twitch, -side * 0.25 * pinned)))

	_pose_legs(moving, gallop, rate, pace, hunch, air)
	_pose_tail(delta, moving, gallop, chew, air)


func _pose_legs(moving: float, gallop: float, rate: float, pace: float, hunch: float, air: float) -> void:
	for side: String in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		for front: bool in [true, false]:
			var upper := ("arm_" if front else "thigh_") + side
			var lower := ("forearm_" if front else "shin_") + side
			var foot := ("hand_" if front else "foot_") + side
			var home := _home(foot)
			# Trot: diagonal pairs together. Gallop: the hind pair drives,
			# then the front pair catches, each a touch out of step.
			var trot := 0.0 if (side == "l") == front else 0.5
			var run := (0.52 if front else 0.0) + (0.10 if side == "l" else 0.0)
			var t := fposmod(_phase + lerpf(trot, run, gallop), 1.0)
			var duty := lerpf(0.58, 0.34, gallop)
			var reach := minf(pace * duty / maxf(rate, 0.1), 0.36)
			var step := Vector3.ZERO
			if t < duty:
				step.z = lerpf(-reach, reach, t / duty) * 0.5
			else:
				var u := (t - duty) / (1.0 - duty)
				step.z = lerpf(reach, -reach, u * u * (3.0 - 2.0 * u)) * 0.5
				step.y = sin(PI * u) * lerpf(0.045, 0.10, gallop)
			var target := home + step * moving
			var flat := Basis(Vector3.RIGHT, -clampf(step.y * 6.0, 0.0, 0.7) * moving)
			target.x += s * (0.03 * hunch - 0.02 * gallop)
			if air > 0.01:
				# Front claws out ahead, hind legs trailing.
				var stretch := Vector3(s * 0.11, 0.27, -0.62) if front else Vector3(s * 0.13, 0.12, 0.62)
				target = target.lerp(_global["root"] * stretch, air)
				flat = flat.slerp((_global["root"] as Transform3D).basis.orthonormalized() * Basis(Vector3.RIGHT, 0.5 if front else -1.1), air)
			if _death > 0.0:
				# Curled in, limp.
				var limp := Vector3(s * 0.10, 0.14, -0.26) if front else Vector3(s * 0.13, 0.12, 0.06)
				target = target.lerp(_global["root"] * limp, _death)
				flat = flat.slerp((_global["root"] as Transform3D).basis.orthonormalized() * Basis(Vector3.RIGHT, -0.8), _death)
			_reach(upper, lower, foot, target, flat, front)


## Bends a leg (two bones) so its foot is at `target`, in the model's space.
func _reach(upper: String, lower: String, foot: String, target: Vector3, foot_basis: Basis, front: bool) -> void:
	var parent: Transform3D = _global[_parent_of(upper)]
	var body := parent.basis.orthonormalized()
	var hip := parent * (_rest[upper] as Vector3)
	var thigh: Vector3 = _rest[lower]
	var shin: Vector3 = _rest[foot]
	var a := thigh.length()
	var b := shin.length()
	var to_foot := target - hip
	var length := clampf(to_foot.length(), absf(a - b) + 0.01, a + b - 0.002)
	var along := to_foot.normalized()
	# Elbows bend back and out, knees forward and out.
	var pole := body * Vector3(signf(thigh.x) * 0.35, 0.0, 1.0 if front else -1.0)
	pole = (pole - along * pole.dot(along)).normalized()
	var cos_hip := clampf((a * a + length * length - b * b) / (2.0 * a * length), -1.0, 1.0)
	var knee := hip + (along * cos_hip + pole * sqrt(1.0 - cos_hip * cos_hip)) * a
	var end := hip + along * length
	var upper_basis := Basis(Quaternion(body * thigh.normalized(), (knee - hip).normalized())) * body
	_aim_joint(upper, upper_basis)
	var lower_basis := Basis(Quaternion(upper_basis * shin.normalized(), (end - knee).normalized())) * upper_basis
	_aim_joint(lower, lower_basis)
	_aim_joint(foot, foot_basis)


## A whip: each joint chases the one before it, so a turn or a stop runs
## down its length; idle, it writhes slowly.
func _pose_tail(delta: float, moving: float, gallop: float, chew: float, air: float) -> void:
	var drive: float = -clampf(_soft["turn"], -5.0, 5.0) * 0.07
	for i in TAIL_JOINTS:
		var along := float(i) / TAIL_JOINTS
		var source := drive if i == 0 else _tail_swing[i - 1]
		_tail_swing[i] = lerpf(_tail_swing[i], source, 1.0 - exp(-delta * 14.0))
		var wave := sin(_time * lerpf(1.3, 9.0, moving) - i * 0.75) * lerpf(0.10, 0.075, moving) * (0.4 + along)
		var lash := chew * 0.10 * sin(_time * 5.0 - i * 0.6)
		# Held up off the floor as it runs, straight out as it springs.
		var lift := (0.055 if i < 5 else -0.03) * gallop + (0.10 if i < 4 else -0.01) * air
		var still := 1.0 - _death
		var droop := 0.0
		if _death > 0.0 and i < 4:
			droop = 0.06 * _death
		_joint("tail_%d" % i, Basis.from_euler(Vector3((lift + 0.02 * sin(_time * 2.1 - i * 0.5)) * still, (_tail_swing[i] + wave + lash) * still + droop * 1.6 * _death_side, 0.0)))


## Turns the head towards look_goal, within what a neck can do.
func _aim_look(delta: float) -> void:
	var wanted := Vector2.ZERO
	if look_goal != Vector3.INF and not dead:
		var local := global_transform.affine_inverse() * look_goal - Vector3(0.0, 0.42, -0.4)
		var yaw := atan2(-local.x, -local.z)
		if absf(yaw) < 2.2:
			wanted = Vector2(clampf(yaw, -0.9, 0.9), clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.5, 0.75))
	_look = _look.lerp(wanted, 1.0 - exp(-delta * 9.0))


func _parent_of(bone: String) -> String:
	return _skeleton.get_bone_name(_skeleton.get_bone_parent(_bones[bone]))


## A joint's place in the model at rest (rest poses are only offsets).
func _home(bone: String) -> Vector3:
	return _skeleton.get_bone_global_rest(_bones[bone]).origin


## Poses a joint in its parent's axes; `offset` is on top of its rest place.
func _joint(bone: String, basis: Basis, offset := Vector3.ZERO) -> void:
	var index: int = _bones[bone]
	var pose := Transform3D(basis, (_rest[bone] as Vector3) + offset)
	_skeleton.set_bone_pose(index, pose)
	var parent := _skeleton.get_bone_parent(index)
	_global[bone] = (_global[_skeleton.get_bone_name(parent)] as Transform3D) * pose if parent >= 0 else pose


## Poses a joint by the way it should face in the model's space.
func _aim_joint(bone: String, basis: Basis) -> void:
	var parent: Transform3D = _global[_parent_of(bone)]
	_joint(bone, parent.basis.inverse() * basis)

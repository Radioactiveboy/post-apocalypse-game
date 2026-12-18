class_name AtmosphereFx
extends RefCounted
## Shared bits for the ambient effect nodes: a soft round particle texture,
## billboard particle materials and fade-in/fade-out colour ramps. All for
## CPUParticles3D, which behaves the same in Forward+ and on the web.

## A white disc that fades to transparent at the rim.
static func soft_dot() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.4, Color(1, 1, 1, 0.55))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture


## A camera-facing material for particles that take their colour and alpha
## from the particle (so colour ramps work). `lit` makes them pick up the
## scene's lamps, which suits dust and steam; unlit suits glowing sparks.
static func particle_material(texture: Texture2D, lit := true) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if lit else BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_receive_shadows = true
	return material


## Fades a particle in, holds `color`, and fades it out over its life.
static func fade_ramp(color: Color, fade_in := 0.15, fade_out := 0.7) -> Gradient:
	var gradient := Gradient.new()
	var clear := Color(color, 0.0)
	gradient.set_color(0, clear)
	gradient.set_color(1, clear)
	gradient.add_point(fade_in, color)
	gradient.add_point(fade_out, color)
	return gradient


## A quad mesh for particles, with the given material.
static func quad(size: float, material: Material) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	mesh.material = material
	return mesh

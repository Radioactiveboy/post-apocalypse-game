class_name FoundryLadle
extends Node3D
## Number Two ladle: an iron bucket on chains that carries metal from the
## furnace to the moulds. The node is the pivot it tips on, half way up; the
## lip it pours over is toward local +X.

const RADIUS := 0.95
const TALL := 1.3
const LIP := Vector3(1.16, 0.66, 0.0)
## Tipped as far as it goes (radians).
const FULL_TILT := 1.16
## How high up the beam it hangs from is, from the floor.
const BEAM := 11.4
const FLOOR_Y := 0.65

## 0 (upright) to 1.
var tilt := 0.0:
	set(value):
		tilt = clampf(value, 0.0, 1.0)
		_pot.rotation.z = -tilt * FULL_TILT
## How full it is, 0 to 1.
var level := 0.0:
	set(value):
		level = clampf(value, 0.0, 1.0)
		_show_metal()
## How hot what's in it is, 0 to 1.
var heat := 1.0:
	set(value):
		heat = clampf(value, 0.0, 1.0)
		_show_metal()

## The height its chains go up to.
var beam := BEAM

## Off while it's sat in the cradle being skimmed, so you can see in: no
## bail or chains in the way, no fire off it and less glare.
var hooked := true:
	set(value):
		hooked = value
		_bail.visible = value
		_chains.visible = value
		_steam.visible = value
		_skin.set_shader_parameter("glare", 1.0 if value else 0.42)

var _pot: Node3D
var _bail: MeshInstance3D
var _metal: MeshInstance3D
var _skin: ShaderMaterial
var _glow: OmniLight3D
var _chains: Node3D
var _steam: CPUParticles3D


func _init() -> void:
	name = "Ladle"
	_pot = Node3D.new()
	_pot.name = "Pot"
	add_child(_pot)
	_build_pot()
	_build_hanger()


func _process(_delta: float) -> void:
	# The chains reach the beam wherever it's been carried.
	_chains.scale.y = maxf(beam - position.y - 1.9, 0.1)


## Where it pours from now, under this node's parent.
func lip() -> Vector3:
	return transform * (_pot.transform * LIP)


## How high the metal's surface is, from this node.
func surface_y() -> float:
	return -TALL / 2.0 + 0.16 + level * (TALL - 0.36)


func _show_metal() -> void:
	_metal.visible = level > 0.01
	_metal.position.y = surface_y()
	_skin.set_shader_parameter("heat", heat)
	_glow.visible = level > 0.01
	_glow.light_energy = 2.6 * heat
	_steam.emitting = level > 0.01


func _build_pot() -> void:
	var shell := MegablockKit.metal_panel(Color(0.34, 0.28, 0.24))
	var lining := MegablockKit.flat(Color(0.16, 0.1, 0.075), 0.95)
	var strap := MegablockKit.rusted_metal()
	var batch := MeshBatch.new()
	var foot := -TALL / 2.0
	var rim := TALL / 2.0
	FoundryKit.lathe(batch, shell, PackedVector2Array([Vector2(0.0, foot), Vector2(RADIUS * 0.72, foot), Vector2(RADIUS * 0.8, foot + 0.06), Vector2(RADIUS, rim), Vector2(RADIUS + 0.05, rim + 0.02), Vector2(RADIUS - 0.09, rim + 0.02)]))
	FoundryKit.lathe(batch, lining, PackedVector2Array([Vector2(RADIUS - 0.09, rim + 0.02), Vector2(RADIUS * 0.7, foot + 0.12), Vector2(0.0, foot + 0.12)]))
	for y: float in [-0.3, 0.12, 0.46]:
		FoundryKit.hoop(batch, strap, lerpf(RADIUS * 0.8, RADIUS, (y - foot) / TALL) + 0.02, 0.035, Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)))
	# The lip: a trough let into the rim.
	batch.box(shell, Vector3(0.34, 0.05, 0.54), Transform3D(Basis(Vector3.BACK, 0.2), Vector3(RADIUS + 0.07, rim - 0.05, 0.0)), false)
	for s: float in [-1.0, 1.0]:
		batch.box(shell, Vector3(0.34, 0.15, 0.05), Transform3D(Basis(Vector3.BACK, 0.2), Vector3(RADIUS + 0.07, rim, s * 0.26)), false)
		batch.rod(strap, 0.11, Vector3(0.0, 0.0, s * (RADIUS - 0.12)), Vector3(0.0, 0.0, s * (RADIUS + 0.22)), true)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.62, 0.36, 0.12)), Vector3(0.5, 0.42, 0.05), Transform3D(Basis.IDENTITY, Vector3(-0.38, 0.0, RADIUS - 0.13)), 0.02, false)
	batch.build(_pot, "Shell")
	_skin = FoundryKit.molten(1.0)
	var pool := MeshBatch.new()
	pool.cylinder(_skin, RADIUS * 0.89, 0.02, Transform3D.IDENTITY, true, false, 28)
	_metal = pool.build(_pot, "Metal", false)
	_glow = OmniLight3D.new()
	_glow.light_color = FoundryKit.HOT
	_glow.omni_range = 6.0
	_glow.position.y = rim + 0.7
	_pot.add_child(_glow)
	_steam = FoundryKit.flames(10, 0.7, Vector3.UP, 0.9)
	_steam.color = Color(1.0, 0.4, 0.12, 0.16)
	_steam.position.y = rim - 0.1
	_pot.add_child(_steam)
	var stencil := Label3D.new()
	stencil.text = "2"
	stencil.font = MenuStyle.font(900)
	stencil.font_size = 80
	stencil.pixel_size = 0.004
	stencil.modulate = Color(0.1, 0.07, 0.05)
	stencil.outline_size = 0
	stencil.position = Vector3(-0.38, 0.0, RADIUS - 0.1)
	_pot.add_child(stencil)


## The bail it swings in, and the chains up to the beam. These stay upright.
func _build_hanger() -> void:
	var iron := MegablockKit.metal_panel(Color(0.24, 0.23, 0.22))
	var batch := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.16, 1.5, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.62, s * (RADIUS + 0.17))), false)
	batch.box(iron, Vector3(0.22, 0.2, RADIUS * 2.0 + 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, 0.0)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(0.24, 0.1, RADIUS * 2.0 + 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, 0.0)), false)
	FoundryKit.hoop(batch, iron, 0.17, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 1.72, 0.0)), 14)
	_bail = batch.build(self, "Bail", false)
	_chains = Node3D.new()
	_chains.name = "Chains"
	_chains.position.y = 1.9
	add_child(_chains)
	var links := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		links.rod(iron, 0.03, Vector3(s * 0.06, 0.0, 0.0), Vector3(s * 0.06, 1.0, 0.0))
	links.build(_chains, "Links", false)

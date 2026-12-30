extends "res://tools/combat/fight_stage.gd"
## Hits people who are stood on an empty floor, one blow at a time, in front of a
## camera that doesn't move: to see how they take it and to measure it.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/combat/reaction_stage.gd
##
## prints how far each blow sends them, how far the foot they stand on slides
## while it does, and how a body that's been killed comes to lie. To film it,
## leave out --headless and add --write-movie hits.avi --fixed-fps 30.
## "only=flinches,staggers,floored,killed,kings" picks parts. "slow=2" plays it
## that many times slower.

## Somebody with his guard up who only stands there.
class Stooge:
	extends Thug

	func _rival_gone() -> bool:
		return false

	func _fight(_delta: float) -> Vector3:
		return Vector3.ZERO


class BigStooge:
	extends KingsSentry

	func _rival_gone() -> bool:
		return false

	func _fight(_delta: float) -> Vector3:
		return Vector3.ZERO


const HEAD := 1.62
const CHEST := 1.32
const BELLY := 1.02
const LEGS := 0.55
## Which way a blow goes, for somebody facing +X.
const FRONT := Vector3.LEFT
const BEHIND := Vector3.RIGHT
const FROM_LEFT := Vector3.BACK
const FROM_RIGHT := Vector3.FORWARD

## How many have been hit, so everybody comes out the same each time.
var _count := 0


func _run() -> void:
	seed(_seed)
	_build()
	_nobody.position = Vector3(500.0, 0.0, 0.0)
	_camera.global_position = Vector3(0.0, 1.5, 5.6)
	_camera.rotation.x = -0.13
	Engine.time_scale = 1.0 / _slow
	if _wants("flinches"):
		await _blow("Jab to the head", 6.0, FRONT, HEAD)
		await _blow("Jab to the chest", 6.0, FRONT, CHEST)
		await _blow("Punch to the belly", 8.0, FRONT, BELLY)
		await _blow("Kick to the leg", 8.0, FRONT, LEGS)
		await _blow("Hook to the side of the head", 9.0, FROM_LEFT, HEAD)
	if _wants("staggers"):
		await _blow("Hard punch", 14.0, FRONT, HEAD)
		await _blow("Pipe across the chest", 24.0, FRONT, CHEST)
		await _blow("From their left", 14.0, FROM_LEFT, CHEST)
		await _blow("From their right", 14.0, FROM_RIGHT, CHEST)
		await _blow("From behind", 14.0, BEHIND, CHEST)
	if _wants("kings"):
		await _blow("King: jab to the head", 6.0, FRONT, HEAD, "king")
		await _blow("King: hard punch", 14.0, FRONT, CHEST, "king")
		await _blow("King: pipe across the chest", 24.0, FRONT, CHEST, "king")
	if _wants("floored"):
		await _blow("Knocked down", 26.0, FRONT, HEAD, "floored")
		await _blow("Knocked down from the side", 26.0, FROM_LEFT, HEAD, "floored")
		await _blow("Knocked down from behind", 26.0, BEHIND, HEAD, "floored")
	if _wants("killed"):
		await _blow("Killed", 14.0, FRONT, HEAD, "killed")
		await _blow("Killed by a shotgun", 60.0, FRONT, CHEST, "killed")
		await _blow("Killed from their left", 14.0, FROM_LEFT, HEAD, "killed")
		await _blow("Killed from their right", 14.0, FROM_RIGHT, HEAD, "killed")
		await _blow("Killed from behind", 14.0, BEHIND, CHEST, "killed")
	quit()


## Hits somebody with `damage` going `way`, `height` up them. `how` is "",
## "king", "floored" (knocked down whatever the odds) or "killed".
func _blow(title: String, damage: float, way: Vector3, height: float, how := "") -> void:
	_label.text = title
	_count += 1
	seed(_seed + _count)
	var who: Thug
	if how != "king":
		who = Stooge.new()
		who.look = ThugLook.kitted(_count % 5)
	else:
		who = BigStooge.new()
		(who as BigStooge).armed = false
		who.look = KingsLook.guard(0, {"height": 1.05, "build": 1.2, "face": NpcCast.face_for({"seed": 6101, "age": 0.35})})
	who.position = Vector3(-way.x * 0.5, 0.0, 0.0)
	who.home = who.position
	who.lurk_facing = Vector3.RIGHT
	_enter(who)
	who.stats.health = damage * 0.5 if how == "killed" else 10000.0
	who.max_health = maxf(who.stats.health, 1.0)
	who.set("_armor_left", 0.0)
	who._model.snap_facing(Vector3.RIGHT)
	who._engaged = true
	who.state = Thug.State.FIGHT
	var reactions: Node = who.get("_reactions")
	if reactions:
		reactions.set("can_be_floored", false)
	var balls: Array[BoneAttachment3D] = []
	for side: String in ["l", "r"]:
		var ball := BoneAttachment3D.new()
		who._model.get_skeleton().add_child(ball)
		ball.bone_name = "ball_" + side
		balls.append(ball)
	await _ticks(int(24 * _slow))
	var from := who.global_position
	var at := from + Vector3.UP * height * who._model.scale.y - way * 0.12
	if how == "floored" and reactions:
		Reactions.landing = at
		who.state = Thug.State.STAGGER
		reactions.call("knock_down", damage, way)
		Reactions.landing = Vector3.INF
	else:
		Wounds.strike(who, damage, _nobody, way, "", at)
	var was: Array[Vector3] = []
	var slid := 0.0
	var count := 0
	var furthest := 0.0
	var reeling := 0
	var seconds := {"": 1.6, "king": 1.6, "floored": 5.2, "killed": 3.4}[how] as float
	for tick in int(seconds * 60.0):
		await physics_frame
		reeling = 18 if who.state == Thug.State.STAGGER else reeling - 1
		furthest = maxf(furthest, who.global_position.distance_to(from))
		var now: Array[Vector3] = [balls[0].global_position, balls[1].global_position]
		if not was.is_empty() and reeling > 0:
			var best := INF
			for k in 2:
				if now[k].y < LOW * 1.2:
					var step := now[k] - was[k]
					best = minf(best, Vector2(step.x, step.z).length())
			if best < INF:
				slid += best
				count += 1
		was = now
	var says := "%-30s goes %.2f m, the foot they stand on slides %.2f m" % [title, furthest, slid]
	if how == "killed" and reactions:
		var limp: LimpBody = reactions.get("_limp")
		says += "; lies %s, %s, hips %.2f m up, %s" % [who._model.current_action(), "still" if limp.is_still() else "NOT STILL",
			limp.where(LimpBody.PELVIS).y, "on the back" if limp.on_back() else "on the front"]
	elif how == "floored":
		says += "; " + ("STILL DOWN" if Reactions.is_floored(who) else "up again")
	print(says)
	who.queue_free()
	await _ticks(2)

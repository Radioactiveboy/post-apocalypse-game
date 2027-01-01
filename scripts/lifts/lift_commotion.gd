class_name LiftCommotion
extends Node3D
## The trouble in the lift hall: everyone who lives upstairs and can't get
## there, shouting at the lift office (LiftOffice) or the doors, and the PA
## telling them it's a technical matter. LiftLines has who they are and what
## they say.
##
## The first day it's packed. At curfew they give up and go; from the next
## morning it's only the ones who won't let it lie, and they keep the same
## hours as the shops. The two in the office never leave: they'd have to open
## the door (LiftOfficeDoor). That the first day's over is a flag (DAY_DONE), so it's saved
## with the rest; where people are isn't.
##
## Child of the level, in the north side's frame (LiftHall).

const DAY_DONE := "lifts_first_day_done"
## Set when there's a lift to take (the lift quest): nobody's left to shout.
const LIFT_RUNNING := "lift_running"
const NOTE_ID := "lift_rumour"
const NOTE_ACTION := "lift_note"
const GROUP := "lift_commotion"
## The way out of the hall, for going home by.
const MOUTH := Vector3(0.6, 0.0, 30.9)
## Nobody sees you come from further off than this, whatever's between.
const FAR_OFF := 26.0
## The shouting's only for somebody near enough to hear it (OverheardLines).
const EARSHOT := 15.0
## The middle of it all.
const HEART := Vector3(2.0, 0.0, 39.0)
## Seconds: between exchanges, between rounds of banging on the doors, and
## between announcements.
const EXCHANGE_GAP := Vector2(5.0, 11.0)
const BANG_GAP := Vector2(22.0, 40.0)
const PA_FIRST := 7.0
const PA_GAP := Vector2(150.0, 240.0)
const PA_WORDS: Array[String] = [
	"Attention, residents. Hab lifts one, two and three are out of service, due to a technical failure in the systems on Floor Four. Engineers have been informed.",
	"Notice. The hab lifts remain out of service. Floor Four is not responding. This is a technical matter. Residents are reminded that stairs exist.",
]

var _people: Array[Person] = []
## Everybody hangs off this, which isn't turned round as the hall is: people
## are turned in the world's space.
var _crowd: Node3D
var _town: Townsfolk
var _player: Node3D
var _clock: HiveClock
var _tannoy: Tannoy
var _murmur: AudioStreamPlayer3D
var _bag: Array[int] = []
var _check := 0.0
var _exchange_wait := 4.0
var _bang_wait := 14.0
var _pa_wait := PA_FIRST
var _talking := false
var _banging := false
var _film: Node


## Somebody in the crowd.
class Person:
	var id := ""
	var npc: Npc
	var spec := {}
	## "here", "coming", "going" or "gone".
	var state := "gone"
	var timer := 0.0
	var acting := false


## Where the PA's words come from, for the caption: wherever you're stood.
class Tannoy extends Node3D:
	func nameplate_info() -> Dictionary:
		return {"title": "Public address", "detail": "", "faction": "dagbore"}


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	NpcInterior.add(self, AABB(Vector3(-7.6, -0.5, 32.4), Vector3(14.5, 3.0, 11.2)), Vector3(MOUTH.x, 0.0, MOUTH.z - 0.2), Vector3(MOUTH.x, 0.0, 33.3))
	_crowd = Node3D.new()
	_crowd.name = "Crowd"
	_crowd.top_level = true
	add_child(_crowd)
	_tannoy = Tannoy.new()
	_tannoy.name = "Tannoy"
	add_child(_tannoy)
	_murmur = WorldSounds.emitter(self, -14.0, 1.6, 30.0)
	_murmur.name = "Murmur"
	_murmur.position = Vector3(4.5, 1.6, 38.0)
	var loop := (load("res://assets/audio/boozer/pub_murmur.ogg") as AudioStream).duplicate() as AudioStream
	(loop as AudioStreamOggVorbis).loop = true
	_murmur.stream = loop
	_staff(LiftLines.CLERK, LiftOffice.CLERK, Vector3(0.2, 0.0, 2.0), 2.1)
	_staff(LiftLines.SUPERINTENDENT, LiftOffice.HIDING, Vector3(0.5, 0.0, -2.6), 1.9)
	for spec in LiftLines.PEOPLE:
		if not (spec.get("spare", false) and OS.has_feature("web")):
			_add(spec)
	_begin.call_deferred()


func _begin() -> void:
	_player = get_tree().current_scene.get_node_or_null("Player") as Node3D
	_clock = HiveClock.find(get_tree())
	_town = get_parent().get_node_or_null("Townsfolk") as Townsfolk
	_film = get_tree().get_first_node_in_group("opening_film")
	var pa := get_tree().get_first_node_in_group(PaSystem.GROUP) as PaSystem
	if pa:
		pa.event_announced.connect(_on_announced)
	if _clock:
		_clock.curfew_changed.connect(_on_curfew)
		# A save from a later day, made before there was a flag for it.
		if _clock.curfew:
			DialogueState.set_flag(DAY_DONE)
	var office := get_tree().current_scene.find_child("LiftOffice", true, false) as LiftOffice
	if office:
		office.door.opened.connect(_on_let_in)
	for person in _people:
		if _wanted(person):
			_put(person, person.spec["post"])
	_hush_murmur()


# --- Who's here -----------------------------------------------------------------

func _npc(spec: Dictionary) -> Npc:
	var npc := Npc.new()
	npc.name = String(spec["id"]).to_pascal_case()
	npc.npc_id = spec["id"]
	if spec.has("seed"):
		var rng := RandomNumberGenerator.new()
		rng.seed = spec["seed"]
		npc.look = NpcCast.random_look(rng)
		npc.role = "Stranded resident"
		npc.display_name = npc.role
		npc.voice = {"pitch": rng.randf_range(95.0, 165.0), "vowels": "aeo", "rasp": rng.randf_range(0.1, 0.4), "rate": 1.2}
		return npc
	npc.display_name = spec["name"]
	npc.role = spec["role"]
	npc.dialogue_id = spec.get("dialogue", "")
	npc.faction = spec.get("faction", npc.faction)
	npc.idle = spec.get("idle", "")
	npc.voice = spec["voice"]
	var look: Dictionary = (spec["look"] as Dictionary).duplicate(true)
	look["face"] = NpcCast.face_for(spec["face"])
	npc.look = look
	return npc


func _add(spec: Dictionary) -> void:
	var person := Person.new()
	person.id = spec["id"]
	person.spec = spec
	person.npc = _npc(spec)
	person.npc.position = global_transform * (spec["post"] as Vector3)
	_crowd.add_child(person.npc)
	person.npc.arrived.connect(_on_arrived.bind(person))
	person.npc.blocked.connect(_on_blocked.bind(person))
	_people.append(person)
	_hide(person)


## Somebody in the office, `at` and facing `toward` in its space. They talk
## through the glass, so you needn't be as close.
func _staff(spec: Dictionary, at: Vector3, toward: Vector3, reach: float) -> void:
	var office := Transform3D(Basis(Vector3.UP, -PI / 2.0), LiftOffice.PLACE)
	var person := Person.new()
	person.id = spec["id"]
	person.spec = spec.duplicate()
	person.spec["post"] = office * (at + Vector3(0.0, 0.03, 0.0))
	person.spec["look_at"] = office * toward
	person.spec["staff"] = true
	person.npc = _npc(spec)
	person.npc.anchored = true
	person.npc.position = global_transform * (person.spec["post"] as Vector3)
	_crowd.add_child(person.npc)
	var zone := person.npc.get_node("TalkZone") as NpcTalkZone
	((zone.get_child(0) as CollisionShape3D).shape as SphereShape3D).radius = reach
	_people.append(person)


## Should they be here just now?
func _wanted(person: Person) -> bool:
	if person.spec.get("staff", false):
		return true
	if _clock and _clock.curfew:
		return false
	if DialogueState.has_flag(LIFT_RUNNING):
		return person.spec.get("lingers", false)
	return person.spec.get("stays", false) or not DialogueState.has_flag(DAY_DONE)


func _put(person: Person, at: Vector3) -> void:
	var npc := person.npc
	npc.process_mode = Node.PROCESS_MODE_INHERIT
	npc.global_position = global_transform * at + Vector3(0.0, 0.03 if not npc.anchored else 0.0, 0.0)
	npc.velocity = Vector3.ZERO
	npc.show()
	person.state = "here"
	person.timer = randf_range(0.0, 3.0)
	person.acting = false
	var toward := global_transform * (person.spec["look_at"] as Vector3) - npc.global_position
	toward.y = 0.0
	npc.model.snap_facing(toward.normalized())
	npc.face(npc.global_position + toward)


func _hide(person: Person) -> void:
	person.state = "gone"
	person.npc.stop()
	person.npc.stop_action()
	person.npc.hide()
	# Not at once: this can be in the middle of the Npc's own physics step.
	person.npc.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)


## Nobody would see somebody appear, or go, at `point` (the hall's space).
func _unseen(point: Vector3) -> bool:
	if _player == null:
		return true
	var at := global_transform * point
	if at.distance_to(_player.global_position) > FAR_OFF:
		return true
	var query := PhysicsRayQueryParameters3D.create(_player.global_position + Vector3.UP * 1.6, at + Vector3.UP * 1.2, 1)
	query.exclude = _everyone()
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Nobody here counts as being in the way of seeing anybody else.
func _everyone() -> Array[RID]:
	var bodies: Array[RID] = []
	for person in _people:
		bodies.append(person.npc.get_rid())
	if _player is CollisionObject3D:
		bodies.append((_player as CollisionObject3D).get_rid())
	return bodies


func _on_curfew(on: bool) -> void:
	if on:
		DialogueState.set_flag(DAY_DONE)


func _come_and_go(person: Person) -> void:
	var post: Vector3 = person.spec["post"]
	if _wanted(person):
		if person.state == "gone" and _unseen(post):
			_put(person, post)
			_hush_murmur()
		elif person.state == "coming" and _unseen(post) and _unseen(to_local(person.npc.global_position)):
			_put(person, post)
		elif person.state == "going":
			person.state = "coming"
			person.npc.walk_to(global_transform * post)
		return
	match person.state:
		"here", "coming":
			if person.npc.in_conversation:
				return
			person.npc.stop_action()
			person.acting = false
			person.state = "going"
			_hush_murmur()
			if _unseen(post):
				_hide(person)
			else:
				person.npc.walk_to(global_transform * MOUTH)
		"going":
			if _unseen(to_local(person.npc.global_position)):
				_hide(person)
			elif not person.npc.is_walking() and not person.npc.in_conversation:
				person.npc.walk_to(global_transform * MOUTH)


func _on_arrived(person: Person) -> void:
	if person.state == "going":
		_hide(person)
	elif person.state == "coming":
		person.state = "here"
		person.npc.face(global_transform * (person.spec["look_at"] as Vector3))


func _on_blocked(person: Person) -> void:
	# The next check sends them on again.
	person.npc.stop()


## The noise of it, for how many there are.
func _hush_murmur() -> void:
	var count := 0
	for person in _people:
		if person.state == "here" and not person.spec.get("staff", false):
			count += 1
	if count < 3:
		_murmur.stop()
		return
	_murmur.volume_db = linear_to_db(count / 11.0) - 12.0
	if not _murmur.playing:
		_murmur.play()


# --- What they do -----------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_check -= delta
	if _check <= 0.0:
		_check = 1.0
		for person in _people:
			_come_and_go(person)
	_run_pa(delta)
	if _player == null:
		return
	var near := (global_transform * HEART).distance_to(_player.global_position)
	if near > FAR_OFF * 1.5:
		return
	for person in _people:
		_act(person, delta)
	if near > EARSHOT or _someone_talking():
		return
	_exchange_wait -= delta
	if _exchange_wait <= 0.0 and not _talking and not _banging:
		_exchange()
	_bang_wait -= delta
	if _bang_wait <= 0.0 and not _banging and not _talking:
		_bang()


func _someone_talking() -> bool:
	for person in _people:
		if person.npc.in_conversation:
			return true
	return false


## On and off, each at their own thing.
func _act(person: Person, delta: float) -> void:
	var npc := person.npc
	if person.state != "here" or npc.in_conversation or npc.is_walking():
		person.acting = false
		return
	var hold: String = person.spec.get("hold", "")
	if hold != "":
		if not npc.is_acting(hold):
			npc.play_action(hold)
		return
	var acts: Array = person.spec["acts"]
	if acts.is_empty() or (_banging and person.id == "lift_brack"):
		return
	person.timer -= delta
	if person.timer > 0.0:
		return
	person.acting = not person.acting
	if person.acting:
		npc.play_action(acts.pick_random())
		person.timer = randf_range(3.5, 8.0)
	else:
		npc.stop_action()
		person.timer = randf_range(1.5, 5.0)


func _find(id: String) -> Person:
	for person in _people:
		if person.id == id and person.state == "here":
			return person
	return null


func _wait(seconds: float) -> void:
	# A tween of this node's: it stops with the level, and goes with it.
	var pause := create_tween()
	pause.tween_interval(maxf(seconds, 0.01))
	await pause.finished


func _say(person: Person, text: String) -> void:
	if person.state != "here" or person.npc.in_conversation:
		return
	person.npc.say(text, 3.5)
	if person.spec.get("hold", "") == "" and person.id != "lift_brack":
		person.npc.play_action("argue" if text == text.to_upper() or text.contains("!") else "talk")
		person.acting = true
		person.timer = 2.5
	if _town:
		_town.hold_barks()


## The next exchange everybody's here for, or else one of the crowd shouts.
func _exchange() -> void:
	_talking = true
	if randf() < 0.25:
		var loud := _people.filter(func(p: Person) -> bool: return p.state == "here" and p.spec.has("seed"))
		if not loud.is_empty():
			_say(loud.pick_random(), LiftLines.CRIES.pick_random())
			await _wait(1.5)
	else:
		for line: Array in _next_exchange():
			var person := _find(line[0])
			if person == null or _someone_talking() or _banging:
				break
			_say(person, line[1])
			await _wait(1.3 + String(line[1]).length() * 0.052)
	_talking = false
	_exchange_wait = randf_range(EXCHANGE_GAP.x, EXCHANGE_GAP.y)


func _next_exchange() -> Array:
	for attempt in LiftLines.EXCHANGES.size():
		if _bag.is_empty():
			for i in LiftLines.EXCHANGES.size():
				_bag.append(i)
			_bag.shuffle()
		var exchange: Array = LiftLines.EXCHANGES[_bag.pop_back()]
		if exchange.all(func(line: Array) -> bool: return _find(line[0]) != null):
			return exchange
	return []


## Brack knocks four on lift 2, and everybody waits to hear if anything
## comes back. Something does, about half the time.
func _bang() -> void:
	_bang_wait = randf_range(BANG_GAP.x, BANG_GAP.y)
	var brack := _find("lift_brack")
	if brack == null:
		return
	_banging = true
	brack.npc.play_action("interact")
	for k in 4:
		await _wait(0.42)
		_sound("res://assets/audio/combat/hit_sheet_%d.ogg" % (k % 6 + 1), Vector3(0.5, 1.5, 43.9), -3.0)
	await _wait(2.6)
	if randf() < 0.55:
		for k in 4:
			_sound("res://assets/audio/combat/hull_%d.ogg" % (k + 1), Vector3(0.0, 12.0, 46.0), -9.0)
			await _wait(0.62)
		await _wait(0.9)
		var line: Array = LiftLines.AFTER_KNOCK.pick_random()
		var person := _find(line[0])
		if person:
			_say(person, line[1])
			await _wait(2.5)
	_banging = false


func _sound(path: String, at: Vector3, volume_db: float) -> void:
	var emitter := WorldSounds.emitter(self, volume_db, 0.0, 34.0)
	emitter.position = at
	emitter.stream = load(path)
	emitter.finished.connect(emitter.queue_free)
	emitter.play()


## You've got into the office, and everybody saw.
func _on_let_in() -> void:
	if DialogueState.has_flag(LiftOfficeDoor.ENTERED_FLAG):
		return
	DialogueState.set_flag(LiftOfficeDoor.ENTERED_FLAG)
	while _talking or _banging:
		await _wait(0.5)
	_talking = true
	for line: Array in LiftLines.LET_IN:
		var person := _find(line[0])
		if person == null or _someone_talking():
			break
		_say(person, line[1])
		await _wait(2.2)
	_talking = false


# --- The PA ----------------------------------------------------------------------

## The announcement, a few seconds into the first day and every few minutes
## of it after. Later on the PA's own rotation mentions it enough.
func _run_pa(delta: float) -> void:
	if DialogueState.has_flag(DAY_DONE) or DialogueState.has_flag(LIFT_RUNNING) or _still_filming():
		return
	_pa_wait -= delta
	if _pa_wait > 0.0:
		return
	var pa := get_tree().get_first_node_in_group(PaSystem.GROUP) as PaSystem
	if pa == null or pa.is_busy():
		_pa_wait = 5.0
		return
	pa.queue_event("lifts")
	_pa_wait = randf_range(PA_GAP.x, PA_GAP.y)


## The opening film's running, when there is one.
func _still_filming() -> bool:
	return is_instance_valid(_film) and not _film.is_queued_for_deletion() and not bool(_film.get("over"))


func _on_announced(event: String, take: int) -> void:
	if event != "lifts" or _player == null or not is_visible_in_tree():
		return
	_tannoy.global_position = _player.global_position
	# After the chime.
	await _wait(2.2)
	OverheardLines.hear(_tannoy, PA_WORDS[take - 1], 8.0)
	await _wait(7.0)
	if (global_transform * HEART).distance_to(_player.global_position) > FAR_OFF * 1.5 or _people.all(func(p: Person) -> bool: return p.state != "here" or p.spec.get("staff", false)):
		return
	_sound("res://assets/audio/events/crowd_boo.ogg", Vector3(5.5, 1.6, 37.5), -4.0)
	var loud := _people.filter(func(p: Person) -> bool: return p.state == "here" and p.spec.get("hold", "") == "" and not p.spec.get("staff", false))
	if not loud.is_empty():
		_say(loud.pick_random(), LiftLines.AFTER_PA.pick_random())


# --- What you've heard --------------------------------------------------------------

func dialogue_action(action: String, player: Node) -> String:
	if action == NOTE_ACTION:
		note(player)
	return ""


## Writes up, or adds to, what people are saying about Floor Four.
func note(player: Node) -> void:
	var text := LiftLines.journal_text()
	var journal := player.get("journal") as Journal
	if journal and text != "":
		journal.write(NOTE_ID, "Leads", "What happened on Floor 4?", text, "Hab lift hall, north side")

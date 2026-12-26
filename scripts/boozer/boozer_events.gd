class_name BoozerEvents
extends Node
## What happens in the Baseline Boozer while you're in it. Every so often
## (GAP), when the player isn't in the middle of talking or trading, one of
## EVENTS happens, never the same one twice running:
##   round      Goro rings the bell: a draft on the house for everyone
##   power      the lights go out for a bit
##   darts      Vosk and Jun's scoring dispute comes to blows
##   trouble    Goda comes in and squares up to you (BoozerBrawler)
##   song       the room gets up a song
##   fence      Nix comes in with a coat full of things to sell
##   collector  the Kings call for Goro's protection money
##   rat        something runs across the floor
## In between, people mutter to themselves and play darts.

const EVENTS := {"round": 1.0, "power": 1.0, "darts": 1.2, "trouble": 1.2, "song": 0.9, "fence": 1.0, "collector": 0.8, "rat": 1.0}
const FIRST := Vector2(18.0, 30.0)
const GAP := Vector2(35.0, 65.0)
const REMARK_GAP := Vector2(7.0, 15.0)
const DART_GAP := Vector2(3.5, 6.5)
## How long Nix hangs about, and Goda waits for an answer.
const FENCE_STAY := 50.0
const PATIENCE := 14.0
const DOOR := Vector3(BaselineBoozer.DOOR_X, 0.05, -0.75)
const SONG := ["The Prince lives high where the air is clean,", "And the rain comes down to me, boys,", "It's been through the pipes and the cooling machines,", "So we drink it down as sake!"]

const NIX := {
	"id": "boozer_nix", "name": "Nix", "role": "Man in a coat", "dialogue": "boozer_fence", "idle": "Idle_Check_Watch",
	"examine": "The coat clinks when he breathes. He's standing so as to be able to see both the door and your pockets.",
	"face": {"seed": 7717, "race": "caucasian", "age": 0.32},
	"look": {"outfit": ["male_casualsuit01", "shoes02"], "top": Color(0.4, 0.38, 0.3), "hat": Color(0.3, 0.28, 0.24), "hair": Color(0.4, 0.35, 0.3), "height": 0.97, "build": 0.94, "gear": [["scarf", Color(0.22, 0.3, 0.22)]]},
	"voice": {"pitch": 140.0, "vowels": "eia", "rasp": 0.2, "rate": 1.4},
}
const COLLECTOR := {
	"id": "boozer_collector", "name": "Rusk", "role": "Kings' collector", "dialogue": "boozer_collector", "idle": "Idle_Tough", "faction": "kronos_kings",
	"examine": "A Kronos King with a ledger. The ledger looks tiny in his hand. He's licking a pencil.",
	"face": {"seed": 7820, "race": "caucasian", "age": 0.42, "skin": "face_tattoos"},
	"look": {"outfit": ["sweatshirt", "joggers", "trainers"], "prints": {"sweatshirt": "stripes", "joggers": "stripes"}, "top": Color(0.6, 0.09, 0.075), "legs": Color(0.6, 0.09, 0.075), "hair": Color(0.3, 0.28, 0.26), "bald": true, "height": 1.1, "build": 1.3, "gear": [["headband", Color(1.0, 0.96, 0.88)]]},
	"voice": {"pitch": 84.0, "vowels": "aou", "rasp": 0.5, "rate": 0.85},
}

var pub: BaselineBoozer
## The event going on, or "".
var current := ""

var _next := 0.0
var _last := ""
var _remark_in := 5.0
var _dart_in := 3.0
var _dart_turn := 0
var _stuck: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var _trouble: BoozerBrawler
## What the player said to Goda: "", or an answer_trouble() answer.
var _answer := ""


func _ready() -> void:
	_rng.randomize()
	_next = _rng.randf_range(FIRST.x, FIRST.y)
	_greet()


func _greet() -> void:
	await pub.wait(2.2)
	if pub.from_toilets:
		return
	var late := HiveClock.is_curfew(get_tree())
	pub.landlord.say((BoozerLines.CHAT["lock_in" if late else "greet"] as Array).pick_random())


func _process(delta: float) -> void:
	if _busy():
		return
	_remark_in -= delta
	if _remark_in <= 0.0 and current == "":
		_remark_in = _rng.randf_range(REMARK_GAP.x, REMARK_GAP.y)
		var speaker: BoozerPatron = ([pub.landlord] + pub.patrons).pick_random()
		speaker.remark()
	if current != "darts" and current != "power":
		_dart_in -= delta
		if _dart_in <= 0.0:
			_dart_in = _rng.randf_range(DART_GAP.x, DART_GAP.y)
			_throw_dart()
	if current == "":
		_next -= delta
		if _next <= 0.0:
			run(_pick())


## The player's talking, trading or reading: nothing should start.
func _busy() -> bool:
	var player := pub.player()
	return player == null or player.get("input_locked")


func _pick() -> String:
	var total := 0.0
	for event: String in EVENTS:
		if event != _last:
			total += EVENTS[event]
	var roll := _rng.randf() * total
	for event: String in EVENTS:
		if event == _last:
			continue
		roll -= EVENTS[event]
		if roll <= 0.0:
			return event
	return "rat"


## Makes an event happen now, start to finish.
func run(event: String) -> void:
	if current != "":
		return
	current = event
	_last = event
	match event:
		"round":
			await _round()
		"power":
			await _power_cut()
		"darts":
			await _darts_brawl()
		"trouble":
			await _trouble_comes()
		"song":
			await _song()
		"fence":
			await _fence()
		"collector":
			await _collector()
		"rat":
			await _rat()
	current = ""
	_next = _rng.randf_range(GAP.x, GAP.y)


func _raise_glasses(seconds := 2.0) -> void:
	for someone in pub.patrons:
		if not someone.in_conversation:
			someone.raise_glass(seconds + _rng.randf_range(-0.3, 0.3))


# --- The quiet ones -----------------------------------------------------------------

func _round() -> void:
	BoozerKit.sound(pub, "bar_bell", Vector3(-1.3, 2.0, -9.7), 2.0, false, 30.0)
	pub.landlord.say(["Depot 7 lost! Drinks on the house!", "It must be somebody's birthday! On the house!", "The Union finally paid! One each, on me! Kanpai!"].pick_random(), 4.0)
	await pub.wait(1.4)
	BoozerKit.sound(pub, "cheer", Vector3(1.0, 1.6, -4.5), 0.0, false, 30.0)
	_raise_glasses(2.4)
	var stats: SurvivalStats = pub.player().get("stats")
	if pub.waiting() < BaselineBoozer.MAX_SERVED and not DialogueState.has_flag(BaselineBoozer.FLAG_CUT_OFF) and stats and not stats.dead:
		await pub.pour("draft")
		_tell("There's a draft on the bar with your name on it")
	await pub.wait(3.0)


func _power_cut() -> void:
	var was_playing := pub.jukebox.playing
	BoozerKit.sound(pub, "power_down", Vector3(0.0, 2.5, -5.0), 0.0, false, 30.0)
	for flick in 3:
		_power(false)
		await pub.wait(0.06 + flick * 0.03)
		_power(flick < 2)
		await pub.wait(0.1)
	pub.jukebox.stop()
	await pub.wait(1.2)
	pub.landlord.say("Nobody move. Hands on your own drinks.")
	await pub.wait(2.6)
	pub.patron("boozer_clerk").say("Is it them? Is it Wesland?")
	await pub.wait(2.4)
	pub.patron("boozer_odd").say("WHO TURNED IT UP?")
	await pub.wait(2.6)
	BoozerKit.sound(pub, "power_up", Vector3(0.0, 2.5, -5.0), 0.0, false, 30.0)
	_power(true)
	if was_playing:
		pub.jukebox.play()
	await pub.wait(1.0)
	pub.landlord.say(["And who's moved the till? Put it back.", "There. I did pay that bill. Eventually."].pick_random())
	await pub.wait(2.0)


func _power(on: bool) -> void:
	# Not while the whole block's out (PowerCut).
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	var dark := atmosphere != null and atmosphere.outage > 0.0
	for lamp in pub.powered:
		if is_instance_valid(lamp):
			lamp.visible = on and not dark


func _song() -> void:
	var singers: Array[BoozerPatron] = [pub.patron("boozer_tamaki"), pub.patron("boozer_dorn"), pub.patron("boozer_odd"), pub.patron("boozer_kenta")]
	for i in SONG.size():
		singers[i].say(SONG[i], 3.2)
		if i == SONG.size() - 1:
			singers[0].say(SONG[i], 3.2)
			singers[1].say(SONG[i], 3.2)
		else:
			singers[i].raise_glass(1.4)
		await pub.wait(2.7)
	BoozerKit.sound(pub, "cheer", Vector3(3.0, 1.6, -4.0), 0.0, false, 30.0)
	_raise_glasses(1.6)
	await pub.wait(3.0)
	pub.landlord.say("Every night. Every single night.")
	await pub.wait(1.5)


func _rat() -> void:
	var rat := Node3D.new()
	rat.name = "Rat"
	pub.add_child(rat)
	GrimeKit.model(rat, "street_rat", Vector3.ZERO, 0.0, 2.2, false)
	var path: Array[Vector3] = [Vector3(-5.6, 0.0, -9.3), Vector3(-2.4, 0.0, -6.0), Vector3(0.6, 0.0, -5.2), Vector3(2.6, 0.0, -3.4), Vector3(2.9, 0.0, -0.3)]
	rat.position = path[0]
	var run := rat.create_tween()
	for i in range(1, path.size()):
		var way := path[i] - path[i - 1]
		run.tween_property(rat, "rotation:y", atan2(way.x, way.z), 0.06)
		run.tween_property(rat, "position", path[i], way.length() / 3.6)
		if i == 2:
			run.tween_interval(0.7)
	run.tween_callback(rat.queue_free)
	await pub.wait(0.9)
	pub.patron("boozer_jun").say("RAT!")
	await pub.wait(1.3)
	pub.landlord.say(["That's not a rat, that's the special.", "Leave it. It drinks less than you do.", "Kitchen's closed!"].pick_random())
	await pub.wait(2.2)


# --- Darts ------------------------------------------------------------------------------

func _players() -> Array[BoozerPatron]:
	return [pub.patron("boozer_vosk"), pub.patron("boozer_jun")]


func _throw_dart() -> void:
	var thrower := _players()[(_dart_turn / 3) % 2]
	_dart_turn += 1
	if thrower.in_conversation:
		return
	if _dart_turn % 3 == 1:
		for old in _stuck:
			if is_instance_valid(old):
				old.queue_free()
		_stuck.clear()
	thrower.play_action("interact")
	await pub.wait(0.35)
	var dart := Node3D.new()
	dart.name = "Dart"
	pub.add_child(dart)
	var batch := MeshBatch.new()
	batch.rod(BoozerKit.brass(), 0.004, Vector3(0.0, 0.0, 0.0), Vector3(0.07, 0.0, 0.0))
	for k in 2:
		batch.box(MegablockKit.flat(Color(0.6, 0.12, 0.08) if thrower.npc_id == "boozer_vosk" else Color(0.1, 0.3, 0.5), 0.8), Vector3(0.04, 0.002, 0.036), Transform3D(Basis(Vector3.RIGHT, k * PI / 2.0), Vector3(0.09, 0.0, 0.0)), false)
	batch.build(dart, "Mesh", false)
	var from := thrower.position + Vector3(-0.35, 1.6, 0.0)
	var angle := _rng.randf() * TAU
	var out := absf(_rng.randfn(0.0, 0.09))
	var to := BaselineBoozer.DART_BOARD + Vector3(0.01, sin(angle) * out, cos(angle) * out)
	dart.position = from
	var flight := dart.create_tween()
	flight.tween_property(dart, "position", to, 0.22)
	_stuck.append(dart)
	await pub.wait(0.22)
	BoozerKit.sound(pub, "dart_%d" % _rng.randi_range(1, 3), to, -3.0)


func _darts_brawl() -> void:
	var pair := _players()
	if pair[0].in_conversation or pair[1].in_conversation:
		return
	pair[0].say("That was on the line and you KNOW it was on the line.")
	await pub.wait(2.6)
	pair[1].say("I'll put YOU on the line.")
	await pub.wait(2.0)
	pair[0].face(pair[1].global_position)
	pair[1].face(pair[0].global_position)
	for player in pair:
		player.model.enable_guard()
		player.model.fighting = true
	await pub.wait(0.7)
	for blow in 6:
		var hitter := pair[blow % 2] if _rng.randf() < 0.8 else pair[(blow + 1) % 2]
		var other := pair[1] if hitter == pair[0] else pair[0]
		await pub.wait(Spar.swing(hitter.model, other.model))
		other.play_action("hit")
		other.mutter(2)
		if blow == 2:
			BoozerKit.sound(pub, "glass_smash", Vector3(-3.2, 0.2, -5.6), 0.0, false, 25.0)
			pub.patron("boozer_dorn").say("Five Kin on the little one!")
		await pub.wait(0.65)
	pub.landlord.say("ENOUGH! Outside, or I fetch the iron bar!", 4.0)
	await pub.wait(1.6)
	for player in pair:
		player.model.fighting = false
	pair[0].settle_gently()
	pair[1].settle_gently()
	await pub.wait(1.2)
	pair[1].say("...good fight.")
	await pub.wait(1.8)
	pair[0].say("Good fight. Your throw.")
	await pub.wait(1.5)


# --- People who come in -------------------------------------------------------------------

## Somebody comes through the door.
func _come_in(spec: Dictionary) -> BoozerPatron:
	var details := spec.duplicate()
	details["at"] = DOOR
	details["look_at"] = DOOR + Vector3(0.0, 1.0, -5.0)
	var npc := pub.person(details, true)
	return npc


## Walks somebody to a spot and waits till they're there (or have given up).
func _walk(npc: Npc, to: Vector3) -> void:
	npc.walk_to(pub.to_global(to))
	for tick in 60:
		await pub.wait(0.25)
		if not is_instance_valid(npc) or not npc.is_walking():
			return


## Out of the door and gone.
func _leave(npc: Npc) -> void:
	if not is_instance_valid(npc):
		return
	while npc.in_conversation or _busy():
		await pub.wait(0.5)
	await _walk(npc, DOOR)
	if is_instance_valid(npc):
		npc.queue_free()


func _fence() -> void:
	var nix := _come_in(NIX)
	await _walk(nix, Vector3(-4.4, 0.0, -2.4))
	nix.home_look = Vector3(-1.0, 1.0, -2.5)
	nix.face(pub.to_global(nix.home_look))
	nix.say("Psst. Anybody need anything? Anything at all?")
	var left := FENCE_STAY
	while left > 0.0 or _busy():
		await pub.wait(1.0)
		left -= 1.0
		if roundi(left) == 25 and not nix.in_conversation:
			nix.say("Last chance. The coat's getting heavy.")
	nix.say("Never here.")
	await _leave(nix)


func _collector() -> void:
	var rusk := _come_in(COLLECTOR)
	pub.patron("boozer_clerk").say("Oh no.")
	await _walk(rusk, Vector3(1.2, 0.0, -6.15))
	while rusk.in_conversation:
		await pub.wait(0.5)
	rusk.face(pub.landlord.global_position)
	await pub.wait(0.6)
	rusk.say("End of the week, Goro.")
	await pub.wait(3.2)
	pub.landlord.say("It's the middle of the week, Rusk.")
	await pub.wait(3.2)
	rusk.say("It's the end of MY week.")
	await pub.wait(2.8)
	pub.landlord.play_action("interact")
	BoozerKit.sound(pub, "glass_clink_3", Vector3(1.2, 1.1, -7.2))
	pub.landlord.say("There. Count it outside. You move your lips.")
	await pub.wait(3.6)
	rusk.say("Pleasure.")
	await _leave(rusk)
	await pub.wait(0.8)
	pub.landlord.say("One of these days. Not today. One of them.")
	await pub.wait(2.0)


# --- Trouble -------------------------------------------------------------------------------

## Called for his conversation's choices. Returns the node to go to instead,
## or "".
func answer_trouble(answer: String) -> String:
	_answer = answer
	match answer:
		"drink":
			BoozerKit.sound(pub, "pour", Vector3(1.0, 1.2, -7.6), -4.0)
		"sorry", "home":
			# Being reasonable with him works about half the time.
			if _rng.randf() < 0.45:
				_answer = "fight"
				return answer + "_bad"
	return ""


func _trouble_comes() -> void:
	_answer = ""
	_trouble = BoozerBrawler.new()
	_trouble.name = "Goda"
	_trouble.position = DOOR
	pub.add_child(_trouble)
	_trouble.dialogue_id = "boozer_trouble"
	_trouble.say("Good EVENING! Who wants it?", 3.0)
	pub.landlord.say("Not tonight, Goda. Please.")
	var player := pub.player()
	# Heads for wherever you are, and stops in front of you.
	for tick in 48:
		if not _still_here() or _trouble.is_fighting() or _flat(_trouble, player) < 1.5:
			break
		if tick % 3 == 0:
			_trouble.stagger_to(player.global_position)
		await pub.wait(0.25)
	if _still_here() and not _trouble.is_fighting():
		_trouble.stagger_to(_trouble.global_position)
		_trouble.face(player.global_position)
		_trouble.say("You. Yes, you. You're in my spot.")
	var patience := PATIENCE
	while _still_here() and patience > 0.0 and _answer == "" and not _trouble.is_fighting():
		await pub.wait(0.25)
		if not _trouble_talking():
			patience -= 0.25
			_trouble.face(player.global_position)
	# Let the conversation finish before anything flies.
	while _still_here() and _trouble_talking():
		await pub.wait(0.2)
	if not _still_here():
		return
	if _answer == "" and not _trouble.is_fighting() and not _trouble.is_beaten():
		_answer = "fight" if _rng.randf() < 0.5 else "bored"
	match _answer:
		"fight":
			_trouble.start_fight(player)
		"bored":
			_trouble.say("Not even worth it. Look at you. All of you.")
		"drink":
			_trouble.say("This one's all right! THIS one's all right!")
			await pub.wait(2.0)
	if _trouble.is_fighting():
		await _fight_it_out(player)
	if _still_here():
		_trouble.dialogue_id = ""
		_trouble.stagger_to(pub.to_global(DOOR))
		for tick in 80:
			await pub.wait(0.25)
			if not _still_here() or _flat_to(_trouble, pub.to_global(DOOR)) < 0.9:
				break
		if _still_here():
			_trouble.queue_free()


func _fight_it_out(player: Node3D) -> void:
	await pub.wait(1.0)
	pub.patron("boozer_dorn").say("FIGHT!")
	pub.patron("boozer_odd").say("WHERE?")
	await pub.wait(1.5)
	pub.landlord.say("Mind the lanterns!")
	var won := false
	while _still_here() and _trouble.is_fighting():
		await pub.wait(0.25)
	won = is_instance_valid(_trouble) and (_trouble.is_beaten() or _trouble.stats.dead)
	if not won:
		return
	BoozerKit.sound(pub, "cheer", Vector3(2.0, 1.6, -4.0), 0.0, false, 30.0)
	_raise_glasses()
	await pub.wait(1.8)
	if _trouble.stats.dead:
		pub.landlord.say("...You've killed him. On my FLOOR.")
	else:
		pub.landlord.say("Out, Goda! And you: one on the house. Don't make it a habit.")
		var stats: SurvivalStats = player.get("stats")
		if stats and not stats.dead and pub.waiting() < BaselineBoozer.MAX_SERVED:
			pub.pour("draft")


## In the room, on his feet.
func _still_here() -> bool:
	return is_instance_valid(_trouble) and not _trouble.is_queued_for_deletion() and not _trouble.stats.dead


func _trouble_talking() -> bool:
	return _trouble.in_conversation or _busy()


func _flat(a: Node3D, b: Node3D) -> float:
	return _flat_to(a, b.global_position)


func _flat_to(a: Node3D, point: Vector3) -> float:
	return Vector2(a.global_position.x - point.x, a.global_position.z - point.z).length()


func _tell(text: String) -> void:
	var player := pub.player()
	if player and player.has_signal("message"):
		player.emit_signal("message", text)

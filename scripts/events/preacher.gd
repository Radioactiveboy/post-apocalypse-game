extends AtriumEvent
## Malk preaches the Emperor's word to whoever's passing, and whoever's
## passing stops. Give, ask, kneel or argue. In the end the PA reminds
## everybody what the block's rules say about gatherings, and that's that.

const CROWD := 7
const REPLY_CHANCE := 0.6

var _spot := Vector3.INF
var _malk: Npc


func can_start() -> bool:
	_spot = stage(3.2)
	return _spot != Vector3.INF and town.onlookers(_spot, 3).size() == 3


func on_action(action: String) -> String:
	match action:
		"donate":
			sound(CLINK, _malk.global_position + Vector3.UP, -4.0)
			deed("Gave to a street preacher", 2)
		"kneel":
			deed("Prayed with a street preacher", 1)
		"heckle":
			react("crowd_gasp", _spot, 0.4)
			deed("Heckled a holy man", -1)
	return ""


func run() -> void:
	_malk = spawn(EventLines.PREACHER, entrance(_spot))
	await walk(_malk, _spot)
	if not alive(_malk):
		return
	_malk.face(player.global_position)
	gather(_spot, 3.2, CROWD)
	for part: String in EventLines.LINES["sermon"]:
		await line(_malk, part, 2.4 + part.length() * 0.05)
		if not alive(_malk):
			return
		_malk.play_action("interact")
		# Round he goes, so everybody gets some.
		_malk.face(_spot + Vector3(sin(randf() * TAU), 0.0, cos(randf() * TAU)) * 3.0)
		if _rng.randf() < REPLY_CHANCE:
			heckle(EventLines.LINES["sermon_crowd"])
			await wait(1.8)
	while _malk.in_conversation:
		await wait(0.3)
	PaSystem.announce_event(get_tree(), "gathering")
	await wait(8.0)
	await line(_malk, "The box speaks! It speaks because it is AFRAID!", 2.5)
	heckle(["That's us told.", "I was leaving anyway.", "Same time tomorrow, then."])
	dismiss_crowd()
	await wait(2.0)
	await line(_malk, "I'll be back! HE'll be back! We're BOTH coming back!", 1.0)
	leave(_malk)

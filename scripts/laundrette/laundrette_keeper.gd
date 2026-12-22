class_name LaundretteKeeper
extends Occupant
## Fenn, who runs the laundrette (Laundrette) and owes the Kronos Kings
## three weeks. Behind his armoured glass he'll talk all day (dialogue
## "launderer") and laugh at threats; you can't start a fight through it.
## Pick his booth door and he comes out swinging like the docker in 1-03
## (Occupant's "fight" temper), but he's no fighter: knock him down to
## YIELD_AT and he gives up, cowers in the corner and hands over the Kings'
## money (the "kings_dues" item), moving KingsCutQuest on. He stays beaten
## for the session.

## Gives up at this much health or less.
const YIELD_AT := 22.0
const HAND_OVER_TIME := 1.4

var booth_door: BoothDoor

var _beaten := false


func setup(occupant_kind: String, unit: String) -> void:
	super.setup(occupant_kind, unit)
	dialogue_id = "launderer"


func is_beaten() -> bool:
	return _beaten


## Leaving and coming back: he's still in his corner.
func already_beaten() -> void:
	_beaten = true
	dialogue_id = "launderer_beaten"
	mood = Mood.COWER
	_chatter_in = 3.0
	remove_from_group(GameMusic.ENEMY_GROUP)


func start_fight(foe: Node3D) -> void:
	if _beaten:
		_say("near", 2.0)
		return
	if booth_door and not booth_door.is_open():
		# Through the glass? He just grins at you.
		_say("glass", 3.0)
		return
	super.start_fight(foe)


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if _beaten:
		_say("near", 1.5)
		model.play_action("hit")
		return
	if mood != Mood.DOWN and stats.health - damage <= YIELD_AT:
		stats.health = maxf(stats.health - damage, 1.0)
		CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
		health_changed.emit(stats.health, max_health)
		_give_up(attacker)
		return
	super.take_hit(damage, attacker, direction)


## Enough: back into the corner, hands up, and the money handed over.
func _give_up(winner: Node3D) -> void:
	_beaten = true
	Laundrette.state["beaten"] = true
	Apartments.state_of(unit_id)["occupant"] = "beaten"
	_fists.cancel()
	_combo_in = -1.0
	_set_engaged(false)
	remove_from_group(GameMusic.ENEMY_GROUP)
	model.play_action("hit")
	mood = Mood.COWER
	_chatter_in = 4.0
	dialogue_id = "launderer_beaten"
	_say("yield", 3.5)
	pay_up(winner)


## Hands over the Kings' money, in a moment.
func pay_up(winner: Node3D) -> void:
	get_tree().create_timer(HAND_OVER_TIME).timeout.connect(_hand_over.bind(winner))


func _hand_over(winner: Node3D) -> void:
	if Laundrette.state.get("paid", false) or not is_instance_valid(winner):
		return
	Laundrette.state["paid"] = true
	var cash_box := get_parent().get_node_or_null("CashBox")
	if cash_box:
		cash_box.queue_free()
	var inventory: Inventory = winner.get("inventory")
	var given := inventory.add("kings_dues", 1) if inventory else 0
	if given == 0:
		# No room: he shoves it across the floor instead.
		var pickup := Pickup.new()
		pickup.item_id = "kings_dues"
		pickup.amount = 1
		get_parent().add_child(pickup)
		pickup.global_position = global_position + _to_foe().normalized() * 0.8 + Vector3.UP * 0.05
	if winner.has_signal("message"):
		winner.emit_signal("message", "Fenn hands over the laundrette takings" if given > 0 else "Fenn shoves the cash box across the floor at you")
	DialogueState.set_flag("fenn_paid_up")
	# Even if Brask never asked, he'll take it.
	DialogueState.set_flag("kings_job_taken")
	var quests: QuestLog = winner.get("quests")
	if quests:
		quests.set_stage(KingsCutQuest.QUEST, "return")

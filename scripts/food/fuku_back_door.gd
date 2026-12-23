class_name FukuBackDoor
extends BoothDoor
## The kitchen door of Fuku-Man (FukuBuns), on the service corridor. By day
## there's a cook the other side of it, so there's no picking it. Through
## curfew it can be picked (DoorMenu): there's no alarm, only Tetsu, asleep on
## the floor (KitchenHand).
##
## Once it's been forced it gets a better lock. If Tetsu's dead it gets
## planks, for good.
##
## Its lock is kept in Apartments.state under UNIT, so it's saved with the
## flats' doors: "relocked" with the better lock, "boarded" after that.

const UNIT := "food_back"
const LOCK := 2
const BETTER_LOCK := 3
const DAY_KNOCKS: Array[String] = ["\"Front! The buns are at the FRONT!\"", "\"If that's the flour, you're late. If it isn't, go round.\"", "\"Tetsu! Door! ...Tetsu says go round the front.\""]
const NIGHT_KNOCKS: Array[String] = ["The snoring stops. You hold your breath. It starts again.", "\"...closed... no more buns...\" Then snoring."]
const EMPTY_KNOCKS: Array[String] = ["Nobody. A tap drips."]
const DAY_EXAMINE := "A steel door gone sticky with years of cooking. Steam curls out of the gap at the bottom, and somebody the other side is shouting about dough. They'd notice a pick."
const NIGHT_EXAMINE := "A steel door gone sticky with years of cooking. The lock's nothing much. From inside comes a long, slow, sawing noise. It stops. It starts again. Somebody's asleep in there."
const EMPTY_EXAMINE := "A steel door gone sticky with years of cooking. It's very quiet in there now."
const RELOCKED := " The lock is brand new, and looks expensive."
const BOARDED_EXAMINE := "Planks, corner to corner, and more nails than it needed. Someone's left a paper cup of tea on the floor in front of it. It's gone cold."

## True while the shop's open.
var attended := true
## True while there's somebody asleep inside.
var guarded := true


func _ready() -> void:
	unit_id = UNIT
	super._ready()
	if is_sealed():
		_add_planks()
	elif _state().get("open", false):
		open(false)


func unit() -> Dictionary:
	var knocks := DAY_KNOCKS if attended else (NIGHT_KNOCKS if guarded else EMPTY_KNOCKS)
	return {
		"id": UNIT, "x": 0.0, "name": "", "lock": 0 if is_sealed() else (BETTER_LOCK if _state().get("relocked", false) else LOCK),
		"examine": _examine(), "knock": knocks, "after": knocks,
		"occupant": "", "room": {}, "stashes": {},
	}


func _examine() -> String:
	if is_sealed():
		return BOARDED_EXAMINE
	var text := DAY_EXAMINE if attended else (NIGHT_EXAMINE if guarded else EMPTY_EXAMINE)
	return text + (RELOCKED if _state().get("relocked", false) else "")


func title() -> String:
	return "Fuku-Man, kitchen door"


func is_sealed() -> bool:
	return _state().get("boarded", false)


func pick_blocked() -> String:
	return "they'd hear you" if attended else ""


func open(animate: bool) -> void:
	Apartments.state_of(UNIT)["open"] = true
	super.open(animate)


## Takes the slab right out of the way, or hangs it again, without opening
## the lock (for KitchenHand to bake navigation through the doorway).
func lift_out(out: bool) -> void:
	_hinge.position.y = 20.0 if out else 0.0


## Morning: shut and locked again, with a better lock if it's been forced, or
## boarded over (`for_good`).
func shut_up(for_good: bool) -> void:
	if not for_good and _state().is_empty():
		return  # Nobody's touched it.
	var state: Dictionary = Apartments.state_of(UNIT)
	if state.get("open", false):
		state["relocked"] = true
	state["open"] = false
	state["unlocked"] = false
	_open = false
	_hinge.rotation.y = 0.0
	_collision.set_deferred("disabled", false)
	if for_good and not is_sealed():
		state["boarded"] = true
		_add_planks()


## What's been done to it, or {} (not made just by looking).
func _state() -> Dictionary:
	return Apartments.state.get(UNIT, {})


func _build_visuals() -> void:
	super._build_visuals()
	(_hinge.get_child(-1) as Label3D).queue_free()
	BoozerKit.lettering(_hinge, "勝手口", Vector3(0.56, 1.75, -0.053), 180.0, 0.1, Color(0.15, 0.1, 0.08), true)


func _add_planks() -> void:
	var batch := MeshBatch.new()
	for k in 4:
		batch.box(BoozerKit.wood(Color(0.75, 0.65, 0.5)), Vector3(1.65, 0.17, 0.035), Transform3D(Basis(Vector3.BACK, [0.5, -0.5, 0.04, -0.03][k]), Vector3(0.0, [1.15, 1.15, 0.45, 1.9][k], -0.18 - 0.036 * (k % 2))), false)
	batch.build(self, "Planks", false)

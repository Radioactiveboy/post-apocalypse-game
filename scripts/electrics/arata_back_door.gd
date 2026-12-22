class_name ArataBackDoor
extends BoothDoor
## The back door of Arata Denki (ArataDenki), on the service corridor. By day
## Arata's just the other side of it, so there's no picking it. Through
## curfew it can be picked (DoorMenu), and opening it sets his alarm going
## (ArataAlarm). Once it's been forced he welds it up for good.
##
## Its lock is kept in Apartments.state under UNIT, so it's saved with the
## flats' doors: "broken_in" once it's been opened, "welded" after that.

const UNIT := "electrics_back"
const LOCK := 2
const DAY_KNOCKS: Array[String] = ["\"Round the front! There's a whole shop round the front!\"", "\"It's a door, not a doorbell. Round the front.\"", "\"I have a switch for this door too, you know.\""]
const DAY_EXAMINE := "A steel door with 裏口, back entrance, painted on it by hand. A good Hessler lock, and somebody humming on the other side of it. He'd hear a pick go in."
const NIGHT_EXAMINE := "A steel door with 裏口, back entrance, painted on it by hand. A good Hessler lock. There's a thin wire run round the frame, very neatly, and a red light blinking through the keyhole. Whatever's on the end of that wire will know when this opens."
const WELDED_EXAMINE := "Three bars of angle iron, welded straight across. The beads are beautiful. He took his time."

## True while Arata's in the shop.
var attended := true


func _ready() -> void:
	unit_id = UNIT
	super._ready()
	if _state().get("broken_in", false) and not is_sealed():
		open(false)
	if is_sealed():
		_add_bars()


func unit() -> Dictionary:
	var sealed := is_sealed()
	return {
		"id": UNIT, "x": 0.0, "name": "", "lock": 0 if sealed else LOCK,
		"examine": WELDED_EXAMINE if sealed else (DAY_EXAMINE if attended else NIGHT_EXAMINE),
		"knock": DAY_KNOCKS if attended else [""],
		"after": DAY_KNOCKS if attended else [""],
		"occupant": "", "room": {}, "stashes": {},
	}


func title() -> String:
	return "Arata Denki, back door"


func is_sealed() -> bool:
	return _state().get("welded", false)


func pick_blocked() -> String:
	return "he'd hear you" if attended else ""


func open(animate: bool) -> void:
	Apartments.state_of(UNIT)["broken_in"] = true
	super.open(animate)


## Takes the slab right out of the way, or hangs it again, without opening
## the lock (for ArataDenki to bake navigation through the doorway).
func lift_out(out: bool) -> void:
	_hinge.position.y = 20.0 if out else 0.0


## Arata's back. `forced`: he finds it's been opened, and welds it shut.
## Otherwise he just locks it again.
func shut_up(forced: bool) -> void:
	if _state().is_empty():
		return  # Nobody's touched it.
	_state()["unlocked"] = false
	if not forced or is_sealed():
		return
	_state()["welded"] = true
	_open = false
	_hinge.rotation.y = 0.0
	_collision.set_deferred("disabled", false)
	_add_bars()


## What's been done to it, or {} (not made just by looking).
func _state() -> Dictionary:
	return Apartments.state.get(UNIT, {})


func _build_visuals() -> void:
	super._build_visuals()
	(_hinge.get_child(-1) as Label3D).queue_free()
	BoozerKit.lettering(_hinge, "裏口", Vector3(0.56, 1.75, -0.053), 180.0, 0.11, Color(0.15, 0.1, 0.08), true)


func _add_bars() -> void:
	var batch := MeshBatch.new()
	for k in 3:
		batch.box(MegablockKit.rusted_metal(), Vector3(1.5, 0.09, 0.05), Transform3D(Basis(Vector3.BACK, [0.03, -0.05, 0.02][k]), Vector3(0.0, 0.5 + k * 0.6, -0.19)), false)
	batch.build(self, "Bars", false)

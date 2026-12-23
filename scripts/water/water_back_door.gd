class_name WaterBackDoor
extends BoothDoor
## The back door of Nigori Mizu (NigoriMizu), on the service corridor. By day
## Shimizu's just the other side of it, so there's no picking it. Through
## curfew it can be picked (DoorMenu); mind what's strung across the floor
## behind it (WaterWatch). Once it's been forced he boards it up for good.
##
## Its lock is kept in Apartments.state under UNIT, so it's saved with the
## flats' doors: "broken_in" once it's been opened, "boarded" after that.

const UNIT := "water_back"
const LOCK := 1
const DAY_KNOCKS: Array[String] = ["\"Front's open! I'm not coming round for one bottle!\"", "\"If you're from Morami, there's nobody here.\"", "\"Knock again and I'll charge you for the noise.\""]
const DAY_EXAMINE := "A steel door, swollen in its frame, with 裏口 brushed on it. The lock's cheap and gone green. There's somebody banging pipes right behind it, though, and he'd see it open."
const NIGHT_KNOCKS: Array[String] = ["The snoring stops. Then it starts again."]
const NIGHT_EXAMINE := "A steel door, swollen in its frame, with 裏口 brushed on it. The lock's cheap and gone green. Behind it, dripping, and long wet snores from somewhere high up. Through the keyhole you can make out string, at about shin height, with bits of wood hanging off it."
const BOARDED_EXAMINE := "Barrel staves, nailed across it every which way. He's used all the nails he had, and then some forks."

## True while Shimizu's in the shop.
var attended := true


func _ready() -> void:
	unit_id = UNIT
	super._ready()
	if _state().get("broken_in", false) and not is_sealed():
		open(false)
	if is_sealed():
		_add_boards()


func unit() -> Dictionary:
	var sealed := is_sealed()
	var answers := DAY_KNOCKS if attended else NIGHT_KNOCKS
	return {
		"id": UNIT, "x": 0.0, "name": "", "lock": 0 if sealed else LOCK,
		"examine": BOARDED_EXAMINE if sealed else (DAY_EXAMINE if attended else NIGHT_EXAMINE),
		"knock": answers, "after": answers,
		"occupant": "", "room": {}, "stashes": {},
	}


func title() -> String:
	return "Nigori Mizu, back door"


func is_sealed() -> bool:
	return _state().get("boarded", false)


func pick_blocked() -> String:
	return "he'd see you" if attended else ""


func open(animate: bool) -> void:
	Apartments.state_of(UNIT)["broken_in"] = true
	super.open(animate)


## Morning. `forced`: he finds it's been opened, and boards it up. Otherwise
## he just locks it again.
func shut_up(forced: bool) -> void:
	if _state().is_empty():
		return  # Nobody's touched it.
	_state()["unlocked"] = false
	if not forced or is_sealed():
		return
	_state()["boarded"] = true
	_open = false
	_hinge.rotation.y = 0.0
	_collision.set_deferred("disabled", false)
	_add_boards()


## What's been done to it, or {} (not made just by looking).
func _state() -> Dictionary:
	return Apartments.state.get(UNIT, {})


func _build_visuals() -> void:
	super._build_visuals()
	(_hinge.get_child(-1) as Label3D).queue_free()
	BoozerKit.lettering(_hinge, "裏口", Vector3(0.56, 1.75, -0.053), 180.0, 0.11, Color(0.05, 0.1, 0.22), true)


func _add_boards() -> void:
	var batch := MeshBatch.new()
	for k in 5:
		batch.box(BoozerKit.wood(Color(0.9, 0.8, 0.66)), Vector3(1.45, 0.15, 0.04), Transform3D(Basis(Vector3.BACK, [0.12, -0.2, 0.05, 0.25, -0.09][k]), Vector3(0.0, 0.35 + k * 0.4, -0.18 - (k % 2) * 0.03)), false)
	batch.build(self, "Boards", false)

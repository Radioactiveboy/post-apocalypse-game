class_name Tengoku
extends RefCounted
## The books at the Tengoku pachinko parlour (TengokuParlour): how many steel
## balls the player has in, what each machine has paid them today, how its
## nails have been tapped, and what the counter gives for balls.
##
## Balls can't leave the building. They're swapped at the counter for prizes
## (PRIZES): things to eat, or a Heaven plaque, which is no use to anyone
## until it's carried round the back to a hatch with no sign (PrizeHatch),
## where a hand buys it for Kin. The parlour has nothing to do with the hatch.
##
## Every morning Banri goes round with a little brass hammer: `nails()` gives
## each machine a fresh setting, and the takings start again. A machine that's
## paid out FULL balls is shut down till then.
##
## `state` is saved with the run (SaveGame).

const KIN := "imperial_kin"
const TRAY_KIN := 10
const TRAY_BALLS := 100
## A machine that's given the player this many more than it's had is done for the day.
const FULL := 1500
## How far a morning's hammer can move the pins over a start pocket (px).
const TIGHTEST := -1.0
const LOOSEST := 2.4
const PLAQUES: Array[String] = ["heaven_plaque", "heaven_plaque_gold"]

## "odds": one spin in this many wins. "rounds": how many times the big gate
## opens, for "round_balls" each. "*_pays": balls for a ball.
const MODELS: Array[Dictionary] = [
	{
		"id": "crane", "name": "Thousand Cranes", "kanji": "千羽鶴", "color": Color(0.86, 0.3, 0.16), "tag": "GENTLE",
		"about": "Wins often, pays little.",
		"odds": 22.0, "rounds": 2, "round_balls": 6, "gate_pays": 6, "start_pays": 3, "pocket_pays": 1, "heaven_spins": 5, "heaven_odds": 2.0,
	},
	{
		"id": "koi", "name": "Dragon Gate", "kanji": "登竜門", "color": Color(0.4, 0.62, 0.54), "tag": "FAIR",
		"about": "The carp that climbs the falls becomes a dragon.",
		"odds": 60.0, "rounds": 4, "round_balls": 7, "gate_pays": 7, "start_pays": 3, "pocket_pays": 1, "heaven_spins": 6, "heaven_odds": 3.0,
	},
	{
		"id": "raijin", "name": "Raijin", "kanji": "雷神", "color": Color(0.56, 0.42, 0.7), "tag": "CRUEL",
		"about": "Hardly ever wins. Then it thunders.",
		"odds": 120.0, "rounds": 6, "round_balls": 8, "gate_pays": 8, "start_pays": 3, "pocket_pays": 1, "heaven_spins": 10, "heaven_odds": 4.0,
	},
]

## Over the counter: [item id, balls].
const PRIZES: Array[Array] = [
	["ration_bar", 20], ["kaff_can", 20], ["barley_tea", 20], ["draft_bottle", 30], ["canned_food", 40],
	["shochu", 60], ["brass_lighter", 80], ["heaven_plaque", 200], ["heaven_plaque_gold", 1000],
]

static var state := {}


static func balls() -> int:
	return int(state.get("balls", 0))


static func add_balls(count: int) -> void:
	state["balls"] = maxi(0, balls() + count)


## Swaps Kin for a tray of balls. False if they can't pay.
static func buy_tray(inventory: Inventory) -> bool:
	if inventory == null or inventory.count(KIN) < TRAY_KIN or not inventory.remove(KIN, TRAY_KIN):
		return false
	add_balls(TRAY_BALLS)
	return true


## Swaps balls for a prize. Returns "" or why not: "short" or "full".
static func claim(index: int, inventory: Inventory) -> String:
	var id: String = PRIZES[index][0]
	var price: int = PRIZES[index][1]
	if balls() < price:
		return "short"
	if inventory.how_many_fit(id, 1) < 1:
		return "full"
	add_balls(-price)
	inventory.add(id, 1)
	return ""


## Counted in days since the run began, for the nails.
static func day() -> int:
	return int(state.get("day", 0))


## Banri's been round with the hammer, and the machines' books are wiped.
static func new_day() -> void:
	state["day"] = day() + 1
	state.erase("won")


## How far apart a machine's start pins are today.
static func nails(number: int) -> float:
	if number == loosest():
		return LOOSEST
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed(), day(), number])
	return rng.randf_range(TIGHTEST, LOOSEST * 0.3)


## Every machine's spring is its own, so the dial wants finding again on each.
static func spring(number: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed(), number, "spring"])
	return rng.randf_range(-0.07, 0.07)


## The machine he's been kindest to today: Hachi always knows.
static func loosest() -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed(), day(), "loose"])
	var numbers := TengokuParlour.playable_numbers()
	return numbers[rng.randi() % numbers.size()]


## Different in every run.
static func _seed() -> int:
	if not state.has("seed"):
		state["seed"] = randi()
	return int(state["seed"])


## What a machine has given the player today, less what it's had from them.
static func won_from(number: int) -> int:
	return int((state.get("won", {}) as Dictionary).get(number, 0))


static func count(number: int, difference: int) -> void:
	var won: Dictionary = state.get_or_add("won", {})
	won[number] = won_from(number) + difference


static func is_full(number: int) -> bool:
	return won_from(number) >= FULL


## How the counter's doing, for Banri's temper.
static func note_jackpot() -> void:
	state["jackpots"] = int(state.get("jackpots", 0)) + 1


static func jackpots() -> int:
	return int(state.get("jackpots", 0))

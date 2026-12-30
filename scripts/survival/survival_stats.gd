class_name SurvivalStats
extends Node
## Health, stamina, hunger and thirst for the player (and later NPCs).
## Hunger and thirst fall with the hive's clock, over days; at zero they hurt.
## Hard work (spending stamina, a shift down the shaft) brings them on faster.
## Well fed and watered, health slowly recovers. Stamina pays for sprinting
## and jumping.

signal changed
signal died
## A stim (Kronos) kicked in, or wore off.
signal stim_changed(active: bool)
## Something you drank has turned on you.
signal queasy
## Beaten to the floor while knockout_only.
signal knocked_out

const MAX_VALUE := 100.0
## Per game hour (see HiveClock): from full, five days of food and three of water.
const HUNGER_PER_HOUR := MAX_VALUE / 120.0
const THIRST_PER_HOUR := MAX_VALUE / 72.0
## Health per game hour once one's at zero: a day to starve, half to dry out.
const STARVING_DAMAGE := MAX_VALUE / 24.0
const DEHYDRATION_DAMAGE := MAX_VALUE / 12.0
## What each point of stamina spent costs on top. Sprinting flat out empties
## you about four times as fast as walking.
const HUNGER_PER_STAMINA := 0.0015
const THIRST_PER_STAMINA := 0.003
## Time skipped (work_hours()) leaves at least this much, so it can't kill.
const SKIP_FLOOR := 8.0
const REGEN_THRESHOLD := 60.0
const HEALTH_REGEN := 0.5
const STAMINA_REGEN := 22.0
const STAMINA_REGEN_DELAY := 1.0
## Drink wears off this fast (see `drunk`), and there's only so drunk you can get.
const SOBER_PER_SECOND := 1.0 / 80.0
const MAX_DRUNK := 8.0
## What a perfect filter's worth in bad air (see `clean_air`): how much faster
## stamina comes back, and how much less it takes to do anything.
const CLEAN_AIR_WIND := 0.6
const CLEAN_AIR_EASE := 0.25
## What bad water takes out of you: health (never your last), food and breath.
const QUEASY_HEALTH := 6.0
const QUEASY_HUNGER := 6.0
const QUEASY_STAMINA := 50.0
const EXHAUSTED_RECOVER := 25.0  # Stamina needed to sprint again after running out.

var health := MAX_VALUE
## Health tops out here; levelling up raises it (see Progression).
var max_health := MAX_VALUE
## Multiplies how fast stamina comes back (the Endurance skill).
var stamina_regen_scale := 1.0
## How well a filter's working in bad air, 0 to 1 (BadAir).
var clean_air := 0.0
## And again while a guard is held up (Defence).
var guard_regen := 1.0
## Multiplies how fast hunger and thirst fall (the Metabolism skill).
var needs_scale := 1.0
var stamina := MAX_VALUE
var hunger := 80.0  # 100 is full, 0 is starving.
var thirst := 80.0  # 100 is hydrated, 0 is dehydrated.
## Drinks inside you, roughly: Tipsy makes the world swim from about 1.
var drunk := 0.0
var exhausted := false
var dead := false
## False for characters that don't eat or drink (such as enemies): hunger and
## thirst stay put and health doesn't regenerate on its own.
var has_needs := true
## A fight with rules (KingsBout): blows stop at the last point of health and
## knock you out instead of killing you.
var knockout_only := false
## Seconds alive since the last spawn, and seconds since dying.
var time_alive := 0.0
var time_dead := 0.0
## What killed the character, for the death screen.
var cause_of_death := ""

var _since_stamina_use := 0.0
## Seconds left on a stim (Kronos), and what it does while it lasts: punch
## damage scale, stamina cost scale. Stamina also comes back faster.
var stim_left := 0.0
var _stim_strength := 1.0
var _stim_endurance := 1.0
## Medicines still working (Items "boost"), by item id: the boost's own keys
## plus "left", the seconds it has to run. They stack with each other and a stim.
var boosts := {}


func _process(delta: float) -> void:
	if dead:
		time_dead += delta
		return
	time_alive += delta
	drunk = maxf(drunk - SOBER_PER_SECOND * delta, 0.0)
	if has_needs:
		var hours := delta / HiveClock.SECONDS_PER_HOUR
		_use_up(HUNGER_PER_HOUR * hours, THIRST_PER_HOUR * hours)
		var health_change := 0.0
		if hunger <= 0.0:
			health_change -= STARVING_DAMAGE / HiveClock.SECONDS_PER_HOUR
		if thirst <= 0.0:
			health_change -= DEHYDRATION_DAMAGE / HiveClock.SECONDS_PER_HOUR
		if health_change == 0.0 and hunger > REGEN_THRESHOLD and thirst > REGEN_THRESHOLD:
			health_change = HEALTH_REGEN
		health = clampf(health + health_change * delta, 0.0, max_health)

	_run_boosts(delta)
	if stim_left > 0.0:
		stim_left = maxf(stim_left - delta, 0.0)
		if stim_left <= 0.0:
			stim_changed.emit(false)
	_since_stamina_use += delta
	if _since_stamina_use > STAMINA_REGEN_DELAY:
		var regen := STAMINA_REGEN * stamina_regen_scale * guard_regen * boost_scale("wind") * (1.0 + CLEAN_AIR_WIND * clean_air) * (1.0 / _stim_endurance if stim_left > 0.0 else 1.0)
		stamina = minf(stamina + regen * delta, MAX_VALUE)
	if exhausted and stamina >= EXHAUSTED_RECOVER:
		exhausted = false

	changed.emit()
	if health <= 0.0:
		_die("DEHYDRATION" if thirst <= 0.0 else "STARVATION")


func can_sprint() -> bool:
	return not dead and not exhausted and stamina > 0.0


## Spends stamina if there is any left. Returns false when exhausted.
func use_stamina(amount: float) -> bool:
	if dead or exhausted or stamina <= 0.0:
		return false
	var spent := minf(amount * endurance_scale() * (1.0 - CLEAN_AIR_EASE * clean_air), stamina)
	stamina -= spent
	if has_needs:
		_use_up(HUNGER_PER_STAMINA * spent, THIRST_PER_STAMINA * spent)
	_since_stamina_use = 0.0
	if stamina <= 0.0:
		exhausted = true
	changed.emit()
	return true


## `hours` of game time gone by off screen, `effort` times as wearing as
## taking it easy (1).
func work_hours(hours: float, effort: float) -> void:
	if dead or not has_needs:
		return
	var left := needs_after(hours, effort)
	hunger = left.x
	thirst = left.y
	changed.emit()


## Hunger (x) and thirst (y) once `hours` have been skipped.
func needs_after(hours: float, effort := 1.0) -> Vector2:
	var worn := hours * effort * needs_scale
	return Vector2(
		maxf(hunger - HUNGER_PER_HOUR * worn, minf(hunger, SKIP_FLOOR)),
		maxf(thirst - THIRST_PER_HOUR * worn, minf(thirst, SKIP_FLOOR)))


func _use_up(food: float, water: float) -> void:
	hunger = maxf(hunger - food * needs_scale, 0.0)
	thirst = maxf(thirst - water * needs_scale, 0.0)


## Scales punch damage: above 1 while a stim lasts.
func strength_scale() -> float:
	return _stim_strength if stim_left > 0.0 else 1.0


## Scales stamina costs: below 1 while a stim lasts.
func endurance_scale() -> float:
	return _stim_endurance if stim_left > 0.0 else 1.0


## A combat stim (see Items "stim"): stronger and tireless for a while, and
## thirsty. Another dose restarts the clock rather than stacking.
func take_stim(stim: Dictionary) -> void:
	if dead:
		return
	var was_on := stim_left > 0.0
	stim_left = float(stim.get("seconds", 60.0))
	_stim_strength = float(stim.get("strength", 1.0))
	_stim_endurance = float(stim.get("endurance", 1.0))
	thirst = maxf(thirst - float(stim.get("thirst", 0.0)), 0.0)
	stamina = MAX_VALUE
	exhausted = false
	changed.emit()
	if not was_on:
		stim_changed.emit(true)


## Starts a medicine working (see Items "boost"). Another dose of the same
## one restarts its clock rather than stacking. With "overdose", taking it
## while it's still working costs that much health (never the last of it), and
## "after" is a boost that follows when it wears off, under its own "id".
## "thirst" is water it costs you as it starts.
func add_boost(id: String, boost: Dictionary) -> void:
	if dead:
		return
	if boosts.has(id) and boost.has("overdose"):
		health = maxf(health - float(boost["overdose"]), minf(health, 1.0))
	if boost.has("after"):
		boosts.erase(boost["after"]["id"])  # Another dose puts it off.
	thirst = maxf(thirst - float(boost.get("thirst", 0.0)), 0.0)
	var running := boost.duplicate()
	running["left"] = float(boost.get("seconds", 60.0))
	boosts[id] = running
	changed.emit()


## The medicines' effects on `key` multiplied together; 1 with none running.
func boost_scale(key: String) -> float:
	var scale := 1.0
	for id: String in boosts:
		scale *= float(boosts[id].get(key, 1.0))
	return scale


func _run_boosts(delta: float) -> void:
	for id: String in boosts.keys():
		var boost: Dictionary = boosts[id]
		if boost.has("mend"):
			health = minf(health + float(boost["mend"]) * minf(delta, boost["left"]), max_health)
		boost["left"] = float(boost["left"]) - delta
		if boost["left"] <= 0.0:
			boosts.erase(id)
			if boost.has("after"):
				add_boost(boost["after"]["id"], boost["after"])


func eat(amount: float) -> void:
	hunger = minf(hunger + amount, MAX_VALUE)
	changed.emit()


func drink(amount: float) -> void:
	thirst = clampf(thirst + amount, 0.0, MAX_VALUE)
	changed.emit()


## Alcohol, in drinks; below 0 sobers you up a bit.
func booze(amount: float) -> void:
	drunk = clampf(drunk + amount, 0.0, MAX_DRUNK)
	changed.emit()


## Bad water (Items "foul"): cramps, and lunch wasted.
func upset_stomach() -> void:
	if dead:
		return
	health = minf(health, maxf(health - QUEASY_HEALTH, 1.0))
	hunger = maxf(hunger - QUEASY_HUNGER, 0.0)
	stamina = maxf(stamina - QUEASY_STAMINA, 0.0)
	changed.emit()
	queasy.emit()


func heal(amount: float) -> void:
	if not dead:
		health = minf(health + amount, max_health)
		changed.emit()


func damage(amount: float) -> void:
	if dead:
		return
	health = maxf(health - amount, minf(health, 1.0) if knockout_only else 0.0)
	changed.emit()
	if knockout_only and health <= 1.0:
		knocked_out.emit()
	if health <= 0.0:
		_die("BLUNT TRAUMA")


## Stamina back to full.
func catch_breath() -> void:
	stamina = MAX_VALUE
	exhausted = false
	changed.emit()


## A sleep's over (PodSleep): leaves health, hunger and thirst where it says,
## with your breath back.
func rest(new_health: float, new_hunger: float, new_thirst: float) -> void:
	if dead:
		return
	health = clampf(new_health, 0.0, max_health)
	hunger = clampf(new_hunger, 0.0, MAX_VALUE)
	thirst = clampf(new_thirst, 0.0, MAX_VALUE)
	stamina = MAX_VALUE
	drunk = 0.0
	exhausted = false
	changed.emit()


## Raises (or lowers) max health. Health rises by the same amount, so a
## level-up shows straight away on the bars.
func set_max_health(value: float) -> void:
	if is_equal_approx(value, max_health):
		return
	var gain := value - max_health
	max_health = value
	if not dead:
		health = clampf(health + maxf(gain, 0.0), 0.0, max_health)
	changed.emit()


func reset() -> void:
	health = max_health
	stamina = MAX_VALUE
	hunger = 80.0
	thirst = 80.0
	drunk = 0.0
	exhausted = false
	dead = false
	knockout_only = false
	stim_left = 0.0
	boosts.clear()
	time_alive = 0.0
	time_dead = 0.0
	cause_of_death = ""
	changed.emit()


## For saves. Max health isn't in it: that comes from the level.
func save_state() -> Dictionary:
	return {
		"health": health, "stamina": stamina, "hunger": hunger, "thirst": thirst, "exhausted": exhausted, "time_alive": time_alive,
		"stim_left": stim_left, "stim_strength": _stim_strength, "stim_endurance": _stim_endurance,
		"boosts": boosts.duplicate(true),
		"drunk": drunk,
	}


func load_state(state: Dictionary) -> void:
	health = clampf(state.get("health", max_health), 1.0, max_health)
	stamina = clampf(state.get("stamina", MAX_VALUE), 0.0, MAX_VALUE)
	hunger = clampf(state.get("hunger", 80.0), 0.0, MAX_VALUE)
	thirst = clampf(state.get("thirst", 80.0), 0.0, MAX_VALUE)
	exhausted = state.get("exhausted", false)
	time_alive = state.get("time_alive", 0.0)
	stim_left = state.get("stim_left", 0.0)
	_stim_strength = state.get("stim_strength", 1.0)
	_stim_endurance = state.get("stim_endurance", 1.0)
	boosts = (state.get("boosts", {}) as Dictionary).duplicate(true)
	drunk = state.get("drunk", 0.0)
	changed.emit()


func _die(cause: String) -> void:
	if dead:
		return
	dead = true
	cause_of_death = cause
	changed.emit()
	died.emit()

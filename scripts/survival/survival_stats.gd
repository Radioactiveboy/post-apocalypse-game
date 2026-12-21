class_name SurvivalStats
extends Node
## Health, stamina, hunger and thirst for the player (and later NPCs).
## Hunger and thirst fall over time; at zero they hurt. Well fed and watered,
## health slowly recovers. Stamina pays for sprinting and jumping.

signal changed
signal died

const MAX_VALUE := 100.0
const HUNGER_PER_SECOND := 100.0 / (20.0 * 60.0)  # Empty after 20 minutes.
const THIRST_PER_SECOND := 100.0 / (12.0 * 60.0)  # Empty after 12 minutes.
const STARVING_DAMAGE := 1.0  # Health per second, each for hunger and thirst.
const REGEN_THRESHOLD := 60.0
const HEALTH_REGEN := 0.5
const STAMINA_REGEN := 22.0
const STAMINA_REGEN_DELAY := 1.0
const EXHAUSTED_RECOVER := 25.0  # Stamina needed to sprint again after running out.

var health := MAX_VALUE
var stamina := MAX_VALUE
var hunger := 80.0  # 100 is full, 0 is starving.
var thirst := 80.0  # 100 is hydrated, 0 is dehydrated.
var exhausted := false
var dead := false
## False for characters that don't eat or drink (such as enemies): hunger and
## thirst stay put and health doesn't regenerate on its own.
var has_needs := true
## Seconds alive since the last spawn, and seconds since dying.
var time_alive := 0.0
var time_dead := 0.0
## What killed the character, for the death screen.
var cause_of_death := ""

var _since_stamina_use := 0.0


func _process(delta: float) -> void:
	if dead:
		time_dead += delta
		return
	time_alive += delta
	if has_needs:
		hunger = maxf(hunger - HUNGER_PER_SECOND * delta, 0.0)
		thirst = maxf(thirst - THIRST_PER_SECOND * delta, 0.0)
		var health_change := 0.0
		if hunger <= 0.0:
			health_change -= STARVING_DAMAGE
		if thirst <= 0.0:
			health_change -= STARVING_DAMAGE
		if health_change == 0.0 and hunger > REGEN_THRESHOLD and thirst > REGEN_THRESHOLD:
			health_change = HEALTH_REGEN
		health = clampf(health + health_change * delta, 0.0, MAX_VALUE)

	_since_stamina_use += delta
	if _since_stamina_use > STAMINA_REGEN_DELAY:
		stamina = minf(stamina + STAMINA_REGEN * delta, MAX_VALUE)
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
	stamina = maxf(stamina - amount, 0.0)
	_since_stamina_use = 0.0
	if stamina <= 0.0:
		exhausted = true
	changed.emit()
	return true


func eat(amount: float) -> void:
	hunger = minf(hunger + amount, MAX_VALUE)
	changed.emit()


func drink(amount: float) -> void:
	thirst = minf(thirst + amount, MAX_VALUE)
	changed.emit()


func heal(amount: float) -> void:
	if not dead:
		health = minf(health + amount, MAX_VALUE)
		changed.emit()


func damage(amount: float) -> void:
	if dead:
		return
	health = maxf(health - amount, 0.0)
	changed.emit()
	if health <= 0.0:
		_die("BLUNT TRAUMA")


func reset() -> void:
	health = MAX_VALUE
	stamina = MAX_VALUE
	hunger = 80.0
	thirst = 80.0
	exhausted = false
	dead = false
	time_alive = 0.0
	time_dead = 0.0
	cause_of_death = ""
	changed.emit()


func _die(cause: String) -> void:
	if dead:
		return
	dead = true
	cause_of_death = cause
	changed.emit()
	died.emit()

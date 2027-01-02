extends Node3D
## Builds the world: the starting level (the ground floor of a megablock,
## see Megablock and docs/lore.md), the HUD, and the atmosphere (sky, sun,
## fog, mood and ambient sound, see Atmosphere) and the music (GameMusic).
## The HiveClock runs the day and night shifts: dusk, the curfew, shops
## shutting and the thugs coming out (NightProwlers, PodRaid).


## The save being carried on, or {} for a new run (SaveGame).
var _save := {}


func _ready() -> void:
	InputSetup.register()
	_save = SaveGame.begin_run()
	if not _save.is_empty():
		# Before anything looks at the player or their quests.
		$Player.load_state(_save["player"])
	# First, so the shops find it as they're built.
	_add_clock()
	_add_level()
	_add_training_dummy()
	_add_starting_locker()
	_add_nameplates()
	_add_hud()
	_add_kin_counter()
	_add_first_quest()
	_add_thug()
	_add_night_prowlers()
	_add_recyclers()
	_add_music()
	_add_area_loader()
	_add_atrium_events()
	_add_lift_commotion()
	_add_lift()
	_add_dagbore_shift()
	_add_foundry_shift()
	_add_tipsy()
	_add_glimmer()
	_add_pause_menu()
	_add_auto_save()
	# Last, so the level is in place when it looks for its atmo_* markers.
	_add_atmosphere()
	_add_draw_distance()
	if not _save.is_empty():
		var restorer := SaveRestorer.new(_save, $Player)
		restorer.name = "SaveRestorer"
		add_child(restorer)


## Saves by itself at milestones, and on quitting (AutoSave).
func _add_auto_save() -> void:
	var saver := AutoSave.new()
	saver.name = "AutoSave"
	add_child(saver)
	saver.bind($Player, $AreaLoader, _save.get("area", "megablock"))


## The time of day and the curfew (HiveClock).
func _add_clock() -> void:
	var clock := HiveClock.new()
	clock.name = "HiveClock"
	clock.start_hour = _save.get("hour", clock.start_hour)
	add_child(clock)


## The thugs who own the concourses during curfew, and the ones who try the
## sleep pods.
func _add_night_prowlers() -> void:
	var prowlers := NightProwlers.new()
	prowlers.name = "NightProwlers"
	add_child(prowlers)
	var player := $Player
	prowlers.bind(player, player.stats)
	var raid := PodRaid.new()
	raid.name = "PodRaid"
	add_child(raid)
	raid.bind(player)


func _add_atmosphere() -> void:
	var atmosphere := Atmosphere.new()
	atmosphere.name = "Atmosphere"
	atmosphere.preset_name = "amber"
	add_child(atmosphere)


## Leaves out what's too far off to see, or behind a wall (DrawDistance).
func _add_draw_distance() -> void:
	var distance := DrawDistance.new()
	distance.name = "DrawDistance"
	add_child(distance)
	distance.bind($Megablock, $AreaLoader)


## Background music that shifts between exploring and fighting (GameMusic).
func _add_music() -> void:
	var music := GameMusic.new()
	music.name = "Music"
	add_child(music)


## Esc pauses the game and opens Resume / Options / Quit (PauseMenu).
func _add_pause_menu() -> void:
	var pause := PauseMenu.new()
	pause.name = "PauseMenu"
	add_child(pause)
	pause.bind($Player)


## Takes the player between the megablock and interiors such as the Wesland
## Working Terminus, behind a loading screen (AreaLoader).
func _add_area_loader() -> void:
	var loader := AreaLoader.new()
	loader.name = "AreaLoader"
	add_child(loader)
	loader.bind($Player, $Megablock)


## Things that happen on the ground floor: pickpockets, brawls, blackouts,
## people falling down the shaft (AtriumEvents). Part of the level, so its
## people are hidden along with it when you go indoors.
func _add_atrium_events() -> void:
	var events := AtriumEvents.new()
	events.name = "AtriumEvents"
	$Megablock.add_child(events)
	events.bind($Player, $AreaLoader)


## Everybody who can't get home, in the lift hall (LiftCommotion). Hidden
## along with the level too.
func _add_lift_commotion() -> void:
	var commotion := LiftCommotion.new()
	commotion.name = "LiftCommotion"
	commotion.transform = Megablock.side_frame(LiftCore.SIDE)
	$Megablock.add_child(commotion)
	var drax := DraxVisit.new()
	drax.name = "DraxVisit"
	drax.transform = commotion.transform
	$Megablock.add_child(drax)


## The one that runs, once it's been mended (PassengerLift). It goes between
## areas, so it belongs to none of them.
func _add_lift() -> void:
	var lift := PassengerLift.new()
	lift.name = "PassengerLift"
	lift.bind($Player, $AreaLoader)
	add_child(lift)


## Shifts for Dagbore, out through the transit gate (DagboreShift).
func _add_dagbore_shift() -> void:
	var shift := DagboreShift.new()
	shift.name = "DagboreShift"
	add_child(shift)
	shift.bind($Player, $Player.quests, $QuestTracker, $AreaLoader)


## And for hands on the foundry line, what they do from the depot on (FoundryShift).
func _add_foundry_shift() -> void:
	var shift := FoundryShift.new()
	shift.name = "FoundryShift"
	add_child(shift)
	shift.bind($Player, $Player.quests, $QuestTracker, $AreaLoader)


## What drink does to the player's eyes and balance (Tipsy).
func _add_tipsy() -> void:
	var tipsy := Tipsy.new()
	tipsy.name = "Tipsy"
	add_child(tipsy)
	tipsy.bind($Player)


## What Glim does to the player's eyes (Glimmer).
func _add_glimmer() -> void:
	var glimmer := Glimmer.new()
	glimmer.name = "Glimmer"
	add_child(glimmer)
	glimmer.bind($Player)


## The player's Imperial Kin, top right (KinCounter).
func _add_kin_counter() -> void:
	var counter := KinCounter.new()
	counter.name = "KinCounter"
	add_child(counter)
	counter.bind($Player.inventory)


## The first quest, getting home to Floor 15 (GetHomeQuest), and its call to
## action on screen (QuestTracker).
func _add_first_quest() -> void:
	var player := $Player
	var tracker := QuestTracker.new()
	tracker.name = "QuestTracker"
	add_child(tracker)
	tracker.bind(player, player.quests)
	var quest := GetHomeQuest.new()
	quest.name = "GetHomeQuest"
	add_child(quest)
	quest.bind(player, player.quests, tracker)
	var kings_cut := KingsCutQuest.new()
	kings_cut.name = "KingsCutQuest"
	add_child(kings_cut)
	kings_cut.bind(player.quests, tracker, get_node_or_null("Megablock") as Node3D)
	var kings_trial := KingsTrialQuest.new()
	kings_trial.name = "KingsTrialQuest"
	add_child(kings_trial)
	kings_trial.bind(player.quests, tracker, get_node_or_null("Megablock") as Node3D)
	var bad_wiring := BadWiringQuest.new()
	bad_wiring.name = "BadWiringQuest"
	add_child(bad_wiring)
	bad_wiring.bind(player, player.quests, tracker)
	var out_of_order := OutOfOrderQuest.new()
	out_of_order.name = "OutOfOrderQuest"
	add_child(out_of_order)
	out_of_order.bind(player.quests, tracker)
	var below_baseline := BelowBaselineQuest.new()
	below_baseline.name = "BelowBaselineQuest"
	add_child(below_baseline)
	below_baseline.bind(player.quests, tracker)
	var night_shift := NightShiftQuest.new()
	night_shift.name = "NightShiftQuest"
	add_child(night_shift)
	night_shift.bind(player.quests, tracker)
	var lift_quest := LiftQuest.new()
	lift_quest.name = "LiftQuest"
	add_child(lift_quest)
	lift_quest.bind(player, player.quests, tracker)
	var tunnel_quests := TunnelQuests.new()
	tunnel_quests.name = "TunnelQuests"
	add_child(tunnel_quests)
	tunnel_quests.bind(player, player.quests, tracker)
	var evidence := Evidence.new()
	evidence.name = "Evidence"
	add_child(evidence)
	evidence.bind(player, player.quests)


func _add_level() -> void:
	var level := Megablock.new()
	level.name = "Megablock"
	add_child(level)


## A punching dummy just inside the gate hall barricade, beside the path out.
func _add_training_dummy() -> void:
	var dummy := TrainingDummy.new()
	dummy.name = "TrainingDummy"
	dummy.position = Vector3(-2.3, 0.0, 37.2)
	# Chest (+Z) towards the spawn.
	dummy.rotation.y = deg_to_rad(50.0)
	add_child(dummy)


## A locked footlocker by the burn barrel in the gate hall, for trying out
## lock picking (the player starts with a few picks, see Player.STARTING_ITEMS).
func _add_starting_locker() -> void:
	var pos := Vector3(5.5, 0.0, 39.8)
	var crate := MegablockKit.crate(self, pos, -90.0, "military")
	if crate:
		crate.name = "StartingLockerCrate"
	var stash := Stash.new()
	stash.name = "StartingLocker"
	stash.label = "militia footlocker"
	stash.description = "An old militia footlocker, olive paint flaking off the steel. Someone's scratched KINGS KEEP OUT into the lid and hung a fat padlock off the hasp."
	stash.locked = true
	stash.lock_level = 2
	stash.contents = {"medkit": 1, "water": 2, "canned_food": 2, "lockpick": 2}
	stash.position = pos
	add_child(stash)


## A local thug (no gang of his own) hanging about in the mouth of an alley off the
## south concourse, just west of the gate hall, under a red lamp
## (see Megablock.THUG_ALLEY). He's in plain view from the concourse; walking
## up to the alley mouth, or into it, sets him off.
func _add_thug() -> void:
	var slot := Megablock.THUG_ALLEY.y
	var alley_x := -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (slot + 0.5)
	var corridor_z := BackOfHouse.CORRIDOR_START
	var thug := Thug.new()
	thug.name = "Thug"
	# Just inside the alley mouth, on the side you can see from the gate hall.
	thug.home = Vector3(alley_x - 0.8, 0.0, Megablock.SHOP_FRONT + 0.9)
	thug.lurk_facing = Vector3.FORWARD
	# The concourse right in front of the alley, and the alley itself.
	var zone_start := Megablock.SHOP_FRONT - 3.5
	thug.ambush_zone = AABB(Vector3(alley_x - 2.5, -1.0, zone_start), Vector3(5.0, 4.0, corridor_z + 1.0 - zone_start))
	thug.position = thug.home
	thug.add_to_group(GameMusic.ENEMY_GROUP)
	add_child(thug)
	var player := $Player
	thug.bind(player, player.stats)


## The Recycler Crew, who come for the bodies (RecyclerCrew). They set out
## from the back lane, up the cross alley behind the thug's alley, so they
## arrive by the service corridor out of the player's sight.
func _add_recyclers() -> void:
	var crew := RecyclerCrew.new()
	crew.name = "RecyclerCrew"
	crew.depot = Vector3(BackOfHouse.CROSS_X[0], 0.0, (BackOfHouse.ROW_END + BackOfHouse.LANE_END) / 2.0)
	add_child(crew)


## Names over people's heads, and the health of whoever you're fighting
## (Nameplates).
func _add_nameplates() -> void:
	var plates := Nameplates.new()
	plates.name = "Nameplates"
	add_child(plates)
	plates.bind($Player)


func _add_hud() -> void:
	var player := $Player
	var hud := Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.bind(player.stats)
	hud.bind_player(player)
	hud.set_portrait_model(player.MODEL_PATH, player.equipment)
	player.prompt_changed.connect(hud.set_prompt)
	player.message.connect(hud.show_message)
	player.hurt.connect(hud.flash_hurt)

	var clock_display := HiveClockDisplay.new()
	clock_display.name = "HiveClockDisplay"
	add_child(clock_display)
	clock_display.bind($HiveClock)

	var stance := StanceGauge.new()
	stance.name = "StanceGauge"
	add_child(stance)
	stance.bind(player)
	var gauge := FlashlightGauge.new()
	gauge.name = "FlashlightGauge"
	add_child(gauge)
	gauge.bind(player.flashlight)

	var sight := GunSight.new()
	sight.name = "GunSight"
	add_child(sight)
	sight.bind(player, player.gun)

	var menu := CharacterMenu.new()
	menu.name = "CharacterMenu"
	add_child(menu)
	menu.bind(player)
	menu.opened_changed.connect(func(open: bool) -> void: player.input_locked = open)
	menu.use_requested.connect(player.use_slot)
	menu.drop_requested.connect(player.drop)
	player.stats.died.connect(menu.set_open.bind(false))

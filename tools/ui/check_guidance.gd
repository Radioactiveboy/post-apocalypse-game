extends SceneTree
## Checks what tells the player what's going on: that messages are sorted into
## the right sort of notice (Notices), every quest stage says what to do next
## (QuestLog), evidence is announced and written down once (Evidence), and the
## CHOOSE markers are on the right people (QuestTracker). Exits with 1 if
## anything's wrong. With a real renderer it can save pictures too:
##
##     godot --headless --path . --script res://tools/ui/check_guidance.gd --fixed-fps 60
##     godot --path . --script res://tools/ui/check_guidance.gd --fixed-fps 60 -- shots=/tmp/guidance
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks a part (notices, evidence, choices, floors): they don't depend on
## each other, so they can be run side by side.

var _shots := ""
var _only := ""
var _failed := 0
var _player: CharacterBody3D


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	_check_sorting()
	_check_stages()
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	if _shots != "":
		RenderingServer.render_loop_enabled = false
	await _seconds(0.5)
	_player.quests.set_stage("get_home", "keep_climbing")
	for part: Array in [["notices", _check_notices], ["evidence", _check_evidence], ["choices", _check_choices], ["floors", _check_floors]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await part[1].call()
	print("Guidance: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _check_sorting() -> void:
	for row: Array in [
		["Picked up Scrap metal", Notices.Kind.ITEM], ["Received 20 Kin", Notices.Kind.ITEM], ["Gave 1 circuit board, 2 copper coil", Notices.Kind.ITEM],
		["Took a job: deliver a form", Notices.Kind.NOTE], ["Locked, and you've no lockpicks", Notices.Kind.BLOCKED],
		["A Digi-Lock, and you've nothing to hack it with", Notices.Kind.BLOCKED], ["No room in your backpack for water", Notices.Kind.BLOCKED],
		["RuneTech: \"Incident logged. Your account has been suspended.\"", Notices.Kind.SAID], ["Level 2  ·  +10 max health", Notices.Kind.LEVEL],
		["Forty years of the same six names. Then the last line, in a neat hand: 04:10.", Notices.Kind.NOTE], ["Used medkit", Notices.Kind.NOTE if Notices.item_in("medkit") == "" else Notices.Kind.ITEM],
	]:
		_check(Notices.sort(row[0])["kind"] == row[1], "\"%s\" is a %s" % [row[0], Notices.Kind.find_key(row[1])])
	_check(Notices.sort("Received 20 Kin")["item"] == KinCounter.KIN_ID, "Kin has its picture")


func _check_stages() -> void:
	for quest: String in QuestLog.QUESTS:
		for stage: Dictionary in QuestLog.QUESTS[quest]["stages"]:
			_check(stage.get("complete", false) or stage.get("hint", "") != "", "%s/%s says how" % [quest, stage["id"]])
			for option: Dictionary in stage.get("options", []):
				_check(option.has_all(["id", "who", "short", "outcome"]), "%s/%s/%s says what comes of it" % [quest, stage["id"], option.get("id")])
	# Everything said that's one of a quest's options is one.
	for id: String in LiftQuestLines.EXTRA.keys() + LiftQuestLines.CONVERSATIONS.keys() + ["crew_boss_depot", "foundry_boss"]:
		var lines := DialogueLibrary.get_conversation(id)
		for node: String in lines:
			if lines[node] is Dictionary:
				for choice: Dictionary in lines[node].get("choices", []):
					_check(not choice.has("option") or not QuestLog.option(choice["option"][0], choice["option"][1]).is_empty(), "%s/%s has an outcome" % [id, node])


func _check_notices() -> void:
	var notices := get_first_node_in_group(Notices.GROUP) as Notices
	_player.message.emit("Picked up %s" % Items.display_name("circuit_board"))
	_player.message.emit("Received 20 Kin")
	_player.message.emit("Received 20 Kin")
	_player.message.emit("Forty years of the same six names. Then the last line, in a neat hand: 04:10. MAIN FAN ISOLATED. 04:10. LIFT DRIVE ISOLATED, FEED WITHDRAWN. RELEASE NOMINAL. J. ASHGROVE. It's got a full stop after it. Nobody up here uses full stops.")
	await _seconds(0.7)
	_check(notices._cards.get_child_count() == 2, "two cards, one of them twice (%d)" % notices._cards.get_child_count())
	_check(notices._plate.visible and notices._shown.begins_with("Forty"), "and the plate's up")
	_player.message.emit("Locked, and you've no lockpicks")
	await _seconds(0.5)
	_check(notices._shown.begins_with("Forty"), "which the next one waits for")
	await _save("01-notice")
	await _seconds(12.0)
	_check(notices._shown == "" or notices._kind == Notices.Kind.BLOCKED, "and then has its turn")
	_player.message.emit("Locked, and you've no lockpicks")
	await _seconds(0.5)
	await _save("02-blocked")


func _check_evidence() -> void:
	var flags: Array = Evidence.DEFS.values().map(func(piece: Dictionary) -> String: return piece["flag"])
	_check(Evidence.found().is_empty(), "nothing's been found yet")
	DialogueState.set_flag("motor_log")
	await _seconds(1.0)
	_check(_player.journal.has("evidence_log"), "finding some writes it down")
	var card := current_scene.find_child("EvidenceCard", true, false) as EvidenceCard
	_check(card._plate.visible, "and says so")
	await _save("03-evidence")
	for flag: String in flags:
		DialogueState.set_flag(flag)
	await _seconds(1.0)
	_check(_player.journal.in_category(Evidence.CATEGORY).size() == flags.size(), "all of it's in the journal")


## The proof in hand, and everybody to show it to.
func _have_proof() -> void:
	for piece: Dictionary in Evidence.DEFS.values():
		DialogueState.set_flag(piece["flag"])
	DialogueState.set_flag(LiftStops.RUNNING)
	_player.inventory.add("drax_case", 1)
	_player.quests.set_stage("who_signed", "rep")
	_player.quests.track("who_signed")
	(current_scene.get_node("Evidence") as Evidence)._write_up(true)


func _check_choices() -> void:
	var tracker := current_scene.get_node("QuestTracker") as QuestTracker
	_have_proof()
	await _seconds(2.0)
	await _save("04-banner")
	var named := tracker._marks.map(func(mark: Dictionary) -> String: return mark["name"])
	print("  marked from the ground floor: ", named)
	_check("Fude" in named and "Renji Seto" in named and "The man from Drax" in named, "those on this floor are marked")
	_check(named.any(func(words: String) -> bool: return "Jakob" in words and "Tannis" in words), "and the way to those who aren't")
	_check(tracker._marks.all(func(mark: Dictionary) -> bool: return mark["tag"] == "CHOOSE"), "as a choice")
	var fude := (current_scene.get_node("LiftQuest") as LiftQuest)._find("fude")
	_stand(fude, 4.5)
	await _seconds(8.0)
	_stand(fude, 4.5)
	await _seconds(1.5)
	_check(tracker._markers.any(func(marker: Control) -> bool: return marker.is_visible_in_tree() and marker._outcome != ""), "up close you can read what may come of it")
	await _save("05-choose")
	DialogueBox.open_for(fude, _player)
	var box := get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	box._go("lq_proof")
	box._finish_reveal()
	await _seconds(1.0)
	_check((box._choice_list.get_child(0) as Button).text.contains("May lead to"), "and again before you say it")
	await _save("06-say-it")
	box.close()
	var menu := current_scene.find_children("*", "CharacterMenu", true, false)[0] as CharacterMenu
	menu.toggle()
	menu.show_page(CharacterMenu.Page.JOURNAL)
	menu._journal_page._select("quest_who_signed")
	await _seconds(0.5)
	await _save("07-journal")
	menu._journal_page._select("evidence_case")
	await _seconds(0.2)
	await _save("08-journal-evidence")
	_player.quests.track("get_home")
	_check(_player.quests.active()[-1] == "get_home" and tracker._quest_id == "get_home", "another can be followed instead")
	menu.toggle()


func _check_floors() -> void:
	var tracker := current_scene.get_node("QuestTracker") as QuestTracker
	_have_proof()
	var loader := current_scene.get_node("AreaLoader") as AreaLoader
	loader.travel(FloorThree.AREA)
	while loader.is_busy():
		await process_frame
	await _seconds(8.0)
	var named := tracker._marks.map(func(mark: Dictionary) -> String: return mark["name"])
	print("  marked from Floor 3: ", named)
	_check("Jakob" in named and "Tannis" in named and named.size() == 3, "on Floor 3 it's them, and the way down to the rest")
	await _save("09-floor-three")
	_player.quests.set_stage("every_floor", "queue")
	await _seconds(8.0)
	_check(tracker._tracker_way.visible and tracker._marks.size() == 1, "a quest downstairs says which way (%s)" % tracker._tracker_way.text)
	await _save("10-way-there")
	_player.quests.set_stage("who_signed", "done")
	await _seconds(1.0)
	_check(not tracker._choices.has("who_signed"), "and once it's settled there's nothing to choose")


# --- Helpers ------------------------------------------------------------------------------

func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("  FAILED: ", what)


## In front of somebody, looking at them.
func _stand(who: Node3D, away: float) -> void:
	var facing := (who.get_node("Model") as Node3D).global_basis.z * -1.0
	facing.y = 0.0
	_player.global_position = who.global_position + facing.normalized() * away + Vector3.UP * 0.1
	(_player._pivot as Node3D).rotation.y = atan2(facing.x, facing.z)


func _save(called: String) -> void:
	if _shots == "":
		return
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(called + ".png"))
	RenderingServer.render_loop_enabled = false


func _seconds(time: float) -> void:
	for k in int(time * 60.0):
		await physics_frame

class_name CreditsPanel
extends PanelContainer
## Whose work the game is built with. The CC BY ones have to be named wherever
## the game is; add to CREDITS when something new needs it.

signal closed

## Section, then [what, who made it, licence].
const CREDITS := [
	["MOVEMENT", [
		["The 100STYLE Dataset (adapted)", "Ian Mason", "CC BY 4.0, creativecommons.org/licenses/by/4.0"],
		["ACCAD Motion Lab, \"Male2\" (fighting, adapted)", "The Ohio State University, accad.osu.edu", "CC BY 3.0, creativecommons.org/licenses/by/3.0"],
		["CMU Graphics Lab Motion Capture Database", "mocap.cs.cmu.edu, funded by NSF EIA-0196217", ""],
		["Universal Animation Library", "Quaternius", "CC0"],
	]],
	["PEOPLE AND PLACES", [
		["MakeHuman and MPFB", "The MakeHuman community", "CC0"],
		["Face units and visemes", "Mika Suominen", "CC0"],
		["Scanned models and textures", "Poly Haven", "CC0"],
	]],
	["VOICES", [
		["LibriTTS (announcements)", "Zen et al., from LibriVox recordings", "CC BY 4.0, creativecommons.org/licenses/by/4.0"],
		["Nakamura Daiki (newsreel voice)", "ElevenLabs", "elevenlabs.io"],
		["Opening film (narrator, Mum, carrier driver)", "ElevenLabs", "elevenlabs.io"],
	]],
]

var _back: Button


func _ready() -> void:
	add_theme_stylebox_override("panel", MenuStyle.panel_box())
	custom_minimum_size = Vector2(560, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	column.add_child(MenuStyle.label("CREDITS", 26, MenuStyle.AMBER, 800, 4))
	for section: Array in CREDITS:
		var box := MarginContainer.new()
		box.add_theme_constant_override("margin_top", 12)
		box.add_child(MenuStyle.label(section[0], 13, MenuStyle.STEEL_DIM, 700, 3))
		column.add_child(box)
		for entry: Array in section[1]:
			column.add_child(MenuStyle.label(entry[0], 15, MenuStyle.STEEL, 600))
			var by: String = entry[1] if entry[2] == "" else "%s. %s" % [entry[1], entry[2]]
			column.add_child(MenuStyle.label(by, 12, MenuStyle.STEEL_DIM, 500))
	_back = Button.new()
	_back.text = "BACK"
	MenuStyle.style_panel_button(_back)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_END
	_back.pressed.connect(close)
	column.add_child(_back)


func open() -> void:
	show()
	_back.grab_focus.call_deferred()


func close() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("release_mouse")):
		get_viewport().set_input_as_handled()
		close()

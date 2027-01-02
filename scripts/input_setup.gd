class_name InputSetup
extends RefCounted
## Registers the game's input actions in code, so they live in a readable
## text file instead of the long serialized block in project.godot.

const KEY_ACTIONS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE],
	"sprint": [KEY_SHIFT],
	# Not Ctrl: on the web, Ctrl+W while creeping forward shuts the tab.
	"crouch": [KEY_C],
	"dodge": [KEY_Q],
	"interact": [KEY_E],
	"use_food": [KEY_1],
	"use_water": [KEY_2],
	"use_medkit": [KEY_3],
	"flashlight": [KEY_F],
	"reload": [KEY_R],
	# In and out of the survivor's own eyes (FirstPerson).
	"first_person": [KEY_V],
	# On the death screen only.
	"load_last_save": [KEY_L],
	"character_menu": [KEY_U],
	"inventory": [KEY_TAB, KEY_I],
	"journal": [KEY_J],
	"quests": [KEY_O],
	# Makes the next quest under way the current one (QuestTracker).
	"next_quest": [KEY_K],
	"map": [KEY_M],
	"menu_prev_tab": [KEY_Q],
	"menu_next_tab": [KEY_E],
	# Esc closes whichever menu is open; with none open it pauses (PauseMenu).
	"release_mouse": [KEY_ESCAPE],
	"pause_menu": [KEY_ESCAPE],
	"free_mouse": [KEY_ALT],
	# Debug builds only (running from the editor): jumps the HiveClock an hour.
	"debug_skip_hour": [KEY_F8],
	# And this one starts the next of the atrium's random events (AtriumEvents).
	"debug_next_event": [KEY_F9],
}
const MOUSE_ACTIONS := {
	"attack": [MOUSE_BUTTON_LEFT],
	# With a gun in hand (Gun).
	"aim": [MOUSE_BUTTON_RIGHT],
	# With anything else.
	"block": [MOUSE_BUTTON_RIGHT],
}


static func register() -> void:
	for action: String in KEY_ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode: Key in KEY_ACTIONS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)
	for action: String in MOUSE_ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for button: MouseButton in MOUSE_ACTIONS[action]:
			var event := InputEventMouseButton.new()
			event.button_index = button
			InputMap.action_add_event(action, event)

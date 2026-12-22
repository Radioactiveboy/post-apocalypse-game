class_name TerminalShift
extends CanvasLayer
## A shift at a Wesland Working Terminus pod terminal: one short, menial
## cogitator task drawn as an old CRT screen, paid in Imperial Kin.
##
## Tasks (one per shift, picked from the terminal's seed and a running count
## so consecutive shifts differ):
## - Ledger reconciliation: total a column of tithe figures, pick the sum.
## - Record filing: file citizen records as deceased / conscripted /
##   relocated / denounced from their remarks, against the clock.
## - Serial transcription: memorise a serial code, then type it back.
## - Decree redaction: strike the forbidden words from a decree.
##
## Pay scales with accuracy (roughly 3-8 Kin); a poor shift is voided and pays
## nothing. Esc abandons the shift without pay. The player can't move while
## the terminal is open, and the music dips (GameMusic.duck).
##
## Keys: E / Enter to begin and to acknowledge the result; 1-4 or click for
## choices; typing for transcription; arrows + Space (or click) to redact and
## Enter to submit the decree.

signal finished(kin_earned: int)

const GROUP := "terminal_shift"
const KIN_ID := "imperial_kin"
## Ignore keys for this long after opening, so the E that opened it doesn't
## also start the shift.
const OPEN_GRACE_MS := 250
## Below this accuracy the shift is voided.
const PASS_ACCURACY := 0.34
const BEEP_DB := -10.0
## Pause after an answer so the verdict can be read.
const VERDICT_PAUSE := 0.75

enum Task { LEDGER, FILING, TRANSCRIPTION, REDACTION }
enum Phase { CLOSED, BRIEFING, WORKING, RESULT }

const TASK_TITLES: Array[String] = ["LEDGER RECONCILIATION", "RECORD FILING", "SERIAL TRANSCRIPTION", "DECREE REDACTION"]
const TASK_PAY: Array[int] = [6, 8, 6, 7]
const TASK_BRIEFS: Array[String] = [
	"Three tithe ledgers await reconciliation. Total each column and select the true sum.\nThe Emperor's ledger must balance. Errors are noted on your record.",
	"Citizen records arrive for filing. Read the remarks and file each record:\n1 DECEASED   2 CONSCRIPTED   3 RELOCATED   4 DENOUNCED\nMisfiled souls are docked from your pay.",
	"Serial codes will be displayed briefly, then purged from the screen.\nType each code back exactly. Three codes, each longer than the last.\nThe cogitator does not forgive a careless hand.",
	"A decree must be cleansed before it is posted in the stacks.\nStrike every forbidden word. Striking a clean word is defacement of Imperial text.",
]
const MOTTOS: Array[String] = [
	"THE EMPEROR'S LEDGER MUST BALANCE.",
	"IDLE HANDS ARE NOTED.",
	"A FULL QUOTA IS A FORM OF PRAYER.",
	"YOUR LABOUR IS YOUR TITHE. YOUR TITHE IS YOUR WORTH.",
	"DO NOT QUESTION THE FIGURES. RECORD THEM.",
	"ONLY IN DILIGENCE IS THERE SAFETY.",
]

# --- Task data -------------------------------------------------------------

const LEDGER_ROUNDS := 3
const LEDGER_TIME := 60.0
const LEDGER_SOURCES: Array[String] = [
	"HAB 7E PROMETHIUM LEVY", "WATER RECLAMATION DUES", "CORPSE-STARCH RATION",
	"SERVO-SKULL UPKEEP", "SHRINE CANDLE TITHE", "LABOUR DEBT, BLOCK 9",
	"FILTER MASK ISSUE", "ENFORCER BILLETING", "RECYCLED PROTEIN",
	"LUMEN ALLOTMENT", "MORTUARY FEES", "AIR TAX, LOWER STACKS",
	"SUMP PUMP RENT", "ECCLESIARCHY DUES", "RESPIRATOR REPAIR",
]

const FILING_ROUNDS := 8
const FILING_TIME := 50.0
const CATEGORIES: Array[String] = ["DECEASED", "CONSCRIPTED", "RELOCATED", "DENOUNCED"]
const REMARKS: Array = [
	[
		"Remains rendered at Furnace 3.",
		"Recovered from the sump. Identified by dental record.",
		"Lungs failed. Respirator debt transferred to kin.",
		"Crushed under Manufactorum press 12.",
		"Body reclaimed for protein. Family notified.",
		"Expired in the queue for water ration.",
	],
	[
		"Taken by the Astra Militarum tithe.",
		"Inducted into penal labour gang 44.",
		"Selected for the Guard. Do not expect return.",
		"Levied to the spire scaffold crews.",
		"Pressed into the Enforcer auxiliary.",
		"Drafted at the shift gate. Ration card cancelled.",
	],
	[
		"Hab reassigned to Sector Ossuary-Low.",
		"Moved two levels down after rent default.",
		"Transferred to Wesland bunk block C.",
		"Family shifted to the outer stacks.",
		"Rehoused following hab collapse.",
		"Sent to agri-dome labour. Papers in order.",
	],
	[
		"Reported by neighbour for unsanctioned prayer.",
		"Seen speaking of the sky.",
		"Possessed forbidden printed matter.",
		"Arbites warrant issued. Do not approach.",
		"Mutation suspected. Quarantine requested.",
		"Spoke against the tithe in a public canteen.",
	],
]
const SURNAMES: Array[String] = [
	"VOSK", "HALLORAN", "MERRICK", "DUSANE", "KRELL", "OSTRAVA", "PELL", "TARVIN",
	"GRISTE", "MOLLOCK", "SAYRE", "VANTH", "ORDO", "BRANNIG", "SUTCH", "KADE",
]
const SECTORS: Array[String] = ["WESLAND", "OSSUARY-LOW", "THE SPILL", "GANTRY 9", "VESPER STACK", "ASHWELL"]

const CODE_LENGTHS: Array[int] = [5, 7, 9]
const CODE_CHARS := "ACDEHKLMNPRTVXZ23456789"
const CODE_TIME := 15.0

const REDACT_TIME := 40.0
const FORBIDDEN_POOL: Array[String] = ["XENOS", "WARP", "MUTANT", "HERETIC", "WITCH", "SKY", "SUN", "REBEL", "DAEMON", "FREEDOM"]
const DECOYS: Array[String] = ["WARDEN", "EMPEROR", "TITHE", "LEDGER", "ADMINISTRATUM", "SAINT", "QUOTA", "ENFORCER"]
## Decree sentences; each {w} becomes a forbidden word or a clean decoy.
const DECREE_LINES: Array[String] = [
	"By order of the Administratum all citizens of Wesland shall report any {w} to their block warden.",
	"Talk of the {w} is forbidden in canteens, corridors and shrines.",
	"Citizens found sheltering a {w} forfeit rations for seven cycles.",
	"The {w} does not exist and is not to be discussed.",
	"Rumours of the {w} in the lower stacks are lies spread by the {w}.",
	"Labour quotas rise by one tenth in honour of the {w}.",
	"Any hab displaying the mark of the {w} will be sealed and purged.",
	"Faith in the {w} is the only shield against the {w}.",
	"Report all dreams of the {w} to the confessor before shift.",
]

const SCANLINE_SHADER := "shader_type canvas_item;
uniform float lines = 220.0;
uniform float strength = 0.22;
void fragment() {
	float band = sin(UV.y * lines * 6.2831 + TIME * 3.0) * 0.5 + 0.5;
	float roll = smoothstep(0.0, 0.04, abs(fract(UV.y - TIME * 0.07) - 0.5));
	vec2 c = UV - vec2(0.5);
	float vignette = dot(c, c) * 1.6;
	float flicker = sin(TIME * 53.0) * 0.012;
	float a = strength * band + (1.0 - roll) * 0.06 + vignette + flicker;
	COLOR = vec4(0.0, 0.0, 0.0, clamp(a, 0.0, 0.9));
}
"

static var _shifts_worked := 0
static var _last_task := -1
static var _mono: SystemFont
static var _scanline_shader: Shader

var _player: Node
var _phase := Phase.CLOSED
var _task := 0
var _pod := 14
var _rng := RandomNumberGenerator.new()
var _opened_at := 0
var _had_mouse_captured := false
var _time_left := 0.0
var _timed := false
var _wait_left := 0.0
var _then := Callable()
var _round := 0
var _rounds := 0
var _correct := 0
var _wrong := 0
var _accuracy := 0.0
var _paid := 0

# Ledger / filing.
var _answer_index := -1
var _records: Array = []
# Transcription.
var _code := ""
var _typed := ""
var _memorising := false
var _memo_left := 0.0
var _code_scores: Array[float] = []
var _entry_label: Label
var _memo_label: Label
# Redaction.
var _forbidden: Array[String] = []
var _word_buttons: Array[Button] = []
var _word_bad: Array[bool] = []
var _word_struck: Array[bool] = []
var _cursor := 0
var _hits := 0
var _false_hits := 0
var _forbidden_total := 0

# UI.
var _color := Color(0.45, 1.0, 0.55)
var _dim := Color(0.25, 0.55, 0.3)
var _root: Control
var _header: Label
var _status: Label
var _body: VBoxContainer
var _footer: Label
var _beeper: AudioStreamPlayer
var _plain_box: StyleBoxFlat
var _hover_box: StyleBoxFlat
var _struck_box: StyleBoxFlat


## For saves. load_state({}) starts afresh.
static func save_state() -> Dictionary:
	return {"shifts": _shifts_worked, "last_task": _last_task}


static func load_state(state: Dictionary) -> void:
	_shifts_worked = state.get("shifts", 0)
	_last_task = state.get("last_task", -1)


## Starts a shift at a terminal for the player, making the terminal screen
## the first time it's needed. `pod` is the pod number shown in the header
## (0 picks one from the seed).
static func open_for(player: Node, terminal_seed: int, pod := 0) -> void:
	var tree := player.get_tree()
	var shift := tree.get_first_node_in_group(GROUP) as TerminalShift
	if shift == null:
		shift = TerminalShift.new()
		shift.name = "TerminalShift"
		var parent: Node = tree.current_scene if tree.current_scene else tree.root
		parent.add_child(shift)
	shift.start(player, terminal_seed, pod)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_beeper = AudioStreamPlayer.new()
	_beeper.bus = &"SFX"
	_beeper.volume_db = BEEP_DB
	_beeper.max_polyphony = 3
	add_child(_beeper)


func _exit_tree() -> void:
	# Freed mid-shift (area change): don't leave the player locked.
	if is_open():
		_phase = Phase.CLOSED
		if is_instance_valid(_player):
			_player.set("input_locked", false)
		if _had_mouse_captured:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_open() -> bool:
	return _phase != Phase.CLOSED


func start(player: Node, terminal_seed: int, pod := 0) -> void:
	if is_open():
		return
	_player = player
	_opened_at = Time.get_ticks_msec()
	_rng.seed = hash([terminal_seed, _shifts_worked, Time.get_ticks_usec()])
	_task = posmod(terminal_seed + _shifts_worked, Task.size())
	if _task == _last_task:
		_task = (_task + 1) % Task.size()
	_last_task = _task
	_shifts_worked += 1
	_pod = pod if pod > 0 else 1 + posmod(terminal_seed * 7 + 3, 48)
	# Some pods have green phosphor tubes, some amber.
	if posmod(terminal_seed, 3) == 0:
		_color = Color(1.0, 0.72, 0.28)
	else:
		_color = Color(0.45, 1.0, 0.55)
	_dim = _color.darkened(0.5)
	_paid = 0
	_build()
	player.set("input_locked", true)
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameMusic.duck(get_tree(), true)
	_beep("open")
	visible = true
	_show_briefing()


func close() -> void:
	if not is_open():
		return
	_phase = Phase.CLOSED
	_timed = false
	_wait_left = 0.0
	_then = Callable()
	visible = false
	GameMusic.duck(get_tree(), false)
	_beep("close")
	if is_instance_valid(_player):
		_player.set("input_locked", false)
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	finished.emit(_paid)


## Walks away mid-shift: no pay.
func abandon() -> void:
	_paid = 0
	close()


# --- Flow ------------------------------------------------------------------

func _show_briefing() -> void:
	_phase = Phase.BRIEFING
	_timed = false
	_clear_body()
	_status.text = "TASK ASSIGNED: %s   //   QUOTA PAY: UP TO %d KIN" % [TASK_TITLES[_task], TASK_PAY[_task]]
	_line("> CLERK AUTHENTICATED. PAY-GRADE: MENIAL.", 18, _dim)
	_line("> ASSIGNMENT: %s" % TASK_TITLES[_task], 24)
	_spacer(8)
	_line(TASK_BRIEFS[_task], 18)
	_spacer(12)
	var row := _row()
	_button(row, "[E] BEGIN SHIFT", _begin_task)
	_button(row, "[ESC] ABANDON TERMINAL", abandon)
	_footer.text = MOTTOS[_rng.randi() % MOTTOS.size()]


func _begin_task() -> void:
	if _phase != Phase.BRIEFING:
		return
	_beep("pick")
	_phase = Phase.WORKING
	_round = 0
	_correct = 0
	_wrong = 0
	_accuracy = 0.0
	match _task:
		Task.LEDGER:
			_rounds = LEDGER_ROUNDS
			_start_clock(LEDGER_TIME)
			_ledger_round()
		Task.FILING:
			_rounds = FILING_ROUNDS
			_records = _pick_records(FILING_ROUNDS)
			_start_clock(FILING_TIME)
			_filing_round()
		Task.TRANSCRIPTION:
			_rounds = CODE_LENGTHS.size()
			_code_scores.clear()
			_code_round()
		Task.REDACTION:
			_rounds = 1
			_start_clock(REDACT_TIME)
			_build_decree()


func _next_round() -> void:
	_round += 1
	if _round >= _rounds:
		_finish()
		return
	match _task:
		Task.LEDGER:
			_ledger_round()
		Task.FILING:
			_filing_round()
		Task.TRANSCRIPTION:
			_code_round()


func _finish() -> void:
	if _phase != Phase.WORKING:
		return
	_phase = Phase.RESULT
	_timed = false
	_wait_left = 0.0
	_then = Callable()
	match _task:
		Task.LEDGER:
			_accuracy = float(_correct) / LEDGER_ROUNDS
		Task.FILING:
			_accuracy = (float(_correct) - 0.5 * _wrong) / FILING_ROUNDS
		Task.TRANSCRIPTION:
			var total := 0.0
			for score in _code_scores:
				total += score
			_accuracy = total / CODE_LENGTHS.size()
		Task.REDACTION:
			_accuracy = (float(_hits) - _false_hits) / maxi(_forbidden_total, 1)
	_accuracy = clampf(_accuracy, 0.0, 1.0)
	var pay := 0
	if _accuracy >= PASS_ACCURACY:
		pay = clampi(roundi(TASK_PAY[_task] * _accuracy), 1, TASK_PAY[_task])
	_paid = _pay_out(pay)
	_show_result(pay)


func _show_result(pay: int) -> void:
	_clear_body()
	_status.text = "%s // EFFICIENCY %d%%" % [TASK_TITLES[_task], roundi(_accuracy * 100.0)]
	_spacer(20)
	if pay > 0:
		_beep("done")
		_line("SHIFT COMPLETE.", 30, _color, HORIZONTAL_ALIGNMENT_CENTER)
		_line("%d IMPERIAL KIN CREDITED." % pay, 24, _color, HORIZONTAL_ALIGNMENT_CENTER)
		if _paid < pay:
			_line("(YOUR PACK COULD HOLD ONLY %d. THE REMAINDER REVERTS TO THE TITHE.)" % _paid, 16, _dim, HORIZONTAL_ALIGNMENT_CENTER)
		_spacer(8)
		_line("THE EMPEROR PROTECTS.", 20, _dim, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_beep("void")
		_line("SHIFT VOIDED.", 30, _color, HORIZONTAL_ALIGNMENT_CENTER)
		_line("NO KIN CREDITED.", 24, _color, HORIZONTAL_ALIGNMENT_CENTER)
		_spacer(8)
		_line("YOUR ERRORS HAVE BEEN NOTED ON YOUR RECORD.", 20, _dim, HORIZONTAL_ALIGNMENT_CENTER)
	_spacer(20)
	var row := _row()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_button(row, "[E] ACKNOWLEDGE", close)
	_footer.text = "LOG OFF PROMPTLY. LOITERING AT A TERMINAL IS THEFT OF TIME."


## Credits Kin to the player and tells them. Returns how many fit.
func _pay_out(pay: int) -> int:
	if pay <= 0 or not is_instance_valid(_player):
		return 0
	var inventory := _player.get("inventory") as Inventory
	var added := inventory.add(KIN_ID, pay) if inventory else 0
	if _player.has_signal("message"):
		if added > 0:
			_player.emit_signal("message", "Shift logged: +%d Imperial Kin" % added)
		else:
			_player.emit_signal("message", "Shift logged, but no room for the Imperial Kin")
	return added


func _start_clock(seconds: float) -> void:
	_time_left = seconds
	_timed = true


func _process(delta: float) -> void:
	if not is_open():
		return
	if _wait_left > 0.0:
		_wait_left -= delta
		if _wait_left <= 0.0:
			var then := _then
			_then = Callable()
			if then.is_valid():
				then.call()
		return
	if _phase != Phase.WORKING:
		return
	if _memorising:
		_memo_left -= delta
		_memo_label.text = "PURGE IN %.1f" % maxf(_memo_left, 0.0)
		if _memo_left <= 0.0:
			_start_typing()
	if _timed:
		var before := ceili(_time_left)
		_time_left -= delta
		if ceili(_time_left) != before and _time_left <= 5.0 and _time_left > 0.0:
			_beep("tick")
		if _time_left <= 0.0:
			_time_left = 0.0
			_timed = false
			_on_time_up()
	_update_status()


func _on_time_up() -> void:
	_beep("bad")
	if _task == Task.TRANSCRIPTION:
		_submit_code()
	else:
		_finish()


func _update_status() -> void:
	if _phase != Phase.WORKING:
		return
	var parts: PackedStringArray = [TASK_TITLES[_task]]
	match _task:
		Task.LEDGER, Task.FILING:
			parts.append("ITEM %d/%d" % [mini(_round + 1, _rounds), _rounds])
			parts.append("CORRECT %d  ERRORS %d" % [_correct, _wrong])
		Task.TRANSCRIPTION:
			parts.append("CODE %d/%d" % [mini(_round + 1, _rounds), _rounds])
		Task.REDACTION:
			parts.append("STRUCK %d" % (_hits + _false_hits))
	if _timed or _time_left > 0.0:
		var seconds := ceili(_time_left)
		parts.append("TIME %02d:%02d" % [floori(seconds / 60.0), seconds % 60])
	_status.text = "   //   ".join(parts)


## Shows a verdict line, then moves on after a beat.
func _judge(ok: bool, good_text: String, bad_text: String) -> void:
	if ok:
		_correct += 1
		_beep("good")
	else:
		_wrong += 1
		_beep("bad")
	_line("> " + (good_text if ok else bad_text), 18, _color if ok else _color.lerp(Color(1.0, 0.3, 0.2), 0.6))
	_wait(VERDICT_PAUSE, _next_round)


func _wait(seconds: float, then: Callable) -> void:
	_wait_left = seconds
	_then = then


func _choose(index: int) -> void:
	if _phase != Phase.WORKING or _wait_left > 0.0:
		return
	match _task:
		Task.LEDGER:
			_judge(index == _answer_index, "LEDGER SEALED. THE FIGURES ARE TRUE.", "DISCREPANCY. THIS IS NOTED ON YOUR RECORD.")
		Task.FILING:
			var right: String = CATEGORIES[_answer_index]
			_judge(index == _answer_index, "FILED: %s." % right, "MISFILED. CORRECT CLASS WAS %s. PAY DOCKED." % right)


# --- Ledger reconciliation -------------------------------------------------

func _ledger_round() -> void:
	_clear_body()
	_line("TITHE LEDGER %s-%03d   //   AUDIT %d OF %d" % [char(65 + _rng.randi() % 26), _rng.randi_range(1, 999), _round + 1, LEDGER_ROUNDS], 18, _dim)
	_spacer(4)
	var count := _rng.randi_range(4, 5)
	var sources := LEDGER_SOURCES.duplicate()
	_shuffle(sources)
	var total := 0
	for i in count:
		var amount := _rng.randi_range(12, 640)
		total += amount
		_ledger_row(sources[i], str(amount))
	_ledger_row("-".repeat(28), "------")
	_ledger_row("SUM DUE TO THE TITHE", "????")
	_spacer(10)
	var options := _ledger_options(total)
	_answer_index = options.find(total)
	var row := _row()
	for i in options.size():
		_button(row, "%d. %d" % [i + 1, options[i]], _choose.bind(i))
	_footer.text = "[1-4] OR CLICK TO SELECT THE TRUE SUM    [ESC] ABANDON (NO PAY)"


func _ledger_row(left: String, right: String) -> void:
	var row := HBoxContainer.new()
	_body.add_child(row)
	var name_label := _label(left, 19, _color)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var amount := _label(right, 19, _color)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.custom_minimum_size.x = 120.0
	row.add_child(amount)


## The true total and three plausible clerical mistakes, shuffled.
func _ledger_options(total: int) -> Array[int]:
	var options: Array[int] = [total]
	var slips: Array[int] = [10, -10, 100, -100, 9, -9, 90, -90, 20, -20]
	_shuffle(slips)
	for slip in slips:
		if options.size() >= 4:
			break
		var wrong := total + slip
		if wrong > 0 and not options.has(wrong):
			options.append(wrong)
	_shuffle(options)
	return options


# --- Record filing ---------------------------------------------------------

## [category, remark] pairs, no remark repeated.
func _pick_records(count: int) -> Array:
	var all: Array = []
	for category in REMARKS.size():
		for remark: String in REMARKS[category]:
			all.append([category, remark])
	_shuffle(all)
	return all.slice(0, count)


func _filing_round() -> void:
	_clear_body()
	var record: Array = _records[_round]
	_answer_index = record[0]
	_line("INCOMING RECORD %d OF %d" % [_round + 1, FILING_ROUNDS], 18, _dim)
	_spacer(4)
	_line("FILE %04d-%s" % [_rng.randi_range(1, 9999), char(65 + _rng.randi() % 26)], 20)
	_line("CITIZEN: %s, %s.%s." % [SURNAMES[_rng.randi() % SURNAMES.size()], char(65 + _rng.randi() % 26), char(65 + _rng.randi() % 26)], 20)
	_line("HAB %d%s-%03d   //   SECTOR %s" % [_rng.randi_range(1, 12), char(65 + _rng.randi() % 8), _rng.randi_range(1, 999), SECTORS[_rng.randi() % SECTORS.size()]], 20)
	_line("REMARKS: %s" % String(record[1]).to_upper(), 20)
	_spacer(10)
	var row := _row()
	for i in CATEGORIES.size():
		_button(row, "%d. %s" % [i + 1, CATEGORIES[i]], _choose.bind(i))
	_footer.text = "[1-4] OR CLICK TO FILE    [ESC] ABANDON (NO PAY)"


# --- Serial transcription --------------------------------------------------

func _code_round() -> void:
	_clear_body()
	var length := CODE_LENGTHS[_round]
	_code = ""
	for i in length:
		if length >= 7 and i == 3:
			_code += "-"
		else:
			_code += CODE_CHARS[_rng.randi() % CODE_CHARS.length()]
	_typed = ""
	_timed = false
	_time_left = 0.0
	_line("SERIAL %d OF %d   //   COMMIT TO MEMORY" % [_round + 1, _rounds], 18, _dim)
	_spacer(16)
	_line(_code, 44, _color, HORIZONTAL_ALIGNMENT_CENTER)
	_spacer(16)
	_memo_label = _line("", 18, _dim, HORIZONTAL_ALIGNMENT_CENTER)
	_memorising = true
	_memo_left = 2.0 + 0.35 * _code.length()
	_footer.text = "[ENTER] READY    [ESC] ABANDON (NO PAY)"


func _start_typing() -> void:
	_memorising = false
	_beep("move")
	_clear_body()
	_line("SERIAL %d OF %d   //   SCREEN PURGED. TRANSCRIBE." % [_round + 1, _rounds], 18, _dim)
	_spacer(16)
	_entry_label = _line("", 44, _color, HORIZONTAL_ALIGNMENT_CENTER)
	_spacer(16)
	var row := _row()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_button(row, "[ENTER] SUBMIT", _submit_code)
	_refresh_entry()
	_start_clock(CODE_TIME)
	_footer.text = "TYPE THE CODE    [BACKSPACE] CORRECT    [ENTER] SUBMIT    [ESC] ABANDON"


func _refresh_entry() -> void:
	if _entry_label:
		_entry_label.text = "> " + _typed + "_"


func _submit_code() -> void:
	if _phase != Phase.WORKING or _memorising or _wait_left > 0.0:
		return
	_timed = false
	var matched := 0
	for i in mini(_code.length(), _typed.length()):
		if _code[i] == _typed[i]:
			matched += 1
	var score := float(matched) / maxi(_code.length(), _typed.length())
	_code_scores.append(score)
	_line("RECORD: %s   //   ENTERED: %s" % [_code, _typed if _typed != "" else "(NOTHING)"], 18, _dim, HORIZONTAL_ALIGNMENT_CENTER)
	if score >= 0.999:
		_judge(true, "EXACT. SERIAL ACCEPTED.", "")
	elif score >= 0.5:
		_judge(false, "", "PARTIAL MATCH (%d%%). A CORRECTION WILL BE ISSUED." % roundi(score * 100.0))
	else:
		_judge(false, "", "TRANSCRIPTION FAILURE. THIS IS NOTED ON YOUR RECORD.")


func _type_key(event: InputEventKey) -> void:
	var key := event.physical_keycode
	if _memorising:
		if not event.echo and key in [KEY_ENTER, KEY_KP_ENTER]:
			_start_typing()
		return
	if key in [KEY_ENTER, KEY_KP_ENTER]:
		if not event.echo:
			_submit_code()
	elif key == KEY_BACKSPACE:
		if _typed != "":
			_typed = _typed.left(-1)
			_beep("key")
			_refresh_entry()
	elif event.unicode > 0 and not event.echo:
		var typed_char := char(event.unicode).to_upper()
		if typed_char in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-" and _typed.length() < _code.length() + 2:
			_typed += typed_char
			_beep("key")
			_refresh_entry()


# --- Decree redaction ------------------------------------------------------

func _build_decree() -> void:
	_clear_body()
	var pool := FORBIDDEN_POOL.duplicate()
	_shuffle(pool)
	_forbidden.assign(pool.slice(0, 4))
	_line("FORBIDDEN TERMS THIS CYCLE: %s" % ", ".join(PackedStringArray(_forbidden)), 20)
	_line("DECREE %d-%s   //   FOR POSTING IN THE LOWER STACKS" % [_rng.randi_range(100, 999), SECTORS[_rng.randi() % SECTORS.size()]], 16, _dim)
	_spacer(6)
	var lines := DECREE_LINES.duplicate()
	_shuffle(lines)
	var tokens: Array[String] = []
	var bad_flags: Array[bool] = []
	for i in 5:
		for word: String in String(lines[i]).split(" "):
			if word.contains("{w}"):
				var bad := _rng.randf() < 0.6
				var fill: String = _forbidden[_rng.randi() % _forbidden.size()] if bad else DECOYS[_rng.randi() % DECOYS.size()]
				tokens.append(word.replace("{w}", fill.to_lower()).to_upper())
				bad_flags.append(bad)
			else:
				tokens.append(word.to_upper())
				bad_flags.append(false)
	# Always at least four forbidden words to find.
	var bad_count := bad_flags.count(true)
	if bad_count < 4:
		for i in tokens.size():
			if bad_count >= 4:
				break
			var stripped := _strip(tokens[i])
			if not bad_flags[i] and DECOYS.has(stripped):
				tokens[i] = tokens[i].replace(stripped, _forbidden[_rng.randi() % _forbidden.size()])
				bad_flags[i] = true
				bad_count += 1
	_forbidden_total = bad_count
	_hits = 0
	_false_hits = 0
	_cursor = 0
	_word_buttons.clear()
	_word_bad.clear()
	_word_struck.clear()
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 2)
	_body.add_child(flow)
	for i in tokens.size():
		var button := _word_button(tokens[i])
		button.pressed.connect(_strike.bind(i))
		button.mouse_entered.connect(_set_cursor.bind(i))
		flow.add_child(button)
		_word_buttons.append(button)
		_word_bad.append(bad_flags[i])
		_word_struck.append(false)
	_spacer(8)
	var row := _row()
	_button(row, "[ENTER] SUBMIT DECREE", _finish)
	_set_cursor(0)
	_footer.text = "CLICK, OR [ARROWS] + [SPACE], TO STRIKE    [ENTER] SUBMIT    [ESC] ABANDON"


func _strip(word: String) -> String:
	return word.strip_edges().trim_suffix(".").trim_suffix(",").trim_suffix(";")


func _word_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 19)
	var box := StyleBoxEmpty.new()
	box.content_margin_left = 3.0
	box.content_margin_right = 3.0
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("hover", _hover_box)
	button.add_theme_stylebox_override("pressed", _hover_box)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.set_meta("plain", box)
	return button


func _set_cursor(index: int) -> void:
	if _word_buttons.is_empty():
		return
	if _cursor >= 0 and _cursor < _word_buttons.size() and not _word_struck[_cursor]:
		_word_buttons[_cursor].add_theme_stylebox_override("normal", _word_buttons[_cursor].get_meta("plain"))
	_cursor = clampi(index, 0, _word_buttons.size() - 1)
	if not _word_struck[_cursor]:
		_word_buttons[_cursor].add_theme_stylebox_override("normal", _hover_box)


func _strike(index: int) -> void:
	if _phase != Phase.WORKING or _task != Task.REDACTION or _word_struck[index]:
		return
	_word_struck[index] = true
	var button := _word_buttons[index]
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _struck_box)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(state, _color)
	if _word_bad[index]:
		_hits += 1
		_beep("good")
	else:
		_false_hits += 1
		_beep("bad")
		_flash_error()
	if _hits >= _forbidden_total:
		_wait(0.4, _finish)


## A red pulse over the screen for a wrong strike.
func _flash_error() -> void:
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.1, 0.05, 0.18)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(flash)
	var tween := flash.create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)


func _redact_key(event: InputEventKey) -> void:
	var key := event.physical_keycode
	if key in [KEY_LEFT, KEY_A]:
		_set_cursor(_cursor - 1)
		_beep("move")
	elif key in [KEY_RIGHT, KEY_D]:
		_set_cursor(_cursor + 1)
		_beep("move")
	elif key in [KEY_UP, KEY_W]:
		_set_cursor(_cursor - 8)
		_beep("move")
	elif key in [KEY_DOWN, KEY_S]:
		_set_cursor(_cursor + 8)
		_beep("move")
	elif event.echo:
		return
	elif key in [KEY_SPACE, KEY_E]:
		_strike(_cursor)
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		_finish()


# --- Input -----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	var key_event := event as InputEventKey
	if not key_event.pressed or Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	var key := key_event.physical_keycode
	if key == KEY_ESCAPE or _is_action(event, &"release_mouse"):
		if not key_event.echo:
			if _phase == Phase.RESULT:
				close()
			else:
				abandon()
		return
	var confirm := key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or _is_action(event, &"interact")
	match _phase:
		Phase.BRIEFING:
			if confirm and not key_event.echo:
				_begin_task()
		Phase.RESULT:
			if confirm and not key_event.echo and _wait_left <= 0.0:
				close()
		Phase.WORKING:
			if _wait_left > 0.0:
				return
			match _task:
				Task.LEDGER, Task.FILING:
					if key_event.echo:
						return
					if key >= KEY_1 and key <= KEY_4:
						_choose(key - KEY_1)
					elif key >= KEY_KP_1 and key <= KEY_KP_4:
						_choose(key - KEY_KP_1)
				Task.TRANSCRIPTION:
					_type_key(key_event)
				Task.REDACTION:
					_redact_key(key_event)


## Actions are registered at runtime (input_setup.gd); don't trip on a
## missing one.
func _is_action(event: InputEvent, action: StringName) -> bool:
	return InputMap.has_action(action) and event.is_action(action)


# --- Layout ----------------------------------------------------------------

func _build() -> void:
	if _root:
		_root.queue_free()
	_plain_box = _box(Color(_color, 0.0), Color(_color, 0.55), 1)
	_hover_box = _box(Color(_color, 0.16), Color(_color, 0.9), 1)
	_struck_box = _box(_color, _color, 0)
	_struck_box.content_margin_left = 3.0
	_struck_box.content_margin_right = 3.0

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = _make_theme()
	add_child(_root)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.0, 0.0, 0.0, 0.88)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(backdrop)

	# The monitor's housing, then the tube inside it.
	var bezel := PanelContainer.new()
	var bezel_box := _box(Color(0.09, 0.085, 0.075), Color(0.22, 0.2, 0.16), 3, 14)
	bezel_box.content_margin_left = 22.0
	bezel_box.content_margin_right = 22.0
	bezel_box.content_margin_top = 20.0
	bezel_box.content_margin_bottom = 20.0
	bezel.add_theme_stylebox_override("panel", bezel_box)
	bezel.anchor_left = 0.06
	bezel.anchor_right = 0.94
	bezel.anchor_top = 0.05
	bezel.anchor_bottom = 0.95
	_root.add_child(bezel)

	var tube := PanelContainer.new()
	var tube_box := _box(_color.darkened(0.93), Color(0.0, 0.0, 0.0), 2, 18)
	tube_box.content_margin_left = 34.0
	tube_box.content_margin_right = 34.0
	tube_box.content_margin_top = 24.0
	tube_box.content_margin_bottom = 20.0
	tube.add_theme_stylebox_override("panel", tube_box)
	tube.clip_contents = true
	bezel.add_child(tube)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	tube.add_child(column)

	_header = _label("WESLAND WORKING TERMINUS // POD %02d // COGITATOR SHIFT" % _pod, 20, _color)
	column.add_child(_header)
	column.add_child(_label("ADMINISTRATUM SUB-OFFICE VII  ·  CLERICAL LABOUR DIVISION  ·  ALL KEYSTROKES ARE RECORDED", 13, _dim))
	_status = _label("", 15, _color)
	column.add_child(_status)
	column.add_child(_rule())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	scroll.add_child(_body)

	column.add_child(_rule())
	_footer = _label("", 14, _dim)
	column.add_child(_footer)

	# Scanlines, roll bar and vignette over the whole tube.
	var scanlines := ColorRect.new()
	scanlines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _scanline_shader == null:
		_scanline_shader = Shader.new()
		_scanline_shader.code = SCANLINE_SHADER
	var material := ShaderMaterial.new()
	material.shader = _scanline_shader
	scanlines.material = material
	tube.add_child(scanlines)


func _make_theme() -> Theme:
	if _mono == null:
		_mono = SystemFont.new()
		_mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "Consolas", "Menlo", "Courier New", "monospace"])
	var theme := Theme.new()
	theme.default_font = _mono
	theme.default_font_size = 18
	var glow := Color(_color, 0.35)
	for type in ["Label", "Button"]:
		theme.set_color("font_shadow_color", type, glow)
		theme.set_constant("shadow_offset_x", type, 0)
		theme.set_constant("shadow_offset_y", type, 0)
		theme.set_constant("shadow_outline_size", type, 6)
	theme.set_color("font_color", "Label", _color)
	theme.set_color("font_color", "Button", _color)
	theme.set_color("font_hover_color", "Button", _color.lightened(0.4))
	theme.set_color("font_pressed_color", "Button", _color.lightened(0.6))
	theme.set_color("font_focus_color", "Button", _color)
	theme.set_stylebox("normal", "Button", _plain_box)
	theme.set_stylebox("hover", "Button", _hover_box)
	theme.set_stylebox("pressed", "Button", _hover_box)
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("disabled", "Button", _plain_box)
	return theme


func _box(bg: Color, edge: Color, border: int, radius: int = 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 5.0
	box.content_margin_bottom = 5.0
	return box


func _rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Color(_color, 0.35)
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _line(text: String, size: int = 19, color: Color = _color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := _label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = align
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(label)
	return label


func _spacer(height: float) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(spacer)


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	return row


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(action)
	button.mouse_entered.connect(_beep.bind("move"))
	parent.add_child(button)
	return button


func _clear_body() -> void:
	_entry_label = null
	_memo_label = null
	_memorising = false
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()


func _shuffle(array: Array) -> void:
	for i in range(array.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var held: Variant = array[i]
		array[i] = array[j]
		array[j] = held


func _beep(sound: String) -> void:
	if _beeper == null:
		return
	_beeper.stream = TerminalBeeps.get_sound(sound)
	_beeper.pitch_scale = 1.0 + _rng.randf_range(-0.03, 0.03) if sound == "key" else 1.0
	_beeper.play()

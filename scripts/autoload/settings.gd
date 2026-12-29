extends Node
## Centralised configuration: graphics, audio and key bindings.

signal changed

const PATH = "user://settings.cfg"

const PRESETS = [
	{"name": "Low", "shadows": false, "scale": 0.75, "msaa": Viewport.MSAA_DISABLED, "peds": 8, "traffic": 5, "far": 560.0},
	{"name": "Medium", "shadows": true, "scale": 1.0, "msaa": Viewport.MSAA_DISABLED, "peds": 16, "traffic": 9, "far": 720.0},
	{"name": "High", "shadows": true, "scale": 1.0, "msaa": Viewport.MSAA_4X, "peds": 26, "traffic": 15, "far": 950.0},
]

## action: [label, keyboard keys, gamepad button or -1, gamepad axis or -1, axis direction]
const ACTIONS = {
	"move_forward": ["Forward / accelerate", [KEY_W, KEY_UP], -1, JOY_AXIS_LEFT_Y, -1.0],
	"move_back": ["Back / brake / reverse", [KEY_S, KEY_DOWN], -1, JOY_AXIS_LEFT_Y, 1.0],
	"move_left": ["Left", [KEY_A, KEY_LEFT], -1, JOY_AXIS_LEFT_X, -1.0],
	"move_right": ["Right", [KEY_D, KEY_RIGHT], -1, JOY_AXIS_LEFT_X, 1.0],
	"sprint": ["Sprint", [KEY_SHIFT], JOY_BUTTON_LEFT_STICK, -1, 0.0],
	"jump": ["Jump / handbrake", [KEY_SPACE], JOY_BUTTON_A, -1, 0.0],
	"interact": ["Interact / talk", [KEY_E], JOY_BUTTON_X, -1, 0.0],
	"vehicle": ["Enter / exit vehicle", [KEY_F], JOY_BUTTON_Y, -1, 0.0],
	"horn": ["Horn", [KEY_H], JOY_BUTTON_RIGHT_STICK, -1, 0.0],
	"dance": ["Dance", [KEY_G], JOY_BUTTON_B, -1, 0.0],
	"weapon": ["Draw / holster gun", [KEY_Q], JOY_BUTTON_LEFT_SHOULDER, -1, 0.0],
	"shoot": ["Fire", [KEY_CTRL], -1, JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"radio": ["Car radio", [KEY_R], JOY_BUTTON_DPAD_LEFT, -1, 0.0],
	"camera": ["Camera distance", [KEY_V], JOY_BUTTON_DPAD_UP, -1, 0.0],
	"cheats": ["Cheat codes", [KEY_T], JOY_BUTTON_DPAD_DOWN, -1, 0.0],
	"map": ["Map", [KEY_M], JOY_BUTTON_BACK, -1, 0.0],
	"pause": ["Pause", [KEY_ESCAPE], JOY_BUTTON_START, -1, 0.0],
}

var quality: int = 1
## Set when the last start-up never finished: plain people and models.
var safe_mode: bool = false
## Where the last start-up stopped, or "".
var last_stop: String = ""
const BOOT_LOG = "user://boot_stage.txt"
var master_volume: float = 0.8
var sfx_volume: float = 0.8
var mouse_sensitivity: float = 1.0
var bindings: Dictionary = {}
## The six art layers. Each can be switched off to see what it adds.
var layers: Dictionary = {"light": true, "texture": true, "depth": true, "motion": true, "effects": true, "sound": true}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("mobile"):
		quality = 0
	load_settings()
	apply_bindings()
	if DisplayServer.get_name() != "headless" and FileAccess.file_exists(BOOT_LOG):
		last_stop = FileAccess.get_file_as_string(BOOT_LOG)
		boot_done()
		if last_stop != "":
			safe_mode = true
			quality = 0
			save_settings()


## Notes the step about to run, so a crash can be traced on the next start.
func boot_mark(stage: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var file = FileAccess.open(BOOT_LOG, FileAccess.WRITE)
	if file:
		file.store_string(stage)
		file.close()


func boot_done() -> void:
	if FileAccess.file_exists(BOOT_LOG):
		DirAccess.remove_absolute(BOOT_LOG)


func preset() -> Dictionary:
	return PRESETS[clampi(quality, 0, PRESETS.size() - 1)]


func load_settings() -> void:
	var cfg = ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	quality = clampi(int(cfg.get_value("video", "quality", quality)), 0, 2)
	master_volume = clampf(float(cfg.get_value("audio", "master", master_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	mouse_sensitivity = clampf(float(cfg.get_value("input", "sensitivity", mouse_sensitivity)), 0.2, 3.0)
	for key in layers:
		layers[key] = bool(cfg.get_value("layers", key, true))
	safe_mode = bool(cfg.get_value("video", "safe_mode", false))
	var saved = cfg.get_value("input", "bindings", {})
	if saved is Dictionary:
		bindings = saved


func save_settings() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "safe_mode", safe_mode)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("input", "sensitivity", mouse_sensitivity)
	cfg.set_value("input", "bindings", bindings)
	for key in layers:
		cfg.set_value("layers", key, layers[key])
	var err = cfg.save(PATH)
	if err != OK:
		push_warning("Could not save settings: %s" % error_string(err))
	changed.emit()


func layer(key: String) -> bool:
	return bool(layers.get(key, true))


func apply_video(viewport: Viewport) -> void:
	var p = preset()
	viewport.scaling_3d_scale = p["scale"]
	viewport.msaa_3d = p["msaa"]


func apply_bindings() -> void:
	for action in ACTIONS:
		var spec = ACTIONS[action]
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.25)
		var keys = spec[1]
		if bindings.has(action):
			keys = [int(bindings[action])]
		for k in keys:
			var ev = InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		if spec[2] >= 0:
			var btn = InputEventJoypadButton.new()
			btn.button_index = spec[2]
			InputMap.action_add_event(action, btn)
		# Not on phones, where every tap would count as a click.
		if action == "shoot" and not is_touch():
			var click = InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			InputMap.action_add_event(action, click)
		if spec[3] >= 0:
			var axis = InputEventJoypadMotion.new()
			axis.axis = spec[3]
			axis.axis_value = spec[4]
			InputMap.action_add_event(action, axis)


func rebind(action: String, keycode: int) -> void:
	bindings[action] = keycode
	apply_bindings()
	save_settings()


func reset_bindings() -> void:
	bindings.clear()
	apply_bindings()
	save_settings()


func key_name(action: String) -> String:
	if bindings.has(action):
		return OS.get_keycode_string(int(bindings[action]))
	return OS.get_keycode_string(ACTIONS[action][1][0])


func is_touch() -> bool:
	return OS.has_feature("mobile")

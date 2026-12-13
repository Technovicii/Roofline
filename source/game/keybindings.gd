extends RefCounted
## A profile consists of eighteen distinct physical positions for thirteen
## gameplay actions. Secondary positions (e.g. arrow keys) can be moved too.
## UI navigation is deliberately separate: Esc/Enter/F4 remain rescue keys.
const ACTIONS := ["forward", "back", "left", "right", "sprint", "jump",
	"grab", "crouch", "view", "restart", "precision", "dive",
	"forward", "back", "left", "right", "crouch", "gear"]
const LABELS := ["前进", "后退", "左移", "右移", "疾跑", "跳跃 / 攀上",
	"抓边 / 撑跃", "滑铲 / 翻滚", "切换视角", "返回检查点", "蓄力远跳", "俯冲翻滚",
	"前进 · 备选", "后退 · 备选", "左移 · 备选", "右移 · 备选", "滑铲 · 备选", "道具 / 残影"]
const DEFAULTS := [KEY_W, KEY_S, KEY_A, KEY_D, KEY_SHIFT, KEY_SPACE,
	KEY_E, KEY_CTRL, KEY_V, KEY_R, KEY_Q, KEY_F,
	KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_C, KEY_G]
static var _primary := {}
static var _alternate := {}

static func permitted(code: int) -> bool:
	if code in [KEY_M, KEY_N]:
		return false # City mute and lesson skip remain available in all profiles.
	return (code >= KEY_A and code <= KEY_Z) or (code >= KEY_0 and code <= KEY_9) or code in [
		KEY_SHIFT, KEY_CTRL, KEY_SPACE, KEY_UP, KEY_LEFT, KEY_RIGHT, KEY_DOWN,
		KEY_MINUS, KEY_EQUAL, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_COMMA,
		KEY_PERIOD, KEY_SLASH, KEY_SEMICOLON, KEY_APOSTROPHE, KEY_BACKSLASH]

static func label(code: int) -> String:
	match code:
		KEY_SPACE: return "空格"
		KEY_SHIFT: return "Shift"
		KEY_CTRL: return "Ctrl"
		KEY_UP: return "↑"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_DOWN: return "↓"
	# Keep punctuation compact in the handbook and HUD as well as keycaps.
	if code >= 33 and code <= 126:
		return String.chr(code)
	return OS.get_keycode_string(code as Key)

static func caption(action: StringName, alternative: int = 0) -> String:
	# Context prompts ask for several labels each physics frame. Cache them
	# when installing a profile instead of copying InputMap arrays each time.
	if alternative == 0 and _primary.has(action): return _primary[action]
	if alternative == 1 and _alternate.has(action): return _alternate[action]
	if InputMap.has_action(action):
		var events := InputMap.action_get_events(action)
		if alternative >= 0 and alternative < events.size():
			var key := events[alternative] as InputEventKey
			if key != null:
				return label(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	var first := ACTIONS.find(String(action))
	if first < 0: return "?"
	var fallback := ACTIONS.rfind(String(action)) if alternative == 1 else first
	return label(DEFAULTS[fallback])

static func from_profile(data: Variant) -> Array:
	# Read only a complete, internally consistent set of safe key positions.
	# Do not accept serialized event objects or partial overrides from disk.
	if not data is Array or data.size() != ACTIONS.size():
		return DEFAULTS.duplicate()
	var clean := []
	for key in data:
		if not key is int or not permitted(key) or clean.has(key):
			return DEFAULTS.duplicate()
		clean.append(key)
	return clean

static func install(data: Array) -> void:
	var positions := from_profile(data)
	_primary.clear()
	_alternate.clear()
	for i in range(ACTIONS.size()):
		var action := StringName(ACTIONS[i])
		if not _primary.has(action):
			if InputMap.has_action(action):
				if Input.is_action_pressed(action):
					Input.action_release(action)
				InputMap.action_erase_events(action)
			else:
				InputMap.add_action(action)
			_primary[action] = label(positions[i])
		else:
			_alternate[action] = label(positions[i])
		var e := InputEventKey.new()
		e.physical_keycode = positions[i] as Key
		InputMap.action_add_event(action, e)

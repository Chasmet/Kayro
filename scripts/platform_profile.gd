extends RefCounted
## Device classification and physical input; touch remains independent.

const DEADZONE = 0.21
const PORTRAIT = Vector2i(720,1280)
const LANDSCAPE = Vector2i(1600,900)

static func is_tv() -> bool:
	if not OS.has_feature("android"): return false
	if not Engine.has_singleton("AndroidRuntime"): return false
	var runtime = Engine.get_singleton("AndroidRuntime")
	var context = runtime.getApplicationContext()
	if context == null: return false
	var manager = context.getPackageManager()
	if manager == null: return false
	return bool(manager.hasSystemFeature("android.software.leanback")) or bool(manager.hasSystemFeature("android.hardware.type.television"))

static func logical_size(physical: Vector2i, television: bool = false) -> Vector2i:
	return LANDSCAPE if television or physical.x > physical.y else PORTRAIT

static func stick(raw: Vector2) -> Vector2:
	var magnitude = minf(raw.length(),1.0)
	if magnitude <= DEADZONE: return Vector2.ZERO
	return raw.normalized() * ((magnitude-DEADZONE)/(1.0-DEADZONE))

static func movement(id: int) -> Vector2:
	if id < 0: return Vector2.ZERO
	var analog = stick(Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y)))
	var digital = Vector2(
		float(Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_RIGHT))-float(Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_LEFT)),
		float(Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_DOWN))-float(Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_UP)))
	return (analog + digital).limit_length()

static func look(id: int) -> Vector2:
	if id < 0: return Vector2.ZERO
	return stick(Vector2(Input.get_joy_axis(id,JOY_AXIS_RIGHT_X),Input.get_joy_axis(id,JOY_AXIS_RIGHT_Y)))

static func action_for(button: int) -> String:
	match button:
		JOY_BUTTON_A: return "jump"
		JOY_BUTTON_B: return "dodge"
		JOY_BUTTON_X: return "punch"
		JOY_BUTTON_Y: return "kick"
		JOY_BUTTON_LEFT_SHOULDER: return "crouch"
		JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_STICK: return "sprint"
		JOY_BUTTON_RIGHT_STICK: return "view"
		JOY_BUTTON_BACK: return "journal"
		JOY_BUTTON_START: return "menu"
	return ""

static func configure_menu(root: Node) -> void:
	if root is ScrollContainer:
		root.follow_focus = true
	if root is BaseButton:
		var frame = StyleBoxFlat.new()
		frame.bg_color = Color(0,0,0,0)
		frame.set_border_width_all(4)
		frame.border_color = Color("#ffdf88")
		frame.set_corner_radius_all(14)
		root.add_theme_stylebox_override("focus",frame)
	for child in root.get_children():
		configure_menu(child)

static func first_focusable(root: Node) -> Control:
	if root is Control and not root.is_visible_in_tree(): return null
	if root.is_queued_for_deletion(): return null
	if root is BaseButton and not root.disabled and root.focus_mode != Control.FOCUS_NONE: return root
	if root is LineEdit and root.editable and root.focus_mode != Control.FOCUS_NONE: return root
	for child in root.get_children():
		var result = first_focusable(child)
		if result != null: return result
	return null

static func register_menu_input() -> void:
	var bindings = {
		"ui_accept": JOY_BUTTON_A,
		"ui_cancel": JOY_BUTTON_B,
		"ui_up": JOY_BUTTON_DPAD_UP,
		"ui_down": JOY_BUTTON_DPAD_DOWN,
		"ui_left": JOY_BUTTON_DPAD_LEFT,
		"ui_right": JOY_BUTTON_DPAD_RIGHT,
	}
	for name in bindings:
		var event = InputEventJoypadButton.new()
		event.device = -1
		event.button_index = bindings[name]
		if not InputMap.action_has_event(name,event):
			InputMap.action_add_event(name,event)

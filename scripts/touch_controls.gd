extends Control

signal move_changed(value: Vector2)
signal action_pressed(action: String)
const RADIUS = 82.0
const DEADZONE = 0.13
var stick_id: int = -1
var knob = Vector2.ZERO
var action_ids: Dictionary = {}
var actions = {"jump":"SAUT","attack":"FRAPPE","dodge":"DASH"}

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func stick_center() -> Vector2:
	return Vector2(128,size.y-135)

func action_center(action: String) -> Vector2:
	match action:
		"jump": return Vector2(size.x-86,size.y-235)
		"attack": return Vector2(size.x-86,size.y-105)
		_: return Vector2(size.x-216,size.y-105)

func _draw():
	var center = stick_center()
	draw_circle(center, RADIUS+12, Color(0.03,0.10,0.17,0.72))
	draw_arc(center,RADIUS+10,0,TAU,64,Color(0.36,0.81,0.96,0.8),3,true)
	draw_circle(center+knob,35,Color(0.20,0.60,0.76,0.88))
	draw_arc(center+knob,35,0,TAU,48,Color("#a8efff"),3,true)
	var font = ThemeDB.fallback_font
	for action in actions:
		var pos = action_center(action)
		var held = action_ids.values().has(action)
		var color = Color(0.76,0.36,0.12,0.93) if held else Color(0.04,0.16,0.25,0.88)
		draw_circle(pos,55,color)
		draw_arc(pos,55,0,TAU,48,Color("#69cfe8"),3,true)
		var label: String = actions[action]
		var width = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
		draw_string(font,pos+Vector2(-width/2,8),label,HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color.WHITE)

func update_stick(pos: Vector2):
	var raw = (pos-stick_center()).limit_length(RADIUS)/RADIUS
	knob = raw*RADIUS
	var magnitude = raw.length()
	var direction = Vector2.ZERO
	if magnitude > DEADZONE:
		direction = raw.normalized()*((magnitude-DEADZONE)/(1.0-DEADZONE))
	move_changed.emit(direction)
	queue_redraw()

func handle_press(id: int, pos: Vector2) -> bool:
	if not is_visible_in_tree():
		return false
	if stick_id == -1 and pos.distance_to(stick_center()) <= RADIUS+32:
		stick_id = id
		update_stick(pos)
		return true
	for action in actions:
		if pos.distance_to(action_center(action)) <= 67:
			action_ids[id] = action
			action_pressed.emit(action)
			queue_redraw()
			return true
	return false

func handle_release(id: int) -> bool:
	if id == stick_id:
		stick_id = -1
		knob = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
		queue_redraw()
		return true
	if action_ids.has(id):
		action_ids.erase(id)
		queue_redraw()
		return true
	return false

func _input(event):
	var handled = false
	if event is InputEventScreenTouch:
		var pos = get_global_transform_with_canvas().affine_inverse()*event.position
		handled = handle_press(event.index,pos) if event.pressed else handle_release(event.index)
	elif event is InputEventScreenDrag and event.index == stick_id:
		update_stick(get_global_transform_with_canvas().affine_inverse()*event.position)
		handled = true
	elif not DisplayServer.is_touchscreen_available():
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			var pos = get_global_transform_with_canvas().affine_inverse()*event.position
			handled = handle_press(1000,pos) if event.pressed else handle_release(1000)
		elif event is InputEventMouseMotion and stick_id == 1000:
			update_stick(get_global_transform_with_canvas().affine_inverse()*event.position)
			handled = true
	if handled:
		get_viewport().set_input_as_handled()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		stick_id = -1
		action_ids.clear()
		knob = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
		queue_redraw()

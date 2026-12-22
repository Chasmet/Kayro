extends Control

const Locale = preload("res://scripts/localization.gd")

signal look(delta: Vector2)
var look_id = -1
var protected_controls: Array[Control] = []
signal move_changed(value: Vector2)
signal action_pressed(action: String)
const RADIUS = 82.0
const DEADZONE = 0.13
var stick_id: int = -1
var knob = Vector2.ZERO
var action_ids: Dictionary = {}
var punch_left_next = true
var kick_left_next = true
var punch_step: int = 0
var kick_step: int = 0
var sprint_on = false
var crouch_on = false
var combo_menu = false
var context_label = ""
var vehicle_mode = false
var power_text = ""

func set_context(value: String, mounted: bool):
	if context_label == value and vehicle_mode == mounted:
		return
	context_label = value
	vehicle_mode = mounted
	if mounted:
		combo_menu = false
	queue_redraw()

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func set_stance(sprint_value: bool, crouch_value: bool):
	sprint_on = sprint_value
	crouch_on = crouch_value
	queue_redraw()

func stick_center() -> Vector2:
	return Vector2(145,size.y-163)

func actions() -> Array:
	if vehicle_mode:
		return ["context"] if context_label != "" else []
	var result = ["punch_left","punch_right","kick_left","kick_right","double_kick","close","dodge_left","dodge","dodge_right"] if combo_menu else ["jump","sprint","attack","kick","crouch","combos","dodge_left","dodge","dodge_right"]
	if context_label != "":
		result.append("context")
	if power_text != "": result.append("power")
	return result

func action_rect(action: String) -> Rect2:
	if action == "power": return Rect2(37,size.y-415,216,88)
	if action == "context" and context_label != "":
		var w = minf(340.0,size.x*0.49)
		return Rect2(size.x-w-20,size.y-544,w,88) if not vehicle_mode else Rect2(size.x-w-20,size.y-135,w,96)
	var index = actions().find(action)
	if index < 0: return Rect2()
	var width = minf(340.0,size.x*0.49)
	var x = size.x-width-20
	if index < 6:
		var w = (width-10)/2
		return Rect2(x + (index%2)*(w+10),size.y-442+floori(index/2.0)*106,w,96)
	var side = (width-20)*0.28
	var middle = width-20-2*side
	if index == 6: return Rect2(x,size.y-124,side,86)
	if index == 7: return Rect2(x+side+10,size.y-124,middle,86)
	return Rect2(x+side+middle+20,size.y-124,side,86)

func action_center(action: String) -> Vector2:
	return action_rect(action).get_center()

func label_for(action: String) -> String:
	match action:
		"context": return context_label
		"power": return power_text
		"jump": return "Saut"
		"sprint": return "Sprint"
		"attack": return "Poing"
		"kick": return "Pied"
		"crouch": return "Accroupi"
		"combos": return "Coups"
		"dodge_left": return "←"
		"dodge_right": return "→"
		"dodge": return "Esquive"
		"punch_left": return "Poing G"
		"punch_right": return "Poing D"
		"kick_left": return "Pied G"
		"kick_right": return "Pied D"
		"double_kick": return "Double pied"
		_: return "Retour"

func _draw():
	var center = stick_center()
	draw_circle(center, RADIUS+12, Color(0.03,0.10,0.17,0.78))
	draw_arc(center,RADIUS+10,0,TAU,64,Color(0.36,0.81,0.96,0.8),3,true)
	draw_circle(center+knob,35,Color(0.20,0.60,0.76,0.88))
	draw_arc(center+knob,35,0,TAU,48,Color("#a8efff"),3,true)
	var font = ThemeDB.fallback_font
	for action in actions():
		var rect = action_rect(action)
		var held = action_ids.values().has(action) or (action == "sprint" and sprint_on) or (action == "crouch" and crouch_on)
		var color = Color("#d89a4e") if action in ["jump","sprint"] else (Color("#523526") if action in ["kick","kick_left","kick_right","double_kick"] else Color("#163644"))
		if action == "context": color = Color("#26746b")
		if action == "power": color = Color("#693b86")
		if held: color = Color("#278a8b")
		var style = StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(23)
		style.set_border_width_all(2)
		style.border_color = Color("#82d5d5")
		draw_style_box(style,rect)
		var label = Locale.t(label_for(action))
		var font_size = 21 if action == "double_kick" or action == "dodge" else 23
		var text_width = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		while text_width > rect.size.x - 12 and font_size > 13:
			font_size -= 1
			text_width = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		var center_button = rect.get_center()
		draw_string(font,center_button+Vector2(-text_width/2, -3 if action in ["attack","kick"] else 7),label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color.WHITE)
		if action in ["attack","kick"]:
			var next_step = punch_step if action == "attack" else kick_step
			var sequence = "G  D  G  D"
			var seq_width = font.get_string_size(sequence,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
			draw_string(font,center_button+Vector2(-seq_width/2,27),sequence,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#a8efff"))
			var prefix = sequence.substr(0,next_step*3)
			var letter_x = center_button.x-seq_width/2+font.get_string_size(prefix,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
			draw_line(Vector2(letter_x,center_button.y+31),Vector2(letter_x+13,center_button.y+31),Color.WHITE,3)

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
	if not is_visible_in_tree() or action_ids.has(id) or stick_id == id:
		return false
	# The HUD buttons may move as the life/XP layout grows; camera gestures must not swallow them.
	for control in protected_controls:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(pos):
			return false
	if stick_id == -1 and pos.distance_to(stick_center()) <= RADIUS+32:
		stick_id = id
		update_stick(pos)
		return true
	for action in actions():
		if action_rect(action).has_point(pos):
			action_ids[id] = action
			match action:
				"combos": combo_menu = true
				"close": combo_menu = false
				"attack":
					action_pressed.emit("punch_left" if punch_left_next else "punch_right")
					punch_left_next = not punch_left_next
					punch_step = (punch_step+1)%4
				"kick":
					action_pressed.emit("kick_left" if kick_left_next else "kick_right")
					kick_left_next = not kick_left_next
					kick_step = (kick_step+1)%4
				"sprint":
					sprint_on = not sprint_on
					if sprint_on: crouch_on = false
					action_pressed.emit("sprint_on" if sprint_on else "sprint_off")
				"crouch":
					crouch_on = not crouch_on
					if crouch_on: sprint_on = false
					action_pressed.emit("crouch_on" if crouch_on else "crouch_off")
				_:
					action_pressed.emit(action)
			queue_redraw()
			return true
	if pos.y>205 and pos.y<size.y-455 and look_id==-1:
		look_id = id
		return true
	return false

func handle_release(id: int) -> bool:
	if id == look_id:
		look_id = -1
		return true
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
	elif event is InputEventScreenDrag and event.index==look_id:
		look.emit(event.relative)
		handled = true
	elif event is InputEventScreenDrag and event.index == stick_id:
		update_stick(get_global_transform_with_canvas().affine_inverse()*event.position)
		handled = true
	elif not DisplayServer.is_touchscreen_available():
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			var pos = get_global_transform_with_canvas().affine_inverse()*event.position
			handled = handle_press(1000,pos) if event.pressed else handle_release(1000)
		elif event is InputEventMouseMotion and look_id==1000:
			look.emit(event.relative)
			handled = true
		elif event is InputEventMouseMotion and stick_id == 1000:
			update_stick(get_global_transform_with_canvas().affine_inverse()*event.position)
			handled = true
	if handled: get_viewport().set_input_as_handled()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		stick_id = -1
		look_id = -1
		action_ids.clear()
		knob = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
		queue_redraw()

func clear_held_input():
	stick_id = -1
	look_id = -1
	action_ids.clear()
	knob = Vector2.ZERO
	sprint_on = false
	move_changed.emit(Vector2.ZERO)
	queue_redraw()

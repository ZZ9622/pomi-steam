extends Node2D

const StationView = preload("res://scripts/station_view.gd")
const VIEW_SIZE := Vector2i(1600, 450)
const PIVOT := Vector2(477, 313)
const SPAN := 714.0
const RAISED := -0.38
const LOWERED := -0.073
const CAT_MARK := 0.95
const LEFT_LIP := 493.0
const LEFT_FLOOR := 339.0
const RIGHT_LIP := 1162.0
const RIGHT_FLOOR := 269.0
const SHUTTLE_X := [558.0, 820.0, 1112.0]
const SHUTTLE_Y := 306.0
const GATE_X := 1306.0

enum Role { HUMAN, POMI }
enum CatPose { GROUND, GRIP, RIDE, AIR }

var role := Role.HUMAN
var cat_pose := CatPose.GROUND
var room := 1
var human := Vector2(270, LEFT_FLOOR)
var cat := Vector2(366, LEFT_FLOOR)
var human_face := 1
var cat_face := 1
var angle := RAISED
var angle_goal := RAISED
var grip := 0.12
var cat_velocity := Vector2.ZERO
var shutter_x := float(SHUTTLE_X[0])
var shutter_stop := 0
var track_released := false
var unlocked := false
var finished := false
var elapsed := 0.0
var human_stride := 0.0
var cat_stride := 0.0
var notice := ""
var notice_for := 0.0
var views: Array = []

func _ready() -> void:
	_bind("pomi_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("pomi_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("pomi_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_bind("pomi_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("pomi_use", [KEY_E], [JOY_BUTTON_X])
	_bind("pomi_jump", [KEY_SPACE], [JOY_BUTTON_A])
	_bind("pomi_swap", [KEY_TAB], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("pomi_restart", [KEY_R], [JOY_BUTTON_BACK])
	_bind("pomi_next", [KEY_ENTER], [JOY_BUTTON_START])
	for index in 2:
		var viewport := SubViewport.new()
		viewport.size = VIEW_SIZE
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var view := StationView.new()
		view.game = self
		view.is_cat_view = index == 1
		viewport.add_child(view)
		views.append(viewport)
	queue_redraw()

func _bind(action: StringName, keys: Array, buttons: Array, axis := -1, direction := 0.0) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.35)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	for button in buttons:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		InputMap.action_add_event(action, event)
	if axis >= 0:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = direction
		InputMap.action_add_event(action, event)

func _draw() -> void:
	for index in views.size():
		draw_texture(views[index].get_texture(), Vector2(0, index * VIEW_SIZE.y))
	draw_rect(Rect2(0, 448, 1600, 4), Color("#080d17"))

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("pomi_restart"):
		reset_room(room)
		return
	if finished and Input.is_action_just_pressed("pomi_next"):
		reset_room(2 if room == 1 else 1)
		return
	step(
		delta,
		Input.get_axis("pomi_left", "pomi_right"),
		Input.get_axis("pomi_up", "pomi_down"),
		Input.is_action_just_pressed("pomi_use"),
		Input.is_action_just_pressed("pomi_jump"),
		Input.is_action_just_pressed("pomi_swap")
	)

func reset_room(number: int) -> void:
	room = number
	role = Role.HUMAN
	cat_pose = CatPose.GROUND
	human = Vector2(270, LEFT_FLOOR)
	cat = Vector2(366, LEFT_FLOOR)
	human_face = 1
	cat_face = 1
	human_stride = 0.0
	cat_stride = 0.0
	cat_velocity = Vector2.ZERO
	angle = RAISED
	angle_goal = RAISED
	grip = 0.12
	shutter_stop = 0
	track_released = false
	shutter_x = SHUTTLE_X[0]
	unlocked = false
	finished = false
	notice_for = 0.0

func step(delta: float, horizontal: float, vertical: float, use: bool, jump: bool, swap: bool) -> void:
	elapsed += delta
	notice_for = maxf(0.0, notice_for - delta)
	if finished:
		return
	if swap:
		role = Role.POMI if role == Role.HUMAN else Role.HUMAN
	if role == Role.HUMAN:
		if use:
			_use_human()
		_walk_human(delta, horizontal)
	else:
		if use:
			_use_cat()
		_move_cat(delta, horizontal, vertical, jump)

	var previous_shutter := shutter_x
	angle = move_toward(angle, angle_goal, delta * 0.22)
	shutter_x = move_toward(shutter_x, SHUTTLE_X[shutter_stop], delta * 205.0)
	if cat_pose == CatPose.GRIP:
		cat = bridge_point(grip)
	elif cat_pose == CatPose.RIDE:
		cat.x += shutter_x - previous_shutter
	if cat_pose == CatPose.AIR:
		_fall_cat(delta)
	if unlocked and human.x >= 1472 and cat.x >= 1425 and cat_pose == CatPose.GROUND:
		finished = true

func bridge_point(amount: float) -> Vector2:
	return PIVOT + Vector2(SPAN * amount, 0).rotated(angle)

func bridge_docked() -> bool:
	return is_equal_approx(angle, LOWERED)

func at_wheel() -> bool:
	return absf(human.x - 336) < 126

func at_center_dock() -> bool:
	return shutter_stop == 1 and is_equal_approx(shutter_x, float(SHUTTLE_X[1]))

func _use_human() -> void:
	if not at_wheel():
		return
	if room == 1:
		if is_equal_approx(angle_goal, RAISED):
			angle_goal = LOWERED
		else:
			angle_goal = RAISED
		return
	if not is_equal_approx(shutter_x, float(SHUTTLE_X[shutter_stop])):
		return
	if shutter_stop == 0 and cat_pose != CatPose.RIDE:
		_show_notice("CARRIAGE HELD  /  WAIT UNTIL POMI IS ABOARD")
		return
	if shutter_stop == 1 and not track_released:
		_show_notice("TRACK LOCKED  /  POMI CAN REACH THE CENTER RELEASE")
		return
	shutter_stop = (shutter_stop + 1) % SHUTTLE_X.size()

func _use_cat() -> void:
	if room == 2 and cat_pose == CatPose.RIDE and at_center_dock() and not track_released:
		track_released = true
		_show_notice("TRACK RELEASED  /  THE TECHNICIAN CAN MOVE THE CARRIAGE")
		return
	if cat_pose == CatPose.GROUND and cat.x >= 1235 and cat.x <= 1495:
		if not unlocked:
			unlocked = true
			_show_notice("LATCH RELEASED  /  THE WAY IS OPEN")
		return
	if room == 1 and cat_pose == CatPose.GROUND and cat.x < LEFT_LIP and cat.x >= 399:
		if bridge_docked():
			_show_notice("RAISE THE LADDER TO REACH THE FIRST HOLD")
		else:
			cat_pose = CatPose.GRIP
			grip = 0.105
			cat = bridge_point(grip)
		return
	if cat_pose == CatPose.GRIP and grip <= 0.14:
		cat_pose = CatPose.GROUND
		cat = Vector2(448, LEFT_FLOOR)

func _walk_human(delta: float, horizontal: float) -> void:
	if is_zero_approx(horizontal):
		return
	human_face = 1 if horizontal > 0 else -1
	var max_x := 487.0
	if room == 1 and bridge_docked():
		max_x = 1538.0 if unlocked else GATE_X - 25.0
	elif room == 2 and unlocked:
		max_x = 1538.0
	var old_x := human.x
	human.x = clampf(human.x + horizontal * 235.0 * delta, 63.0, maxf(max_x, old_x))
	if human.x > max_x and horizontal > 0:
		human.x = old_x
	human_stride += absf(human.x - old_x)
	human.y = _human_floor(human.x)

func _human_floor(x: float) -> float:
	if x <= 480:
		return LEFT_FLOOR
	if x >= RIGHT_LIP:
		return RIGHT_FLOOR
	if room == 2:
		return lerpf(LEFT_FLOOR, RIGHT_FLOOR, clampf((x - 480.0) / (RIGHT_LIP - 480.0), 0.0, 1.0))
	return bridge_point((x - PIVOT.x) / (cos(angle) * SPAN)).y - 11.0

func _move_cat(delta: float, horizontal: float, vertical: float, jump: bool) -> void:
	if not is_zero_approx(horizontal):
		cat_face = 1 if horizontal > 0 else -1
	if cat_pose == CatPose.GRIP:
		var climb := horizontal if is_zero_approx(vertical) else -vertical
		grip = clampf(grip + climb * delta * 0.56, 0.105, 0.982)
		cat_stride += absf(climb) * delta * 130.0
		if jump and bridge_docked() and grip >= 0.85:
			cat_face = 1
			_launch_cat(Vector2(230, -228), Vector2(0, 36))
		elif jump and grip <= 0.16:
			cat_pose = CatPose.GROUND
			cat = Vector2(447, LEFT_FLOOR)
		elif jump and grip >= 0.70:
			_show_notice("LOWER THE LADDER TO BRING POMI TO THE LANDING")
		return
	if cat_pose == CatPose.RIDE:
		var target := clampf(cat.x + horizontal * 188.0 * delta, shutter_x - 57, shutter_x + 57)
		cat_stride += absf(target - cat.x)
		cat.x = target
		if jump and shutter_stop == 2 and is_equal_approx(shutter_x, float(SHUTTLE_X[2])):
			cat_face = 1
			_launch_cat(Vector2(245, -245))
		elif jump and shutter_stop == 0 and is_equal_approx(shutter_x, float(SHUTTLE_X[0])):
			cat_face = -1
			_launch_cat(Vector2(-215, -185))
		elif jump:
			_show_notice("MOVE THE CARRIAGE TO THE FAR DOCK")
		return
	if cat_pose == CatPose.AIR:
		return
	var before := cat.x
	if cat.x < RIGHT_LIP:
		cat.x = clampf(cat.x + horizontal * 210.0 * delta, 65.0, LEFT_LIP - 10)
		if jump and room == 2 and cat.x >= 416 and shutter_stop == 0 and is_equal_approx(shutter_x, float(SHUTTLE_X[0])):
			cat_face = 1
			_launch_cat(Vector2(192, -278))
	else:
		cat.x = clampf(cat.x + horizontal * 210.0 * delta, RIGHT_LIP + 10, 1545.0)
	cat_stride += absf(cat.x - before)

func _launch_cat(velocity: Vector2, offset := Vector2.ZERO) -> void:
	cat_pose = CatPose.AIR
	cat += offset
	cat_velocity = velocity

func _fall_cat(delta: float) -> void:
	var previous_y := cat.y
	cat_velocity.y += 570.0 * delta
	cat += cat_velocity * delta
	if cat_velocity.y <= 0.0:
		return
	if room == 2 and absf(cat.x - shutter_x) < 77.0 and previous_y <= SHUTTLE_Y and cat.y >= SHUTTLE_Y:
		cat_pose = CatPose.RIDE
		cat.y = SHUTTLE_Y
		return
	var floor_y := LEFT_FLOOR if cat.x < LEFT_LIP else RIGHT_FLOOR
	if (cat.x < LEFT_LIP or cat.x >= RIGHT_LIP) and previous_y <= floor_y and cat.y >= floor_y:
		cat_pose = CatPose.GROUND
		cat.y = floor_y
	elif cat.y >= 470.0:
		cat_pose = CatPose.GROUND
		cat = Vector2(438, LEFT_FLOOR)
		_show_notice("POMI IS BACK AT THE NEAR PLATFORM")

func _show_notice(message: String) -> void:
	notice = message
	notice_for = 2.8

func objective() -> String:
	if finished:
		return "ENTER / START  Continue" if room == 1 else "ENTER / START  Play again"
	if notice_for > 0:
		return notice
	if cat_pose == CatPose.GROUND and cat.x >= RIGHT_LIP:
		if not unlocked:
			return "POMI  /  Follow the low passage. E opens the latch."
		return "REUNITE  /  Bring both characters to the exit."
	if room == 1:
		if cat_pose == CatPose.GRIP:
			if grip < CAT_MARK and not bridge_docked():
				return "POMI  /  Climb toward the marked tip."
			if bridge_docked():
				return "POMI  /  At the tip, jump onto the far platform."
			return "TECHNICIAN  /  Lower the ladder with E."
		if bridge_docked():
			return "TECHNICIAN  /  Raise the ladder to expose a climbing hold."
		return "POMI  /  Approach the hinge, then press E to grab the vine."
	if cat_pose == CatPose.RIDE:
		if shutter_stop == 2 and is_equal_approx(shutter_x, float(SHUTTLE_X[2])):
			return "POMI  /  Jump onto the far platform."
		if not track_released:
			if at_center_dock():
				return "POMI  /  Press E to release the center track lock."
			return "TECHNICIAN  /  Move the carriage to the center dock with E."
		return "TECHNICIAN  /  Move the carriage to the far dock with E."
	return "POMI  /  Jump from the near platform onto the carriage."

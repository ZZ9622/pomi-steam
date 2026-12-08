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

const SECOND_X := 2040.0
const PLATFORM_END := 1600.0
const CHECKPOINT_X := 1640.0
const ROUTE_END := SECOND_X + VIEW_SIZE.x
const WALK_SPEED := 235.0
const CAT_SPEED := 210.0

enum Role { HUMAN, POMI }
enum CatPose { GROUND, GRIP, RIDE, AIR }

var role := Role.HUMAN
var cat_pose := CatPose.GROUND
var human := Vector2(270, LEFT_FLOOR)
var cat := Vector2(366, LEFT_FLOOR)
var human_face := 1
var cat_face := 1
var human_speed := 0.0
var cat_speed := 0.0
var angle := RAISED
var angle_goal := RAISED
var angle_start := RAISED
var angle_time := 1.0
var grip := 0.12
var cat_velocity := Vector2.ZERO
var shutter_x := float(SHUTTLE_X[0])
var shutter_stop := 0
var shutter_start := float(SHUTTLE_X[0])
var shutter_time := 1.0
var track_released := false
var first_open := false
var second_open := false
var first_gate := 0.0
var second_gate := 0.0
var checkpoint := false
var finished := false
var human_stride := 0.0
var cat_stride := 0.0
var notice := ""
var notice_for := 0.0
var views: Array = []

# All presentation values are sampled together from the same physics interval.
var previous_human := human
var previous_cat := cat
var previous_angle := angle
var previous_shutter := shutter_x
var previous_grip := grip
var previous_first_gate := 0.0
var previous_second_gate := 0.0
var previous_human_stride := 0.0
var previous_cat_stride := 0.0
var visual_human := human
var visual_cat := cat
var visual_angle := angle
var visual_shutter := shutter_x
var visual_first_gate := 0.0
var visual_second_gate := 0.0
var visual_human_stride := 0.0
var visual_cat_stride := 0.0
var visual_clock := 0.0
var camera_x := 0.0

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
		reset_route(checkpoint and not finished)
		return
	if finished and Input.is_action_just_pressed("pomi_next"):
		reset_route(false)
		return
	step(
		delta,
		Input.get_axis("pomi_left", "pomi_right"),
		Input.get_axis("pomi_up", "pomi_down"),
		Input.is_action_just_pressed("pomi_use"),
		Input.is_action_just_pressed("pomi_jump"),
		Input.is_action_just_pressed("pomi_swap")
	)

func _process(delta: float) -> void:
	sample_presentation(Engine.get_physics_interpolation_fraction(), delta)

func sample_presentation(fraction: float, delta: float) -> void:
	visual_human = previous_human.lerp(human, fraction)
	visual_cat = previous_cat.lerp(cat, fraction)
	visual_angle = lerpf(previous_angle, angle, fraction)
	visual_shutter = lerpf(previous_shutter, shutter_x, fraction)
	visual_first_gate = lerpf(previous_first_gate, first_gate, fraction)
	visual_second_gate = lerpf(previous_second_gate, second_gate, fraction)
	visual_human_stride = lerpf(previous_human_stride, human_stride, fraction)
	visual_cat_stride = lerpf(previous_cat_stride, cat_stride, fraction)
	visual_clock += delta
	# A grabbed cat must stay on the rendered vine, even partway between ticks.
	if cat_pose == CatPose.GRIP:
		visual_cat = bridge_point(lerpf(previous_grip, grip, fraction), visual_angle)
	var active_x := visual_human.x if role == Role.HUMAN else visual_cat.x
	var far_x := maxf(visual_human.x, visual_cat.x)
	var near_x := minf(visual_human.x, visual_cat.x)
	var target := active_x - 840.0
	if far_x - near_x < 1140.0:
		target = clampf(target, far_x - 1370.0, near_x - 190.0)
	camera_x = lerpf(camera_x, clampf(target, 0.0, ROUTE_END - VIEW_SIZE.x), 1.0 - exp(-5.4 * delta))

func _capture_previous() -> void:
	previous_human = human
	previous_cat = cat
	previous_angle = angle
	previous_shutter = shutter_x
	previous_grip = grip
	previous_first_gate = first_gate
	previous_second_gate = second_gate
	previous_human_stride = human_stride
	previous_cat_stride = cat_stride

func reset_route(at_checkpoint: bool) -> void:
	role = Role.HUMAN
	cat_pose = CatPose.GROUND
	checkpoint = at_checkpoint
	human = Vector2(SECOND_X - 135, corridor_floor(SECOND_X - 135)) if checkpoint else Vector2(270, LEFT_FLOOR)
	cat = Vector2(SECOND_X - 75, corridor_floor(SECOND_X - 75)) if checkpoint else Vector2(366, LEFT_FLOOR)
	human_face = 1
	cat_face = 1
	human_speed = 0.0
	cat_speed = 0.0
	human_stride = 0.0
	cat_stride = 0.0
	cat_velocity = Vector2.ZERO
	angle = LOWERED if checkpoint else RAISED
	angle_goal = angle
	angle_start = angle
	angle_time = 1.0
	grip = 0.12
	shutter_stop = 0
	shutter_x = SHUTTLE_X[0]
	shutter_start = shutter_x
	shutter_time = 1.0
	track_released = false
	first_open = checkpoint
	second_open = false
	first_gate = 1.0 if checkpoint else 0.0
	second_gate = 0.0
	finished = false
	notice_for = 0.0
	camera_x = maxf(human.x - 840.0, 0.0)
	_capture_previous()

func step(delta: float, horizontal: float, vertical: float, use: bool, jump: bool, swap: bool) -> void:
	_capture_previous()
	notice_for = maxf(0.0, notice_for - delta)
	if finished:
		return
	if swap:
		role = Role.POMI if role == Role.HUMAN else Role.HUMAN
	if role == Role.HUMAN and use:
		_use_human()
	elif role == Role.POMI and use:
		_use_cat()
	_walk_human(delta, horizontal if role == Role.HUMAN else 0.0)
	_move_cat(delta, horizontal if role == Role.POMI else 0.0, vertical if role == Role.POMI else 0.0, jump and role == Role.POMI)

	var old_shutter := shutter_x
	angle_time = minf(1.0, angle_time + delta / 1.36)
	shutter_time = minf(1.0, shutter_time + delta * 230.0 / maxf(1.0, absf(float(SHUTTLE_X[shutter_stop]) - shutter_start)))
	angle = lerpf(angle_start, angle_goal, smoothstep(0.0, 1.0, angle_time))
	shutter_x = lerpf(shutter_start, float(SHUTTLE_X[shutter_stop]), smoothstep(0.0, 1.0, shutter_time))
	first_gate = move_toward(first_gate, 1.0 if first_open else 0.0, delta * 2.5)
	second_gate = move_toward(second_gate, 1.0 if second_open else 0.0, delta * 1.7)
	if cat_pose == CatPose.GRIP:
		cat = bridge_point(grip)
	elif cat_pose == CatPose.RIDE:
		cat.x += shutter_x - old_shutter
	elif cat_pose == CatPose.AIR:
		_fall_cat(delta)
	if not checkpoint and minf(cat.x, human.x) >= CHECKPOINT_X:
		checkpoint = true
		_show_notice("CHECKPOINT  /  THE SERVICE LINE")
	if second_open and human.x >= SECOND_X + 1472 and cat.x >= SECOND_X + 1425 and cat_pose == CatPose.GROUND:
		finished = true

func bridge_point(amount: float, rotation_angle: float = INF) -> Vector2:
	return PIVOT + Vector2(SPAN * amount, 0).rotated(angle if is_inf(rotation_angle) else rotation_angle)

func bridge_docked() -> bool:
	return is_equal_approx(angle, LOWERED)

func at_wheel(section: int) -> bool:
	return absf(human.x - (336.0 + (SECOND_X if section == 2 else 0.0))) < 126

func at_center_dock() -> bool:
	return shutter_stop == 1 and is_equal_approx(shutter_x, float(SHUTTLE_X[1]))

func _use_human() -> void:
	if at_wheel(1) and not first_open:
		_set_ladder(LOWERED if is_equal_approx(angle_goal, RAISED) else RAISED)
		return
	if not at_wheel(2) or second_open or shutter_time < 1.0:
		return
	if shutter_stop == 0 and cat_pose != CatPose.RIDE:
		_show_notice("CARRIAGE HELD  /  WAIT UNTIL POMI IS ABOARD")
		return
	if shutter_stop == 1 and not track_released:
		_show_notice("TRACK LOCKED  /  POMI CAN REACH THE CENTER RELEASE")
		return
	shutter_start = shutter_x
	shutter_stop = (shutter_stop + 1) % SHUTTLE_X.size()
	shutter_time = 0.0

func _set_ladder(next_angle: float) -> void:
	angle_start = angle
	angle_goal = next_angle
	angle_time = 0.0

func _use_cat() -> void:
	if cat_pose == CatPose.RIDE and at_center_dock() and not track_released:
		track_released = true
		_show_notice("TRACK RELEASED  /  THE TECHNICIAN CAN MOVE THE CARRIAGE")
		return
	if cat_pose == CatPose.GROUND:
		if cat.x >= 1235 and cat.x <= 1495 and not first_open:
			first_open = true
			if not is_equal_approx(angle_goal, LOWERED):
				_set_ladder(LOWERED)
			_show_notice("PASSAGE OPEN  /  FOLLOW THE PLATFORM INTO THE SERVICE LINE")
		elif cat.x >= SECOND_X + 1235 and cat.x <= SECOND_X + 1495 and not second_open:
			second_open = true
			_show_notice("LATCH RELEASED  /  THE WAY IS OPEN")
		elif cat.x < LEFT_LIP and cat.x >= 399:
			if bridge_docked():
				_show_notice("RAISE THE LADDER TO REACH THE FIRST HOLD")
			else:
				cat_pose = CatPose.GRIP
				cat_speed = 0.0
				grip = 0.105
				previous_grip = grip
				cat = bridge_point(grip)
	elif cat_pose == CatPose.GRIP and grip <= 0.14:
		cat_pose = CatPose.GROUND
		cat = Vector2(448, LEFT_FLOOR)
		previous_cat = cat

func _walk_human(delta: float, horizontal: float) -> void:
	if not is_zero_approx(horizontal):
		human_face = 1 if horizontal > 0 else -1
	human_speed = move_toward(human_speed, horizontal * WALK_SPEED, 2250.0 * delta)
	var limit := 487.0
	if first_gate >= 1.0 and bridge_docked():
		limit = SECOND_X + (1538.0 if second_gate >= 1.0 else 487.0)
	elif bridge_docked():
		limit = GATE_X - 25.0
	var old_x := human.x
	human.x = clampf(human.x + human_speed * delta, 63.0, maxf(limit, old_x))
	if is_equal_approx(old_x, human.x) and (human.x >= limit or human.x <= 63.0):
		human_speed = 0.0
	human_stride += absf(human.x - old_x)
	human.y = _human_floor(human.x)

func corridor_floor(x: float) -> float:
	return lerpf(RIGHT_FLOOR, LEFT_FLOOR, clampf((x - PLATFORM_END) / (SECOND_X - PLATFORM_END), 0.0, 1.0))

func _human_floor(x: float) -> float:
	if x >= SECOND_X:
		var local_x := x - SECOND_X
		return lerpf(LEFT_FLOOR, RIGHT_FLOOR, clampf((local_x - 480.0) / (RIGHT_LIP - 480.0), 0.0, 1.0))
	if x >= RIGHT_LIP:
		return corridor_floor(x)
	if x <= 480:
		return LEFT_FLOOR
	var bridge_y := bridge_point((x - PIVOT.x) / (cos(angle) * SPAN)).y - 11.0
	return lerpf(LEFT_FLOOR, bridge_y, smoothstep(480.0, 532.0, x))

func _move_cat(delta: float, horizontal: float, vertical: float, jump: bool) -> void:
	if not is_zero_approx(horizontal):
		cat_face = 1 if horizontal > 0 else -1
	if cat_pose == CatPose.GRIP:
		var climb := horizontal if is_zero_approx(vertical) else -vertical
		var previous := grip
		grip = clampf(grip + climb * delta * 0.56, 0.105, 0.982)
		cat_stride += absf(grip - previous) * SPAN
		if jump and bridge_docked() and grip >= 0.85:
			cat_face = 1
			_launch_cat(Vector2(230, -228), Vector2(0, 36))
		elif jump and grip <= 0.16:
			cat_pose = CatPose.GROUND
			cat = Vector2(447, LEFT_FLOOR)
			previous_cat = cat
		elif jump and grip >= 0.70:
			_show_notice("LOWER THE LADDER TO BRING POMI TO THE LANDING")
		return
	if cat_pose == CatPose.AIR:
		return
	var before := cat.x
	cat_speed = move_toward(cat_speed, horizontal * CAT_SPEED, 2080.0 * delta)
	if cat_pose == CatPose.RIDE:
		var deck := SECOND_X + shutter_x
		cat.x = clampf(cat.x + cat_speed * delta, deck - 57, deck + 57)
		if jump and shutter_time >= 1.0:
			if shutter_stop == 2:
				cat_face = 1
				_launch_cat(Vector2(245, -245))
			elif shutter_stop == 0:
				cat_face = -1
				_launch_cat(Vector2(-215, -185))
			else:
				_show_notice("MOVE THE CARRIAGE TO THE FAR DOCK")
	elif cat.x < LEFT_LIP:
		cat.x = clampf(cat.x + cat_speed * delta, 65.0, LEFT_LIP - 10)
	elif cat.x < SECOND_X + LEFT_LIP:
		var limit := SECOND_X + LEFT_LIP - 10 if first_open else 1545.0
		cat.x = clampf(cat.x + cat_speed * delta, RIGHT_LIP + 10, limit)
		cat.y = corridor_floor(cat.x)
		if jump and cat.x >= SECOND_X + 416 and shutter_stop == 0 and shutter_time >= 1.0:
			cat_face = 1
			_launch_cat(Vector2(192, -278))
	else:
		cat.x = clampf(cat.x + cat_speed * delta, SECOND_X + RIGHT_LIP + 10, SECOND_X + 1545.0)
	cat_stride += absf(cat.x - before)
	if is_equal_approx(cat.x, before):
		cat_speed = 0.0

func _launch_cat(velocity: Vector2, offset := Vector2.ZERO) -> void:
	cat_pose = CatPose.AIR
	cat += offset
	cat_velocity = velocity
	cat_speed = 0.0

func _fall_cat(delta: float) -> void:
	var previous_y := cat.y
	cat_velocity.y += 570.0 * delta
	cat += cat_velocity * delta
	if cat_velocity.y <= 0.0:
		return
	if absf(cat.x - SECOND_X - shutter_x) < 77.0 and previous_y <= SHUTTLE_Y and cat.y >= SHUTTLE_Y:
		cat_pose = CatPose.RIDE
		cat.y = SHUTTLE_Y
		return
	var floor_y := RIGHT_FLOOR
	var has_floor := cat.x < LEFT_LIP or cat.x >= SECOND_X + RIGHT_LIP
	if cat.x < LEFT_LIP:
		floor_y = LEFT_FLOOR
	elif cat.x >= RIGHT_LIP and cat.x < SECOND_X + LEFT_LIP:
		has_floor = true
		floor_y = corridor_floor(cat.x)
	if has_floor and previous_y <= floor_y and cat.y >= floor_y:
		cat_pose = CatPose.GROUND
		cat.y = floor_y
	elif cat.y >= 470.0:
		cat_pose = CatPose.GROUND
		cat = Vector2(SECOND_X + 438 if cat.x >= SECOND_X else 438.0, LEFT_FLOOR)
		previous_cat = cat
		_show_notice("POMI IS BACK AT THE NEAR PLATFORM")

func _show_notice(message: String) -> void:
	notice = message
	notice_for = 2.8

func chapter() -> String:
	var active_x := human.x if role == Role.HUMAN else cat.x
	if active_x >= SECOND_X:
		return "02   /   THE SERVICE CARRIAGE"
	if active_x >= PLATFORM_END:
		return "TRANSFER   /   THE SERVICE LINE"
	return "01   /   THE LAST TRAIN"

func objective() -> String:
	if finished:
		return "ENTER / START  Play again"
	if notice_for > 0:
		return notice
	if cat_pose == CatPose.GRIP:
		if bridge_docked():
			return "POMI  /  At the tip, jump onto the far platform."
		if grip < CAT_MARK:
			return "POMI  /  Climb toward the marked tip."
		return "TECHNICIAN  /  Lower the ladder with E."
	if not first_open:
		if cat_pose == CatPose.GROUND and cat.x >= RIGHT_LIP:
			return "POMI  /  Follow the low passage. E opens the latch."
		if bridge_docked():
			return "TECHNICIAN  /  Raise the ladder to expose a climbing hold."
		return "POMI  /  Approach the hinge, then press E to grab the vine."
	if cat.x < SECOND_X + 416 and cat_pose == CatPose.GROUND:
		return "TRANSFER  /  Follow the walkway into the service line."
	if cat_pose == CatPose.RIDE:
		if shutter_stop == 2 and shutter_time >= 1.0:
			return "POMI  /  Jump onto the far platform."
		if at_center_dock() and not track_released:
			return "POMI  /  Press E to release the center track lock."
		return "TECHNICIAN  /  Move the carriage with E."
	if cat_pose == CatPose.GROUND and cat.x >= SECOND_X + RIGHT_LIP:
		if not second_open:
			return "POMI  /  Follow the low passage. E opens the latch."
		return "REUNITE  /  Bring both characters to the exit."
	return "POMI  /  Jump from the near platform onto the carriage."

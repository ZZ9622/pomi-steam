extends SceneTree

const DT := 1.0 / 60.0
const STATION := preload("res://main.tscn")

var game
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = STATION.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	_test_ladder()
	_test_transfer()
	_test_carriage()
	game.reset_route(true)
	check(game.checkpoint and game.first_open and not game.second_open and not game.finished,
		"Checkpoint restores the transfer without closing the first passage")
	game.reset_route(false)
	check(not game.checkpoint and not game.first_open and game.cat_pose == game.CatPose.GROUND, "Restart restores the opening")
	print("Pomi playthrough: %d failures." % failures)
	quit(1 if failures else 0)

func _test_ladder() -> void:
	advance(80, 1)
	check(game.human.x < 500, "Raised ladder blocks the technician")
	advance(35, -1)
	tap(false, false, true)
	walk_to(455)
	tap(true)
	check(game.cat_pose == game.CatPose.GRIP, "Pomi can grab the vine")
	advance(101, 0, -1)
	check(game.grip >= 0.95, "Pomi reaches the marked vine tip")
	tap(false, false, true)
	var raised: Vector2 = game.cat
	tap(true)
	advance(26)
	check(game.cat.y > raised.y and game.cat.distance_to(game.bridge_point(game.grip)) < 0.01,
		"Uncontrolled Pomi follows the same rotating pivot")
	game.sample_presentation(0.0, DT)
	var initial: Vector2 = game.visual_cat
	game.sample_presentation(0.5, DT)
	var middle: Vector2 = game.visual_cat
	game.sample_presentation(1.0, DT)
	check(initial.distance_to(middle) > 0.01 and middle.distance_to(game.visual_cat) > 0.01,
		"Presentation samples distinct positions between physics ticks")
	check(middle.distance_to(game.bridge_point(game.grip, lerpf(game.previous_angle, game.angle, 0.5))) < 0.01,
		"Interpolated Pomi remains pinned to the interpolated vine")
	advance(105)
	check(game.bridge_docked(), "Ladder completes its motion")
	check("jump" in game.objective(), "Pomi still gets a jump prompt while hanging at the landing")
	tap(false, false, true)
	tap(false, true)
	advance(75)
	check(game.cat.x > game.RIGHT_LIP and game.cat_pose == game.CatPose.GROUND, "Pomi jumps onto the far landing")
	walk_to(1384)
	tap(true)
	check(game.first_open and not game.finished, "Pomi releases the gate without ending the route")

func _test_transfer() -> void:
	var start_x: float = game.cat.x
	var last_x := start_x
	var max_step := 0.0
	for frame in 340:
		game.step(DT, 1, 0, false, false, false)
		max_step = maxf(max_step, game.cat.x - last_x)
		last_x = game.cat.x
		if last_x >= game.SECOND_X + 445:
			break
	check(game.cat.x > game.SECOND_X + 416 and max_step <= game.CAT_SPEED * DT + 0.001,
		"Pomi walks into the next area without a teleport or room reset")
	check(absf(game.cat.y - game.LEFT_FLOOR) < 0.01 and not game.checkpoint,
		"The ramp reaches the second platform and checkpoint waits for both")
	tap(false, false, true)
	walk_to(game.SECOND_X + 335)
	check(game.checkpoint and game.first_open and not game.finished, "The technician joins Pomi on the same continuous route")
	for frame in 90:
		game.sample_presentation(1.0, DT)
	var first_view: Node2D = game.views[0].get_child(0)
	var second_view: Node2D = game.views[1].get_child(0)
	first_view._process(0.0)
	second_view._process(0.0)
	check(game.camera_x > 1000 and is_equal_approx(first_view.world.position.x, second_view.world.position.x),
		"Both views have one shared scrolling camera position")

func _test_carriage() -> void:
	tap(true)
	check(game.shutter_stop == 0, "Empty carriage stays at the boarding platform")
	tap(false, false, true)
	tap(false, true)
	advance(68)
	check(game.cat_pose == game.CatPose.RIDE, "Pomi jumps onto the carriage from the transfer route")
	tap(false, false, true)
	tap(true)
	advance(85)
	check(game.at_center_dock(), "Carriage stops at the center dock")
	check(game.cat_pose == game.CatPose.RIDE and absf(game.cat.x - game.SECOND_X - game.shutter_x) < 70,
		"Carriage moves Pomi while controlling the technician")
	tap(true)
	check(game.shutter_stop == 1, "The technician cannot run the locked far track")
	tap(false, false, true)
	tap(true)
	check(game.track_released, "Pomi can release the center track lock from the carriage")
	tap(false, false, true)
	tap(true)
	advance(95)
	tap(false, false, true)
	tap(false, true)
	advance(70)
	check(game.cat.x > game.SECOND_X + game.RIGHT_LIP and game.cat_pose == game.CatPose.GROUND,
		"Pomi reaches the far exit after riding the carriage")
	walk_to(game.SECOND_X + 1384)
	tap(true)
	check(game.second_open, "Far latch unfolds the technician bridge")
	walk_to(game.SECOND_X + 1450)
	tap(false, false, true)
	walk_to(game.SECOND_X + 1490)
	check(game.finished, "Both can take the same exit at the end of one route")

func advance(frames: int, horizontal := 0.0, vertical := 0.0) -> void:
	for frame in frames:
		game.step(DT, horizontal, vertical, false, false, false)

func walk_to(x: float) -> void:
	for frame in 750:
		var actor_x: float = game.human.x if game.role == game.Role.HUMAN else game.cat.x
		if absf(actor_x - x) <= 4.0 or game.finished:
			return
		advance(1, signf(x - actor_x))

func tap(use := false, jump := false, swap := false) -> void:
	game.step(DT, 0.0, 0.0, use, jump, swap)

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		printerr("FAIL: " + description)

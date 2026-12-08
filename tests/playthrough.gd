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
	_test_ladder()
	_test_carriage()
	game.reset_room(1)
	check(game.cat_pose == game.CatPose.GROUND and not game.unlocked and not game.finished, "Reset clears room state")
	if "--capture" in OS.get_cmdline_user_args() and failures == 0:
		await _capture()
	print("Pomi playthrough: %d failures." % failures)
	quit(1 if failures else 0)

func _test_ladder() -> void:
	advance(40, 1)
	check(game.human.x < 500, "Raised ladder blocks the technician")
	advance(40, -1)
	tap(false, false, true)
	advance(29, 1)
	tap(true)
	check(game.cat_pose == game.CatPose.GRIP, "Pomi can grab the vertical vine")
	advance(100, 0, -1)
	check(game.grip >= 0.95, "Pomi reaches the marked vine tip")
	tap(false, false, true)
	var raised: Vector2 = game.cat
	tap(true)
	advance(25)
	check(game.cat.y > raised.y and game.cat.distance_to(game.bridge_point(game.grip)) < 0.01, "Uncontrolled Pomi follows the same rotating pivot")
	advance(100)
	check(game.bridge_docked(), "Ladder completes its motion")
	check("jump" in game.objective(), "Pomi still gets a jump prompt while hanging at the landing")
	tap(false, false, true)
	tap(false, true)
	advance(63)
	check(game.cat.x > game.RIGHT_LIP and game.cat_pose == game.CatPose.GROUND, "Pomi jumps onto the far landing")
	advance(38, 1)
	tap(true)
	check(game.unlocked, "Pomi releases the shared gate")
	advance(35, 1)
	tap(false, false, true)
	advance(330, 1)
	check(game.finished, "Both can take the same exit in room one")

func _test_carriage() -> void:
	game.reset_room(2)
	tap(true)
	check(game.shutter_stop == 0, "Empty carriage stays at the boarding platform")
	tap(false, false, true)
	advance(26, 1)
	tap(false, true)
	advance(66)
	check(game.cat_pose == game.CatPose.RIDE, "Pomi jumps onto the carriage from the near platform")
	tap(false, false, true)
	tap(true)
	advance(85)
	check(is_equal_approx(game.shutter_x, float(game.SHUTTLE_X[1])), "Carriage stops at the center dock")
	check(game.cat_pose == game.CatPose.RIDE and absf(game.cat.x - game.shutter_x) < 70, "Carriage moves Pomi while controlling the technician")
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
	advance(60)
	check(game.cat.x > game.RIGHT_LIP and game.cat_pose == game.CatPose.GROUND, "Pomi reaches the far exit after riding the carriage")
	advance(34, 1)
	tap(true)
	check(game.unlocked, "Far latch unfolds the technician bridge")
	advance(43, 1)
	tap(false, false, true)
	advance(340, 1)
	check(game.finished, "Both can take the same exit in room two")

func _capture() -> void:
	tap(false, false, true)
	advance(29, 1)
	tap(true)
	advance(100, 0, -1)
	tap(false, false, true)
	advance(16, 1)
	tap(true)
	advance(72)
	for frame in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var screenshot := root.get_texture().get_image()
	check(screenshot != null and screenshot.save_png("/tmp/pomi-station-playcheck.png") == OK, "Save an actual frame from the running game")

func advance(frames: int, horizontal := 0.0, vertical := 0.0) -> void:
	for frame in frames:
		game.step(DT, horizontal, vertical, false, false, false)

func tap(use := false, jump := false, swap := false) -> void:
	game.step(DT, 0.0, 0.0, use, jump, swap)

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		printerr("FAIL: " + description)

extends SceneTree
var game
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

func finish_dialogue() -> void:
	var safety := 0
	while game.mode == "dialogue" and safety < 30:
		game.advance_dialogue()
		safety += 1

func visit(id: String) -> void:
	var found := false
	for target: Dictionary in game.targets():
		if target.id == id:
			found = true
			game.role = int(target.role)
			var start: float = game.human_x if game.role == 0 else game.cat_x
			var distance: float = float(target.x) - start
			game.move_actor(absf(distance) / (235.0 if game.role == 0 else 270.0),signf(distance))
			var nearest: Dictionary = game.nearest_target()
			check(not nearest.is_empty() and nearest.get("id","") == id,"目标应能由正确角色实际走到："+id)
			if not nearest.is_empty(): game.interact(str(nearest.id))
			finish_dialogue()
			break
	check(found,"目标存在："+id)

func tap(action: String) -> void:
	Input.action_press(action)
	await process_frame
	await process_frame
	Input.action_release(action)
	await process_frame

func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.persistence_enabled = false
	root.add_child(game)
	await process_frame
	check(game.mode == "menu","启动进入主菜单")
	game.mode = "play"
	await tap("swap")
	check(game.role == 0,"连接前 Tab 不能切换")
	game.flags.mirror = true
	await tap("swap")
	check(game.role == 1,"连接后 Tab 切换猫")
	await tap("jump")
	await physics_frame
	check(game.jump_height > 0,"Space 触发猫跳跃")
	await tap("pause")
	check(game.mode == "pause","Esc 暂停")
	await tap("pause")
	check(game.mode == "play","Esc 恢复")
	await tap("journal")
	check(game.mode == "journal","J 打开调查册")
	await tap("journal")
	check(game.mode == "play","J 返回探索")
	game.begin_chapter(1)
	check(game.mode == "card","第一章进入动画")
	game.intro()
	check(str(game.dialogue[0][0]).contains("失踪"),"开场明确姐姐已经失踪")
	check(game.collected[0].title == "姐姐的调查笔记","玩家开局持有调查笔记")
	finish_dialogue()
	game.interact("terminal")
	check(game.mode == "play" and not game.flags.get("lamp",false),"不能跳过救援直接结束第一章")
	game.role = 1
	game.move_actor(10,1)
	check(game.cat_x == 480,"柜子挡住猫的通风道入口")
	game.role = 0
	game.move_actor(10,1)
	check(game.human_x == 1200,"关闭的门阻挡人")
	visit("mirror")
	visit("cabinet")
	visit("kitten")
	visit("latch")
	check(not game.flags.get("gate",false),"没有摇柄就不能开门闩")
	visit("crank")
	visit("latch")
	check(game.flags.get("gate",false),"两角色合作打开门")
	visit("cup_collect")
	visit("lamp")
	check(game.collected.size() == 3,"调查笔记、可选纸杯和维修灯进入调查册")
	visit("terminal")
	check(game.chapter == 2 and game.mode == "card","第一章剧情过渡到第二章")
	game.intro()
	finish_dialogue()
	check(game.section == "station","第二章继续调查内侧站台")
	visit("power")
	check(not game.flags.get("mirror",false),"必须先发现两种脚印")
	visit("prints")
	visit("reflection")
	visit("power")
	check(game.flags.get("mirror",false),"第二章恢复镜面连接")
	visit("latch2")
	visit("lamp2")
	visit("glove")
	visit("note")
	check(game.mode == "ending" and game.flags.get("complete",false),"第二章结尾完整可达")
	check(game.collected.size() == 3,"笔记、维修灯补丁、手套均进入调查册")
	game.collect("姐姐的调查笔记","重复")
	check(game.collected.size() == 3,"调查册不产生重复条目")
	# Check serialization and resume without touching the player's real save.
	game.saved_data = {"version":2,"chapter":2,"section":"station","role":1,"human":1940,"cat":2180,"flags":{"mirror":true,"gate2":true},"collected":game.collected.duplicate(),"unlocked":2}
	game.continue_game()
	check(game.mode == "play" and game.role == 1 and game.flags.get("gate2",false),"恢复角色、地点和机关状态")
	# Write/read an isolated checkpoint to verify disk serialization as well.
	game.save_path = "/private/tmp/pomi-test-checkpoint.json"
	game.persistence_enabled = true
	game.save_checkpoint()
	check(FileAccess.file_exists(game.save_path),"自动存档写入磁盘")
	game.saved_data = {}
	game._read_save()
	game.flags = {}
	game.continue_game()
	check(game.role == 1 and game.flags.get("gate2",false) and game.collected.size() == 3,"从磁盘存档恢复游戏")
	DirAccess.remove_absolute(game.save_path)
	game.persistence_enabled = false
	game.effects.stop()
	game.queue_free()
	game = null
	await create_timer(0.25).timeout
	print("POMI PLAYTHROUGH: %d checks, %d failures" % [checks,failures.size()])
	quit(0 if failures.is_empty() else 1)

extends Node2D
## Two short story chapters. One authoritative state drives both visual worlds.
const StoryView = preload("res://scripts/story_view.gd")
var save_path := "user://pomi_chapters_v2.json"
const SIZE := Vector2(1600, 900)
var mode := "menu"
var chapter := 1
var section := "station"
var role := 0
var human_x := 160.0
var cat_x := 260.0
var human_facing := 1
var cat_facing := 1
var human_moving := false
var cat_moving := false
var jump_height := 0.0
var jump_velocity := 0.0
var clock := 0.0
var camera_x := 0.0
var flags: Dictionary = {}
var collected: Array = []
var viewports: Array[SubViewport] = []
var font: Font
var serif: Font
var dialogue: Array = []
var dialogue_index := 0
var dialogue_after := "play"
var card_after := "intro"
var transition_time := 0.0
var chapter_unlocked := 1
var menu_buttons: Array = []
var notice := ""
var notice_time := 0.0
var saved_data: Dictionary = {}
var persistence_enabled := true
var effects: AudioStreamPlayer
var muted := false

func _ready() -> void:
	var chinese := FontVariation.new()
	chinese.base_font = load("res://assets/fonts/NotoSansSC.ttf")
	chinese.variation_opentype = {"wght": 450.0}
	font = chinese
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	serif = ThemeDB.fallback_font
	var actions := {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "use": [KEY_E], "swap": [KEY_TAB], "jump": [KEY_SPACE], "advance": [KEY_ENTER], "pause": [KEY_ESCAPE], "journal": [KEY_J], "restart": [KEY_R], "mute": [KEY_M]}
	for action: String in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key: int in actions[action]:
				var event := InputEventKey.new()
				event.physical_keycode = key
				InputMap.action_add_event(action, event)
	for index in 2:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(1600, 450)
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var view := StoryView.new()
		view.game = self
		view.cat_view = index == 1
		viewport.add_child(view)
		viewports.append(viewport)
	effects = AudioStreamPlayer.new()
	effects.volume_db = -13
	add_child(effects)
	_read_save()

func _read_save() -> void:
	if not persistence_enabled: return
	if not FileAccess.file_exists(save_path):
		return
	var value = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if value is Dictionary and value.get("version") == 2 and int(value.get("chapter", 0)) in [1, 2] and value.get("flags") is Dictionary and value.get("collected") is Array:
		saved_data = value
		chapter_unlocked = clampi(int(value.get("unlocked", 1)), 1, 2)

func save_checkpoint() -> void:
	if not persistence_enabled: return
	saved_data = {"version": 2, "chapter": chapter, "section": section, "role": role, "human": human_x, "cat": cat_x, "flags": flags.duplicate(), "collected": collected.duplicate(), "unlocked": chapter_unlocked}
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		toast("无法保存；你仍可继续本次游戏。")
		return
	file.store_string(JSON.stringify(saved_data))
	file.close()
	var result := DirAccess.rename_absolute(save_path + ".tmp", save_path)
	if result != OK:
		toast("存档写入失败；请检查本机权限。")

func continue_game() -> void:
	if saved_data.is_empty():
		return
	chapter = int(saved_data.chapter)
	section = str(saved_data.section)
	role = clampi(int(saved_data.role), 0, 1)
	human_x = clampf(float(saved_data.human), 80, 2380)
	cat_x = clampf(float(saved_data.cat), 80, 2380)
	flags = saved_data.flags.duplicate()
	collected = saved_data.collected.duplicate()
	camera_x = clampf((human_x if role == 0 else cat_x) - 660, 0, 880)
	jump_height = 0
	jump_velocity = 0
	mode = "ending" if flags.get("complete", false) else "play"

func begin_chapter(number: int) -> void:
	chapter = number
	section = "station"
	role = 0
	human_x = 160
	cat_x = 280
	flags = {}
	collected = [{"title":"姐姐的调查笔记","description":"姐姐失踪前留下的路线：旧车站 M-17 → 南街水箱 → 植物园检修口。先去车站找她。"}]
	camera_x = 0
	jump_height = 0
	jump_velocity = 0
	mode = "card"
	card_after = "intro"
	transition_time = 0

func chapter_name() -> String:
	return "她留下的路线" if chapter == 1 else "灯下的约定"

func say(lines: Array, after := "play") -> void:
	chime("page")
	dialogue = lines
	dialogue_index = 0
	dialogue_after = after
	mode = "dialogue"

func intro() -> void:
	if chapter == 1:
		say([["姐姐失踪后的第三天", "姐姐没有回来。系统说她已经离职，可她没有带走行李，也没有留下一句告别。"], ["调查笔记", "旧车站 M-17。检修镜后有生命。关闭指令有误。——林遥"], ["林澈", "这是她最后留下的路线。先去车站，她一定在那里发现了什么。"], ["操作提示", "A / D 移动，靠近物件按 E。按照笔记，先检查车站的检修镜。J 可重新查看线索。"]])
	else:
		say([["调查笔记 · 站台内侧", "如果灯还亮着，说明它们找到了避雨的地方。别吓到那只猫，等它愿意带你走。"], ["林澈", "这里还有姐姐的鞋印。刚才那只猫已经绕到内侧站台了……它想让我跟上。"], ["操作提示", "这里的镜面供电已经断开。先调查鞋印与爪印，再恢复连接，和 Pomi 一起寻找姐姐的物品。"]])

func advance_dialogue() -> void:
	dialogue_index += 1
	if dialogue_index < dialogue.size():
		return
	if dialogue_after == "chapter2":
		chapter_unlocked = 2
		begin_chapter(2)
	elif dialogue_after == "ending":
		flags["complete"] = true
		chapter_unlocked = 2
		mode = "ending"
		save_checkpoint()
	else:
		mode = "play"
		save_checkpoint()

func _process(delta: float) -> void:
	clock += delta
	if Input.is_action_just_pressed("mute"):
		muted = not muted
		effects.volume_db = -80 if muted else -13
	notice_time = maxf(0, notice_time - delta)
	if mode == "card":
		transition_time += delta
		if transition_time > 3.2:
			intro()
	if Input.is_action_just_pressed("advance"):
		if mode == "dialogue":
			advance_dialogue()
		elif mode == "menu":
			begin_chapter(1)
		elif mode == "card":
			transition_time = 3.3
	if Input.is_action_just_pressed("pause"):
		if mode == "play": mode = "pause"
		elif mode in ["pause", "journal"]: mode = "play"
		elif mode == "chapters": mode = "menu"
	if Input.is_action_just_pressed("journal") and mode in ["play", "journal"]:
		mode = "journal" if mode == "play" else "play"
	if mode == "play":
		if Input.is_action_just_pressed("swap"):
			if flags.get("mirror", false): role = 1 - role
			else: toast("镜面尚未接通；先调查当前目标。")
		if Input.is_action_just_pressed("use"):
			var target := nearest_target()
			if not target.is_empty(): interact(str(target.id))
		if Input.is_action_just_pressed("restart"):
			begin_chapter(chapter)
		if role == 1 and jump_height == 0 and Input.is_action_just_pressed("jump"):
			jump_velocity = 290
		var active_x: float = human_x if role == 0 else cat_x
		camera_x = lerpf(camera_x, clampf(active_x - 660, 0, 880), 1 - exp(-5 * delta))
	queue_redraw()

func _physics_process(delta: float) -> void:
	human_moving = false
	cat_moving = false
	if mode != "play": return
	var axis := Input.get_axis("left", "right")
	move_actor(delta, axis)
	if jump_height > 0 or jump_velocity > 0:
		jump_height = maxf(0, jump_height + jump_velocity * delta)
		jump_velocity -= 720 * delta
		if jump_height == 0: jump_velocity = 0

func move_actor(delta: float, axis: float) -> void:
	var limit := 2380.0
	if chapter == 1:
		if role == 0 and not flags.get("gate", false): limit = 1200
		if role == 1 and not flags.get("cabinet", false): limit = 480
		elif role == 1 and not flags.get("gate", false): limit = 1580
	else:
		if not flags.get("mirror", false): limit = 1120
		elif not flags.get("gate2", false): limit = 1560 if role == 0 else 1780
	if role == 0:
		human_x = clampf(human_x + axis * 235 * delta, 80, limit)
		human_moving = absf(axis) > 0.1
		if axis != 0: human_facing = 1 if axis > 0 else -1
	else:
		cat_x = clampf(cat_x + axis * 270 * delta, 80, limit)
		cat_moving = absf(axis) > 0.1
		if axis != 0: cat_facing = 1 if axis > 0 else -1

func targets() -> Array:
	if chapter == 1:
		return [{"id":"mirror", "x":270, "role":0, "label":"检查异常镜面", "done":flags.get("mirror",false)}, {"id":"cabinet", "x":450, "role":0, "label":"移开柜子 · 露出通风口", "done":flags.get("cabinet",false)}, {"id":"kitten", "x":1030, "role":1, "label":"钻过通风道 · 找到小猫", "done":flags.get("kitten",false)}, {"id":"crank", "x":1190, "role":0, "label":"转动摇柄 · 维持开启", "done":flags.get("crank",false)}, {"id":"latch", "x":1480, "role":1, "label":"拨开内部门闩", "done":flags.get("gate",false)}, {"id":"cup_collect", "x":1650, "role":1, "label":"拨动纸杯 · 可选发现", "done":flags.get("cup_collect",false)}, {"id":"lamp", "x":1810, "role":0, "label":"修复应急灯", "done":flags.get("lamp",false)}, {"id":"terminal", "x":2190, "role":0, "label":"读取姐姐的任务记录", "done":false}]
	return [{"id":"prints", "x":450, "role":0, "label":"辨认姐姐的鞋印", "done":flags.get("prints",false)}, {"id":"reflection", "x":1030, "role":0, "label":"调查镜中的爪印", "done":flags.get("reflection",false)}, {"id":"power", "x":1110, "role":0, "label":"恢复镜面连接", "done":flags.get("mirror",false)}, {"id":"latch2", "x":1660, "role":1, "label":"从通风道拨开卡扣", "done":flags.get("gate2",false)}, {"id":"lamp2", "x":1940, "role":0, "label":"查看镜中的旧维修灯", "done":flags.get("lamp2",false)}, {"id":"glove", "x":2180, "role":1, "label":"把工作手套推到灯下", "done":flags.get("glove",false)}, {"id":"note", "x":2300, "role":0, "label":"翻到笔记中的下一页", "done":false}]

func nearest_target() -> Dictionary:
	var position_x := human_x if role == 0 else cat_x
	var closest: Dictionary = {}
	var distance := 90.0
	for target: Dictionary in targets():
		var gap := absf(float(target.x) - position_x)
		if int(target.role) == role and not target.done and gap < distance:
			closest = target
			distance = gap
	return closest

func interact(id: String) -> void:
	chime("touch")
	match id:
		"mirror":
			flags.mirror = true
			say([["林澈", "笔记里的猫……是你吗？你见过我姐姐吗？"], ["操作提示", "Tab 切换到 Pomi。下屏是同一个地点的另一侧。猫能进入狭小通道。"]])
		"cabinet":
			flags.cabinet = true
			say([["林澈", "笔记里圈出了这个通风口。柜子挡住了格栅，我把它挪开。"], ["Pomi", "……喵。"], ["操作提示", "切换到猫，沿下屏维护通道前进，到小猫旁按 E。"]])
		"kitten":
			flags.kitten = true
			say([["观察", "猫没有跑远。它只是绕到里面，守住了另一只瑟瑟发抖的小猫。"], ["操作提示", "人到摇柄前按 E，再切猫去门闩前按 E。摇柄在切换后仍保持开启。"]])
		"crank":
			if not flags.get("kitten",false): toast("先切换到猫，确认门内的小猫。")
			else:
				flags.crank = true
				toast("摇柄已固定。Tab 切换到猫，打开内部门闩。")
		"latch":
			if not flags.get("crank",false): toast("门闩承受着压力。需要人先转动外侧摇柄。")
			else:
				flags.gate = true
				cat_x = 1530
				say([["林澈", "你是想让我帮忙救它……姐姐是不是也这样帮过你？"], ["观察", "小猫跟着 Pomi 走出门，终于找到一块不漏雨的地面。"]])
		"cup_collect":
			flags.cup_collect = true
			collect("皱巴巴的纸杯", "杯沿有姐姐画的小猫。Pomi 推了推杯子，像还记得她。")
		"lamp":
			flags.lamp = true
			collect("折叠维修灯", "姐姐留下的灯重新亮起。笔记上的生命报告曾从右侧终端发出。")
			say([["林澈", "笔记说这盏灯接触不良。我修好了，你们先在这里避雨。"], ["观察", "她把手放低。Pomi 靠近镜面，在她手的位置停了一会儿。"]])
		"terminal":
			if not flags.get("lamp",false): toast("先修好姐姐留下的灯，让两只猫可以安全避雨。")
			else:
				chapter_unlocked = 2
				say([["终端 · 林遥的最后记录", "对侧存在生命。原调查结果有误。申请暂缓关闭 M-17。"], ["终端 · 系统回复", "判定标准不变。请执行关闭，勿继续干预。"], ["调查笔记 · 页边批注", "我没有按确认。猫带我去了内侧站台，那里还有一条路。"], ["林澈", "记录到这里就断了。她没有离职……我得去里面找她。"]], "chapter2")
		"prints":
			flags.prints = true
			say([["观察", "鞋底缺了一小块齿纹，是姐姐那双旧维修鞋。白色粉尘一直延伸到镜前。"]])
		"reflection":
			if not flags.get("prints",false): toast("先沿路辨认姐姐留下的鞋印。")
			else:
				flags.reflection = true
				say([["林澈", "猫从另一侧绕到了这里。那些爪印通向姐姐留下的灯。"], ["观察", "他侧身查看。镜中的脚印通往站台深处。Pomi 在那一侧停下来，等他接通电源。"]])
		"power":
			if not flags.get("reflection",false): toast("先调查左侧镜中的爪印。")
			else:
				flags.mirror = true
				say([["林澈", "你还在等她，对吗？"], ["观察", "猫后退了一步。他敲两下镜面，翻开画着猫耳朵的笔记。"], ["操作提示", "Tab 切换到猫，从下屏的维护通道前进，为人打开检修门。"]])
		"latch2":
			flags.gate2 = true
			say([["观察", "门开了。这里与笔记的草图一样，却不是弟弟认识的车站。"]])
		"lamp2":
			flags.lamp2 = true
			collect("维修灯的补丁", "这是林澈亲手修过的灯。它如今照在镜面另一侧。")
			say([["林澈", "这块绝缘胶布是我贴的。她把灯留在了……你那边？"]])
		"glove":
			if not flags.get("lamp2",false): toast("先让人查看旧维修灯，Pomi 才会靠近。")
			else:
				flags.glove = true
				collect("灯下的工作手套", "Pomi 没有把手套叼走，只把它推到了灯下，像在等谁回来。")
				say([["观察", "猫把工作手套推到灯下。袖口的补丁，和家里的旧照片一样。"], ["林澈", "原来你也在等她。"]])
		"note":
			if not flags.get("glove",false): toast("先切换猫，把手套推到灯下。")
			else:
				say([["维修笔记", "结构相同，不代表出口相同。看不见路的时候，看看它在看哪里。"], ["林澈", "南街水箱。下一处，我们一起去。"], ["第二章 · 完", "姐姐的去向仍是谜。调查笔记的下一站，是南街水箱。"]], "ending")
	save_checkpoint()

func collect(title: String, description: String) -> void:
	for item: Dictionary in collected:
		if item.title == title: return
	collected.append({"title":title,"description":description})
	toast("已记录：" + title + "    J 查看调查册")

func objective() -> String:
	if chapter == 1:
		if not flags.get("mirror",false): return "人 · 到检修镜前按 E，调查异常。"
		if not flags.get("cabinet",false): return "人 · 移开柜子，让猫进入通风道。"
		if not flags.get("kitten",false): return "猫 · 沿维护通风道前进，找到门后的小猫。"
		if not flags.get("crank",false): return "人 · 到摇柄前按 E，为猫撑开机关。"
		if not flags.get("gate",false): return "猫 · 拨开内部门闩，救出同伴。"
		if not flags.get("lamp",false): return "人 · 前往右侧，修好应急灯。"
		return "人 · 到右侧终端读取姐姐的任务记录。"
	if not flags.get("prints",false): return "人 · 调查沿路白色鞋印。"
	if not flags.get("reflection",false): return "人 · 在镜前观察另一边的爪印。"
	if not flags.get("mirror",false): return "人 · 恢复检修镜电源，尝试建立联系。"
	if not flags.get("gate2",false): return "猫 · 穿过通风道，从内部打开门。"
	if not flags.get("lamp2",false): return "人 · 查看姐姐留在镜中世界的维修灯。"
	if not flags.get("glove",false): return "猫 · 把姐姐的工作手套推到灯下。"
	return "人 · 翻阅笔记，确认下一个地点。"

func chime(which: String) -> void:
	if is_instance_valid(effects):
		effects.stream = load("res://assets/audio/" + which + ".wav")
		effects.play()

func toast(message: String) -> void:
	notice = message
	notice_time = 4

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := get_global_mouse_position()
		for button: Dictionary in menu_buttons:
			if button.rect.has_point(point):
				var action: String = button.action
				match action:
					"new": begin_chapter(1)
					"continue": continue_game()
					"chapters": mode = "chapters"
					"ch1": begin_chapter(1)
					"ch2": begin_chapter(2)
					"resume": mode = "play"
					"journal": mode = "journal"
					"menu": mode = "menu"
					"next": advance_dialogue()
					"restart": begin_chapter(chapter)
				return

func text(at: Vector2, value: String, size := 24, color := Color("dfeaf0"), selected_font: Font = null) -> void:
	draw_string(font if selected_font == null else selected_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func wrap_text(value: String, origin: Vector2, width: float, size: int, color: Color) -> void:
	var line := ""
	var y := origin.y
	for character: String in value:
		if character == "\n" or font.get_string_size(line + character, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			text(Vector2(origin.x,y),line,size,color)
			line = "" if character == "\n" else character
			y += size * 1.65
		else: line += character
	text(Vector2(origin.x,y),line,size,color)

func button(title: String, rect: Rect2, action: String, enabled := true) -> void:
	var hover := rect.has_point(get_global_mouse_position()) and enabled
	draw_style_box(panel(Color("19414a") if hover else Color("11252d"), Color("75c3c4") if enabled else Color("354650")),rect)
	text(rect.position + Vector2(24,rect.size.y * 0.65),title,25,Color("e9efec") if enabled else Color("5d7179"))
	if enabled: menu_buttons.append({"rect":rect,"action":action})

func panel(fill: Color, border := Color("2b424b")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	return style

func _draw() -> void:
	menu_buttons.clear()
	if viewports.size() < 2: return
	for index in 2:
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(viewports[index].get_texture(),Rect2(0,index*450,1600,450),false)
	if mode in ["menu","chapters"]:
		draw_rect(Rect2(0,0,1600,900),Color(0.015,0.035,0.055,0.85))
		text(Vector2(102,105),"A HUMAN. A CAT. THE SPACE BETWEEN.",18,Color("8dbcbf"))
		text(Vector2(94,267),"P O M I",112,Color("f1eee3"),serif)
		text(Vector2(102,325),"镜 面 另 一 侧",34,Color("c7dce0"))
		wrap_text("一个人在霓虹中寻找姐姐，\n一只猫在废墟里等待她回家。",Vector2(105,405),650,26,Color("a9bfc8"))
		text(Vector2(105,799),"两章故事试玩  /  单人合作  /  上下双视角",20,Color("7897a4"))
		if mode == "menu":
			button("开始故事   →",Rect2(1040,375,420,65),"new")
			button("继续 · 最近的调查",Rect2(1040,460,420,65),"continue",not saved_data.is_empty())
			button("章节选择",Rect2(1040,545,420,65),"chapters")
		else:
			button("01   她留下的路线",Rect2(945,355,560,75),"ch1")
			button("02   灯下的约定",Rect2(945,455,560,75),"ch2",chapter_unlocked >= 2)
			button("返回",Rect2(945,565,560,60),"menu")
		return
	if mode == "card":
		draw_rect(Rect2(0,0,1600,900),Color("09131e"))
		var alpha := clampf(transition_time,0,1)
		text(Vector2(180,300),"CHAPTER %02d" % chapter,24,Color(0.5,0.76,0.79,alpha))
		text(Vector2(174,430),chapter_name(),64,Color(0.93,0.94,0.9,alpha))
		text(Vector2(180,500),"失踪第三天 · 旧车站 M-17" if chapter == 1 else "旧车站 · 内侧站台",26,Color("789ca8"))
		draw_line(Vector2(180,555),Vector2(180+1240*clampf(transition_time/3.2,0,1),555),Color("79cbd1"),2)
		text(Vector2(180,758),"Enter 跳过章节动画",18,Color("66838f"))
		return
	draw_rect(Rect2(0,0,1600,100),Color(0.02,0.06,0.09,0.95))
	text(Vector2(38,39),"%02d / %s" % [chapter,chapter_name()],23,Color("89cbd0"))
	text(Vector2(38,79),objective(),24)
	text(Vector2(1210,40),"%s · 正在操作" % "林澈" if role == 0 else "POMI · 正在操作",21,Color("efc58d"))
	draw_rect(Rect2(0,447,1600,6),Color("07131d"))
	text(Vector2(35,481),"POMI / 荒废的另一侧" if flags.get("mirror",false) else "镜面信号尚未建立",18,Color("87bfda"))
	draw_rect(Rect2(0,850,1600,50),Color("0a1823"))
	text(Vector2(35,882),"A D / ← → 移动     E 互动     Tab 切换     Space 猫跳跃     J 调查册     Esc 暂停     M 静音",20,Color("9bb7c3"))
	var target := nearest_target()
	if not target.is_empty() and mode == "play":
		draw_style_box(panel(Color("133741")),Rect2(420,505,760,60))
		text(Vector2(450,545),"[ E ]  " + str(target.label),25,Color("c7f1e7"))
	if notice_time > 0 and mode == "play": text(Vector2(38,137),notice,22,Color("f1cc93"))
	if mode == "dialogue":
		draw_rect(Rect2(0,0,1600,900),Color(0,0.01,0.03,0.32))
		draw_style_box(panel(Color("0d202c"),Color("598b99")),Rect2(150,590,1300,235))
		var line: Array = dialogue[dialogue_index]
		text(Vector2(190,638),str(line[0]),23,Color("92d7d4"))
		wrap_text(str(line[1]),Vector2(190,691),1210,28,Color("e0e9e9"))
		button("Enter / 继续  →",Rect2(1175,841,275,45),"next")
	elif mode == "pause":
		draw_rect(Rect2(0,0,1600,900),Color(0.01,0.03,0.05,0.85))
		text(Vector2(600,280),"稍 作 停 留",44)
		button("继续探索",Rect2(580,340,440,64),"resume")
		button("调查册",Rect2(580,423,440,64),"journal")
		button("重开本节（本章起点）",Rect2(580,506,440,64),"restart")
		button("返回标题",Rect2(580,589,440,64),"menu")
	elif mode == "journal":
		draw_rect(Rect2(0,0,1600,900),Color("101e2b"))
		text(Vector2(110,115),"她留下的东西",47,Color("e5deca"))
		text(Vector2(115,165),"不是所有东西都要带走。有些只需要被记住。",23,Color("86a5b3"))
		var y := 245
		for item: Dictionary in collected:
			text(Vector2(125,y),str(item.title),27,Color("8bd4d2"))
			wrap_text(str(item.description),Vector2(125,y+44),1290,23,Color("c4d2d7"))
			y += 135
		if collected.is_empty(): text(Vector2(125,260),"沿着发光的线索前进，你会慢慢认识她。",25)
		button("返回探索 · J / Esc",Rect2(1050,775,420,60),"resume")
	elif mode == "ending":
		draw_rect(Rect2(0,0,1600,900),Color(0.02,0.05,0.08,0.91))
		text(Vector2(170,245),"找她的人，不再只有一个。",58,Color("ece8d9"))
		wrap_text("两章故事试玩结束。\n南街水箱，是笔记中的下一个地点。\n你和 Pomi 的旅程，才刚刚开始。",Vector2(180,350),1200,29,Color("a4c4d0"))
		button("章节选择",Rect2(180,610,460,65),"chapters")
		button("返回标题",Rect2(180,700,460,65),"menu")

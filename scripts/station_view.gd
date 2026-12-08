extends Node2D

const PLATE := preload("res://assets/station-plate.png")
const CONCEPT := preload("res://assets/station-concept.png")
const TECHNICIAN := preload("res://assets/technician.png")
const SIZE := Vector2(1600, 450)
const TECH_WALK := preload("res://assets/technician-walk.png")
const CAT_WALK := preload("res://assets/pomi-walk.png")
const TECH_STEPS := [
	Rect2(2, 76, 294, 579), Rect2(296, 76, 228, 579),
	Rect2(578, 76, 199, 579), Rect2(803, 76, 258, 579),
	Rect2(1087, 76, 271, 579), Rect2(1390, 76, 199, 579),
	Rect2(1667, 76, 201, 579), Rect2(1880, 76, 263, 579)
]
const CAT_STEPS := [
	Rect2(11, 258, 250, 212), Rect2(288, 258, 245, 212),
	Rect2(562, 258, 241, 212), Rect2(830, 258, 246, 212),
	Rect2(1094, 258, 251, 212), Rect2(1362, 258, 253, 212),
	Rect2(1634, 258, 253, 212), Rect2(1909, 258, 252, 212)
]
const INK := Color("#0a111c")
const LIGHT := Color("#edf6ef")
const AMBER := Color("#ffd18b")
const LEAF := Color("#d0ef9a")
const WHEEL_POSE := [
	Vector2(258,351), Vector2(260,331), Vector2(272,312), Vector2(276,280),
	Vector2(269,276), Vector2(277,251), Vector2(287,232), Vector2(285,223),
	Vector2(300,192), Vector2(315,180), Vector2(309,163), Vector2(311,152),
	Vector2(322,147), Vector2(331,141), Vector2(350,140), Vector2(365,146),
	Vector2(369,156), Vector2(366,174), Vector2(362,186), Vector2(351,196),
	Vector2(354,209), Vector2(365,225), Vector2(380,233), Vector2(391,232),
	Vector2(399,237), Vector2(391,245), Vector2(378,246), Vector2(359,243),
	Vector2(345,235), Vector2(338,245), Vector2(326,251), Vector2(327,263),
	Vector2(341,287), Vector2(347,314), Vector2(349,331), Vector2(362,342),
	Vector2(362,352), Vector2(328,352), Vector2(327,334), Vector2(325,319),
	Vector2(312,294), Vector2(303,320), Vector2(286,331), Vector2(282,343),
	Vector2(288,352)
]
const VINE_MASK := [
	Vector2(503,768), Vector2(529,751), Vector2(548,750), Vector2(555,761),
	Vector2(572,752), Vector2(585,730), Vector2(598,733), Vector2(599,743),
	Vector2(614,736), Vector2(625,717), Vector2(639,711), Vector2(650,719),
	Vector2(667,721), Vector2(687,718), Vector2(690,725), Vector2(722,711),
	Vector2(738,700), Vector2(755,697), Vector2(760,709), Vector2(780,703),
	Vector2(805,694), Vector2(826,691), Vector2(835,682), Vector2(850,683),
	Vector2(851,697), Vector2(899,690), Vector2(929,682), Vector2(951,674),
	Vector2(980,670), Vector2(1009,663), Vector2(1045,654), Vector2(1068,654),
	Vector2(1064,666), Vector2(1115,661), Vector2(1127,649), Vector2(1140,653),
	Vector2(1141,661), Vector2(1196,658), Vector2(1227,655), Vector2(1241,662),
	Vector2(1240,674), Vector2(1225,676), Vector2(1192,680), Vector2(1168,689),
	Vector2(1142,689), Vector2(1115,693), Vector2(1096,698), Vector2(1091,711),
	Vector2(1072,706), Vector2(1039,705), Vector2(1011,714), Vector2(993,719),
	Vector2(964,720), Vector2(931,734), Vector2(903,732), Vector2(868,743),
	Vector2(839,750), Vector2(790,757), Vector2(750,769), Vector2(716,775),
	Vector2(682,786), Vector2(650,790), Vector2(612,795), Vector2(576,794),
	Vector2(547,805), Vector2(530,815), Vector2(511,814)
]
const HANG_MASK := [
	Vector2(1214,674), Vector2(1223,674), Vector2(1222,680), Vector2(1227,681),
	Vector2(1230,674), Vector2(1237,673), Vector2(1238,684), Vector2(1233,709),
	Vector2(1223,731), Vector2(1216,751), Vector2(1202,766), Vector2(1193,781),
	Vector2(1187,795), Vector2(1180,795), Vector2(1178,788), Vector2(1171,792),
	Vector2(1170,781), Vector2(1178,768), Vector2(1163,767), Vector2(1152,757),
	Vector2(1152,744), Vector2(1158,735), Vector2(1167,732), Vector2(1171,738),
	Vector2(1165,744), Vector2(1162,751), Vector2(1169,758), Vector2(1178,755),
	Vector2(1185,741), Vector2(1199,733), Vector2(1200,716), Vector2(1193,707),
	Vector2(1196,689), Vector2(1204,690), Vector2(1209,693), Vector2(1216,692)
]

class PaintLayer extends Node2D:
	var painter: Callable

	func _draw() -> void:
		painter.call(self)

var game
var is_cat_view := false
var display_font: SystemFont
var small_font: SystemFont
var world: Node2D
var ladder: PaintLayer
var carriage: PaintLayer
var track_light: PaintLayer
var extension: PaintLayer
var bars: Array[PaintLayer] = []
var handwheels: Array[PaintLayer] = []
var status_lights: Array[PaintLayer] = []
var prompts: Array[PaintLayer] = []
var actor: Sprite2D
var grip_art: PaintLayer
var wheel_art: PaintLayer
var fall_frame: Texture2D
var idle_frame: Texture2D
var walk_frames: Array[AtlasTexture] = []
var previous_stride := 0.0
var walk_blend := 0.0
var hud: PaintLayer
var hud_state := ""
var offscreen := 0

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST if is_cat_view else TEXTURE_FILTER_LINEAR
	display_font = _font(700)
	small_font = _font(500)
	world = Node2D.new()
	add_child(world)
	_paint(world, _paint_map)
	ladder = _paint(world, _paint_ladder, game.PIVOT)
	_paint(world, _paint_hinge, game.PIVOT)
	var right := Vector2(game.SECOND_X, 0)
	_paint(world, _paint_track, right)
	track_light = _paint(world, _paint_latch_light.bind(LEAF if is_cat_view else AMBER), right + Vector2(820, 350))
	extension = _paint(world, _paint_extension, right + Vector2(480, game.LEFT_FLOOR))
	carriage = _paint(world, _paint_carriage, right + Vector2(game.shutter_x, game.SHUTTLE_Y))
	for offset: float in [0.0, game.SECOND_X]:
		bars.append(_paint(world, _paint_gate, Vector2(offset + game.GATE_X, game.RIGHT_FLOOR - 113.0)))
		status_lights.append(_paint(world, _paint_latch_light.bind(LEAF if is_cat_view else AMBER), Vector2(offset + 1384, game.RIGHT_FLOOR - 14)))
		handwheels.append(_paint(world, _paint_handwheel, Vector2(offset + 387, 228 if not is_cat_view else 234)))
	_create_actor()
	_create_prompts()
	_create_weather()
	hud = _paint(self, _paint_hud)
	_process(0.0)

func _font(weight: int) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Avenir Next", "DejaVu Sans"])
	font.font_weight = weight
	return font

func _paint(parent: Node, painter: Callable, at := Vector2.ZERO) -> PaintLayer:
	var layer := PaintLayer.new()
	layer.painter = painter
	layer.position = at
	parent.add_child(layer)
	return layer

func _frame(sheet: Texture2D, region: Rect2) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	frame.region = region
	frame.filter_clip = true
	return frame

func _create_actor() -> void:
	actor = Sprite2D.new()
	world.add_child(actor)
	if is_cat_view:
		var cat_sheet := preload("res://assets/pomi.png")
		idle_frame = _frame(cat_sheet, Rect2(109, 246, 307, 274))
		fall_frame = _frame(cat_sheet, Rect2(1152, 214, 409, 269))
		for region: Rect2 in CAT_STEPS:
			walk_frames.append(_frame(CAT_WALK, region))
		grip_art = _paint(world, _paint_grip)
	else:
		idle_frame = _frame(TECHNICIAN, Rect2(292, 55, 174, 621))
		for region: Rect2 in TECH_STEPS:
			walk_frames.append(_frame(TECH_WALK, region))
		wheel_art = _paint(world, _paint_wheel_pose)

func _create_prompts() -> void:
	var positions := [Vector2(392, 171), Vector2(game.SECOND_X + 392, 171),
		Vector2(477, 275), Vector2(1384, 222), Vector2(game.SECOND_X + 820, 244),
		Vector2(game.SECOND_X + 1384, 222), Vector2(game.SECOND_X + 1485, 237)]
	for index in positions.size():
		var painter := _paint_exit if index == 6 else _paint_prompt
		prompts.append(_paint(world, painter, positions[index]))

func _create_weather() -> void:
	var rain := CPUParticles2D.new()
	rain.position = Vector2(800, 230)
	rain.amount = 22 if is_cat_view else 46
	rain.lifetime = 3.5
	rain.preprocess = rain.lifetime
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(835, 275)
	rain.direction = Vector2(-0.3, -0.5) if is_cat_view else Vector2(-0.18, 1)
	rain.spread = 12.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 9.0 if is_cat_view else 110.0
	rain.initial_velocity_max = 18.0 if is_cat_view else 145.0
	var shape := Image.create_empty(2, 2 if is_cat_view else 11, false, Image.FORMAT_RGBA8)
	shape.fill(Color(LEAF, 0.23) if is_cat_view else Color(0.66, 0.83, 0.94, 0.16))
	rain.texture = ImageTexture.create_from_image(shape)
	add_child(rain)

func _process(delta: float) -> void:
	world.position.x = -game.camera_x
	ladder.rotation = game.visual_angle
	carriage.position.x = game.SECOND_X + game.visual_shutter
	extension.scale.x = lerpf(0.04, 1.0, smoothstep(0.0, 1.0, game.visual_second_gate))
	_update_gate(0, game.visual_first_gate)
	_update_gate(1, game.visual_second_gate)
	handwheels[0].rotation = (game.visual_angle - game.RAISED) * 9.0
	handwheels[1].rotation = (game.visual_shutter - float(game.SHUTTLE_X[0])) * 0.014
	track_light.modulate = Color("#a6ffc1") if game.track_released else Color.WHITE
	_update_actor(delta)
	_update_prompts()
	var render_x: float = game.visual_cat.x if is_cat_view else game.visual_human.x
	var screen_x: float = render_x - game.camera_x
	offscreen = -1 if screen_x < 0 else (1 if screen_x > SIZE.x else 0)
	var state := "%s|%s|%s|%s|%s" % [game.role, game.chapter(), game.objective(), game.finished, offscreen]
	if state != hud_state:
		hud_state = state
		hud.queue_redraw()

func _update_gate(index: int, opening: float) -> void:
	var progress := smoothstep(0.0, 1.0, opening)
	bars[index].scale.y = lerpf(1.0, 0.29, progress)
	status_lights[index].modulate = Color("#a6ffc1") if opening > 0 else Color.WHITE

func _update_actor(delta: float) -> void:
	var feet: Vector2 = game.visual_cat if is_cat_view else game.visual_human
	var stride: float = game.visual_cat_stride if is_cat_view else game.visual_human_stride
	var distance := absf(stride - previous_stride)
	previous_stride = stride
	walk_blend = move_toward(walk_blend, 1.0 if distance > 0.12 else 0.0, delta * 9.0)
	var stride_length := 95.0 if is_cat_view else 143.0
	var cycle := fposmod(stride / stride_length, 1.0)
	var sprite := idle_frame
	var facing: int = game.cat_face if is_cat_view else game.human_face
	if walk_blend > 0.14:
		sprite = walk_frames[mini(int(cycle * walk_frames.size()), walk_frames.size() - 1)]
	var bob := sin(game.visual_clock * 3.0) * 0.6
	bob -= absf(sin(cycle * TAU)) * walk_blend * (1.7 if is_cat_view else 3.0)
	if is_cat_view:
		grip_art.visible = game.cat_pose == game.CatPose.GRIP
		grip_art.position = feet + Vector2(0, 8)
		grip_art.rotation = sin(game.visual_clock * 5.2) * 0.036 + (game.visual_angle - game.angle_goal) * 0.22
		actor.visible = not grip_art.visible
		if game.cat_pose == game.CatPose.AIR:
			sprite = fall_frame
			bob = 0.0
	else:
		var in_ladder_reach: bool = absf(feet.x - 331.0) < 43.0 and game.angle_time < 1.0
		var in_carriage_reach: bool = absf(feet.x - game.SECOND_X - 331.0) < 43.0 and game.shutter_time < 1.0
		wheel_art.visible = (in_ladder_reach or in_carriage_reach) and walk_blend < 0.25
		wheel_art.position = Vector2(feet.x, feet.y + sin(game.visual_clock * 9.0) * 1.3)
		wheel_art.rotation = sin(game.visual_clock * 9.0) * 0.011
		actor.visible = not wheel_art.visible
	actor.texture = sprite
	actor.position = feet + Vector2(0, bob)
	if is_cat_view:
		actor.rotation = clampf(game.cat_velocity.y * 0.0007, -0.18, 0.18) if game.cat_pose == game.CatPose.AIR else 0.0
	var scale_factor := (56.0 if is_cat_view else 190.0) / float(sprite.get_height())
	actor.scale = Vector2(facing * scale_factor, scale_factor)
	actor.offset = Vector2(0, -sprite.get_height() * 0.5)

func _update_prompts() -> void:
	var cat_active: bool = is_cat_view and game.role == game.Role.POMI and not game.finished
	var human_active: bool = not is_cat_view and game.role == game.Role.HUMAN and not game.finished
	var grounded: bool = game.cat_pose == game.CatPose.GROUND
	prompts[0].visible = human_active and game.at_wheel(1) and not game.first_open
	prompts[1].visible = human_active and game.at_wheel(2) and not game.second_open
	prompts[2].visible = cat_active and grounded and game.cat.x < game.LEFT_LIP
	prompts[3].visible = cat_active and grounded and game.cat.x >= 1235 and game.cat.x <= 1495 and not game.first_open
	prompts[4].visible = cat_active and game.cat_pose == game.CatPose.RIDE and game.at_center_dock() and not game.track_released
	prompts[5].visible = cat_active and grounded and game.cat.x >= game.SECOND_X + 1235 and not game.second_open
	prompts[6].visible = game.second_open and not game.finished

func _paint_map(layer: Node2D) -> void:
	var source_y := 472.0 if is_cat_view else 0.0
	var source := Rect2(0, source_y, 1672, 469)
	layer.draw_texture_rect_region(PLATE, Rect2(Vector2.ZERO, SIZE), source)
	layer.draw_texture_rect_region(PLATE, Rect2(Vector2(game.SECOND_X, 0), SIZE), source, Color("#d0c6ec") if is_cat_view else Color("#aeb6bf"))
	_paint_transfer(layer, source_y)

func _paint_transfer(layer: Node2D, source_y: float) -> void:
	var left: float = game.PLATFORM_END
	var right: float = game.SECOND_X
	var tint := Color("#807852") if is_cat_view else Color("#696f79")
	var deck := Color("#3d3544") if is_cat_view else Color("#343d49")
	var accent := LEAF if is_cat_view else AMBER
	layer.draw_texture_rect_region(PLATE, Rect2(left, 0, right - left, 450), Rect2(712, source_y, 490, 469), Color("#9186ac") if is_cat_view else Color("#8d9499"))
	var first := Vector2(left, game.RIGHT_FLOOR)
	var last := Vector2(right, game.LEFT_FLOOR)
	var face_depth := Vector2(0, 198)
	var tile_top := 284.0 + source_y
	var tile_pixels := PackedVector2Array([
		Vector2(1219, tile_top), Vector2(1652, tile_top),
		Vector2(1652, tile_top + 177), Vector2(1219, tile_top + 177)
	])
	for index in tile_pixels.size():
		tile_pixels[index] /= PLATE.get_size()
	layer.draw_polygon(PackedVector2Array([first, last, last + face_depth, first + face_depth]),
		PackedColorArray([Color("#ccc0cf") if is_cat_view else Color("#abb8c0")]), tile_pixels, PLATE)
	layer.draw_line(first, last, tint, 9.0, not is_cat_view)
	layer.draw_line(first - Vector2(0, 7), last - Vector2(0, 7), accent.darkened(0.43), 2.0, not is_cat_view)
	for edge in [left, right]:
		layer.draw_rect(Rect2(edge - 13.0, 0, 25, game.corridor_floor(edge) - 5.0), deck.darkened(0.2))
		layer.draw_rect(Rect2(edge - 8.0, 0, 4, game.corridor_floor(edge) - 8.0), tint)
	var sign_x := (left + right) * 0.5
	layer.draw_rect(Rect2(sign_x - 119, 111, 238, 54), Color(INK, 0.94))
	layer.draw_rect(Rect2(sign_x - 119, 111, 238, 2), accent)
	layer.draw_string(display_font, Vector2(sign_x - 95, 145), "SERVICE LINE   >",
		HORIZONTAL_ALIGNMENT_CENTER, 190, 18, accent)

func _clip_concept(layer: Node2D, points: Array, source: Vector2, dest: Vector2, scale: Vector2, turn := 0.0, art: Texture2D = CONCEPT) -> void:
	var polygon := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in points:
		polygon.append(dest + ((point - source) * scale).rotated(turn))
		uv.append(point / art.get_size())
	layer.draw_polygon(polygon, PackedColorArray([Color.WHITE]), uv, art)

func _paint_ladder(layer: Node2D) -> void:
	if is_cat_view:
		var origin := Vector2(498, 800)
		var axis := Vector2(1237, 668) - origin
		var factor: float = game.SPAN / axis.length()
		_clip_concept(layer, VINE_MASK, origin, Vector2.ZERO, Vector2(factor, factor), -axis.angle())
	else:
		var origin := Vector2(500, 324)
		var axis := Vector2(1246, 207) - origin
		var factor: float = game.SPAN / axis.length()
		_clip_concept(layer, [Vector2(490,295), Vector2(728,251), Vector2(978,215), Vector2(1233,181), Vector2(1238,192), Vector2(982,226), Vector2(729,262), Vector2(499,307)], origin, Vector2.ZERO, Vector2(factor, factor), -axis.angle())
		_clip_concept(layer, [Vector2(496,326), Vector2(740,292), Vector2(984,255), Vector2(1246,216), Vector2(1251,226), Vector2(989,268), Vector2(743,304), Vector2(501,338)], origin, Vector2.ZERO, Vector2(factor, factor), -axis.angle())
		for index in 12:
			var x := 73.0 + index * 54.0
			layer.draw_line(Vector2(x, -18), Vector2(x, 17), Color("#1c2226"), 8.0, true)
			layer.draw_line(Vector2(x - 1, -18), Vector2(x - 1, 17), Color("#aaa7a0"), 3.2, true)
	var marker := Vector2(game.SPAN * game.CAT_MARK, -22)
	layer.draw_arc(marker, 6, 0, TAU, 20, LEAF if is_cat_view else AMBER, 1.5, true)
	layer.draw_circle(marker, 2, LEAF if is_cat_view else AMBER)

func _paint_hinge(layer: Node2D) -> void:
	if is_cat_view:
		layer.draw_circle(Vector2.ZERO, 18, Color("#625b38"))
		layer.draw_circle(Vector2.ZERO, 10, Color("#ad9264"))
	else:
		layer.draw_arc(Vector2.ZERO, 25.0, 0, TAU, 30, Color("#c9935e"), 2.5, true)

func _paint_track(layer: Node2D) -> void:
	layer.draw_line(Vector2(494, 332), Vector2(1190, 332), Color("#121822"), 10)
	layer.draw_line(Vector2(494, 328), Vector2(1190, 328), Color("#6a704b") if is_cat_view else Color("#53606c"), 3)
	for dock: float in game.SHUTTLE_X:
		layer.draw_line(Vector2(dock, 329), Vector2(dock, 343), (LEAF if is_cat_view else AMBER).darkened(0.35), 3)

func _paint_extension(layer: Node2D) -> void:
	var end := Vector2(game.RIGHT_LIP - 475.0, game.RIGHT_FLOOR - game.LEFT_FLOOR)
	layer.draw_line(Vector2.ZERO, end, Color("#182229"), 29, true)
	layer.draw_line(Vector2(0, -7), end - Vector2(0, 7), Color("#6a704b") if is_cat_view else Color("#768698"), 11, true)
	for index in 17:
		var beam := end * float(index) / 17
		layer.draw_line(beam, beam + Vector2(14, 5), (LEAF if is_cat_view else AMBER).darkened(0.35), 2)

func _paint_carriage(layer: Node2D) -> void:
	var tint := Color("#6a704b") if is_cat_view else Color("#768698")
	layer.draw_rect(Rect2(-72, 0, 144, 22), Color("#1e2732"))
	layer.draw_rect(Rect2(-71, 0, 142, 7), tint)
	for index in 6:
		var beam := Vector2(-59 + index * 23, 9)
		layer.draw_line(beam, beam + Vector2(-5, 9), (LEAF if is_cat_view else AMBER).darkened(0.35), 3)
	for wheel: float in [-48.0, 48.0]:
		layer.draw_circle(Vector2(wheel, 24), 6, tint)
	if is_cat_view:
		for index in 11:
			layer.draw_rect(Rect2(-67 + index * 13, -4 - index % 3, 9, 5), tint.lightened(0.17))

func _paint_gate(layer: Node2D) -> void:
	var accent := LEAF if is_cat_view else AMBER
	layer.draw_rect(Rect2(-14, -4, 29, 12), Color("#202630"))
	layer.draw_rect(Rect2(-8, 0, 16, 73), Color("#26303b"))
	layer.draw_rect(Rect2(-7, 0, 4, 73), accent.darkened(0.43))
	for index in 7:
		layer.draw_line(Vector2(-6, 8 + index * 10), Vector2(7, 8 + index * 10), Color("#67717a"), 1)

func _paint_latch_light(layer: Node2D, accent: Color) -> void:
	layer.draw_circle(Vector2.ZERO, 13, Color("#1e2529"))
	layer.draw_circle(Vector2.ZERO, 4, accent)

func _paint_grip(layer: Node2D) -> void:
	_clip_concept(layer, HANG_MASK, Vector2(1223, 674), Vector2.ZERO, Vector2(0.65, 0.65))

func _paint_handwheel(layer: Node2D) -> void:
	var center := Vector2(404, 716 if is_cat_view else 237)
	var wheel: Array[Vector2] = []
	for index in 32:
		wheel.append(center + Vector2.from_angle(TAU * index / 32.0) * 29.0)
	_clip_concept(layer, wheel, center, Vector2.ZERO, Vector2(0.94, 0.94), 0.0, PLATE)

func _paint_wheel_pose(layer: Node2D) -> void:
	_clip_concept(layer, WHEEL_POSE, Vector2(308, 351), Vector2.ZERO, Vector2(0.96, 0.96))

func _paint_prompt(layer: Node2D) -> void:
	var accent := LEAF if is_cat_view else AMBER
	layer.draw_rect(Rect2(-12, -12, 24, 24), Color("#141d22"))
	layer.draw_rect(Rect2(-12, -12, 24, 24), accent, false, 1)
	layer.draw_string(display_font, Vector2(-5, 6), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, accent)

func _paint_exit(layer: Node2D) -> void:
	var accent := LEAF if is_cat_view else AMBER
	layer.draw_arc(Vector2.ZERO, 9, 0, TAU, 20, accent, 1.5, true)
	layer.draw_circle(Vector2.ZERO, 2, accent)
	layer.draw_string(display_font, Vector2(-17, -20), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, accent)

func _paint_hud(layer: Node2D) -> void:
	var accent := LEAF if is_cat_view else AMBER
	var active: bool = (game.role == game.Role.POMI) == is_cat_view
	var label := "POMI" if is_cat_view else "TECHNICIAN"
	layer.draw_rect(Rect2(24, 18, 224, 44), Color(INK, 0.88))
	layer.draw_rect(Rect2(24, 18, 3, 44), Color(accent, 1 if active else 0.43))
	layer.draw_circle(Vector2(42, 40), 3, Color(accent, 1 if active else 0.36))
	layer.draw_string(display_font, Vector2(54, 46), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(LIGHT, 1 if active else 0.72))
	var status := "IN CONTROL" if active else ("STANDBY" if offscreen == 0 else ("<  BEHIND" if offscreen < 0 else "AHEAD  >"))
	layer.draw_string(small_font, Vector2(167, 45), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(accent, 0.82))
	if not is_cat_view:
		layer.draw_rect(Rect2(1245, 18, 331, 44), Color(INK, 0.88))
		layer.draw_string(display_font, Vector2(1263, 46), game.chapter(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, LIGHT)
	else:
		layer.draw_rect(Rect2(24, 381, 738, 54), Color(INK, 0.87))
		layer.draw_rect(Rect2(24, 381, 3, 54), accent)
		layer.draw_string(display_font, Vector2(42, 413), game.objective(), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, LIGHT)
		layer.draw_rect(Rect2(990, 394, 586, 41), Color(INK, 0.87))
		layer.draw_string(small_font, Vector2(1005, 420), "A D  MOVE     W S  CLIMB     E  USE     SPACE  JUMP     TAB  SWITCH     R  RESET", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, LIGHT)
	if game.finished:
		var card := Rect2(588, 130, 424, 122)
		layer.draw_rect(card, Color(INK, 0.94))
		layer.draw_rect(Rect2(card.position, Vector2(card.size.x, 3)), accent)
		layer.draw_string(display_font, Vector2(608, 183), "TOGETHER AT THE EXIT", HORIZONTAL_ALIGNMENT_CENTER, 384, 25, LIGHT)
		layer.draw_string(small_font, Vector2(608, 219), game.objective(), HORIZONTAL_ALIGNMENT_CENTER, 384, 16, accent)

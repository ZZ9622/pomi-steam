extends Node2D

const PLATE := preload("res://assets/station-plate.png")
const CONCEPT := preload("res://assets/station-concept.png")
const TECHNICIAN := preload("res://assets/technician.png")
const SIZE := Vector2(1600, 450)
const TECHNICIAN_REGIONS := [
	Rect2(292, 55, 174, 621),
	Rect2(831, 85, 412, 590),
	Rect2(1529, 86, 522, 554)
]
const POMI_REGIONS := [
	Rect2(109, 246, 307, 274),
	Rect2(617, 246, 346, 274),
	Rect2(1152, 214, 409, 269)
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

var game
var is_cat_view := false
var display_font: SystemFont
var small_font: SystemFont
var tech_frames: Array[AtlasTexture] = []
var pomi_frames: Array[AtlasTexture] = []
var previous_actor_x := -1.0
var moving := false

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST if is_cat_view else TEXTURE_FILTER_LINEAR
	display_font = SystemFont.new()
	display_font.font_names = PackedStringArray(["Avenir Next", "DejaVu Sans"])
	display_font.font_weight = 700
	small_font = SystemFont.new()
	small_font.font_names = PackedStringArray(["Avenir Next", "DejaVu Sans"])
	small_font.font_weight = 500
	if is_cat_view:
		var cat_sheet := load("res://assets/pomi.png") as Texture2D
		if cat_sheet:
			pomi_frames = _make_frames(cat_sheet, POMI_REGIONS)
	else:
		tech_frames = _make_frames(TECHNICIAN, TECHNICIAN_REGIONS)

func _make_frames(sheet: Texture2D, regions: Array) -> Array[AtlasTexture]:
	var frames: Array[AtlasTexture] = []
	for region: Rect2 in regions:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = region
		frame.filter_clip = true
		frames.append(frame)
	return frames

func _process(_delta: float) -> void:
	var actor_x: float = game.cat.x if is_cat_view else game.human.x
	moving = previous_actor_x >= 0 and absf(previous_actor_x - actor_x) > 0.1
	previous_actor_x = actor_x
	queue_redraw()

func _draw() -> void:
	var source := Rect2(0, 472, 1672, 469) if is_cat_view else Rect2(0, 0, 1672, 469)
	draw_texture_rect_region(PLATE, Rect2(Vector2.ZERO, SIZE), source)
	if game.room == 2:
		_draw_carriage()
	else:
		_draw_bridge()
	_draw_gate()
	if is_cat_view:
		_draw_cat()
	else:
		_draw_human()
	_draw_interaction_cues()
	_draw_weather()
	_draw_hud()

func _clip_concept(points: Array, source: Vector2, dest: Vector2, scale: Vector2, turn := 0.0) -> void:
	var polygon := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in points:
		polygon.append(dest + ((point - source) * scale).rotated(turn))
		uv.append(point / CONCEPT.get_size())
	draw_polygon(polygon, PackedColorArray([Color.WHITE]), uv, CONCEPT)

func _draw_bridge() -> void:
	var origin: Vector2 = game.PIVOT
	var rotation_angle: float = game.angle
	if is_cat_view:
		var vine_origin := Vector2(498, 800)
		var vine_tip := Vector2(1237, 668)
		var axis := vine_tip - vine_origin
		var scale: float = game.SPAN / axis.length()
		_clip_concept(VINE_MASK, vine_origin, origin, Vector2(scale, scale), rotation_angle - axis.angle())
		draw_circle(origin, 18, Color("#625b38"))
		draw_circle(origin, 10, Color("#ad9264"))
	else:
		var image_origin := Vector2(500, 324)
		var image_axis := Vector2(1246, 207) - image_origin
		var scale: float = game.SPAN / image_axis.length()
		var turn: float = rotation_angle - image_axis.angle()
		_clip_concept([Vector2(490,295), Vector2(728,251), Vector2(978,215), Vector2(1233,181), Vector2(1238,192), Vector2(982,226), Vector2(729,262), Vector2(499,307)], image_origin, origin, Vector2(scale, scale), turn)
		_clip_concept([Vector2(496,326), Vector2(740,292), Vector2(984,255), Vector2(1246,216), Vector2(1251,226), Vector2(989,268), Vector2(743,304), Vector2(501,338)], image_origin, origin, Vector2(scale, scale), turn)
		for index in 12:
			var distance := 73.0 + index * 54.0
			var start := origin + Vector2(distance, -18).rotated(rotation_angle)
			var end := origin + Vector2(distance, 17).rotated(rotation_angle)
			draw_line(start, end, Color("#1c2226"), 8.0, true)
			draw_line(start + Vector2(-1, 0), end + Vector2(-1, 0), Color("#aaa7a0"), 3.2, true)
		draw_arc(origin, 25.0, 0, TAU, 30, Color("#c9935e"), 2.5, true)
	var marker: Vector2 = game.bridge_point(game.CAT_MARK)
	var accent := LEAF if is_cat_view else AMBER
	if not game.unlocked:
		_draw_ring(marker + Vector2(0, -23), 6, accent)

func _draw_carriage() -> void:
	var tint := Color("#6a704b") if is_cat_view else Color("#768698")
	var highlight := LEAF if is_cat_view else AMBER
	var pivot: Vector2 = game.PIVOT
	var endpoint := Vector2(game.RIGHT_LIP + 5.0, game.RIGHT_FLOOR + 12.0)
	var bridge_end: Vector2 = endpoint if game.unlocked else pivot.lerp(endpoint, 0.04)
	draw_line(pivot, bridge_end, Color("#182229"), 29, true)
	draw_line(pivot - Vector2(0, 7), bridge_end - Vector2(0, 7), tint, 11, true)
	if game.unlocked:
		for index in 17:
			var beam := pivot.lerp(endpoint, float(index) / 17)
			draw_line(beam, beam + Vector2(14, 5), highlight.darkened(0.35), 2)
	draw_line(Vector2(494, 332), Vector2(1190, 332), Color("#121822"), 10)
	draw_line(Vector2(494, 328), Vector2(1190, 328), tint.darkened(0.32), 3)
	for dock: float in game.SHUTTLE_X:
		draw_line(Vector2(dock, 329), Vector2(dock, 343), highlight.darkened(0.35), 3)
	var stop := Vector2(game.SHUTTLE_X[1], 333)
	draw_rect(Rect2(stop + Vector2(-14, 0), Vector2(28, 29)), Color("#26303b"))
	draw_circle(stop + Vector2(0, 17), 5, LEAF if game.track_released else AMBER)
	if is_cat_view and not game.track_released and game.at_center_dock():
		_draw_prompt(stop + Vector2(0, -89), "E", LEAF)
	var carriage := Vector2(game.shutter_x, game.SHUTTLE_Y)
	draw_rect(Rect2(carriage.x - 72, carriage.y, 144, 22), Color("#1e2732"))
	draw_rect(Rect2(carriage.x - 71, carriage.y, 142, 7), tint)
	for index in 6:
		var beam := carriage + Vector2(-59 + index * 23, 9)
		draw_line(beam, beam + Vector2(-5, 9), highlight.darkened(0.35), 3)
	for wheel: float in [-48.0, 48.0]:
		draw_circle(carriage + Vector2(wheel, 24), 6, tint)
	if is_cat_view:
		for index in 11:
			var branch := carriage + Vector2(-67 + index * 13, 0)
			draw_rect(Rect2(branch - Vector2(0, 4 + index % 3), Vector2(9, 5)), tint.lightened(0.17))

func _draw_gate() -> void:
	var accent := LEAF if is_cat_view else AMBER
	var x: float = game.GATE_X
	var bottom: float = game.RIGHT_FLOOR
	var shutter_height := 21.0 if game.unlocked else 73.0
	var top := bottom - 113.0
	draw_rect(Rect2(x - 14, top - 4, 29, 12), Color("#202630"))
	draw_rect(Rect2(x - 8, top, 16, shutter_height), Color("#26303b"))
	draw_rect(Rect2(x - 7, top, 4, shutter_height), accent.darkened(0.43))
	for index in int(shutter_height / 10.0):
		draw_line(Vector2(x - 6, top + 8 + index * 10), Vector2(x + 7, top + 8 + index * 10), Color("#67717a"), 1)
	draw_circle(Vector2(1384, bottom - 14), 13, Color("#1e2529"))
	draw_circle(Vector2(1384, bottom - 14), 4, Color("#9becac") if game.unlocked else accent)

func _draw_human() -> void:
	var feet: Vector2 = game.human
	if game.at_wheel() and absf(feet.x - 331.0) < 33.0 and (not is_equal_approx(game.angle, game.angle_goal) or (game.room == 2 and not is_equal_approx(game.shutter_x, float(game.SHUTTLE_X[game.shutter_stop])))):
		_clip_concept(WHEEL_POSE, Vector2(308, 351), Vector2(298, 339), Vector2(0.96, 0.96))
		return
	if tech_frames.size() != 3:
		return
	var index := 0
	if moving:
		index = 1 + int(game.human_stride / 38.0) % 2
	var bob := sin(game.elapsed * 3.0) * 0.7 if index == 0 else -2.0
	var frame_height := 178.0 if index == 2 else 196.0
	_draw_actor(tech_frames[index], feet + Vector2(0, bob), frame_height, game.human_face)

func _draw_cat() -> void:
	var feet: Vector2 = game.cat
	if game.cat_pose == game.CatPose.GRIP:
		var paw: Vector2 = feet + Vector2(0, 8)
		_clip_concept(HANG_MASK, Vector2(1223, 674), paw, Vector2(0.65, 0.65))
		return
	if pomi_frames.size() == 3:
		var index := 0
		if game.cat_pose == game.CatPose.AIR:
			index = 2
		elif moving and int(game.cat_stride / 15.0) % 2 == 1:
			index = 1
		_draw_actor(pomi_frames[index], feet, 56.0, game.cat_face)
	else:
		_clip_concept(HANG_MASK, Vector2(1183, 794), feet, Vector2(0.64, 0.64), PI / 3.0)

func _draw_actor(sprite: Texture2D, feet: Vector2, height: float, facing: int) -> void:
	var width := height * sprite.get_width() / sprite.get_height()
	draw_set_transform(feet, 0, Vector2(facing, 1))
	draw_texture_rect(sprite, Rect2(-width * 0.5, -height, width, height), false)
	draw_set_transform(Vector2.ZERO)

func _draw_interaction_cues() -> void:
	if game.finished:
		return
	var accent := LEAF if is_cat_view else AMBER
	if not is_cat_view and game.role == game.Role.HUMAN and game.at_wheel() and not game.unlocked:
		_draw_prompt(Vector2(392, 171), "E", accent)
	if is_cat_view and game.role == game.Role.POMI:
		if game.cat_pose == game.CatPose.GROUND and game.cat.x < game.LEFT_LIP and game.room == 1:
			_draw_prompt(Vector2(477, 275), "E", accent)
		if game.cat_pose == game.CatPose.GROUND and game.cat.x >= 1235 and not game.unlocked:
			_draw_prompt(Vector2(1384, 222), "E", accent)
	if game.unlocked:
		_draw_ring(Vector2(1485, 237), 9, accent)
		draw_string(display_font, Vector2(1468, 217), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, accent)

func _draw_prompt(center: Vector2, label: String, accent: Color) -> void:
	draw_rect(Rect2(center - Vector2(12, 12), Vector2(24, 24)), Color("#141d22"))
	draw_rect(Rect2(center - Vector2(12, 12), Vector2(24, 24)), accent, false, 1)
	draw_string(display_font, center + Vector2(-5, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, accent)

func _draw_ring(center: Vector2, radius: float, accent: Color) -> void:
	var pulse := radius + sin(game.elapsed * 4.0) * 1.6
	draw_arc(center, pulse, 0, TAU, 20, Color(accent, 0.72), 1.5, true)
	draw_circle(center, 2, accent)

func _draw_weather() -> void:
	for index in (24 if is_cat_view else 51):
		var x := fposmod(index * 213.139 + game.elapsed * (-12 if is_cat_view else -28), 1600)
		var y := fposmod(index * 93.683 + game.elapsed * (-8 if is_cat_view else 138), 450)
		if is_cat_view:
			var alpha := 0.17 + 0.12 * sin(index + game.elapsed * 1.7)
			draw_rect(Rect2(floorf(x / 2) * 2, floorf(y / 2) * 2, 2, 2), Color(LEAF, alpha))
		else:
			draw_line(Vector2(x, y), Vector2(x - 2, y + 10 + index % 7), Color(0.66, 0.83, 0.94, 0.15), 1)

func _draw_hud() -> void:
	var accent := LEAF if is_cat_view else AMBER
	var active: bool = (game.role == game.Role.POMI) == is_cat_view
	var label := "POMI" if is_cat_view else "TECHNICIAN"
	draw_rect(Rect2(24, 18, 224, 44), Color(INK, 0.88))
	draw_rect(Rect2(24, 18, 3, 44), Color(accent, 1 if active else 0.43))
	draw_circle(Vector2(42, 40), 3, Color(accent, 1 if active else 0.36))
	draw_string(display_font, Vector2(54, 46), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(LIGHT, 1 if active else 0.72))
	var status := "IN CONTROL" if active else "STANDBY"
	draw_string(small_font, Vector2(167, 45), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(accent, 0.82))
	if not is_cat_view:
		var chapter := "01   /   THE LAST TRAIN" if game.room == 1 else "02   /   THE SERVICE CARRIAGE"
		draw_rect(Rect2(1245, 18, 331, 44), Color(INK, 0.88))
		draw_string(display_font, Vector2(1263, 46), chapter, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, LIGHT)
	else:
		draw_rect(Rect2(24, 381, 738, 54), Color(INK, 0.87))
		draw_rect(Rect2(24, 381, 3, 54), accent)
		draw_string(display_font, Vector2(42, 413), game.objective(), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, LIGHT)
		draw_rect(Rect2(990, 394, 586, 41), Color(INK, 0.87))
		draw_string(small_font, Vector2(1005, 420), "A D  MOVE     W S  CLIMB     E  USE     SPACE  JUMP     TAB  SWITCH     R  RESET", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, LIGHT)
	if game.finished:
		_draw_completion(accent)

func _draw_completion(accent: Color) -> void:
	var card := Rect2(588, 130, 424, 122)
	draw_rect(card, Color(INK, 0.94))
	draw_rect(Rect2(card.position, Vector2(card.size.x, 3)), accent)
	var message := "YOU MADE IT ACROSS" if game.room == 1 else "TOGETHER AT THE EXIT"
	draw_string(display_font, Vector2(608, 183), message, HORIZONTAL_ALIGNMENT_CENTER, 384, 25, LIGHT)
	draw_string(small_font, Vector2(608, 219), game.objective(), HORIZONTAL_ALIGNMENT_CENTER, 384, 16, accent)

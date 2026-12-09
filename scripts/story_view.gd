extends Node2D
## Shared interaction coordinates, original paired station art and animated sprites.
var game: Node2D
var cat_view := false
const PLATE = preload("res://assets/station-plate.png")
const HUMAN = preload("res://assets/technician-walk.png")
const CAT = preload("res://assets/pomi-walk.png")
const HUMAN_FRAMES = [Rect2(2,76,294,579),Rect2(296,76,228,579),Rect2(578,76,199,579),Rect2(803,76,258,579),Rect2(1087,76,271,579),Rect2(1390,76,199,579),Rect2(1667,76,201,579),Rect2(1880,76,263,579)]
const CAT_FRAMES = [Rect2(11,258,250,212),Rect2(288,258,245,212),Rect2(562,258,241,212),Rect2(830,258,246,212),Rect2(1094,258,251,212),Rect2(1362,258,253,212),Rect2(1634,258,253,212),Rect2(1909,258,252,212)]
var ink := Color("7bdcfa")

func _process(_delta: float) -> void:
	queue_redraw()

func label_at(value: String, p: Vector2, size := 18, color := Color("a0c9d6")) -> void:
	draw_string(game.font, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw() -> void:
	if game.font == null: return
	ink = Color("a2e8ff") if cat_view else Color("5be4dc")
	draw_rect(Rect2(0,0,1600,450), Color("071b30") if cat_view else Color("111b29"))
	if not cat_view:
		draw_texture_rect_region(PLATE, Rect2(-game.camera_x * 0.3,-20,2050,520), Rect2(0,0,1672,470), Color(0.65,0.72,0.8))
		draw_rect(Rect2(0,0,1600,450), Color(0.03,0.07,0.12,0.3))
	else:
		draw_texture_rect_region(PLATE,Rect2(-game.camera_x*0.3,-20,2050,520),Rect2(0,471,1672,470),Color(1,1,1))
		draw_rect(Rect2(0,0,1600,450),Color(0.06,0.025,0.1,0.09))
	# Rain and dust drift independently of player movement.
	for i in 55:
		var rx := fposmod(i*173.0-game.clock*32,1600)
		var ry := fposmod(i*79.0+game.clock*(18 if cat_view else 210),450)
		draw_line(Vector2(rx,ry),Vector2(rx-3,ry+(3 if cat_view else 17)),Color(0.6,0.85,1,0.14))
	draw_set_transform(Vector2(-game.camera_x,0))
	draw_rect(Rect2(0,345,2500,105), Color("343044") if cat_view else Color("20272e"))
	if cat_view:
		for tile in 6:
			draw_texture_rect_region(PLATE,Rect2(tile*470,345,470,105),Rect2(0,835,470,105))
	draw_rect(Rect2(0,345,2500,4), ink)
	for x in range(0,2500,80):
		draw_line(Vector2(x,350), Vector2(x+35,450), Color(0.5,0.75,0.85,0.12))
	# Same architecture, different access: solid human gate / cat ventilation duct.
	var mirror_x := 270.0 if game.chapter == 1 else 1070.0
	draw_rect(Rect2(mirror_x-38,160,76,183),Color("163a50"))
	draw_rect(Rect2(mirror_x-32,168,64,171),Color(0.3,0.9,1,0.14 if game.flags.get("mirror",false) else 0.04))
	draw_rect(Rect2(mirror_x-38,160,76,183),ink,false,3)
	label_at("M—17",Vector2(mirror_x-32,151),15)
	var opened: bool = game.flags.get("gate",false) if game.chapter == 1 else game.flags.get("gate2",false)
	var gate_x := 1260.0 if game.chapter == 1 else 1620.0
	if cat_view:
		draw_rect(Rect2(490,295,gate_x-400,42),Color("061626"))
		draw_rect(Rect2(490,295,gate_x-400,42),ink,false,2)
		for x in range(500,int(gate_x)+50,55):
			draw_line(Vector2(x,296),Vector2(x+15,336),Color(0.4,0.7,0.85,0.28))
		label_at("维护通道 / POMI",Vector2(650,284),16)
	else:
		draw_rect(Rect2(gate_x,110,40,235),Color("18242c"))
		draw_rect(Rect2(gate_x-8,100,168,16),Color("33444c"))
	if not opened:
		for bar in 6:
			draw_rect(Rect2(gate_x+bar*24,130,8,215),ink.darkened(0.65))
		label_at("内侧门闩",Vector2(gate_x+10,120),16)
	else:
		label_at("已连通",Vector2(gate_x+20,140),16,ink)
	if game.chapter == 1:
		var cabinet_x := 340.0 if game.flags.get("cabinet",false) else 455.0
		draw_rect(Rect2(cabinet_x-40,238,80,106),Color("28435b") if cat_view else Color("645142"))
		for y in [250,280,310]: draw_rect(Rect2(cabinet_x-30,y,60,2),ink.darkened(0.4))
		if cat_view:
			draw_texture_rect_region(CAT,Rect2((1055 if not opened else 1860)-23,305,46,39),CAT_FRAMES[0],Color(0.85,0.9,1))
		else:
			draw_circle(Vector2(1190,275),22,Color("806b48"))
			draw_line(Vector2(1190,275),Vector2(1214,253),Color("f6cf83"),5)
	var lit: bool = game.flags.get("lamp",false) or (game.chapter == 2)
	var lamp_x := 1810.0 if game.chapter == 1 else 1940.0
	draw_line(Vector2(lamp_x,260),Vector2(lamp_x,344),ink.darkened(0.3),5)
	draw_rect(Rect2(lamp_x-25,250,50,12),Color("c3eaff") if lit else Color("334650"))
	if lit:
		draw_colored_polygon(PackedVector2Array([Vector2(lamp_x-20,262),Vector2(lamp_x+20,262),Vector2(lamp_x+125,345),Vector2(lamp_x-125,345)]),Color(0.6,0.85,1,0.12))
	if game.chapter == 2:
		for i in 12:
			var px := 430+i*51
			if cat_view:
				draw_circle(Vector2(px,338-(i%2)*5),3,ink)
				draw_circle(Vector2(px-3,333-(i%2)*5),1.5,ink)
			else:
				draw_rect(Rect2(px,335-(i%2)*5,12,5),Color(0.8,0.9,1,0.6))
		if cat_view:
			var glove_x := 1980.0 if game.flags.get("glove",false) else 2180.0
			draw_rect(Rect2(glove_x,334,22,10),Color("d3e6ee"))
			for finger in 4: draw_rect(Rect2(glove_x+finger*5,326,3,9),Color("d3e6ee"))
	else:
		draw_rect(Rect2(2170,230,45,115),Color("213b47"))
		draw_rect(Rect2(2175,240,35,38),ink.darkened(0.4))
	markers()
	actor()
	draw_set_transform(Vector2.ZERO)
	if cat_view and not game.flags.get("mirror",false):
		draw_rect(Rect2(0,0,1600,450),Color(0.01,0.04,0.09,0.67))
		label_at("另一侧尚未接通",Vector2(665,230),26,Color("6c93a8"))

func markers() -> void:
	for target: Dictionary in game.targets():
		if bool(target.done) or (int(target.role)==1) != cat_view: continue
		var x := float(target.x)
		var pulse := 0.65+0.25*sin(game.clock*3)
		draw_circle(Vector2(x,194),5,Color(ink,pulse))
		draw_line(Vector2(x,205),Vector2(x,225),Color(ink,0.3),1)
		var width: float = game.font.get_string_size(str(target.label),HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		draw_rect(Rect2(x-width/2-9,160,width+18,29),Color(0.025,0.06,0.09,0.83))
		label_at(str(target.label),Vector2(x-width/2,182),17,ink)

func actor() -> void:
	var xx: float = game.cat_x if cat_view else game.human_x
	var moving: bool = game.cat_moving if cat_view else game.human_moving
	var facing: int = game.cat_facing if cat_view else game.human_facing
	var height: float = game.jump_height if cat_view else 0.0
	draw_set_transform(Vector2(xx-game.camera_x,345-height),0,Vector2(facing,1))
	draw_ellipse_shadow(54 if cat_view else 58)
	if cat_view:
		var frame := int(game.clock*10)%8 if moving else 0
		var region: Rect2 = CAT_FRAMES[frame]
		var h := 66.0
		var w := region.size.x/region.size.y*h
		draw_texture_rect_region(CAT,Rect2(-w/2,-h,w,h),region)
	else:
		var frame := int(game.clock*10)%8 if moving else 0
		var region: Rect2 = HUMAN_FRAMES[frame]
		var h: float = 145.0 + (sin(game.clock*3)*1.3 if not moving else 0)
		var w: float = region.size.x/region.size.y*h
		draw_texture_rect_region(HUMAN,Rect2(-w/2,-h,w,h),region)
	draw_set_transform(Vector2(-game.camera_x,0))
	if game.role == (1 if cat_view else 0) and game.mode in ["play","dialogue"]:
		draw_line(Vector2(xx-12,365),Vector2(xx+12,365),ink,3)

func draw_ellipse_shadow(width: float) -> void:
	draw_set_transform_matrix(transform_for_shadow(width))
	draw_circle(Vector2.ZERO,1,Color(0,0,0,0.3))
	# Restore the actor transform after flattening the shadow.
	var xx: float = game.cat_x if cat_view else game.human_x
	var face: int = game.cat_facing if cat_view else game.human_facing
	var hh: float = game.jump_height if cat_view else 0
	draw_set_transform(Vector2(xx-game.camera_x,345-hh),0,Vector2(face,1))

func transform_for_shadow(width: float) -> Transform2D:
	var xx: float = game.cat_x if cat_view else game.human_x
	return Transform2D(Vector2(width/2,0),Vector2(0,4),Vector2(xx-game.camera_x,346))

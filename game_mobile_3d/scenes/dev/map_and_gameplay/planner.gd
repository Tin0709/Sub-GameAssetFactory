extends Control
## Design study only. Map coordinates are in metres on the Godot XZ plane.
const LEVELS := ["Rừng thông", "Thảo nguyên", "Thị trấn"]
const RIDGE := 24.0
const CLEARING := 16.0
const ORIGIN := Vector2(439, 389)
const SCALE := 3.54
# MechanicLab Camera3D at (12, 15, 16), KEEP_HEIGHT 14.5, 16:9.
const VIEW := Vector2(14.5 * 16 / 9, 14.5 * 25 / 15)
const FOREST := [Vector2(-40,-26), Vector2(2,-29), Vector2(47,-16),
	Vector2(35,19), Vector2(-6,30), Vector2(-39,15)]
const PAPER := Color("e5eeda")
const MINT := Color("b8df88")
const MUTED := Color("a1b9b1")
const GOLD := Color("ffd68a")
const NIGHT := Color("101f24")
@onready var board: Control = $Board
var level := 0
var focus := Vector2.ZERO
var tabs: Array[Button] = []
var layers: Array[Button] = []
var overlay := Control.new()
var dragging := false

func _ready() -> void:
	_survey()
	DisplayServer.window_set_title("Map and Gameplay")
	Engine.max_fps = 60
	board.draw.connect(_draw_board)
	overlay.size = board.size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_view)
	board.add_child(overlay)
	for i in LEVELS.size():
		var b := _button("0%d    %s" % [i+1, LEVELS[i]], Rect2(714+178*i, 22, 168, 40))
		b.pressed.connect(_select.bind(i))
		tabs.append(b)
	for i in 3:
		var b := _button(["Rừng", "Đường", "Camera"][i], Rect2(898+116*i, 586, 108, 37))
		b.button_pressed = true
		b.toggled.connect(_toggle.bind(i))
		layers.append(b)
	resized.connect(_fit)
	_fit()
	_select(0)

func _fit() -> void:
	var ratio := minf(size.x / 1280, size.y / 720)
	board.scale = Vector2.ONE * ratio
	board.position = (size - board.size * ratio) / 2

func _button(title: String, box: Rect2) -> Button:
	var b := Button.new()
	b.text = title
	b.position = box.position
	b.size = box.size
	b.toggle_mode = true
	b.add_theme_font_size_override("font_size", 15)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.bg_color = MINT if "pressed" in state else Color("355054") if state == "hover" else Color("23383e")
		if state == "focus":
			style.draw_center = false
			style.set_border_width_all(1)
			style.border_color = GOLD
		b.add_theme_stylebox_override(state, style)
		b.add_theme_color_override("font_"+state+"_color", NIGHT if "pressed" in state else PAPER)
	board.add_child(b)
	return b

func _select(i: int) -> void:
	level = i
	dragging = false
	for j in tabs.size():
		tabs[j].set_pressed_no_signal(j == i)
	for b in layers:
		b.visible = i == 0
	board.queue_redraw()
	overlay.queue_redraw()

func _toggle(on: bool, i: int) -> void:
	if i == 2 and not on:
		dragging = false
	board.queue_redraw()
	overlay.queue_redraw()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo():
		if e.keycode >= KEY_1 and e.keycode <= KEY_3:
			_select(e.keycode-KEY_1)
		elif e.keycode == KEY_R:
			focus = Vector2.ZERO
			overlay.queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if level != 0 or not layers[2].button_pressed:
		return
	if not (e is InputEventMouseButton or e is InputEventMouseMotion):
		return
	var point: Vector2 = (board.get_transform().affine_inverse() * e.position - ORIGIN) / SCALE
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		dragging = e.pressed and Geometry2D.is_point_in_polygon(point,boundary)
	if e is InputEventMouseMotion and not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		dragging = false
	if dragging:
		focus = point if Geometry2D.is_point_in_polygon(point,boundary) else _closest(point)
		overlay.queue_redraw()

func _draw_view() -> void:
	if level or not layers[2].button_pressed:
		return
	var pts := PackedVector2Array()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		pts.append(ORIGIN + (focus + (VIEW * corner * .5).rotated(-atan2(12,16))) * SCALE)
	overlay.draw_colored_polygon(pts, Color(1,.97,.73,.14))
	pts.append(pts[0])
	overlay.draw_polyline(pts, Color("203834"), 4, true)
	overlay.draw_polyline(pts, Color("fff8cf"), 2, true)
	overlay.draw_circle(ORIGIN + focus*SCALE, 3, Color("fff8cf"))

func _text(x: float,y: float,t: String,px: int,c:=PAPER,bold:=false) -> void:
	board.draw_string(ThemeDB.fallback_font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
	if bold:
		board.draw_string(ThemeDB.fallback_font,Vector2(x+.75,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func _poly(points: Array, color: Color) -> void:
	board.draw_colored_polygon(PackedVector2Array(points),color)

func _draw_board() -> void:
	board.draw_rect(Rect2(-2000,-2000,5280,4720),NIGHT)
	_text(35,41,"Map and Gameplay",27,PAPER,true)
	_text(36,65,"BẢN THẢO ĐỊA HÌNH     /     01 – 03",13,MINT)
	board.draw_rect(Rect2(30,86,820,606),Color("1a3033"))
	board.draw_rect(Rect2(872,86,378,606),Color("192d32"))
	if level != 0:
		_future()
		return
	_map()
	_panel()

func _panel() -> void:
	_text(898,124,"MÀN 01    /    BẢN QUY HOẠCH",14,MINT)
	_text(896,169,"Rừng thông",34,PAPER,true)
	_text(898,201,"Mặt sân phẳng, rộng để vừa chạy vừa bắn.",15)
	_text(898,225,"Sáu cụm thông chia hướng truy đuổi.",15)
	_text(898,249,"Men theo chân núi hoặc cắt qua tâm.",15)
	board.draw_line(Vector2(898,272),Vector2(1228,272),Color("365055"))
	_text(898,308,"160 × 120 m",22,GOLD,true)
	_text(1085,308,"208 × 168 m",22,PAPER,true)
	_text(898,331,"Khung sân phẳng",14,MUTED)
	_text(1085,331,"Tính cả núi",14,MUTED)
	_text(898,375,"MẶT CẮT MINH HỌA  ·  TỪ TÂM RA RÌA",14,MINT)
	_poly([Vector2(900,451),Vector2(1010,451),Vector2(1062,444),Vector2(1112,419),Vector2(1160,411),Vector2(1201,385),Vector2(1225,400),Vector2(1225,459),Vector2(900,459)],Color("48665b"))
	board.draw_line(Vector2(900,450),Vector2(1010,450),GOLD,3)
	board.draw_dashed_line(Vector2(1010,408),Vector2(1010,466),PAPER,1.5,4)
	_text(900,437,"Y = 0",15,GOLD)
	_text(1085,402,"+18 m",15)
	_text(900,483,"Lòng chảo",14,MUTED)
	_text(1033,483,"Sườn núi rộng 24 m",14,MUTED)
	_text(898,521,"Camera MechanicLab  ·  16:9",15)
	_text(898,544,"Khoảng 25,8 × 24,2 m trên mặt đất.",15)
	_text(898,570,"LỚP HIỂN THỊ",13,MINT)
	_text(898,658,"Kéo khung nhìn    ·    R  Về tâm",15,MUTED)

# Metres on the XZ plane, from the western shelf around the north ridge.
const FOOT := [
	Vector2(-80,-11),Vector2(-74,-23),Vector2(-60,-36),Vector2(-51,-41),
	Vector2(-35,-53),Vector2(-23,-52),Vector2(-8,-55),Vector2(5,-59),
	Vector2(23,-60),Vector2(31,-51),Vector2(35,-32),Vector2(48,-32),
	Vector2(64,-36),Vector2(77,-24),Vector2(80,-8),Vector2(77,5),
	Vector2(65,16),Vector2(64,30),Vector2(60,40),Vector2(48,48),
	Vector2(33,52),Vector2(11,53),Vector2(0,60),Vector2(-13,58),
	Vector2(-29,43),Vector2(-38,41),Vector2(-58,51),Vector2(-72,36),
	Vector2(-69,21),Vector2(-62,12),Vector2(-77,1)]
var boundary := PackedVector2Array()
var contours: Array[PackedVector2Array] = []

func _smooth(points: Array, loop: bool) -> PackedVector2Array:
	var line := PackedVector2Array()
	var n := points.size()
	for i in (n if loop else n-1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i+1)%n]
		var before: Vector2 = points[(i+n-1)%n] if loop or i>0 else a
		var after: Vector2 = points[(i+2)%n] if loop or i+2<n else b
		for step in 6:
			line.append(a.cubic_interpolate(b,before,after,step/6.))
	if not loop:
		line.append(points[-1])
	return line

func _project(path: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in path:
		result.append(ORIGIN+p*SCALE)
	return result

func _survey() -> void:
	boundary = _smooth(FOOT,true)
	for i in 7:
		var d := RIDGE*(1.-i/6.)
		var outline := boundary
		if i < 6:
			outline = Geometry2D.offset_polygon(boundary,d,Geometry2D.JOIN_ROUND)[0]
		var projected := _project(outline)
		projected.append(projected[0])
		contours.append(projected)

func _closest(p: Vector2) -> Vector2:
	var best := boundary[0]
	for i in boundary.size():
		var q := Geometry2D.get_closest_point_to_segment(p,boundary[i-1],boundary[i])
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best

func _trails() -> Array[PackedVector2Array]:
	# Offset loops are movement possibilities. Only these worn paths are marked.
	var paths: Array[PackedVector2Array] = []
	for points in [
		[Vector2(-54,-27),Vector2(-63,-16),Vector2(-60,-10),Vector2(-52,-7),Vector2(-31,-10),Vector2(-18,-5),Vector2.ZERO,
			Vector2(19,3),Vector2(36,0),Vector2(50,4),Vector2(62,-1),Vector2(68,-12),Vector2(60,-24)],
		[Vector2(-52,-7),Vector2(-57,12),Vector2(-58,27),Vector2(-49,34),Vector2(-33,31),
			Vector2(-20,18),Vector2.ZERO,Vector2(16,-13),Vector2(24,-29),Vector2(20,-43),Vector2(10,-46),Vector2(2,-44)],
		[Vector2(-18,-5),Vector2(-24,-22),Vector2(-17,-35),Vector2(-5,-42),Vector2(2,-44)],
		[Vector2(19,3),Vector2(15,17),Vector2(24,30),Vector2(43,39),Vector2(54,29),Vector2(50,4)],
		[Vector2(15,17),Vector2(9,34),Vector2(-2,47),Vector2(-20,39),Vector2(-33,31)]
	]:
		paths.append(_project(_smooth(points,false)))
	return paths

func _pine(p: Vector2, r: float, light: float) -> void:
	board.draw_circle(p+Vector2(-.25,.35)*r,r*.63,Color("192e2e88"))
	for j in 3:
		var base := p-Vector2.UP*r*(.32-.33*j)
		var extent := (.69-.14*j)*r
		var top := base+Vector2.UP*r*.91
		var tone := Color("225346").lerp(Color("7da959"),light*.65+.13*j)
		_poly([top,base+Vector2.LEFT*extent,base+Vector2(0,.18*r)],tone.darkened(.33))
		_poly([top,base+Vector2(0,.18*r),base+Vector2.RIGHT*extent],tone)

func _map() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 427
	var tones := ["607075","647f7b","608275","568069","47785b","407454","709454"]
	for i in tones.size():
		board.draw_colored_polygon(contours[i], Color(tones[i]))
	# Irregular faceted peaks outside the flat arena. Higher ground sits behind the trees.
	var summits: Array[Vector2] = []
	var trees: Array[Vector2] = []
	for i in 5400:
		var p := Vector2(rng.randf_range(-100,100),rng.randf_range(-78,79))
		var d := -1. if Geometry2D.is_point_in_polygon(p,boundary) else _closest(p).distance_to(p)
		if d>11 and d<20 and rng.randf()<.4:
			summits.append(p)
		elif d>=1 and d<12:
			trees.append(p)
		elif d<0:
			var color := Color("cbda7c14") if rng.randf()<.5 else Color("265f3d14")
			board.draw_circle(ORIGIN+p*SCALE,rng.randf_range(1,10),color)
	summits.sort_custom(func(a,b):return a.y<b.y)
	for peak in summits:
		var p := ORIGIN+peak*SCALE
		var r := rng.randf_range(11,28)
		var tip := p+Vector2(.12,-.97)*r
		var root := p+Vector2(-.15,.39)*r
		_poly([p+Vector2(-1,.22)*r,tip,root],Color("374f54"))
		_poly([tip,p+Vector2(1,.12)*r,root],Color("849591"))
		if r>21:
			_poly([tip,p+Vector2(-.31,-.50)*r,p+Vector2(.03,-.61)*r,p+Vector2(.45,-.56)*r],Color("ced5bd"))
	if layers[0].button_pressed:
		for j in FOREST.size():
			var center: Vector2 = FOREST[j]
			for i in 22+j*2:
				var a := rng.randf()*TAU
				var offset := Vector2.from_angle(a)*sqrt(rng.randf())*Vector2(14-j%4,6+j%4)
				var tree := center+offset.rotated(j*.73)
				board.draw_circle(ORIGIN+tree*SCALE,10,Color("35664288"))
				trees.append(tree)
		trees.sort_custom(func(a,b):return a.y<b.y)
		for t in trees:
			_pine(ORIGIN+t*SCALE,rng.randf_range(8,15),rng.randf())
	board.draw_polyline(contours.back(),Color("f6db96"),2,true)
	if layers[1].button_pressed:
		var roads := _trails()
		for road in roads:
			board.draw_polyline(road,Color("cfa85e99"),8,true)
		for road in roads:
			board.draw_polyline(road,Color("efd99c99"),4,true)
	board.draw_circle(ORIGIN,CLEARING*SCALE,Color("9fb85f99"))
	board.draw_arc(ORIGIN,CLEARING*SCALE,0,TAU,64,Color("e1dd8c"),1.8,true)
	board.draw_circle(ORIGIN,10,NIGHT)
	board.draw_circle(ORIGIN,6,GOLD)
	# Scale bar and north indicator are independent of the layer controls.
	board.draw_rect(Rect2(47,100,43,65),NIGHT)
	_text(62,121,"B",16,PAPER,true)
	_poly([Vector2(68,126),Vector2(59,153),Vector2(68,148),Vector2(77,153)],PAPER)
	board.draw_rect(Rect2(44,641,166,38),NIGHT)
	board.draw_line(Vector2(58,660),Vector2(58+20*SCALE,660),PAPER,3)
	for x in [58,58+20*SCALE]:
		board.draw_line(Vector2(x,654),Vector2(x,666),PAPER,2)
	_text(144,666,"20 m",15)
	board.draw_rect(Rect2(598,641,237,38),NIGHT)
	board.draw_circle(Vector2(617,660),5,GOLD)
	_text(630,666,"Điểm xuất phát    ·    Ø 32 m",14)

func _future() -> void:
	var grass := level == 1
	_text(898,125,"MÀN 0%d    /    Ý TƯỞNG" % (level+1),14,MINT)
	_text(896,169,LEVELS[level],32,PAPER,true)
	_text(898,217,"Không gian mở, tầm bắn xa." if grass else "Phố nhỏ, nhà có thể đi vào.",16)
	_text(898,247,"Đổi hướng khi bị áp sát từ hai bên." if grass else "Đi xuyên nhà để cắt đuôi zombie.",16)
	_text(898,277,"Dùng các cụm đá làm mốc định hướng." if grass else "Chưa cần hệ thống nhặt đồ.",16)
	_text(898,644,"Chọn màn 01 để xem bản quy hoạch.",15,MUTED)
	_text(73,147,"PHÁC THẢO CHỦ ĐỀ    /    CHƯA CHỐT ĐỊA HÌNH",14,MUTED)
	var color := Color("dfbb6a") if grass else Color("e09369")
	board.draw_circle(ORIGIN,187,Color("223e40"))
	board.draw_circle(ORIGIN,116,color)
	if grass:
		for j in 3:
			var ridge := PackedVector2Array([Vector2(215,574)])
			for x in range(215,665,4):
				ridge.append(Vector2(x,399+j*44+sin(x*.011+j*2)*33))
			ridge.append(Vector2(664,574))
			board.draw_colored_polygon(ridge,Color("90ae66").darkened(j*.28))
		for i in 43:
			var p := Vector2(270+i*8,533+sin(i*23.)*27)
			board.draw_line(p,p+Vector2(6,-21),GOLD,2,true)
	else:
		for i in 5:
			var p := Vector2(228+85*i,441+(i%3)*23)
			var ink := Color("325259").darkened(i*.11)
			board.draw_rect(Rect2(p,Vector2(82,574-p.y)),ink)
			_poly([p,p+Vector2(41,-41),p+Vector2(82,0)],ink)
			for j in 3:
				board.draw_rect(Rect2(p+Vector2(11+j*23,18),Vector2(12,25)),GOLD)

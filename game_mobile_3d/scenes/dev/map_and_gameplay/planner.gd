extends Control
const Layout = preload("layout.gd")
const Town=preload("hollow_layout.gd")
var include_town:=false
const RIDGE := Layout.RIDGE
const CLEARING := Layout.CLEARING
var origin := Vector2(276,389)
var factor := 1.96
var here := Vector2.ZERO
# MechanicLab Camera3D at (12, 15, 16), KEEP_HEIGHT 14.5, 16:9.
const VIEW := Vector2(14.5 * 16 / 9, 14.5 * 25 / 15)
const FOREST := Layout.FOREST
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
	board.draw.connect(_draw_board)
	overlay.size = board.size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_view)
	board.add_child(overlay)
	var levels:=["Toàn vùng", "Thảo nguyên", "Pine Hollow"] if include_town else ["Rừng thông","Thảo nguyên"]
	for i in levels.size():
		var b := _button("0%d    %s" % [i+1, levels[i]], Rect2(1248-178*(levels.size()-i), 22, 168, 40))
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
	if i<0 or i>=tabs.size():return
	level = i
	factor=4.65 if i==2 else 1.96
	origin=Vector2(440,389)-Vector2(175 if i==2 else 84,0)*factor
	if not include_town:
		factor=3.24
		origin=Vector2(440,389)
	dragging = false
	for j in tabs.size():
		tabs[j].set_pressed_no_signal(j == i)
	for b in layers:
		b.visible = i != 1
	board.queue_redraw()
	overlay.queue_redraw()

func _toggle(on: bool, i: int) -> void:
	if i == 2 and not on:
		dragging = false
	board.queue_redraw()
	overlay.queue_redraw()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo():
		if e.keycode >= KEY_1 and e.keycode < KEY_1+tabs.size():
			_select(e.keycode-KEY_1)
		elif e.keycode == KEY_R:
			focus = here
			overlay.queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if level == 1 or not layers[2].button_pressed:
		return
	if not (e is InputEventMouseButton or e is InputEventMouseMotion):
		return
	var point: Vector2 = (board.get_transform().affine_inverse() * e.position - origin) / factor
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		dragging = e.pressed and Geometry2D.is_point_in_polygon(point,boundary)
	if e is InputEventMouseMotion and not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		dragging = false
	if dragging:
		focus = point if Geometry2D.is_point_in_polygon(point,boundary) else _closest(point)
		overlay.queue_redraw()

func _draw_view() -> void:
	if level==1 or (level==2 and focus.x<100.) or not layers[2].button_pressed:
		return
	var pts := PackedVector2Array()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		pts.append(origin + (focus + (VIEW * corner * .5).rotated(-atan2(12,16))) * factor)
	overlay.draw_colored_polygon(pts, Color(1,.97,.73,.14))
	pts.append(pts[0])
	overlay.draw_polyline(pts, Color("203834"), 4, true)
	overlay.draw_polyline(pts, Color("fff8cf"), 2, true)
	overlay.draw_circle(origin + focus*factor, 3, Color("fff8cf"))

func _text(x: float,y: float,t: String,px: int,c:=PAPER,bold:=false) -> void:
	board.draw_string(ThemeDB.fallback_font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
	if bold:
		board.draw_string(ThemeDB.fallback_font,Vector2(x+.75,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func _poly(points: Array, color: Color) -> void:
	board.draw_colored_polygon(PackedVector2Array(points),color)

func _draw_board() -> void:
	board.draw_rect(Rect2(-2000,-2000,5280,4720),NIGHT)
	_text(35,41,"Map and Gameplay",27,PAPER,true)
	_text(36,65,"TAB    /    TRỞ LẠI GAME",13,MINT)
	board.draw_rect(Rect2(30,86,820,606),Color("1a3033"))
	board.draw_rect(Rect2(872,86,378,606),Color("192d32"))
	if level == 1:
		_future()
		return
	_map()
	_panel()

func _panel() -> void:
	_text(898,124,"MAP AND GAMEPLAY    /    01",14,MINT)
	_text(898,570,"LỚP HIỂN THỊ",13,MINT)
	_text(898,658,"Kéo khung nhìn    ·    R  Về nhân vật",15,MUTED)
	if not include_town:
		_text(896,168,"Rừng thông",30,PAPER,true)
		_text(898,206,"Sáu cụm thông bao quanh bãi trống.",16)
		_text(898,236,"Các lối mòn nối nhau dưới chân núi.",16)
		board.draw_line(Vector2(898,263),Vector2(1228,263),Color("365055"))
		_text(898,302,"ĐỊNH HƯỚNG",14,GOLD)
		_text(898,339,"Chấm vàng     Điểm xuất phát",16)
		_text(898,372,"Chấm xanh    Vị trí hiện tại",16)
		_text(898,405,"Khung trắng   Tầm nhìn camera",16)
		_text(898,480,"B    Toàn cảnh     ·     G    Bật / tắt cây cỏ",15)
		_text(898,512,"Shift + R    Về điểm xuất phát",15)
		return
	_text(896,168,"Pine Hollow" if level==2 else "Rừng thông và thị trấn",27,PAPER,true)
	_text(898,206,"P   Đến trạm xăng     ·     Shift + R   Về rừng",15)
	_text(898,236,"B   Nhìn toàn cảnh    ·    G   Hiện / ẩn cây",15)
	board.draw_line(Vector2(898,263),Vector2(1228,263),Color("365055"))
	_text(898,296,"ĐỊA ĐIỂM",14,GOLD)
	for i in MARKS.size():
		_text(898,328+28*i,str(i+1)+"     "+MARKS[i][0],15)
	_text(898,539,"Nhà dân nằm hai bên đường phía đông.",14,MUTED)

const MARKS:=[["Siêu thị",0],["Trạm xăng",1],["Gara",2],["Nhà thờ",3],["Motel",4],["Quán ăn",5],["Cửa hàng vật tư và bưu điện",6]]
var boundary:=PackedVector2Array()
var woods:=PackedVector2Array()
var village:=PackedVector2Array()

func _survey()->void:
	woods=Layout.perimeter()
	if not include_town:
		boundary=woods
		return
	village=Layout._smooth(Town.RIM,true)
	boundary=Geometry2D.convex_hull(woods+village)

func _closest(p:Vector2)->Vector2:
	var nearest:=boundary[0]
	for i in boundary.size():
		var q:=Geometry2D.get_closest_point_to_segment(p,boundary[i-1],boundary[i])
		if q.distance_squared_to(p)<nearest.distance_squared_to(p):nearest=q
	return nearest

func _project(points:PackedVector2Array)->PackedVector2Array:
	var pts:=PackedVector2Array()
	for p in points:pts.append(origin+p*factor)
	return pts

func _map()->void:
	var grass:=Color("668659")
	var ridge:=Color("49645d")
	var zoomed:=level==2
	if not zoomed:
		for shape in ([woods,village] if include_town else [woods]):
			for k in [23.,14.,7.]:
				board.draw_colored_polygon(_project(Geometry2D.offset_polygon(shape,k)[0]),ridge.lightened(k*.008))
		board.draw_colored_polygon(_project(woods),grass)
		for road in ([Town.HIGHWAY,Town.TRAIL] if include_town else []):
			board.draw_polyline(_project(PackedVector2Array(road.slice(0,5))),grass,(15. if road==Town.HIGHWAY else 9.)*factor,true)
		if layers[0].button_pressed:
			for pos:Vector2 in FOREST:
				board.draw_circle(origin+factor*pos,12.*factor,Color("285540"))
		if layers[1].button_pressed:
			for trail in Layout.trails():board.draw_polyline(_project(trail),Color("e5bd83"),3.,true)
	else:
		board.draw_rect(Rect2(30,86,820,606),ridge)
	if include_town:_draw_town(zoomed)
	if not zoomed:
		_text(48,131,"RỪNG THÔNG",16,MINT,true)
		if include_town:_text(583,131,"PINE HOLLOW",16,MINT,true)
		board.draw_circle(origin,6,GOLD)
	if not zoomed or here.x>95.:
		board.draw_circle(origin+here*factor,7,Color("39e7e3"))
		board.draw_circle(origin+here*factor,3,NIGHT)
	board.draw_line(Vector2(54,661),Vector2(54+20*factor,661),PAPER,3)
	_text(62+20*factor,666,"20 m",14)
	_text(600,666,"Chấm xanh    ·    Vị trí nhân vật",14)

func _draw_town(zoomed:bool)->void:
	var grass:=Color("668659")
	board.draw_colored_polygon(_project(village),grass)
	if layers[0].button_pressed:
		for t:Vector2 in Town.TREES:board.draw_circle(origin+t*factor,2.7*factor,Color("285540"))
	if layers[1].button_pressed:
		for yard:Rect2 in Town.YARDS:board.draw_rect(Rect2(origin+yard.position*factor,yard.size*factor),Color("9eaa93"))
		for i in Town.ROADS.size():
			var pts:=_project(PackedVector2Array(Town.ROADS[i]))
			if zoomed:
				for j in pts.size():pts[j].x=maxf(32.,pts[j].x)
			board.draw_polyline(pts,Color("404f50"),Town.WIDTHS[i]*factor,true)
			board.draw_polyline(pts,GOLD if i==0 else PAPER,1.65,true)
	for lot in Town.LOTS:
		var box:Rect2=lot[1]
		board.draw_rect(Rect2(origin+box.position*factor,box.size*factor),Color(lot[4]))
	for i in MARKS.size():
		var r:Rect2=Town.LOTS[MARKS[i][1]][1]
		var p:=origin+r.get_center()*factor
		board.draw_circle(p,11,NIGHT)
		_text(p.x-4,p.y+5,str(i+1),14,GOLD,true)
func _future()->void:
	_text(898,135,"Thảo nguyên",29,MINT,true)
	_text(898,176,"Ý tưởng cho bản đồ tiếp theo",16)
	_text(898,210,"Không gian mở, tầm bắn xa.",16)
	_text(898,240,"Dùng cụm đá làm mốc định hướng.",16)
	_text(73,147,"PHÁC THẢO CHỦ ĐỀ",14,MUTED)
	board.draw_circle(Vector2(440,389),180,Color("dfbb6a"))
	for j in 3:
		var ridge:=PackedVector2Array([Vector2(215,574)])
		for x in range(215,665,4):ridge.append(Vector2(x,399+j*44+sin(x*.011+j*2)*33))
		ridge.append(Vector2(664,574))
		board.draw_colored_polygon(ridge,Color("90ae66").darkened(j*.28))

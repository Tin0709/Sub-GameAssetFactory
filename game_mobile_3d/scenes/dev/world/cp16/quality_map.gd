extends Control
## Read-only survey viewer. A photograph records coverage, never a rating.
## Column 01 is west, row A is north. Indexing is independent of file order.
const DATA := "res://scenes/dev/world/cp16/quality_cells.json"
const COLS := 24
const ROWS := 18
const TOTAL := COLS*ROWS
const STEP := 50
const NW := Vector2(-600,-450)
const SHEET := Vector2(932,520)
const ORIGIN := Vector2(28,24)
const UNIT := 22
const PALE := Color("edf5ef")
const MUTED := Color("b0c7c1")
const MINT := Color("99edc9")
const INK := Color("102322")
const PALETTE := {
	"green":["Đạt tiêu chí nội bộ",Color("69c28c"),"Đạt tiêu chí nội bộ."],
	"yellow":["Cần chỉnh chi tiết",Color("edcf62"),"Tương đối tốt, còn chi tiết cần cải thiện."],
	"orange":["Vấn đề nghệ thuật đáng kể",Color("ef9449"),"Có vấn đề nghệ thuật đáng kể."],
	"red":["Kém hoặc lỗi nghiêm trọng",Color("ed746d"),"Chất lượng thấp hoặc có lỗi nghiêm trọng."],
	"gray":["Chưa kiểm tra",Color("526766"),"Chưa kiểm tra."],
	"blue":["Cảnh quan xa hoặc đặc thù",Color("7aaef9"),"Vùng cảnh quan xa hoặc đặc thù."]
}

var _world
var _sheet: Panel
var _grid: Control
var _jade_label: Label
var _progress: Label
var _counts: Dictionary = {}
var _code: Label
var _state: Label
var _position: Label
var _note: RichTextLabel
var _photo: Button
var _pair: Button
var _pair_mode:=0
var _preview: Panel
var _picture: TextureRect
var _caption: Label
var _switch: Button
var _flight: Button
var _above:=false
var _early:=false
var _cells: Array[Dictionary] = []
var _selected := -1
var _jade := -1
var _hover := -1
var _photos := ""

func setup(review) -> void:
	_world=review.w
	_photos=preload("terrain_proof.gd").archive_dir()
	name="VisualQualityMap"
	mouse_force_pass_scroll_events=false
	hide()
	_world.get_node("Interface").add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim:=ColorRect.new()
	dim.color=Color("06151995")
	add_child(dim)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_sheet=Panel.new()
	_sheet.add_theme_stylebox_override("panel",_skin(INK,13))
	add_child(_sheet)
	_sheet.size=SHEET
	_label(_sheet,Rect2(22,8,278,40),"Bản đồ chất lượng",22)
	_progress=_label(_sheet,Rect2(300,8,502,40),"",15,MINT)
	_button(_sheet,Rect2(834,11,78,34),"Đóng",hide)
	_line(Rect2(20,55,892,1))
	_line(Rect2(589,71,1,429))
	_grid=Control.new()
	_sheet.add_child(_grid)
	_grid.position=Vector2(14,59)
	_grid.size=ORIGIN+Vector2(COLS,ROWS)*UNIT
	_grid.draw.connect(_draw_grid)
	_grid.gui_input.connect(_grid_input)
	_grid.mouse_exited.connect(_point.bind(-1))
	_label(_sheet,Rect2(42,480,170,32),"Bắc    ·    50 m × 50 m",14,MUTED)
	_label(_sheet,Rect2(251,480,138,32),"Đã chụp ảnh",14,PALE)
	_jade_label=_label(_sheet,Rect2(423,480,157,32),"",14,MINT)
	_sheet.draw.connect(_markers)
	_code=_label(_sheet,Rect2(610,67,74,36),"",24,MINT)
	_state=_label(_sheet,Rect2(686,67,226,36),"",16)
	_state.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_position=_label(_sheet,Rect2(610,103,302,24),"",14,MUTED)
	_note=RichTextLabel.new()
	_sheet.add_child(_note)
	_note.position=Vector2(610,139)
	_note.size=Vector2(302,85)
	_note.add_theme_font_size_override("normal_font_size",15)
	_note.add_theme_color_override("default_color",PALE)
	_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_button(_sheet,Rect2(610,236,148,38),"Đến ô này",_travel,true)
	_photo=_button(_sheet,Rect2(766,236,146,38),"Xem ảnh",_open_photo)
	_line(Rect2(610,291,302,1))
	_label(_sheet,Rect2(610,300,224,26),"Chú giải",16,MINT)
	_label(_sheet,Rect2(828,300,84,26),"Số ô",14,MUTED).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var y:=330
	for key in PALETTE:
		_line(Rect2(611,y+7,14,14),PALETTE[key][1])
		_label(_sheet,Rect2(636,y,227,28),PALETTE[key][0],14)
		var count:=_label(_sheet,Rect2(864,y,48,28),"",14,MUTED)
		count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		_counts[key]=count
		y+=28
	_preview=Panel.new()
	_preview.add_theme_stylebox_override("panel",_skin(INK,13))
	_sheet.add_child(_preview)
	_preview.size=SHEET
	_caption=_label(_preview,Rect2(22,8,422,40),"",17,MINT)
	_pair=_button(_preview,Rect2(316,11,128,34),"Thử 341",_compare)
	_pair.tooltip_text="Đổi qua lại giữa hai ảnh Mobile cùng vị trí, bờ mỏ. Không đổi điểm của ô."
	_flight=_button(_preview,Rect2(454,11,146,34),"Trên cao",_swap_flight)
	_switch=_button(_preview,Rect2(610,11,146,34),"Ảnh trước",_swap_photo)
	_button(_preview,Rect2(766,11,146,34),"Về bản đồ",_close_photo)
	_picture=TextureRect.new()
	_picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.add_child(_picture)
	_picture.position=Vector2(16,52)
	_picture.size=Vector2(900,452)
	_close_photo()
	resized.connect(_fit)
	visibility_changed.connect(_visibility)
	set_process(false)
	_fit()

func toggle() -> void:
	visible=not visible

func _visibility() -> void:
	set_process(is_visible_in_tree())
	if not is_visible_in_tree():
		_close_photo()
		return
	move_to_front()
	_fit()
	var doc=JSON.parse_string(FileAccess.get_file_as_string(DATA)) if FileAccess.file_exists(DATA) else null
	_load_cells(doc)
	_track_jade()
	_select(maxi(_jade,0))
	_point(-1)

func _fit() -> void:
	var factor:=minf(1.5,minf((size.x-16.)/SHEET.x,(size.y-16.)/SHEET.y))
	_sheet.scale=Vector2.ONE*maxf(.1,floorf(factor*UNIT)/UNIT)
	_sheet.position=((size-SHEET*_sheet.scale)*.5).round()

func _skin(fill: Color,radius: int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=fill
	style.set_corner_radius_all(radius)
	return style

func _line(box: Rect2, color:=Color("334b46")) -> void:
	var line:=ColorRect.new()
	line.color=color
	_sheet.add_child(line)
	line.position=box.position
	line.size=box.size

func _label(parent: Control,box: Rect2,title: String,px: int,color:=PALE) -> Label:
	var label:=Label.new()
	parent.add_child(label)
	label.position=box.position
	label.size=box.size
	label.text=title
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return label

func _button(parent: Control,box: Rect2,title: String,action: Callable,primary:=false) -> Button:
	var button:=Button.new()
	parent.add_child(button)
	button.position=box.position
	button.size=box.size
	button.text=title
	button.focus_mode=FOCUS_NONE
	button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",15)
	button.add_theme_stylebox_override("normal",_skin(MINT if primary else Color("294441"),7))
	button.add_theme_stylebox_override("hover",_skin(Color("c0f9df") if primary else Color("396057"),7))
	button.add_theme_stylebox_override("pressed",_skin(Color("79cba8"),7))
	button.add_theme_stylebox_override("disabled",_skin(Color("1c3431"),7))
	button.add_theme_color_override("font_color",INK if primary else PALE)
	button.add_theme_color_override("font_hover_color",INK if primary else PALE)
	button.add_theme_color_override("font_pressed_color",INK)
	button.add_theme_color_override("font_disabled_color",Color("98aca6"))
	button.pressed.connect(action)
	return button

func _key(id: int) -> String:
	return "%s%02d"%[String.chr(65+id/COLS),id%COLS+1]

func _center(id: int) -> Vector2:
	return NW+(Vector2(id%COLS,id/COLS)+Vector2(.5,.5))*STEP

func _index(coords: Vector2) -> int:
	if not Rect2(0,0,COLS,ROWS).has_point(coords):return -1
	return floori(coords.y)*COLS+floori(coords.x)

func _load_cells(doc) -> void:
	_cells.clear()
	for i in TOTAL:
		_cells.append({"at":_center(i),"status":"gray","note":"","surveyed":false,"revision":20})
	if doc is Dictionary and doc.get("cells") is Array:
		for entry in doc.cells:
			if not entry is Dictionary:continue
			var value=entry.get("id")
			if not (value is int or value is float):continue
			var id:=int(value)
			if id!=value or id<0 or id>=TOTAL:continue
			var status=entry.get("status","gray")
			if not status is String or not PALETTE.has(status):status="gray"
			var note=entry.get("note","")
			var shot=entry.get("surveyed",false)
			var cell:=_cells[id]
			cell.status=status
			cell.note=note.strip_edges() if note is String else ""
			cell.surveyed=shot is bool and shot
			var rev=entry.get("pass",20)
			if rev is float or rev is int:
				if rev==int(rev) and rev>=20 and rev<=999:cell.revision=int(rev)
			# A surveyed viewpoint may be offset to avoid a wall or water.
			var x=entry.get("x")
			var z=entry.get("z")
			cell.at=_center(id)
			if (x is float or x is int) and (z is float or z is int):
				var point:=Vector2(x,z)
				var on_shore:bool=status=="blue" and _index((point-NW)/STEP)>=0 and point.distance_to(_center(id))<120.
				if _index((point-NW)/STEP)==id or on_shore:cell.at=point
	var numbers:={}
	for key in PALETTE:numbers[key]=0
	var photos:=0
	var revisited:=0
	for cell in _cells:
		numbers[cell.status]+=1
		if cell.surveyed:photos+=1
		if cell.revision>20:revisited+=1
	for key in numbers:_counts[key].text=str(numbers[key])
	_progress.text="Đã chụp   %d / %d      ·      Đã xem   %d      ·      Chụp lại   %d"%[photos,TOTAL,TOTAL-numbers.gray,revisited]
	_grid.queue_redraw()

func _process(_dt) -> void:
	_track_jade()

func _track_jade() -> void:
	var p:Vector3=_world.street.player.global_position
	var id:=_index((Vector2(p.x,p.z)-NW)/STEP)
	if id==_jade and not _jade_label.text.is_empty():return
	_jade=id
	_jade_label.text="Jade   ·   "+(_key(id) if id>=0 else "Ngoài bản đồ")
	_grid.queue_redraw()

func _select(id: int) -> void:
	if id<0 or id>=TOTAL:return
	_selected=id
	var cell:=_cells[id]
	var details:Array=PALETTE[cell.status]
	var at:Vector2=cell.at
	_code.text=_key(id)
	_state.text=details[0]
	_state.add_theme_color_override("font_color",MUTED if cell.status=="gray" else details[1])
	_position.text="X  %.1f m    Z  %.1f m     ·     %s"%[at.x,at.y,"Đã chụp" if cell.surveyed else "Chưa chụp"]
	_note.text=cell.note if not cell.note.is_empty() else details[2]
	_note.scroll_to_line(0)
	_photo.disabled=not FileAccess.file_exists(_image_path())
	_photo.tooltip_text="Chưa có ảnh cục bộ" if _photo.disabled else _key(id)+".jpg"
	_grid.queue_redraw()

func _travel() -> void:
	var at:Vector2=_cells[_selected].at
	hide()
	_world.set_fixed_jade(true)
	_world.teleport(at.x,at.y)

func _image_path(early:=false) -> String:
	var revision:=20 if early else int(_cells[_selected].revision)
	var file:=_photos.path_join("Survey%d/%s.jpg"%[revision,_key(_selected)])
	if revision!=20 and not FileAccess.file_exists(file):return _image_path(true)
	return file

func _flight_path() -> String:
	for version in [254,205,192,150,130]:
		var current:=_photos.path_join("Flight%d/%s.jpg"%[version,_key(_selected)])
		if FileAccess.file_exists(current):return current
	return _photos.path_join("Flight127/%s.jpg"%_key(_selected))

func _pair_path(mode:int) -> String:
	return _photos.path_join("Across341/%s_%d.jpg"%[_key(_selected),mode])

func _compare() -> void:
	_pair_mode=130 if _pair_mode==189 else 189
	_show_photo()

func _open_photo() -> void:
	_pair_mode=0
	_early=false
	_switch.visible=_image_path()!=_image_path(true) and FileAccess.file_exists(_image_path(true))
	_flight.position.x=454 if _switch.visible else 610
	_flight.visible=FileAccess.file_exists(_flight_path())
	_show_photo()

func _swap_flight() -> void:
	_show_photo(not _above)

func _swap_photo() -> void:
	var was_pair:=_pair_mode!=0
	_pair_mode=0
	_early=false if was_pair else not _early
	_show_photo()

func _show_photo(above:=false) -> void:
	var image:=Image.new()
	var path:=_flight_path() if above else _image_path(_early)
	if not above and _pair_mode!=0:path=_pair_path(_pair_mode)
	if image.load(path)!=OK:
		if not above and _pair_mode!=0:
			_pair_mode=0
			_pair.hide()
			_show_photo()
			return
		if above:
			_flight.hide()
			return
		_photo.disabled=true
		_photo.tooltip_text="Không đọc được ảnh"
		return
	_pair.visible=not above and FileAccess.file_exists(_pair_path(130)) and FileAccess.file_exists(_pair_path(189))
	_caption.size.x=288 if _pair.visible else 422
	_pair.text="Gốc 341" if _pair_mode==189 else "Thử 341"
	_above=above
	_picture.texture=ImageTexture.create_from_image(image)
	_switch.text="Khảo sát" if _pair_mode else ("Ảnh mới" if _early else "Ảnh trước")
	if above:
		# Keep the previous ground view on this button. The adjacent
		# switch still goes directly to the other pass when available.
		_flight.text=("Ảnh trước" if _early else "Ảnh mới") if _switch.visible else "Ảnh mặt đất"
		if _pair_mode:_flight.text="Ảnh 341"
		_flight.tooltip_text="Trở lại ảnh vừa xem"
		_caption.text="%s  ·  Trên cao  ·  12:00  ·  Bắc ở trên  ·  51 × 51 m"%_key(_selected)
	else:
		_flight.text="Trên cao"
		_flight.tooltip_text="Ảnh không sương, hai ô liền kề chồng 1 m"
		var label:="Lượt đầu" if path==_image_path(true) else "Lượt chụp lại"
		if _pair_mode:label="Thử 341" if _pair_mode==189 else "Gốc 341"
		_caption.text="%s    ·    %s    ·    %s"%[_key(_selected),label,_cells[_selected].note.left(5)]
	_preview.show()

func _close_photo() -> void:
	_preview.hide()
	_picture.texture=null

func _point(id: int) -> void:
	if id==_hover:return
	_hover=id
	_grid.mouse_default_cursor_shape=CURSOR_POINTING_HAND if id>=0 else CURSOR_ARROW
	_grid.queue_redraw()

func _grid_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point(_index((event.position-ORIGIN)/UNIT))
	elif (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_select(_index((event.position-ORIGIN)/UNIT))
		_grid.accept_event()

func _tile(id: int) -> Rect2:
	return Rect2(ORIGIN+Vector2(id%COLS,id/COLS)*UNIT,Vector2.ONE*UNIT)

func _target(canvas: Control,point: Vector2) -> void:
	canvas.draw_circle(point,6,INK)
	canvas.draw_circle(point,4,MINT)
	canvas.draw_circle(point,2,INK)

func _markers() -> void:
	_sheet.draw_colored_polygon(PackedVector2Array([Vector2(29,488),Vector2(35,503),Vector2(29,500),Vector2(23,503)]),MUTED)
	_sheet.draw_circle(Vector2(239,496),2.5,PALE)
	_target(_sheet,Vector2(410,496))

func _draw_grid() -> void:
	var font:=_grid.get_theme_default_font()
	var cursor:=_hover if _hover>=0 else _selected
	for col in COLS:
		var pt:=Vector2(ORIGIN.x+col*UNIT,16)
		_grid.draw_string(font,pt,"%02d"%(col+1),HORIZONTAL_ALIGNMENT_CENTER,UNIT,13,MINT if col==cursor%COLS else MUTED)
	for row in ROWS:
		var pt:=Vector2(0,ORIGIN.y+row*UNIT+16)
		_grid.draw_string(font,pt,String.chr(65+row),HORIZONTAL_ALIGNMENT_CENTER,UNIT,14,MINT if row==cursor/COLS else MUTED)
	for id in _cells.size():
		var box:=_tile(id)
		var cell:=_cells[id]
		_grid.draw_rect(box.grow(-1),PALETTE[cell.status][1])
		if cell.surveyed:
			var dot:=box.position+Vector2(16,6)
			_grid.draw_circle(dot,2.5,INK)
			_grid.draw_circle(dot,1.75,PALE)
	if _jade>=0:
		_target(_grid,_tile(_jade).get_center()+Vector2(-1,1))
	if _hover>=0:_grid.draw_rect(_tile(_hover).grow(-1),Color("ffffff44"))
	if _selected>=0:
		_grid.draw_rect(_tile(_selected).grow(-2),INK,false,2)
		_grid.draw_rect(_tile(_selected).grow(-1),Color.WHITE,false,2)

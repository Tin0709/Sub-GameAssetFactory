extends Control
const ListInput=preload("list_input.gd")
const STATUS=["Chưa đánh giá","Đã duyệt","Cần cải thiện","Cần làm lại"]
const TARGET=["Model gốc","Biến thể","Món cụ thể","Bố trí phòng"]
const FILTER=["Tất cả","Gần đây","Yêu thích","Cần xem lại"]+STATUS
const Catalog=preload("furniture_catalog.gd")
const Stage=preload("furniture_view.gd")
const PAGE=24
var catalog=Catalog.new()
var view=Stage.new()
var u
var lab
var s
var prior
var initial={}
var r
var dock
var body
var rows
var scroll
var footer
var query=""
var search
var tab=0
var section=""
var scope=1
var filter=0
var category=""
var page=0
var choices=[]
var target=0
var busy=false
var drag=0
var restore_btn
var old_mode
var old_debug
var previous_context={}
var saved_minutes
var comparison=preload("furniture_compare.gd").new()

func setup(owner_ui):
	u=owner_ui
	lab=u.lab
	old_mode=u.mode
	old_debug=u.debug_shapes
	prior=u.nav.snapshot()
	u.close()
	u.debug_shapes=false
	u.queue_redraw()
	u.header.hide()
	u.tray.hide()
	u.restore_button.hide()
	lab.panel.hide()
	u.message.hide()
	if not lab.street or not lab.street.plan.market:
		u.nav.go("house0" if u.nav.entries().has("house0") else "alder")
	s=lab.street
	u.freeze()
	for prop in ["target","eyes","orbit","pitch","zoom","lens","inspect_lower","covered","residential","wide_area","at_finch","point","cam_y"]:
		initial[prop]=s.get(prop)
	initial.pair=s.review.pair
	initial.shot=s.review.shot
	initial.cam=s.view.transform
	initial.roofs=s.plan.roofs.map(func(n):return n.visible)
	initial.h_offset=s.view.h_offset
	initial.actor=s.actor.visible if s.actor else false
	if s.actor:s.actor.hide()
	mouse_filter=MOUSE_FILTER_IGNORE
	lab.add_child(view)
	saved_minutes=lab.lighting.minutes
	catalog.setup(u.nav,s)
	view.setup(s,catalog)
	dock=u.panel(self)
	restore_btn=u.button(self,"Nội thất  ·  H",hide_ui,false,"small")
	restore_btn.position=Vector2(14,14)
	restore_btn.hide()
	get_viewport().size_changed.connect(place)
	var place_id=u.nav.current()
	if not catalog.buildings.has(place_id):place_id="house0" if catalog.buildings.has("house0") else "alder"
	var level=maxi(1,u.nav.floor_number())
	var p=catalog.buildings[place_id].to_local(s.target)
	var room=catalog.room_at(place_id,p,level)
	for item in catalog.items.values():
		if item.place!=place_id or item.floor!=level:continue
		if item.category=="light":continue
		if r==null or item.id=="creek.sofa" or item.room==room:
			r=item
			if item.room==room:break
	if not r:r=catalog.items.values()[0]
	catalog.visit(r)
	view.select(r)
	s.lighting()
	view.point=r.b.to_global(Vector3(0,3.2*(level-1),0))
	view.extent={"alder":26.,"finch":14.}.get(place_id,15.)
	if initial.lens in [2,3] and r.place==prior.destination:
		view.point=initial.target
		view.extent=8.
	view.context_camera()
	refresh()

	if OS.get_cmdline_user_args().has("--048"):
		choices=["house0/creek.bed/master","house0/creek.chest/master","house2/creek.computer/study","house0/creek.wc/bath","house0/creek.bed/child"]
		scope=2
		tab=1
		pick(choices[0])
		switch_mode(true)

func leave():
	if busy:return
	comparison.restore()
	if lab.lighting.minutes!=saved_minutes:
		lab.lighting.set_minutes(saved_minutes)
		s.lighting()
	set_process(false)
	get_viewport().size_changed.disconnect(place)
	catalog.save()
	s.view.h_offset=0.
	view.clear_world()
	view.free()
	if prior.destination.begins_with("layout") or not prior.has("settings"):
		u.nav.restore(prior)
	else:
		for prop in initial:
			if not prop in ["pair","shot","cam","roofs","actor","h_offset"]:s.set(prop,initial[prop])
		s.review.pair=initial.pair
		s.review.shot=initial.shot
		if s.actor:s.actor.visible=initial.actor
		for i in s.plan.roofs.size():s.plan.roofs[i].visible=initial.roofs[i]
		s.frame_view()
		s.view.transform=initial.cam
		s.view.h_offset=initial.h_offset
		s.lighting()
		s.update_cover()
	u.inspector=null
	u.debug_shapes=old_debug
	u.drag_ui=false
	u.focus_mode_set(old_mode)
	u.sync()
	hide()
	queue_free()

func place():
	if is_queued_for_deletion() or not is_instance_valid(dock):return
	var vp=get_viewport_rect().size/u.shell.scale
	dock.size=Vector2(344,vp.y-28.)
	dock.position=Vector2(vp.x-dock.size.x-14,14)
	if view.s:align_camera()

func align_camera():
	# Keep the subject in the unobstructed part of the viewport.
	var camera=view.cam if view.solo else s.view
	var width=view.span*view.factor if view.solo else view.extent
	if not view.solo and view.eye_view:width=2.*tan(deg_to_rad(camera.fov*.5))*camera.global_position.distance_to(view.point)
	camera.h_offset=width*178.*u.shell.scale.x/get_viewport_rect().size.y if dock.visible else 0.

func hide_ui():
	dock.visible=not dock.visible
	restore_btn.hide()
	align_camera()

func btn(parent,title,fn,chosen=false,tip=""):
	var b=u.button(parent,title,fn,chosen,"",tip,true)
	b.add_theme_font_size_override("font_size",14)
	b.alignment=HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y=34
	return b

func flow(parent,values,current,fn,cols=2):
	var row
	for i in values.size():
		if i%cols==0:row=u.stack(parent)
		btn(row,values[i],fn.bind(i),current==i)

func change(field,value):
	set(field,value)
	page=0
	section=""
	refresh()

func show_section(value):
	section=value if value!=section else ""
	refresh()

func refresh():
	if is_instance_valid(body):
		dock.remove_child(body)
		body.queue_free()
	body=u.stack(dock,true,7)
	search=null
	var row=u.stack(body)
	u.label(row,"  NỘI THẤT",u.GOLD,14)
	u.button(row,"",hide_ui,false,"small","Thu gọn  ·  H")
	u.button(row,"",leave,false,"close","Đóng  ·  I")
	row=u.stack(body)
	btn(row,"Tại chỗ",switch_mode.bind(false),not view.solo)
	btn(row,"Studio",switch_mode.bind(true),view.solo)
	row=u.stack(body)
	u.button(row,"‹",step.bind(-1),false,"","Món trước")
	var title=u.label(row,r.title,u.TEXT,19)
	title.clip_text=true
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	u.button(row,"›",step.bind(1),false,"","Món tiếp theo")
	var subtitle=u.label(body,location(r),u.MINT,14,true)
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if r.has("recipe"):comparison_bar()
	flow(body,["Thư viện","Góc xem","Góp ý"],tab,set_tab,3)
	if tab==0:
		search=u.editor(body,"Tên, mã hoặc từ khóa…",query)
		search.text_changed.connect(find_text)
		search.text_submitted.connect(first)
		flow(body,["Phòng","Tòa nhà","Tất cả"],scope,set_scope,3)
		row=u.stack(body)
		btn(row,Catalog.CATEGORIES.get(category,"Nhóm đồ")+"  ▾",show_section.bind("cat"),category!="")
		btn(row,FILTER[filter]+"  ▾",show_section.bind("filter"),filter!=0)
	scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	scroll.mouse_force_pass_scroll_events=false
	body.add_child(scroll)
	rows=u.stack(scroll,true,5)
	footer=u.label(body,"",u.MUTED,13,true)
	footer.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if tab==0:listing(true)
	elif tab==1:controls()
	else:feedback()
	place()
	place.call_deferred()

func set_tab(i):change("tab",i)
func set_scope(i):change("scope",i)

func location(item):
	return "%s   ·   T%d   ·   %s"%[item.building,item.floor,item.room]

func find_text(value):
	query=value
	section=""
	page=0
	listing(false)

func first(_value):
	if not choices.is_empty():pick(choices[0])

func listing(reveal):
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical=0
	if section=="cat":
		btn(rows,"Mọi nhóm",change.bind("category",""),category=="")
		for k in Catalog.CATEGORIES:btn(rows,Catalog.CATEGORIES[k],change.bind("category",k),category==k)
		return
	if section=="filter":
		for i in FILTER.size():btn(rows,FILTER[i],change.bind("filter",i),filter==i)
		return
	choices=[]
	var q=u.folded(query.strip_edges())
	for id in (catalog.data.recent if filter==1 else catalog.ordered):
		if not catalog.items.has(id):continue
		var item=catalog.items[id]
		if scope<2 and item.place!=r.place:continue
		if scope==0 and (item.floor!=r.floor or item.room!=r.room):continue
		if category!="" and category!=item.category:continue
		if filter==2 and not id in catalog.data.stars:continue
		if filter==3 and catalog.status(item)<2:continue
		if filter>=4 and catalog.status(item)!=filter-4:continue
		if q!="" and not item.search.contains(q):continue
		choices.append(id)
	if reveal and choices.has(r.uid):page=choices.find(r.uid)/PAGE
	page=clampi(page,0,maxi(0,(choices.size()-1)/PAGE))
	for i in range(page*PAGE,mini((page+1)*PAGE,choices.size())):
		var item=catalog.items[choices[i]]
		var marked=catalog.status(item)
		var prefix=["","✓  ","!  ","!!  "][marked]
		if item.uid in catalog.data.stars:prefix+="★  "
		var suffix="    /   "+item.slot if item.id in ["creek.strip","creek.flood","creek.cooler","creek.aisle","creek.pump","creek.register","creek.chair","creek.shelf","creek.produce","creek.freezer","creek.double"] else ""
		var b=btn(rows,prefix+item.title+suffix+"\n"+location(item),pick.bind(item.uid),item==r,item.uid)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text=true
		b.custom_minimum_size.y=52
	if choices.is_empty():u.label(rows,"Không có kết quả. Thử đổi bộ lọc.",u.TEXT,14,true)
	if choices.size()>PAGE:
		var row=u.stack(rows)
		if page>0:btn(row,"Trang trước",paginate.bind(-1))
		if (page+1)*PAGE<choices.size():btn(row,"Trang sau",paginate.bind(1))
	footer.text="%d vị trí   ·   Trang %d / %d"%[choices.size(),page+1,maxi(1,ceili(choices.size()/float(PAGE)))]
	if reveal:ListInput.reveal(scroll)

func paginate(n):
	page+=n
	listing(false)

func pick(uid,focus=true):
	comparison.restore()
	r=catalog.items[uid]
	catalog.visit(r)
	if not uid in choices or (scope!=2 and view.active.place!=r.place):
		choices=[uid]
		for item in catalog.items.values():
			if item.place==r.place and item.uid!=uid:choices.append(item.uid)
	section=""
	view.select(r,focus)
	refresh()

func step(n):
	if choices.is_empty():return
	var i=choices.find(r.uid)
	pick(choices[posmod(i+n,choices.size())])

func switch_mode(value):
	if view.solo==value:
		set_tab(1)
		return
	if value:
		previous_context={"uid":r.uid,"eye":view.eye_view,"tab":tab,"section":section,"scroll":scroll.scroll_vertical}
	view.solo=value
	view.auto=false
	view.component=""
	if not value and previous_context.get("uid")==r.uid:
		view.eye_view=previous_context.eye
		view.redraw_view()
		tab=previous_context.tab
		section=previous_context.section
		refresh()
		scroll.set_deferred("scroll_vertical",previous_context.scroll)
	else:
		view.reset()
		set_tab(1)

func toggle_flag(field):
	view.set(field,not view.get(field))
	if field!="auto":view.redraw_view()
	refresh()

func pose(id):
	view.auto=false
	view.angle=deg_to_rad(Stage.POSES[id][0])
	view.tilt=deg_to_rad(Stage.POSES[id][1])
	view.offset=Vector2.ZERO
	view.factor=1.
	view.orbit()
	align_camera()

func style(i):
	view.mode=i
	view.redraw_view()
	refresh()

func part(name_part):
	view.component=name_part
	view.reset()
	refresh()

func reset():
	view.reset()
	align_camera()

func compare_to(version):
	if busy or not r.has("recipe"):return
	view.auto=false
	r=comparison.display(catalog.items[r.uid],version)
	view.active=r
	if view.component not in r.parts:view.component=""
	view.redraw_view()
	refresh()

func comparison_bar():
	var row=u.stack(body)
	btn(row,"Gốc 04.7",compare_to.bind(0),comparison.selection==0)
	var names={"creek.bed":["A · Nan","B · Tấm"],"creek.chest":["A · Vẽ","B · Nổi"]}
	var options=names.get(r.id,["04.8A · 32","16 px/m"])
	btn(row,options[0],compare_to.bind(1),comparison.selection==1)
	var second=2 if names.has(r.id) else 3
	btn(row,options[1],compare_to.bind(second),comparison.selection==second)
	var count=catalog.stats(r).triangles
	var orig=comparison.baseline(catalog,catalog.items[r.uid])
	var caption="%d tam giác    ·    Bản gốc"%orig if comparison.selection==0 else "%d → %d tam giác    ·    −%.1f%%"%[orig,count,100.*(orig-count)/orig]
	var text=u.label(body,caption,u.GOLD,14)
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func room_pose(index):
	view.eye_view=index==2
	view.point=r.b.to_global(r.center)
	view.extent=r.bounds.size.length()*2.35 if view.eye_view else r.bounds.size.length()*1.55
	view.elevation=1.565 if index==0 else .94
	view.azimuth=(r.b.global_basis*r.frame.basis).get_euler().y+(-.25 if r.id=="creek.chest" else .21)
	view.cut_front=index==1 and r.id=="creek.wc"
	view.redraw_view()
	s.lighting()
	refresh()

func clock_at(value):
	lab.lighting.set_minutes(value)
	s.lighting()
	view.redraw_view()
	refresh()

func controls():
	if r.id=="creek.chest" and r.has("recipe"):
		btn(rows,"Thử tay nắm vẽ  ·  16 px/m",compare_to.bind(3),comparison.selection==3)
	var row=u.stack(rows)
	btn(row,"Căn lại  ·  R",reset)
	btn(row,"Va chạm",toggle_flag.bind("collision"),view.collision)
	if view.collision:u.label(rows,"%d hộp va chạm riêng"%(r.last-r.first),u.GOLD)
	if view.solo:
		row=u.stack(rows)
		btn(row,"Tự xoay",toggle_flag.bind("auto"),view.auto)
		btn(row,"Jade",toggle_flag.bind("jade"),view.jade)
		row=u.stack(rows)
		btn(row,"Lưới",toggle_flag.bind("grid"),view.grid)
		btn(row,"Trục",toggle_flag.bind("axes"),view.axes)
		btn(row,"Phối cảnh",toggle_flag.bind("perspective"),view.perspective)
		btn(rows,"Hiển thị   ·   "+Stage.MODES[view.mode]+"   ▾",show_section.bind("display"),section=="display")
		if section=="display":flow(rows,Stage.MODES,view.mode,style)
		btn(rows,"Hướng nhìn   ▾",show_section.bind("angles"),section=="angles")
		if section=="angles":
			var angles
			for i in Stage.POSES.size():
				if i%3==0:angles=u.stack(rows)
				var k=Stage.POSES.keys()[i]
				btn(angles,k,pose.bind(k))
		if r.parts.size()>0:
			btn(rows,"Bộ phận   ·   "+("Toàn bộ" if view.component=="" else view.component)+"   ▾",show_section.bind("parts"))
			if section=="parts":
				btn(rows,"Toàn bộ",part.bind(""),view.component=="")
				for name_part in r.parts:btn(rows,name_part,part.bind(name_part),view.component==name_part)
	else:
		if r.has("recipe"):
			flow(rows,["Trên cao","Góc ¾","Tầm mắt"],2 if view.eye_view else 0 if view.elevation>1.5 else 1,room_pose,3)
			row=u.stack(rows)
			btn(row,"12h · Ngày",clock_at.bind(720),lab.lighting.minutes==720)
			btn(row,"21h30 · Đêm",clock_at.bind(1290),lab.lighting.minutes==1290)
		if r.place=="house2":
			row=u.stack(rows)
			for n in [1,2]:btn(row,"Tầng "+str(n),floor_to.bind(n),r.floor==n)
		row=u.stack(rows)
		btn(row,"Hiện mái",toggle_flag.bind("show_walls"),view.show_walls)
		btn(row,"Cắt tiền cảnh",toggle_flag.bind("cut_front"),view.cut_front)
		u.label(rows,"Trỏ vào món đồ để xem tên. Bấm để chọn, bấm đúp để căn giữa.",u.MUTED,14,true)
	btn(rows,"Vị trí sử dụng   ·   "+str(catalog.uses[r.id].size())+"   ▾",show_section.bind("sites"),section=="sites")
	if section=="sites":
		for uid in catalog.uses[r.id]:
			var item=catalog.items[uid]
			btn(rows,location(item)+" · "+item.slot,pick.bind(uid),uid==r.uid).clip_text=true
	btn(rows,"Thông số kỹ thuật   ▾",show_section.bind("info"),section=="info")
	if section=="info":
		info()
		scroll.set_deferred("scroll_vertical",1000)
	footer.text="Kéo chuột phải để xoay  ·  Giữ nút giữa để dịch"

func floor_to(level):
	for item in catalog.items.values():
		if item.place==r.place and item.floor==level and item.category!="light":
			pick(item.uid)
			view.point=r.b.to_global(Vector3(0,(level-1)*3.2,0))
			view.extent=15.
			view.context_camera()
			align_camera()
			return

func info():
	var a=catalog.stats(r)
	u.label(rows,r.id+"   ·   "+r.variant+"\n"+Catalog.CATEGORIES[r.category]+"   ·   "+r.slot,u.MINT,15,true)
	btn(rows,"Sao chép Asset ID",func():DisplayServer.clipboard_set(r.id);footer.text="Đã sao chép "+r.id)
	u.label(rows,"%.3f × %.3f × %.3f m"%a.dimensions_m+"\n%d tam giác   ·   %d đỉnh\n%d vật liệu   ·   %d BoxShape3D\n"%[a.triangles,a.vertices,a.materials,a.collision.size()]+a.lod+"\n"+" · ".join(a.bindings.keys().map(func(k):return k+" "+a.bindings[k]))+"\nMẫu cơ sở 16 px/m · gỗ 16/1,22\n"+", ".join(a.sites)+"\n"+r.source,u.TEXT,14,true)
	u.label(rows,"Tính cả bộ ở LOD gần, trước khi ẩn lớp. Không phải tổng scene.",u.MUTED,13,true)

func feedback():
	var star=r.uid in catalog.data.stars
	btn(rows,"★   Đã yêu thích" if star else "☆   Thêm vào yêu thích",favorite,star)
	u.label(rows,r.id+"  /  "+r.variant+"  /  "+r.slot,u.GOLD,14,true)
	u.label(rows,"GÓP Ý CHO",u.MUTED,12)
	flow(rows,TARGET,target,set_target)
	u.label(rows,"ĐÁNH GIÁ",u.MUTED,12)
	var entry=catalog.review(r,target)
	flow(rows,STATUS,int(entry.status),rate)
	var edit=TextEdit.new()
	edit.text=entry.note
	edit.placeholder_text="Ghi chú cho "+TARGET[target].to_lower()+"…"
	edit.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size.y=91
	edit.add_theme_stylebox_override("normal",u.surface(Color("081c1c"),7,9))
	edit.add_theme_font_size_override("font_size",15)
	rows.add_child(edit)
	edit.text_changed.connect(notes.bind(edit))
	btn(rows,"Lưu ảnh và ghi chú   ·   F8",capture)
	btn(rows,"Xuất ZIP   ▾",show_section.bind("export"),section=="export")
	if section=="export":
		for i in 4:btn(rows,["Món này","Nhóm "+Catalog.CATEGORIES[r.category],"Tất cả cần cải thiện / làm lại","Toàn bộ phản hồi"][i],export_zip.bind(i))
	btn(rows,"Mở thư mục cục bộ",open_folder)
	footer.text="Lỗi tệp cục bộ · Chưa thể lưu" if catalog.load_error else "Ghi chú tự lưu trên máy này"
	if section=="export":scroll.set_deferred("scroll_vertical",1000)

func open_folder():
	catalog.save()
	OS.shell_open(ProjectSettings.globalize_path(catalog.directory))

func set_target(n):change("target",n)
func favorite():
	if r.uid in catalog.data.stars:catalog.data.stars.erase(r.uid)
	else:catalog.data.stars.append(r.uid)
	catalog.save()
	refresh()

func update_entry(field,value):
	var entry=catalog.review(r,target)
	entry.uid=r.uid
	entry[field]=value
	catalog.data.reviews[catalog.key(r,target)]=entry
	footer.text="Đã lưu trên máy" if catalog.save() else "Không ghi được tệp"

func notes(edit):
	update_entry("note",edit.text)

func rate(n):
	update_entry("status",n)
	refresh()

func _process(dt):
	if view.auto and view.solo and not busy and not drag:
		view.angle+=dt*.53
		view.orbit()

func handle(e):
	if busy:return true
	if e is InputEventKey and e.pressed and e.keycode==KEY_F8:
		if not e.echo:capture()
		return true
	var focus=get_viewport().gui_get_focus_owner()
	if e is InputEventKey and e.pressed:
		if focus is LineEdit or focus is TextEdit:
			if e.keycode==KEY_ESCAPE:
				focus.release_focus()
				return true
			if focus==search and e.keycode in [KEY_UP,KEY_DOWN]:return ListInput.handle(e,scroll)
			return false
		if e.keycode==KEY_ESCAPE:
			if not dock.visible:hide_ui()
			elif section!="":show_section("")
			elif view.solo:switch_mode(false)
			elif tab!=0:set_tab(0)
			else:leave()
			return true
		if not e.echo:
			match e.keycode:
				KEY_I:leave()
				KEY_H:hide_ui()
				KEY_LEFT:step(-1)
				KEY_RIGHT:step(1)
				KEY_R:reset()
				KEY_SPACE:
					if view.solo:toggle_flag("auto")
				_:return ListInput.handle(e,scroll)
			return true
		return ListInput.handle(e,scroll)
	if not e is InputEventMouse:return false
	if not dock.visible and e is InputEventMouseMotion:restore_btn.visible=e.position.x<190 and e.position.y<78
	var within=dock.get_global_rect().has_point(e.position) if dock.visible else restore_btn.visible and restore_btn.get_global_rect().has_point(e.position)
	if e is InputEventMouseButton:
		if not e.pressed and drag:
			drag=0
			return true
		if within:
			if focus is TextEdit and focus.get_global_rect().has_point(e.position) and focus.get_v_scroll_bar().max_value>focus.get_v_scroll_bar().page:return false
			return ListInput.handle(e,scroll)
		if not e.pressed:return true
		if focus:focus.release_focus()
		if e.button_index in [4,5]:
			view.zoom_by(.88 if e.button_index==4 else 1./.88)
			align_camera()
		elif e.button_index==1 and not view.solo:
			var uid=catalog.hit(s.view,e.position,r.place,r.floor)
			if uid!="":pick(uid,e.double_click)
		elif e.button_index in [1,2,3]:drag=e.button_index
		return true
	if e is InputEventMouseMotion:
		if drag:
			view.move(e.relative,drag==3 or e.shift_pressed)
			align_camera()
			return true
		if not view.solo:
			var uid="" if within or view.eye_view else catalog.hit(s.view,e.position,r.place,r.floor)
			if uid!=view.hover_id:
				view.highlight(uid)
				footer.text="Chọn bằng chuột   ·   Bấm đúp để căn giữa" if uid=="" else catalog.items[uid].title+"  ·  "+catalog.items[uid].room
	return false

func capture():
	await export_zip(-1)

func export_zip(kind):
	if busy:return
	busy=true
	var pack=preload("furniture_package.gd").new()
	var result=await pack.run(self,kind)
	footer.text=result
	busy=false

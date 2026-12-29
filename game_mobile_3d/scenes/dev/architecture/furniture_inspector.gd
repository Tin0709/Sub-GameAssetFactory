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
var scope=2
var browse=0
var recent=[]
var anchor=""
var prev
var nxt
var counter
var number
var totals=""
var was_empty=false
var heading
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
	var state=catalog.data.get("studio",{})
	# Each county address shares the same physical preview pad. A previous
	# studio session must not move inspection back to a different building.
	if place_id.begins_with("cp12:") and not str(state.get("uid","")).begins_with(place_id+"/"):
		state={}
	if place_id=="cp12:SV-T" and not state.is_empty():
		var prior_item=catalog.items.get(state.get("uid",""))
		if prior_item==null or prior_item.floor!=level:state={}
	recent=catalog.data.recent.duplicate()
	var variants={}
	for item in catalog.items.values():variants[unique_key(item,1)]=true
	totals="%d mẫu · %d biến thể · %d vị trí"%[catalog.uses.size(),variants.size(),catalog.ordered.size()]
	r=catalog.items.get(state.get("uid",""),r)
	anchor=state.get("anchor",r.uid)
	scope=clampi(int(state.get("scope",1 if place_id.begins_with("cp12:") else 2)),0,2)
	browse=clampi(int(state.get("browse",0)),0,2)
	filter=clampi(int(state.get("filter",0)),0,FILTER.size()-1)
	query=state.get("query","")
	category=state.get("category","")
	view.select(r)
	s.lighting()
	view.point=r.b.to_global(catalog.level_anchor(r.place,r.floor))
	view.extent=catalog.level_extent(r.place,r.floor)
	if not state.is_empty():
		view.reset()
	elif initial.lens in [2,3] and r.place==prior.destination:
		view.point=initial.target
		view.extent=8.
	view.context_camera()
	var args=OS.get_cmdline_user_args()
	if state.get("solo",false) or args.has("--048") or args.has("--studio"):
		view.solo=true
		view.select(r)
	rebuild()
	if not choices.is_empty():catalog.visit(r)
	refresh()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and r and not is_queued_for_deletion():
		remember()
		catalog.save()

func leave():
	if busy:return
	remember()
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
	if field=="scope":anchor=r.uid
	if field=="filter" and value==1:recent=catalog.data.recent.duplicate()
	set(field,value)
	if field in ["category","filter","scope","browse"]:rebuild()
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
	heading=u.stack(body,true,5)
	header()
	if tab==0:
		var summary=u.label(body,totals,u.MUTED,13)
		summary.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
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
	rebuild()
	if is_instance_valid(search):
		if search.text!=query:search.text=query
		header()
		listing(true)
		place.call_deferred()
	else:refresh()

func first(_value):
	if not choices.is_empty():
		search.release_focus()
		page_to(0)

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
	if reveal and choices.has(r.uid):page=choices.find(r.uid)/PAGE
	page=clampi(page,0,maxi(0,(choices.size()-1)/PAGE))
	for i in range(page*PAGE,mini((page+1)*PAGE,choices.size())):
		var item=catalog.items[choices[i]]
		var marked=catalog.status(item)
		var prefix=["","✓  ","!  ","!!  "][marked]
		if item.uid in catalog.data.stars:prefix+="★  "
		var suffix="    /   "+item.slot if item.id in ["creek.strip","creek.flood","creek.cooler","creek.aisle","creek.pump","creek.register","creek.chair","creek.shelf","creek.produce","creek.freezer","creek.double"] else ""
		var b=btn(rows,digits(i+1)+"   "+prefix+item.title+(suffix if browse==2 else "  ·  "+item.variant if browse==1 else "")+"\n"+location(item),pick.bind(item.uid),item.uid==r.uid,item.uid)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text=true
		b.custom_minimum_size.y=52
	if choices.is_empty():u.label(rows,"Không có kết quả. Thử đổi bộ lọc.",u.TEXT,14,true)
	if choices.size()>PAGE:
		var row=u.stack(rows)
		if page>0:btn(row,"Trang trước",paginate.bind(-1))
		if (page+1)*PAGE<choices.size():btn(row,"Trang sau",paginate.bind(1))
	var count=0
	for id in choices:
		if catalog.status(catalog.items[id])>0:count+=1
	footer.text="Đã xem xét %d   ·   Chưa đánh giá %d   ·   %d/%d"%[count,choices.size()-count,page+1,maxi(1,ceili(choices.size()/float(PAGE)))]
	if reveal:ListInput.reveal(scroll)

func paginate(n):
	page+=n
	listing(false)

func unique_key(item,kind):
	return [item.id,item.id+"/"+item.variant,item.uid][kind]

func remember():
	catalog.data["studio"]={"uid":r.uid,"scope":scope,"browse":browse,"filter":filter,"category":category,
		"query":query,"solo":view.solo,"anchor":anchor}

func rebuild():
	var q=u.folded(query.strip_edges())
	var a=catalog.items.get(anchor,r)
	var indices={}
	var selected=-1
	choices=[]
	for id in (recent if filter==1 else catalog.ordered):
		if not catalog.items.has(id):continue
		var item=catalog.items[id]
		if scope<2 and item.place!=a.place:continue
		if scope==0 and (item.floor!=a.floor or item.room!=a.room):continue
		if category!="" and category!=item.category:continue
		if filter==2 and not id in catalog.data.stars:continue
		if filter==3 and catalog.status(item)<2:continue
		if filter>=4 and catalog.status(item)!=filter-4:continue
		if q!="" and not item.search.contains(q):continue
		var k=unique_key(item,browse)
		if not indices.has(k):
			indices[k]=choices.size()
			choices.append(id)
		if item.id==r.id and selected<0:selected=indices[k]
		if item.uid==r.uid:choices[indices[k]]=id
	if choices.is_empty():
		comparison.restore()
		r=catalog.items[r.uid]
		view.active=r
		view.auto=false
		view.clear_world()
		if view.solo:
			s.hide()
			view.cam.make_current()
		tab=0
		drag=0
	else:
		if not choices.has(r.uid):
			load_item(choices[maxi(0,selected)],true)
		elif was_empty:view.select(r)
	was_empty=choices.is_empty()
	remember()

func load_item(uid,focus):
	comparison.restore()
	r=catalog.items[uid]
	catalog.visit(r)
	view.select(r,focus)
	was_empty=false

func page_to(idx):
	if idx<0 or idx>=choices.size() or choices[idx]==r.uid:return
	pick(choices[idx])

func step(n):
	var idx=choices.find(r.uid)
	if idx>=0:page_to(idx+n)

func pick(uid,focus=true):
	if not catalog.items.has(uid):return
	if not uid in choices:
		scope=2
		filter=0
		query=""
		category=""
	load_item(uid,focus)
	section=""
	rebuild()
	refresh()

func jump():
	if choices.size()<2:return
	counter.hide()
	number.show()
	number.text=str(choices.find(r.uid)+1)
	number.grab_focus()
	number.select_all()

func submit_number(value):
	number.release_focus()
	if value.is_valid_int():page_to(clampi(int(value),1,choices.size())-1)

func digits(i):
	return str(i) if choices.size()<=1 else "%03d"%i

func header():
	for child in heading.get_children():
		heading.remove_child(child)
		child.queue_free()
	var parent=body
	body=heading
	var row=u.stack(body)
	var i=choices.find(r.uid)
	prev=u.button(row,"‹",step.bind(-1),false,"","Món trước  ·  ←")
	var title=u.label(row,r.title if i>=0 else "Không có kết quả",u.TEXT,18)
	title.clip_text=true
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	nxt=u.button(row,"›",step.bind(1),false,"","Món tiếp theo  ·  →")
	prev.disabled=i<=0
	nxt.disabled=i<0 or i>=choices.size()-1
	for b in [prev,nxt]:
		if b.disabled:
			b.modulate.a=.36
			b.mouse_default_cursor_shape=CURSOR_ARROW
	row=u.stack(body)
	counter=btn(row,digits(i+1)+" / "+digits(choices.size()),jump,false,"Bấm để nhập số thứ tự  ·  Home / End")
	counter.add_theme_color_override("font_color",u.GOLD)
	counter.custom_minimum_size=Vector2(104,28)
	counter.size_flags_horizontal=SIZE_SHRINK_CENTER
	counter.disabled=choices.size()<2
	number=u.editor(row,"Số",str(i+1))
	number.custom_minimum_size=Vector2(104,28)
	number.hide()
	number.text_submitted.connect(submit_number)
	var edit=number
	var button=counter
	edit.focus_exited.connect(func():edit.hide();button.show())
	var subtitle=u.label(row,location(r) if i>=0 else "Đổi bộ lọc để tiếp tục",u.MINT,13,true)
	subtitle.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var track=ColorRect.new()
	track.custom_minimum_size.y=3
	track.color=Color("36504c")
	body.add_child(track)
	var fill=ColorRect.new()
	track.add_child(fill)
	fill.color=u.MINT
	fill.anchor_right=float(i+1)/maxi(1,choices.size())
	fill.anchor_bottom=1.
	if i>=0 and r.has("recipe"):comparison_bar()
	if view.solo or tab==0:
		var line=u.stack(body,false,3)
		for k in 3:
			var b=btn(line,["Mẫu gốc","Biến thể","Vị trí sử dụng"][k],change.bind("browse",k),browse==k)
			b.add_theme_font_size_override("font_size",13)
			b.custom_minimum_size.y=29
	if i>=0:flow(body,["Thư viện","Góc xem","Góp ý"],tab,set_tab,3)
	body=parent

func switch_mode(value):
	if choices.is_empty():
		view.solo=value
		rebuild()
		refresh()
		return
	if view.solo==value:
		set_tab(1)
		return
	if value:
		previous_context={"uid":r.uid,"eye":view.eye_view,"tab":tab,"section":section,"scroll":scroll.scroll_vertical}
	view.solo=value
	remember()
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
	view.angle=deg_to_rad(Stage.POSES[id][0])+view.facing(r)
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
	view.azimuth=(r.b.global_basis*r.frame.basis).get_euler().y+view.facing(r)+(-.25 if r.id=="creek.chest" else .21)
	view.cut_front=index==1 and r.id=="creek.wc"
	view.redraw_view()
	s.lighting()
	refresh()

func clock_at(value):
	lab.lighting.set_minutes(value)
	s.lighting()
	view.redraw_view()
	refresh()

const REVIEW_TIMES=[390,480,720,930,1050,1140,1260,0]
func time_label(value:int):
	return "%02d:%02d"%[value/60,value%60]

func time_controls():
	# This is the Lab's own sky and circuit clock. Leave Studio neutral
	# and return to the user's starting minute when the Inspector closes.
	var shown=lab.lighting.minutes
	var row=u.stack(rows)
	var title=u.label(row,"Giờ  ·  "+time_label(shown),u.GOLD,14)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var reset_time=btn(row,"Về "+time_label(saved_minutes),clock_at.bind(saved_minutes),false,"Khôi phục giờ lúc mở Nội thất")
	reset_time.disabled=shown==saved_minutes
	for i in REVIEW_TIMES.size():
		if i%4==0:row=u.stack(rows)
		var value=REVIEW_TIMES[i]
		var option=btn(row,time_label(value),clock_at.bind(value),shown%1440==value)
		option.add_theme_font_size_override("font_size",13)
		option.custom_minimum_size=Vector2(0.,30.)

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
		if view.mode==1:time_controls()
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
		time_controls()
		row=u.stack(rows)
		btn(row,"Tô màu lựa chọn",toggle_flag.bind("tint_selection"),view.tint_selection,"Tắt để xem màu vật liệu và ánh sáng gốc")
		if r.has("recipe"):btn(row,"21h30 · Đêm",clock_at.bind(1290),lab.lighting.minutes==1290)
		if catalog.has_upper(r.place):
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
			view.point=r.b.to_global(catalog.level_anchor(r.place,level))
			view.extent=catalog.level_extent(r.place,level)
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
	rebuild()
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
	rebuild()
	refresh()

func _process(dt):
	if not choices.is_empty() and view.auto and view.solo and not busy and not drag:
		view.angle+=dt*.53
		view.orbit()

func handle(e):
	if busy:return true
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
		if e.keycode in [KEY_HOME,KEY_END,KEY_LEFT,KEY_RIGHT]:
			match e.keycode:
				KEY_HOME:page_to(0)
				KEY_END:page_to(choices.size()-1)
				KEY_LEFT:step(-1)
				KEY_RIGHT:step(1)
			return true
		if not e.echo:
			if choices.is_empty() and e.keycode not in [KEY_I,KEY_H]:return false
			match e.keycode:
				KEY_I:leave()
				KEY_H:hide_ui()
				KEY_F8:capture()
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
		if not e.pressed or choices.is_empty():return true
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
		if not view.solo and not choices.is_empty():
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

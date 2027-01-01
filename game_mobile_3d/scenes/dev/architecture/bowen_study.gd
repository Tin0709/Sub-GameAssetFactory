extends Node3D
## One isolated parcel inside ArchitectureLab. No district or world streaming.
const Kit=preload("street_kit.gd")
const Player=preload("../greyford_v2/jade_actor.gd")
const JadeSkin=preload("res://scripts/mechanic_lab_player_skin.gd")
const Shots=[
	["Toàn sân",Vector3(0,1.,2.55),-.45,.62,42.5],
	["Mặt tiền",Vector3(0,1.65,5.4),.055,.402,24.5],
	["Cổng",Vector3(.1,1.23,7.7),-.47,.46,13.8],
	["Vườn sau",Vector3(0,1.15,-8.3),2.77,.51,25.7],
	["Trên cao",Vector3(0,0,1.3),0.,1.565,44.],
	["Jade",Vector3.ZERO,PI/4.,.79,36.3]]
const HOURS=[930,1090,1230,490,720]
var lab
var player
var camera
var home
var hud
var tabs=[]
var lights=preload("creek/practicals.gd").new()
var mode=0
var time_index=0
var pivot=Vector3.ZERO
var yaw=0.
var pitch=0.
var distance=20.
var presentation=preload("res://scripts/world_map_presentation.gd").new()
var manual=false
var flight=preload("lab_flight.gd").new()
var flying:=false
var flight_button:Button
var return_angles:=Vector2.ZERO
var return_pivot:=Vector3.ZERO
var help:Label
var trees=[]


const Gardens=preload("../world/cp14/garden_sites.gd")
var parcel:String
var family:String
var spawn:Vector3

func open(root,id):
	parcel=id
	family=Gardens.family(id)
	lab=root
	camera=lab.camera
	get_viewport().msaa_3d=Viewport.MSAA_4X
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	lab.lighting.setup(lab.get_node("Atmosphere"),lab.get_node("Daylight"))
	lab.lighting.set_display(false,true)
	lab.lighting.east_west=true
	lab.lighting.env.fog_enabled=true
	lab.lighting.env.fog_depth_begin=57.
	lab.lighting.env.fog_depth_end=97.
	DisplayServer.window_set_title("Architecture Lab   /   "+family+"   •   Sân vườn riêng")
	add_child(presentation)
	presentation.begin(self)
	home=Gardens.create_home(id)
	add_child(home)
	Gardens.build_preview(home,id)
	spawn=Vector3(home.entrance,.05,minf(12.4,Gardens.curb_for(id)-2.75))
	home.param("finish_mode",2)
	home.param("reveal_mode",2)
	add_child(lights)
	lights.register([home])
	var p=Kit.new()
	add_child(p)
	p.add_child(p.solid)
	p.street_daylight=true
	p.wall(0,-.51,0,64.,1.,64.)
	for s in [-1.,1.]:
		p.wall(s*30.,1.5,0.,.3,4.,61.)
		p.wall(0.,1.5,s*30.,61.,4.,.3)
	preload("../world/plot_shade.gd").new().review_floor(home)
	var lawn=home.get_node("ReviewLawn")
	lawn.mesh.size=Vector3(220.,.19,220.)
	lawn.position.y=-.105
	if "--bare-bowen" not in OS.get_cmdline_user_args():
		Gardens.furnish(p,trees,home,Gardens.curb_for(id),false,id)
	lawn.material_override.shader=preload("bowen_lawn.gdshader")
	lawn.material_override.set_shader_parameter("contacts",ImageTexture.create_from_image(p.contacts))
	p.finish()
	p.clay.set_shader_parameter("preserve_shadows",true)
	var actors=Node3D.new()
	add_child(actors)
	player=Player.new()
	actors.add_child(player)
	player.scripted_input=true
	player.run_speed=4.35*1.25
	player.walk_speed=1.55*1.25
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	for m in player.find_children("*","MeshInstance3D",true,false):m.hide()
	var skin=JadeSkin.new()
	if player.primary_ready and skin.setup(player,"Jade"):
		presentation.setup()
		skin.show_skin(true)
	else:
		skin.free()
		push_error("Jade skin not available in "+family)
	player._reset_map_actor_at(spawn,.1)
	_controls()
	var view=get_tree().get_meta("garden_view",[0,0])
	get_tree().remove_meta("garden_view")
	set_hour(view[1])
	shot(view[0])

func _controls():
	hud=PanelContainer.new()
	lab.get_node("Interface").add_child(hud)
	var bg=StyleBoxFlat.new()
	bg.bg_color=Color("132321e9")
	bg.set_corner_radius_all(11)
	bg.set_content_margin_all(9)
	hud.add_theme_stylebox_override("panel",bg)
	hud.position=Vector2(14,14)
	var col=VBoxContainer.new()
	hud.add_child(col)
	var row=HBoxContainer.new()
	col.add_child(row)
	var picker=Button.new()
	picker.text="Đổi công trình  ▾"
	picker.tooltip_text="Chọn theo nhóm  ·  Ctrl + F tìm trong toàn bộ Lab"
	picker.focus_mode=Control.FOCUS_NONE
	picker.add_theme_font_size_override("font_size",14)
	picker.add_theme_color_override("font_color",Color("9ce6b8"))
	picker.pressed.connect(pick_building)
	row.add_child(picker)
	var lots=OptionButton.new()
	lots.name="YardPicker"
	lots.focus_mode=Control.FOCUS_NONE
	lots.add_theme_font_size_override("font_size",14)
	lots.tooltip_text="Đổi sân và giữ góc xem cùng thời điểm trong ngày"
	for lot in Gardens.SITES:
		lots.add_item(lot+"  ·  "+Gardens.family(lot))
		lots.set_item_metadata(lots.item_count-1,lot)
		if lot==parcel:lots.select(lots.item_count-1)
	lots.item_selected.connect(func(index):
		get_tree().set_meta("architecture_yard",lots.get_item_metadata(index))
		get_tree().set_meta("garden_view",[mode,time_index])
		leave())
	row.add_child(lots)
	flight_button=Button.new()
	flight_button.text="Bay tự do · G"
	flight_button.focus_mode=Control.FOCUS_NONE
	flight_button.add_theme_font_size_override("font_size",14)
	flight_button.tooltip_text=flight.HINT
	flight_button.pressed.connect(toggle_flight)
	row.add_child(flight_button)
	for i in Shots.size()+2:
		var b=Button.new()
		b.focus_mode=Control.FOCUS_NONE
		if i<Shots.size():
			b.text=Shots[i][0]
			b.pressed.connect(shot.bind(i))
		elif i==Shots.size():
			b.pressed.connect(cycle)
		else:
			b.text="Về Lab"
			b.pressed.connect(leave)
		b.add_theme_font_size_override("font_size",14)
		b.add_theme_color_override("font_disabled_color",Color("9ce6b8"))
		row.add_child(b)
		tabs.append(b)
	var label=Label.new()
	help=label
	label.add_theme_font_size_override("font_size",13)
	label.modulate=Color("dcdfce")
	label.text=" "+family.to_upper()+"    /    Kéo để xoay · Chuột phải để dời · Cuộn để zoom · C đi bộ · H ẩn bảng"
	col.add_child(label)
	get_viewport().size_changed.connect(resize)
	resize()

func resize():
	if not is_inside_tree():return
	hud.scale=Vector2.ONE*minf(1.,(get_viewport().get_visible_rect().size.x-28.)/maxf(720.,hud.size.x))

func pick_building(grouped:=true):
	get_tree().set_meta("architecture_pick_lot",grouped)
	leave()

func leave():
	set_process_input(false)
	get_tree().reload_current_scene()

func cycle():
	set_hour((time_index+1)%HOURS.size())

func set_hour(idx):
	time_index=idx
	var t=HOURS[idx]
	tabs[Shots.size()].text="%02d:%02d  · T"%[int(t/60.),t%60]
	lab.lighting.set_minutes(t)
	lab.lighting.env.fog_depth_begin=56.+maxf(distance-44.,0.)
	lab.lighting.env.fog_depth_end=95.+maxf(distance-44.,0.)
	lab.lighting.env.fog_density=1.
	lab.lighting.env.background_color=lab.lighting.env.fog_light_color
	home.param("night",1.-smoothstep(330.,460.,t)*(1.-smoothstep(1000.,1230.,t)))
	lights.last=Vector3.INF

func shot(i):
	flying=false
	mode=i
	var config=Shots[i]
	pivot=config[1]
	yaw=config[2]
	pitch=config[3]
	distance=config[4]
	if family!="Bowen" and Gardens.curb_for(parcel)>18. and mode in [0,4]:
		pivot.z=5.8
		distance=54.
	if (parcel=="SF-10" or parcel.begins_with("Ridge-")) and mode in [0,4]:
		pivot.z=5.2 if parcel=="Ridge-7" else 1.1
		distance=62. if mode==0 else 66.
	if i==5:camera.set_perspective(26.231283,.04,320.)
	else:frame_inspection()
	show_preset()
	_update_camera()

func frame_inspection():
	# Match the old 40-degree frame at the subject. Only deliberate zoom
	# changes the visible span. Moving across the lot never changes it.
	camera.set_orthogonal(2.*distance*tan(deg_to_rad(20.)),-18.,320.)

func show_preset():
	flight_button.text="Bay tự do · G"
	for j in Shots.size():tabs[j].disabled=j==mode
	help.text=" "+family.to_upper()+"    /    WASD di chuyển · Shift chạy · C xem sân · R về cổng · H ẩn bảng" if mode==5 else " "+family.to_upper()+"    /    WASD dời · Kéo xoay · Cuộn zoom · C đi bộ · H ẩn bảng"

func toggle_flight(restore:=false):
	lab.wake_camera()
	flying=not flying
	if flying:
		return_angles=Vector2(yaw,pitch)
		return_pivot=pivot
		for i in Shots.size():tabs[i].disabled=false
		flight_button.text="Dừng bay · G"
		flight_hint()
	else:
		if restore or mode==5:
			pivot=return_pivot
			yaw=return_angles.x
			pitch=return_angles.y
		show_preset()
		if not restore and mode!=5:tabs[mode].disabled=false
		_update_camera()

func flight_hint():
	help.text=" %.1f m/s · "%flight.speed+flight.HINT
	resize.call_deferred()

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.ctrl_pressed and e.keycode==KEY_F:
			pick_building(false)
			return
		if e.keycode>=KEY_1 and e.keycode<=KEY_6:shot(e.keycode-KEY_1)
		match e.keycode:
			KEY_G,KEY_F:toggle_flight()
			KEY_H:hud.visible=not hud.visible
			KEY_C:shot(0 if mode==5 and not flying else 5)
			KEY_R:player._reset_map_actor_at(spawn,.1)
			KEY_T:cycle()
			KEY_ESCAPE:
				if flying:toggle_flight(true)
				else:leave()
	if flying:
		if flight.scroll(e):flight_hint()
		var angles=flight.look(e,yaw,pitch)
		yaw=angles.x
		pitch=clampf(angles.y,.015,1.569)
		return
	if mode==5:return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			distance=clampf(distance*(.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.88),2.4,68.)
			frame_inspection()
	if e is InputEventMouseMotion:
		if e.button_mask&MOUSE_BUTTON_MASK_LEFT:
			yaw-=e.relative.x*.006
			pitch=clampf(pitch+e.relative.y*.006,.085,1.569)
		elif e.button_mask&(MOUSE_BUTTON_MASK_RIGHT|MOUSE_BUTTON_MASK_MIDDLE):
			var v=Vector3(-e.relative.x,0,-e.relative.y).rotated(Vector3.UP,yaw)
			pivot+=v*distance*.0011
			clamp_center()

func _physics_process(_delta):
	if manual:return
	var d=Vector2.ZERO
	if mode==5 and not flying:
		d=Input.get_vector("move_left","move_right","move_forward","move_backward").rotated(-yaw)
	player.requested_direction=d
	player.requested_run=Input.is_key_pressed(KEY_SHIFT)

func _update_camera():
	# Keep the inspected parcel in front of the studio fog at wide zoom.
	var offset=maxf(distance-44.,0.)
	lab.lighting.env.fog_depth_end=95.+offset
	lab.lighting.env.fog_depth_begin=56.+offset
	if mode==5 and not flying:
		pivot=player.showcase_display_position()+Vector3.UP*.36
	camera.position=pivot+Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*distance
	camera.look_at(pivot,Vector3.UP)
	# This study only loads one home. Its workbench, laundry and furniture
	# must stay visible through open sides and windows even with the roof on.
	home.observe(pivot if flying else player.position,mode==5,false,false,distance,true,camera.position)
	lights.focus(pivot,true,0,1.-smoothstep(330.,460.,HOURS[time_index])*(1.-smoothstep(1000.,1230.,HOURS[time_index])))
	if not trees.is_empty():preload("bowen_trees.gd").focus(trees[0][3],player.position,mode==5 and not flying)

func clamp_center():
	pivot=pivot.clamp(Vector3(-58.,.12-distance*sin(pitch),-58.),Vector3(58.,55.,58.))

func _process(_dt):
	if (flying or mode!=5) and lab.foreground:
		var travel:Vector3=flight.step(_dt,yaw)
		if not flying:travel.y=0.
		if not travel.is_zero_approx():
			pivot+=travel
			clamp_center()
			lab.active_until=Time.get_ticks_msec()+600
			if not flying:tabs[mode].disabled=false
	if flying or mode==5:lab.active_until=Time.get_ticks_msec()+600
	_update_camera()

extends Node3D
var lighting=preload("../architecture/study_light.gd").new()
var street=preload("explore.gd").new()
var valley=preload("valley.gd").new()
var mill={"paused":false}
var panel=Label.new()
var workbench=null
var args=OS.get_cmdline_user_args()
var mode="World"
var camera
var manual=false
var started=Time.get_ticks_msec()
func _ready():
	Engine.max_fps=120
	get_viewport().msaa_3d=Viewport.MSAA_2X
	get_window().focus_entered.connect(func():Engine.max_fps=120)
	get_window().focus_exited.connect(func():
		if args.is_empty():Engine.max_fps=30)
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	lighting.setup($Atmosphere,$Daylight)
	$Interface.add_child(panel)
	add_child(street)
	street.terrain=valley
	street.add_child(valley)
	for a in args:
		if a.begins_with("terrain="):mode=a.split("=")[1]
	if get_tree().has_meta("survey"):mode=get_tree().get_meta("survey")
	var cache="forkB" if mode=="World" else "trial"+mode
	if not FileAccess.file_exists("res://scenes/dev/world/"+cache+".cells"):
		var builder=ProjectSettings.globalize_path("res://scenes/dev/world/tiles.py")
		if not OS.has_feature("editor") or OS.execute("py",["-3",builder]+([] if mode=="World" else ["--trial"]))!=0:
			panel.text="CP11 · Build cache first. See scenes/dev/world/README.md"
			push_error(panel.text)
			return
	valley.setup(mode)
	street.prepare(self)
	camera=street.view
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	DisplayServer.window_set_title("The Creek   ·   Sycamore Fork    /    1996    ·    CP11")
	teleport(157,14)
	ui()
	set_hour(930)
	print("READY ",Time.get_ticks_msec()-started)
	for a in args:
		if a.begins_with("review="):
			if "postcard" in args or "audit" in args or "gallery" in args or "perf" in args or "walk" in args:
				await preload("inspection.gd").new().run(self,a.substr(7))
				get_tree().quit()
				return
			manual=true
			$Interface.hide()
			await preload("proof.gd").new().run(self,a.substr(7))
			get_tree().quit()
const PLACES={
	"Holloway Farm":[157,14],"Red Barn · H-72":[176,-6],"Mill Road":[238,24],
	"Sandstone · Đỉnh đồi":[276.5,-80.5],"Sycamore Creek":[217,-120],"Cầu gỗ":[214,-123],
	"Mercer Barn":[364,-88],"Pine Ridge":[334,-69],"Đồng lúa":[256,13],"Ao Holloway":[266,75],
	"Main Street":[-43,28],"Alder Foods":[-9, -8],"Red Finch":[48,15],"Creek Clinic":[-150,2],
	"Station 1":[-81,10],"Community Church":[14,30],"Pine Hollow Motel":[70,-31],
	"Nhà Miller":[55,32],"Elm Street":[-180,159],"Laurel":[-254,90],
	"Cầu Mill":[654,24],"Cầu County 6":[-46,-189],"High Meadow":[602,456],
	"Rừng thông":[-211,-420],"West Ridge":[-399,-118],"Đường mòn phía tây":[-379,171],
	"Đường ra phía đông":[1023,24],"Đồi phía bắc":[-105,-543],"Đồng cỏ phía nam":[249,576],"Mill Pond":[-33,77]}
var lens_id=0
var hud
var readout
var fly=Vector3.ZERO
var rate=14.
var labels
var focus=Vector3.ZERO
var marker=Vector3.INF
var lens_menu
var dropdown
var clock
var outbreak_button
var hour_label
var stats=false
var tick=0.
var last_ok=Vector3.ZERO

func spawn_height(x,z):
	var y=valley.ground(x,z)
	if mode=="World":
		if (abs(x-654)<14 and abs(z-24)<4) or (abs(x+46)<4 and abs(z+189)<14):y=0.
		if abs(x-214)<1.9 and abs(z+138)<16:y=1.55
		if abs(x+150)<36 and abs(z+16)<35:y=.28
	return y

func landing(x,z):
	var at=Vector2(x,z)
	var query=PhysicsShapeQueryParameters3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=.34
	capsule.height=1.65
	query.shape=capsule
	query.collision_mask=1
	query.exclude=[street.player.get_rid()]
	for i in 98:
		var step=at+Vector2.from_angle(i*2.4)*sqrt(float(i))*1.07
		var g=spawn_height(step.x,step.y)
		var pos=Vector3(step.x,g+.31,step.y)
		if not safe(pos):continue
		var key=Vector2i((step/50.).floor())*50
		if not valley.hits.has(key):continue
		var blocked=false
		for t in valley.flora.stands[key]:
			if step.distance_squared_to(Vector2(t.origin.x,t.origin.z))<1.65:
				blocked=true
				break
		if blocked:continue
		query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*.86)
		if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return pos
	return last_ok

func teleport(x,z):
	var pos=Vector3(x,spawn_height(x,z),z)
	valley.refresh(pos,true)
	street.plan.update_houses(pos,pos,false)
	pos=landing(x,z)
	street.player._reset_map_actor_at(pos,.19)
	street.target=pos
	street.cam_y=pos.y
	street.orbit=.54
	street.pitch=.65
	street.zoom=.88
	last_ok=pos
	set_camera(0)
	street.plan.update_houses(pos,camera.position,true)
	street.frame_view()

func set_camera(which):
	lens_id=which
	if lens_menu:lens_menu.select(which)
	street.player.set_physics_process(which<2)
	street.actor.visible=which==0
	street.eyes=which==1
	street.lens=[3,3,2,0,0][which]
	street.pitch=[.65,.061,.20,PI*.5,PI*.5][which]
	street.zoom=.726 if which==0 else 1.
	street.target=street.player.position
	if which==2:fly=street.target+Vector3.UP*5
	if which==3:fly=street.target
	if mode=="World" and street.plan.clinic and which<3:
		for ch in street.plan.clinic.find_children("*","MeshInstance3D",true,false):ch.visibility_range_end=247.
	if which==4:
		fly=Vector3(valley.offset.x+valley.span.x*.5,0,valley.offset.y+valley.span.y*.5)
	if which>=3 and mode=="World" and street.plan.clinic:
		for ch in street.plan.clinic.find_children("*","MeshInstance3D",true,false):ch.visibility_range_end=0
	valley.flora.overview.visible=which==4
	if labels:labels.visible=which==4
	street.lighting()
	if which==4 or which==3:camera.environment.fog_enabled=false
	valley.flora.mat.set_shader_parameter("follow",which==0)
	street.update_cover()

func cycle_state():
	street.command("age")
	var aged=street.plan.market.aged
	street.plan.outbreak.visible=aged
	valley.mat.set_shader_parameter("aged",aged)
	valley.flora.mat.set_shader_parameter("aged",aged)
	outbreak_button.text="Hậu dịch" if aged else "1996"
	set_hour(clock.value)
func set_hour(value):
	var mins=int(value)
	lighting.set_minutes(mins)
	street.lighting()
	if lens_id>=3:camera.environment.fog_enabled=false
	for l in street.plan.streetlamps:l.visible=not street.plan.market.aged and (mins<406 or mins>1090)
	hour_label.text="%02d:%02d"%[mins/60,mins%60]
	clock.set_value_no_signal(value)
func field():
	var f=StyleBoxFlat.new()
	f.bg_color=Color("102729ed")
	f.set_corner_radius_all(10)
	f.content_margin_left=13
	f.content_margin_right=13
	f.content_margin_top=9
	f.content_margin_bottom=9
	return f
func tool(row,control):
	row.add_child(control)
	control.focus_mode=Control.FOCUS_NONE
	return control
func ui():
	var wrap=PanelContainer.new()
	$Interface.add_child(wrap)
	wrap.position=Vector2(14,12)
	wrap.add_theme_stylebox_override("panel",field())
	hud=HBoxContainer.new()
	hud.add_theme_constant_override("separation",9)
	wrap.add_child(hud)
	var title=tool(hud,Label.new())
	title.text="THE CREEK"
	title.modulate=Color("a6e4b9")
	dropdown=tool(hud,OptionButton.new())
	for k in PLACES.keys().slice(0,PLACES.size() if mode=="World" else 10):dropdown.add_item(k)
	dropdown.item_selected.connect(func(i):
		var loc=PLACES.values()[i]
		teleport(loc[0],loc[1]))
	lens_menu=tool(hud,OptionButton.new())
	for n in ["Jade","Tầm mắt","Bay tự do","Từ trên","Bản đồ"]:lens_menu.add_item(n)
	lens_menu.item_selected.connect(set_camera)
	outbreak_button=tool(hud,Button.new())
	outbreak_button.text="1996"
	outbreak_button.pressed.connect(cycle_state)
	clock=tool(hud,HSlider.new())
	clock.custom_minimum_size.x=121
	clock.max_value=1439
	clock.value_changed.connect(set_hour)
	hour_label=tool(hud,Label.new())
	var terrain_menu=tool(hud,OptionButton.new())
	for n in ["World · 3 km²","A · Classic","B · Detailed","C · Hybrid"]:terrain_menu.add_item(n)
	terrain_menu.select(["World","A","B","C"].find(mode))
	terrain_menu.item_selected.connect(func(i):
		get_tree().set_meta("survey",["World","A","B","C"][i])
		get_tree().call_deferred("reload_current_scene"))
	readout=Label.new()
	$Interface.add_child(readout)
	readout.add_theme_stylebox_override("normal",field())
	readout.position=Vector2(14,73)
	readout.add_theme_font_size_override("font_size",14)
	readout.modulate=Color("d6ecdb")
	labels=preload("atlas.gd").new()
	labels.w=self
	labels.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$Interface.add_child(labels)
	labels.hide()

func _unhandled_input(e):
	if manual:return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_H:$Interface.visible=not $Interface.visible
			KEY_TAB:set_camera((lens_id+1)%5)
			KEY_F:set_camera(0 if lens_id==2 else 2)
			KEY_M:set_camera(0 if lens_id==4 else 4)
			KEY_N:cycle_state()
			KEY_P:stats=not stats
			KEY_T:set_hour((lighting.minutes+90)%1440)
			KEY_R:marker=focus if marker==Vector3.INF else Vector3.INF
			KEY_J:
				if lens_id in [2,3]:teleport(fly.x,fly.z)
			KEY_B:
				street.covered=not street.covered
				street.update_cover()
			KEY_ESCAPE:set_camera(0)
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and lens_id<3:
		street.orbit-=e.relative.x*.005
		street.pitch=clamp(street.pitch+e.relative.y*.005,.23 if lens_id==0 else -1.38,1.48)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and lens_id==4:
			var pos=camera.project_position(e.position,840)
			if safe(pos):teleport(pos.x,pos.z)
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			var factor=1.13 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else .89
			if lens_id==2:rate=clampf(rate/factor,2.,150.)
			else:street.zoom=clampf(street.zoom*factor,.34,2.7)
func safe(v):
	return Rect2(Vector2(valley.offset),Vector2(valley.span)).grow(-.73).has_point(Vector2(v.x,v.z))
func _physics_process(_dt):
	if not camera or manual:return
	var p=street.player
	if safe(p.position) and p.position.y> -9:
		if p.is_on_floor():last_ok=p.position
	else:p._reset_map_actor_at(last_ok,.19)

func _process(dt):
	if manual or not camera:return
	var pos=street.player.showcase_display_position()
	if lens_id<2:
		focus=pos
		street.target=pos
		street.cam_y=lerpf(street.cam_y,pos.y,1.-exp(-dt*17.))
		if lens_id==0:street.target.y=street.cam_y
		street.frame_view()
	else:
		if lens_id!=4:
			var v=Input.get_vector("move_left","move_right","move_forward","move_backward")
			var axis=Vector3(v.x,float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q)),v.y)
			if lens_id==2:axis=axis.rotated(Vector3.UP,street.orbit)
			var next=fly+axis*rate*dt*(4. if Input.is_key_pressed(KEY_SHIFT) else 1.)
			if safe(next):
				next.y=clampf(next.y,valley.ground(next.x,next.z)+.62,590.) if lens_id==2 else 0.
				fly=next
		focus=fly
		street.target=fly
		if lens_id==2:
			camera.set_perspective(59.,.065,710.)
			camera.transform=Transform3D(Basis(Vector3.UP,street.orbit)*Basis(Vector3.RIGHT,-street.pitch),fly)
		else:
			var aspect=get_viewport().get_visible_rect().size.aspect()
			var scale=maxf(valley.span.y,valley.span.x/aspect)*1.05 if lens_id==4 else street.zoom*168.
			camera.set_orthogonal(scale,.2,1200.)
			camera.transform=Transform3D(Basis(Vector3.RIGHT,-PI/2.),fly+Vector3.UP*(840. if lens_id==4 else 175.))
			if lens_id==4:labels.queue_redraw()
		street.update_cover()
	if lens_id!=4:valley.refresh(focus)
	street.plan.update_houses(focus,camera.position,lens_id==0)
	valley.flora.mat.set_shader_parameter("hero",pos)
	tick+=dt
	if tick>.2:
		tick=0.
		var suffix="" if marker==Vector3.INF else "    Δ %.1f m"%focus.distance_to(marker)
		readout.text=("WASD · Shift   /   Chuột phải xoay   /   M Bản đồ   F Bay   J Đến đây   R Đo   P FPS   H Ẩn"+suffix)
		if stats:
			readout.text+="\nX %.1f    Y %.1f    Z %.1f     ·     %d FPS    %d ô gần / %d chờ    %d draws    %d tris"%[focus.x,focus.y,focus.z,Engine.get_frames_per_second(),valley.near.size(),valley.queue.size(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]

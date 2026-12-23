extends "res://scenes/dev/greyford_v2/greyford.gd"
const Mall=preload("res://scenes/dev/eastgate/mall.gd")
const Patrol=preload("res://scenes/dev/eastgate/patrol.gd")
const ROUTES=[
	["Đài phun nước",Vector3(180,0,86.6),.22,.39,15.8,[Vector2(171,85),Vector2(191,83),Vector2(185,72)]],
	["Cửa nam",Vector3(180,0,154),.29,.34,17.6,[Vector2(175,146),Vector2(189,157),Vector2(183,165)]],
	["Nhà thuốc",Vector3(69,0,65.5),.24,.41,7.65,[Vector2(69,59),Vector2(77,67),Vector2(67,73)]],
	["Siêu thị",Vector3(181.7,0,41.7),.34,.49,10.5,[Vector2(180,46),Vector2(171,57),Vector2(188,57)]],
	["Khu ăn uống",Vector3(174,5.4,32),-.35,.4,9.7,[Vector2(180,29),Vector2(177,44),Vector2(184,49)]],
	["Rạp phim",Vector3(310,6.45,54),.24,.48,10.9,[Vector2(317,54),Vector2(303,59),Vector2(310,40)]],
	["Gia dụng",Vector3(24,5.4,54),.42,.46,10.2,[Vector2(24,44),Vector2(15,51),Vector2(24,60)]],
	["Ban công",Vector3(180,5.4,92.2),.29,.55,18.,[Vector2(169,92),Vector2(190,92),Vector2(181,105)]],
	["Nhận hàng",Vector3(180,0,-10),2.95,.51,15.,[Vector2(173,-13),Vector2(185,-18),Vector2(180,2)]],
	["Thể thao",Vector3(307,0,52),.47,.42,9.1,[Vector2(310,66),Vector2(318,74),Vector2(309,81)]],
	["Khu trò chơi",Vector3(225,5.4,92),3.45,.54,12.,[Vector2(232,91),Vector2(217,89),Vector2(225,99)]],
	["Bãi xe",Vector3(180,0,214),.27,.55,22.,[Vector2(180,207),Vector2(175,222),Vector2(188,214)]]
]
var mall:=Mall.new()
var last_cell:=Vector3i(999,999,999)
var active_parts:Array=[]
var hud_help:Label
var sky_light:=true
var upstairs:=false
func framing() -> Vector3:
	var depth:=clampf(zoom*(.52 if stage==0 else .31),1.,8.)
	return (Vector3.FORWARD.rotated(Vector3.UP,heading)*depth+Vector3.UP*zoom*(.112 if stage==1 else (.13 if stage==0 else .062)))*overview

func _ready() -> void:
	DisplayServer.window_set_title("Eastgate Mall    /    Greyford")
	town=mall
	district=mall
	add_child(presentation)
	presentation.begin(self)
	lighting()
	var ground:=StaticBody3D.new()
	ground.name="Ground"
	var collision:=CollisionShape3D.new()
	collision.name="Collision"
	collision.shape=BoxShape3D.new()
	collision.shape.size=Vector3(480,.6,340)
	collision.position=Vector3(180,-.30,110)
	ground.add_child(collision)
	add_child(ground)
	add_child(mall.build(1))
	add_child(cover)
	cover.town=mall
	ui()
	player=preload("res://scenes/dev/greyford_v2/jade_actor.gd").new()
	player.name="Jade"
	player.position=ROUTES[0][1]+Vector3.UP*.09
	$Actors.add_child(player)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	if not player.primary_ready:
		fail_lab()
		return
	presentation.setup()
	for mesh in player.find_children("*","MeshInstance3D",true,false):mesh.hide()
	jade=Appearance.new()
	if not jade.setup(player,"Jade"):
		fail_lab()
		return
	encounter=Patrol.new()
	encounter.enabled=false
	add_child(encounter)
	encounter.setup(self)
	toggle_mira()
	if not mira:
		fail_lab()
		return
	travel(0)
	print("EASTGATE_READY")

func fail_lab() -> void:
	push_error("Eastgate requires the local Greyford player and Mira assets")
	place.text="Thiếu dữ liệu nhân vật Greyford / Mira"
	player.process_mode=Node.PROCESS_MODE_DISABLED
	set_process(false)
	set_process_unhandled_input(false)

func ui() -> void:
	atlas=preload("res://scenes/dev/eastgate/directory.gd").new()
	atlas.lab=self
	atlas.hide()
	$HUD.add_child(atlas)
	atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atlas.z_index=10
	place=Label.new()
	place.position=Vector2(17,15)
	place.add_theme_font_size_override("font_size",15)
	place.add_theme_color_override("font_color",Color("ffdfaa"))
	place.add_theme_stylebox_override("normal",plate("102426df",10))
	$HUD.add_child(place)
	hud_help=Label.new()
	hud_help.add_theme_stylebox_override("normal",plate("102426dd",9))
	hud_help.add_theme_font_size_override("font_size",14)
	hud_help.text="  M   Bản đồ      1–9 / Tab   Đổi khu      Chuột phải   Xoay      Cuộn   Zoom      G   Ánh sáng      Z   Zombie      X   Kiếm      E   Chém      H   Ẩn HUD  "
	$HUD.add_child(hud_help)
	hud_help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hud_help.position.y-=16

func lighting() -> void:
	var sky:=WorldEnvironment.new()
	env=Environment.new()
	sky.environment=env
	add_child(sky)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("abc0c3")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b3c6db")
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.09
	env.tonemap_white=4.
	env.glow_enabled=true
	env.glow_bloom=.035
	env.glow_intensity=.54
	env.glow_hdr_threshold=1.15
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=52.
	env.fog_depth_end=98.
	env.fog_light_color=Color("abbec2")
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-55,-31,0)
	sun.light_color=Color("ffdfb0")
	sun.shadow_enabled=true
	sun.shadow_blur=1.22
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=83.
	sun.shadow_bias=.039
	sun.shadow_normal_bias=.19
	add_child(sun)
	camera.near=8.
	camera.far=115.
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	get_viewport().msaa_3d=Viewport.MSAA_4X
	portrait=OmniLight3D.new()
	portrait.light_cull_mask=2
	portrait.light_color=Color("ffe0be")
	portrait.light_energy=1.85
	portrait.omni_range=4.2
	add_child(portrait)
	for j in 26:
		var l:=OmniLight3D.new()
		l.omni_attenuation=1.09
		l.light_specular=.32
		l.hide()
		room_lamps.append(l)
		add_child(l)
	weather()

func weather() -> void:
	env.ambient_light_energy=.273 if sky_light else .112
	sun.light_energy=1.52 if sky_light else .29
	sun.light_color=Color("ffdfb0" if sky_light else "82a8d1")
	env.fog_light_color=Color("abbec2" if sky_light else "3b586a")

func travel(k:int) -> void:
	atlas.hide()
	stage=posmod(k,ROUTES.size())
	entry=ROUTES[stage][1]+Vector3.UP*.068
	_release_sword()
	player._reset_map_actor_at(entry,PI)
	mira.sword.reset()
	encounter.restart()
	follow_floor=entry.y
	upstairs=entry.y>4.
	heading=ROUTES[stage][2]
	tilt=ROUTES[stage][3]
	zoom=ROUTES[stage][4]
	camera.size=zoom
	last_cell=Vector3i(999,999,999)
	overview=1.
	pivot=entry+Vector3.UP*1.25+framing()
	aim()
	update_view(0.,true)

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_M or (atlas.visible and event.keycode==KEY_ESCAPE):
			_release_sword()
			$HUD.show()
			atlas.visible=not atlas.visible
			encounter.refresh()
			get_viewport().set_input_as_handled()
			return
		if atlas.visible and event.keycode==KEY_H:return
		if event.keycode>=KEY_1 and event.keycode<=KEY_9:
			travel(event.keycode-KEY_1)
			return
		match event.keycode:
			KEY_TAB:travel(stage+(-1 if event.shift_pressed else 1))
			KEY_R:travel(stage)
			KEY_G:
				sky_light=not sky_light
				weather()
			KEY_H:$HUD.visible=not $HUD.visible
			KEY_Z:
				encounter.enabled=not encounter.enabled
				travel(stage)
			KEY_X,KEY_N,KEY_E:super._unhandled_input(event)
	elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		heading-=event.relative.x*.007
		tilt=clampf(tilt+event.relative.y*.005,.28,1.24)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:zoom=maxf(4.,zoom*.88)
			MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(36.,zoom/.88)
			MOUSE_BUTTON_LEFT:super._unhandled_input(event)

func _process(dt:float) -> void:
	var p:Vector3=presentation.player_position()
	if player.global_position.y< -3.:travel(stage);return
	if player.is_on_floor() or player.smooth_step_active:follow_floor=player.position.y
	if p.distance_to(entry)>.45 or absf(heading-ROUTES[stage][2])>.05 or absf(zoom-ROUTES[stage][4])>.2:
		overview=move_toward(overview,0.,dt*1.29)
	var target:=Vector3(p.x,follow_floor+1.25+smoothstep(11.,22.,zoom)*.72,p.z)+framing()
	pivot+=mira.planar_travel(p)*.74
	pivot=pivot.lerp(target,1.-exp(-13.*dt))
	camera.size=lerpf(camera.size,zoom,1.-exp(-12.*dt))
	aim()
	update_view(dt)
	encounter.present(dt)
	if encounter.vitals and not encounter.enabled:encounter.vitals.hide()
	mira.present(dt,p)
	portrait.position=p+camera.global_basis.z*1.5+Vector3.UP*1.52
	var kick:=mira.sword.camera_kick() if _armed() else Vector3.ZERO
	camera.h_offset=camera.global_basis.x.dot(kick)
	camera.v_offset=camera.global_basis.y.dot(kick)
	if atlas.visible:atlas.queue_redraw()
	var nearest:=0
	var distance:=INF
	for i in ROUTES.size():
		var v:Vector3=ROUTES[i][1]-p
		v.y*=6.
		if v.length_squared()<distance:
			nearest=i
			distance=v.length_squared()
	place.text="  EASTGATE     /     %02d    %s      ·      Tầng %d     " % [nearest+1,ROUTES[nearest][0],2 if upstairs else 1]

func refresh_zone(p:Vector3) -> void:
	active_parts.clear()
	for record in mall.chunks:
		var mesh:MeshInstance3D=record[0]
		var a:AABB=record[1]
		var near:=a.intersects(AABB(p-Vector3(58,19,58),Vector3(116,38,116)))
		mesh.visible=near
		if near:active_parts.append(record)
	var lights:Array=[]
	for row in mall.bulbs:
		var delta:Vector3=row[0]-p
		if absf(delta.y)>5. or delta.y<-.5:continue
		if delta.length_squared()<900.:lights.append(row)
	lights.sort_custom(func(a,b):return p.distance_squared_to(a[0])<p.distance_squared_to(b[0]))
	for j in room_lamps.size():
		var l:=room_lamps[j]
		l.visible=j<lights.size()
		if not l.visible:continue
		var row:Array=lights[j]
		l.position=row[0]
		l.light_color=row[1]
		l.light_energy=row[2]
		l.omni_range=row[3]

func update_view(_dt:float,_switching:=false) -> void:
	var p:=Vector3(player.position.x,follow_floor,player.position.z)
	var eye:=player.position+Vector3.UP*1.03
	var dir:=camera.global_basis.z
	var flat:=Vector3(dir.x,0,dir.z).normalized()
	if p.y>4.2:upstairs=true
	if p.y<3.2:upstairs=false
	inside=false
	for r:Rect2 in Mall.PAD:
		if r.has_point(Vector2(p.x,p.z)):inside=true
	var cell:=Vector3i(floori(p.x/4),floori(p.y*.5),floori(p.z/4))
	if cell!=last_cell:
		last_cell=cell
		refresh_zone(p)
	for item in active_parts:
		var m:MeshInstance3D=item[0]
		var b:AABB=item[1]
		var mode:String=item[2]
		var hidden:=false
		var front:float=(item[4]-p).dot(flat)
		if mode=="facade":
			hidden=inside and b.grow(.6).intersects_segment(eye,eye+dir*36.)!=null
		elif mode=="roof" or mode=="overhead" or b.position.y>11.:
			hidden=(inside and (mode!="overhead" or front>0.)) or b.grow(.4).intersects_segment(eye,eye+dir*36.)!=null
		elif mode=="canopy":
			hidden=(inside and flat.z>0.) or b.grow(.6).intersects_segment(eye,eye+dir*36.)!=null
		elif mode=="balustrade":
			hidden=absf(p.z-b.get_center().z)<4.5 and b.position.x-.25<p.x and b.end.x+.25>p.x and absf(flat.z)>.35 and (b.get_center().z-p.z)*flat.z>0.
		elif mode=="ceiling":
			hidden=inside
		elif item[3]==1 and not upstairs and inside:
			# Across an atrium the far balcony remains visible behind the player.
			hidden=not (absf(p.x-180)<22 and absf(p.z-78)<14 and (
				(flat.z>.6 and b.end.z<66.5) or (flat.z<-.6 and b.position.z>89.5)
				or (flat.x>.6 and b.end.x<158.5) or (flat.x<-.6 and b.position.x>201.5)))
		elif mode in ["wall","pane","rim","plant"] or (mode in ["shop","stock","gallery"] and maxf(b.size.x,b.size.z)<6.):
			hidden=b.grow(.42).intersects_segment(eye,eye+dir*32.)!=null
			if mode=="wall" and front>0.:
				hidden=hidden or b.grow(.49).intersects_segment(eye+Vector3.UP*.56,eye+Vector3.UP*.56+dir*32.)!=null
		if mode=="pane":
			m.visible=not hidden
		else:
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hidden else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

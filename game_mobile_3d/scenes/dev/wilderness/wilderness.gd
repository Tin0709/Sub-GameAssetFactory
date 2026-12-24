extends Node3D
const Cottage=preload("res://scenes/dev/wilderness/cottage.gd")
const Windmill=preload("res://scenes/dev/wilderness/windmill.gd")
var mill:Windmill
var mill_view:=false
const Pasture=preload("res://scenes/dev/wilderness/meadow.gd")
const SkyField=preload("res://scripts/world_map_ambient_recipe.gd")
const Appearance=preload("res://scripts/mechanic_lab_player_skin.gd")
const Hero=preload("res://scenes/dev/greyford_v2/jade_actor.gd")
const Cover=preload("res://scenes/dev/wilderness/grass.gd")
const Presentation=preload("res://scripts/world_map_presentation.gd")
const Catalog=preload("res://scenes/dev/building/building_lab.gd")
const Building=preload("res://scenes/dev/building/building_lab_clinic.gd")
const Doors=preload("res://scenes/dev/building/building_lab_doors.gd")
var red:Building
var doors:=Doors.new()
var roots_path:=""
const VIEWS=[
	[Vector3(-8.7,.1,11.6),-.514,-.046,6.04],
	[Vector3(-4.,.1,8.),-.29,-.073,5.32],
	[Vector3(12.7,.1,4.1),1.12,-.064,4.82],
	[Vector3(4.1,.1,-10.8),2.86,-.054,5.63],
	# Matched marks, 26.5 m from each ridge centre. No auto-fit.
	[Vector3(0.,.1,26.5),0.,-.129,6.8],
	[Pasture.RIDGE+Vector3(0.,.1,26.5),0.,-.129,6.8],
	[Pasture.SITE+Vector3(1.5,.18,4.62)*Pasture.BLOCK,0.,.54,3.45],
	[Vector3(14.5,.1,35.),0.,-.028,9.],
	[Vector3(Pasture.GATE.x,.1,Pasture.GATE.y+7.6),.66,-.172,6.25],
	[Cover.CENTRE+Vector3(-1.65,.1,3.75),-.21,.16,5.35],
	[Cover.CENTRE+Vector3(0.,.1,0.),PI*.25,.70,7.],
	[Pasture.MILL+Vector3(4.4,.14,2.7)*Pasture.BLOCK,-.74,.675,11.4],
	[Pasture.MILL+Vector3(-6.,.12,8.),-.6,-.11,6.2],
	[Vector3(-1.,.1,6.),-.14,-.094,3.85]]
var presentation:=Presentation.new()
var cottage:=Cottage.new()
var town:=Pasture.new()
var cover:=Cover.new()
var player:Hero
var jade:Appearance
var sun:=DirectionalLight3D.new()
var env:=Environment.new()
var glow:=OmniLight3D.new()
var yaw:=0.
var pitch:=0.
var distance:=0.
var zoom:=0.
var floor_height:=0.

var smoke:Array[MeshInstance3D]=[]
var flow_time:=0.
var probe:=PhysicsShapeQueryParameters3D.new()
var still:=false
var bush_view:=false
var sample_panel:PanelContainer
var finish_label:Label
var finish_timer:Timer
@onready var camera:Camera3D=$View
@onready var normal_fov:=camera.fov

func _ready()->void:
	DisplayServer.window_set_title("Wilderness   /   The First Cottage")
	add_child(presentation)
	presentation.begin(self)
	light()
	load_summer_house()
	mill=Windmill.new()
	if mill.setup():
		add_child(mill)
		town.has_mill=true
	else:
		mill.free()
		mill=null
	add_child(town.build_meadow())
	$Hollow/Ground.reparent(self)
	add_child(cottage.build())
	if mill:cottage.use_atlas(mill.surface.get_shader_parameter("atlas"))
	for p in cottage.lamps:
		var l:=OmniLight3D.new()
		l.position=p
		l.light_color=Color("ffb152")
		l.light_energy=1.27
		l.omni_range=2.12
		l.light_specular=.25
		add_child(l)
	chimneys()
	player=Hero.new()
	player.name="Jade"
	player.position=VIEWS[0][0]
	$Actors.add_child(player)
	# Set these after the source controller applies its own profile in _ready.
	# Jade's LocalStride derives animation phase from actual travel in metres.
	player.run_speed=4.8
	player.walk_speed=1.55
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	if not player.primary_ready:
		missing()
		return
	presentation.setup()
	for m in player.find_children("*","MeshInstance3D",true,false):m.hide()
	jade=Appearance.new()
	if not jade.setup(player,"Jade"):
		jade.free()
		missing()
		return
	jade.show_skin(true)
	for m in jade.meshes:m.set_layer_mask_value(2,true)
	cover.town=town
	add_child(cover)
	if not cover.grow(player,[]):push_warning("Check private ForestA1 bundle in MD2_RESEARCH_ROOT")
	elif red:cover.plant_yard(roots_path,red.global_transform)
	var sphere:=SphereShape3D.new()
	sphere.radius=.22
	probe.shape=sphere
	probe.collision_mask=1
	player.collision_mask=1
	probe.exclude=[player.get_rid()]
	info()
	reset_view(0)
	print("WILDERNESS_READY Jade=",jade.meshes.size()," cover=",cover.live.size()," terrain=",town.groves.size())

func load_summer_house()->void:
	for entry in Catalog.BUILDINGS:
		if entry.id!="red_summer_house":continue
		var model:=Building.new()
		var result:=model.load_model(entry.file,[],false,3.42,[],2.78,[],entry.vertex_tints,PackedStringArray(),entry.private_md2)
		if result!=OK:
			model.free()
			push_warning("Red Summer House: "+error_string(result))
			return
		red=model
		red.name="RedSummerHouse"
		red.scale=Vector3.ONE*Pasture.BLOCK
		red.position=Pasture.SITE
		add_child(red)
		add_child(doors)
		doors.index_clinic(red)
		town.summer_house=true
		roots_path=Building.model_path(entry.file,entry.private_md2).get_base_dir().path_join(entry.grass_roots)
		return

func toggle_doors()->void:
	if not red:return
	for door in doors.assemblies.values():
		if door.global_position.distance_to(player.global_position)<Doors.USE_REACH*Pasture.BLOCK:
			doors.use_pointed(player,{"object":door})

func missing()->void:
	push_error("Missing local Jade / player data")
	var label:=Label.new()
	label.text="Thiếu dữ liệu Jade trong MD2 Research"
	$HUD.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	player.process_mode=Node.PROCESS_MODE_DISABLED
	set_process(false)
	set_process_unhandled_input(false)

func info()->void:
	var help:=Label.new()
	help.text="WASD  Di chuyển     Shift  Đi chậm     Space  Nhảy     Chuột phải  Xoay     Cuộn  Zoom     F  Ẩn Jade     H  Ẩn phím\n"
	help.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if cottage.atlas_material:
		help.text+="C  Cận cảnh nhà gỗ     U  Nhà cũ / mới     I  Màu atlas / lưới UV / hoàn chỉnh\n"
		make_inspector()
	help.text+="M  Góc ảnh cối xay     N  Đến sân     P  Dừng / quay cánh     T  Có sáng / không đổ bóng / khối\n" if mill else "Thiếu mô hình cối xay PlainsA1 trong MD2 Research\n"
	help.text+="0  Bên bụi lá     B  Góc trên cao     R  Trở về nhà gỗ\n"
	help.text+="1–4  Nhà gỗ     5 / 6  Cùng khoảng cách     7  Cửa nhà đỏ     8  Cả hai nhà     9  Cổng vườn     E  Mở / đóng cửa" if red else "1–4  Nhà gỗ     Thiếu dữ liệu Red Summer House trong MD2 Research"
	help.add_theme_font_size_override("font_size",14)
	var pad:=StyleBoxFlat.new()
	pad.bg_color=Color("16211bc9")
	pad.set_content_margin_all(9)
	pad.set_corner_radius_all(4)
	help.add_theme_stylebox_override("normal",pad)
	$HUD.add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	help.position.y-=14
	$HUD.hide()

func make_inspector()->void:
	var layer:=CanvasLayer.new()
	layer.name="JoineryReview"
	add_child(layer)
	var pad:=StyleBoxFlat.new()
	pad.bg_color=Color("14211df2")
	pad.set_corner_radius_all(6)
	pad.set_content_margin_all(12)
	finish_label=Label.new()
	finish_label.position=Vector2(18,18)
	finish_label.add_theme_stylebox_override("normal",pad)
	layer.add_child(finish_label)
	finish_label.hide()
	finish_timer=Timer.new()
	finish_timer.one_shot=true
	finish_timer.timeout.connect(finish_label.hide)
	layer.add_child(finish_timer)
	sample_panel=PanelContainer.new()
	sample_panel.position=Vector2(18,18)
	sample_panel.add_theme_stylebox_override("panel",pad)
	var rows:=VBoxContainer.new()
	sample_panel.add_child(rows)
	var title:=Label.new()
	title.name="Mode"
	rows.add_child(title)
	for entry in [["Vân gỗ",Cottage.TIMBER],["Đầu dầm",Cottage.RINGS],["Đá",Cottage.STONE_TILE],["Tường sáng",Cottage.PLASTER],["Ván mái",Cottage.THATCH],["Gạch",Cottage.FIRED]]:
		var row:=HBoxContainer.new()
		rows.add_child(row)
		var sample:=AtlasTexture.new()
		sample.atlas=cottage.atlas_material.get_shader_parameter("atlas")
		sample.region=Rect2(entry[1],Vector2(16,16))
		var image:=TextureRect.new()
		image.texture=sample
		image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		image.custom_minimum_size=Vector2(32,32)
		row.add_child(image)
		var label:=Label.new()
		label.text="  %s   %d, %d"%[entry[0],entry[1].x,entry[1].y]
		label.add_theme_font_size_override("font_size",14)
		row.add_child(label)
	layer.add_child(sample_panel)
	sample_panel.hide()

func change_finish(index:int)->void:
	if not cottage.atlas_material:return
	cottage.set_finish(index)
	sample_panel.visible=index>1
	finish_label.visible=index<=1
	if index<=1:
		finish_label.text="Nhà gỗ   /   Vân cũ" if index==0 else "Nhà gỗ   /   UV theo thớ gỗ"
		finish_timer.start(1.7)
	else:
		var title:=sample_panel.find_child("Mode",true,false) as Label
		title.text="PlainsA1   /   128 × 128" if index==2 else "UV   /   16 px mỗi block"

func light()->void:
	var atmosphere:=WorldEnvironment.new()
	atmosphere.environment=env
	add_child(atmosphere)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("b9d2ef")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.sky=SkyField.create_sky()
	env.ambient_light_sky_contribution=1.
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	SkyField.update_sky(env.sky.sky_material,Color("c3d5f6"),.47)
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.14
	env.tonemap_white=4.4
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=13.
	env.fog_depth_end=372.
	env.fog_depth_curve=.86
	env.fog_light_color=Color("adbfdc")
	env.fog_light_energy=1.
	env.fog_sun_scatter=.18
	env.glow_enabled=true
	env.glow_intensity=.55
	env.glow_bloom=.021
	env.glow_hdr_threshold=1.06
	sun.rotation_degrees=Vector3(-28,-84,0)
	sun.light_color=Color("ffdbad")
	sun.light_energy=1.97
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=73.
	sun.shadow_blur=1.32
	sun.shadow_normal_bias=.25
	sun.shadow_bias=.04
	sun.directional_shadow_blend_splits=true
	add_child(sun)
	get_viewport().msaa_3d=Viewport.MSAA_4X
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	var dome:=MeshInstance3D.new()
	var shell:=SphereMesh.new()
	shell.radius=460
	shell.height=920
	dome.mesh=shell
	dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky_mat:=ShaderMaterial.new()
	sky_mat.shader=preload("res://scenes/dev/wilderness/haze.gdshader")
	sky_mat.set_shader_parameter("sun_ray",sun.global_basis.z)
	dome.material_override=sky_mat
	add_child(dome)
	glow.light_cull_mask=2
	glow.light_color=Color("ffe5c4")
	glow.light_energy=.62
	glow.omni_range=4.2
	add_child(glow)

func chimneys()->void:
	var particle:=BoxMesh.new()
	var soot:=StandardMaterial3D.new()
	soot.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	soot.albedo_color=Color("ede8e2a9")
	soot.roughness=1.
	particle.material=soot
	for j in Cottage.FLUES.size()*6:
		var m:=MeshInstance3D.new()
		m.mesh=particle
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		smoke.append(m)

func breeze(dt:float)->void:
	flow_time+=dt
	for i in smoke.size():
		var t:=fposmod(flow_time*.198+i*.166667+.075*(i/6),1.)
		var m:=smoke[i]
		m.position=Cottage.FLUES[i/6]+Vector3(.86*t*t+.152*sin(t*13.+i),.06+3.05*t,.14*cos(i+7*t))
		m.scale=Vector3.ONE*(.147+.41*t)*(.91+.15*sin(i*4.))
		m.transparency=1.-smoothstep(0.,.135,t)*(1.-smoothstep(.36,1.,t))

func reset_view(index:int)->void:
	if index in [11,12] and not mill:
		$HUD.show()
		return
	if index in [4,5,6,7,8] and not red:
		$HUD.show()
		return
	mill_view=index==11
	if index in [5,6,8,9,10,11,12] and cottage.finish>=2:change_finish(1)
	camera.fov=54. if index==12 else normal_fov
	if mill:
		mill.paused=mill_view
		if mill_view:mill.fan.rotation.z=Windmill.PHOTO_ANGLE
	bush_view=index==10
	var v:Array=VIEWS[index]
	yaw=v[1]
	pitch=v[2]
	zoom=v[3]
	distance=zoom
	var p:Vector3=v[0]
	if index!=6:p.y+=town.rise(p.x,p.z)
	player._reset_map_actor_at(p,yaw+PI)
	floor_height=p.y-.1

	cover.refresh(p,true)
	look(p,0.)

func _unhandled_input(e:InputEvent)->void:
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		yaw-=e.relative.x*.005
		pitch=clampf(pitch+e.relative.y*.004,-.74,1.19)

	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(1.65,zoom*.895)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(12.,zoom/.895)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode>=KEY_1 and e.keycode<=KEY_9:reset_view(e.keycode-KEY_1)
		if e.keycode==KEY_0:reset_view(9)
		if e.keycode==KEY_B:reset_view(9 if bush_view else 10)
		if e.keycode==KEY_M:reset_view(11)
		if e.keycode==KEY_N:reset_view(12)
		if e.keycode==KEY_P and mill:mill.paused=not mill.paused
		if e.keycode==KEY_T and mill:mill.toggle_texture()
		if e.keycode==KEY_C:reset_view(13)
		if e.keycode==KEY_U:change_finish(1 if cottage.finish==0 else 0)
		if e.keycode==KEY_I:change_finish(1 if cottage.finish==3 else maxi(2,cottage.finish+1))
		if e.keycode==KEY_E:toggle_doors()
		if e.keycode==KEY_R:
			still=false
			reset_view(0)
		if e.keycode==KEY_H:$HUD.visible=not $HUD.visible
		if e.keycode==KEY_F:still=not still

func look(p:Vector3,dt:float)->void:
	var orbit:=Basis(Vector3.UP,yaw)
	var arm:=orbit*Vector3(0.,sin(pitch),cos(pitch))
	if mill_view and p.distance_to(Pasture.MILL)>8.:
		mill_view=false
		mill.paused=false
		pitch=.18
		zoom=5.9
	if mill_view:
		pitch=maxf(pitch,.025)
		arm=orbit*Vector3(0.,sin(pitch),cos(pitch))
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=zoom
		var centre:=Vector3(.15,4.34,1.98).lerp(mill.fan.position,1.-smoothstep(2.,10.,zoom))
		camera.global_position=Pasture.MILL+centre*Pasture.BLOCK+arm*13.
		camera.global_transform.basis=orbit*Basis(Vector3.RIGHT,-pitch)
		glow.position=p+arm*1.7+Vector3.UP*1.81
		jade.visible=not still
		glow.visible=jade.visible
		return
	if bush_view and p.distance_to(Cover.CENTRE)>4.5:
		bush_view=false
		pitch=.24
		zoom=4.9
	if bush_view:
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=zoom*.77
		camera.global_position=Vector3(p.x,floor_height+.66,p.z)+arm*8.+orbit*Vector3(-.36,0.,.7)
		camera.global_transform.basis=orbit*Basis(Vector3.RIGHT,-pitch)
		glow.position=p+arm*1.7+Vector3.UP*1.81
		jade.visible=not still
		glow.visible=jade.visible
		return
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	var eye:=Vector3(p.x,floor_height+1.65,p.z)
	var motion:=arm*zoom+orbit.x*minf(.235*zoom,1.47)
	probe.transform=Transform3D(Basis.IDENTITY,eye)
	probe.motion=motion
	var space:=get_world_3d().direct_space_state
	var max_arm:float=space.cast_motion(probe)[0]*motion.length()
	var want:=minf(motion.length(),max_arm)
	distance=minf(want,lerpf(distance,want,1.-exp(-9.*dt))) if dt>0. else want
	camera.global_position=eye+motion.normalized()*distance
	camera.global_transform.basis=orbit*Basis(Vector3.RIGHT,-pitch)
	glow.position=p+arm*1.7+Vector3.UP*1.81
	jade.visible=not still and distance>.79
	glow.visible=jade.visible

func _process(dt:float)->void:
	if player.position.y< -10.:reset_view(0)
	var p:=presentation.player_position()
	if player.is_on_floor() or player.smooth_step_active:
		floor_height=lerpf(floor_height,p.y,1.-exp(-15.*dt))
	look(p,dt)
	cover.refresh(p,false)
	breeze(dt)

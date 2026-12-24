extends Node3D
const SkyField=preload("res://scripts/world_map_ambient_recipe.gd")
const Appearance=preload("res://scripts/mechanic_lab_player_skin.gd")
const Valley=preload("valley.gd")
const Hero=preload("hiker.gd")
const STOPS:=[0.,82.,149.,237.]
var presentation:=preload("res://scripts/world_map_presentation.gd").new()
var land:=Valley.new()
var forest:=preload("forest.gd").new()
var cover:=preload("understory.gd").new()
var camp:=preload("camp.gd").new()
var player:Hero
var jade:Appearance
var sun:=DirectionalLight3D.new()
var env:=Environment.new()
var glow:=OmniLight3D.new()
var sky_dome:=MeshInstance3D.new()
var probe:=PhysicsShapeQueryParameters3D.new()
var cycle:=preload("sun_cycle.gd").new()
var clock:=preload("clock.gd").new()
var still:=false
var aerial:=false
var floor_height:=0.
var yaw:=0.
var pitch:=.2
var distance:=5.
var zoom:=5.
var saved_fps:=Engine.max_fps
var cap:=60
var idle:=0.
var help:=Label.new()
var ready_to_walk:=false
var overview_active:=false
@onready var camera:Camera3D=$View

func _ready()->void:
	DisplayServer.window_set_title("First Morning    /    Jade    ·    H  Trợ giúp")
	Engine.max_fps=cap
	add_child(presentation)
	presentation.begin(self)
	light()
	var source:=preload("res://scenes/dev/wilderness/windmill.gd").private_source()
	add_child(land)
	land.build(source.root)
	add_child(forest)
	add_child(camp.build(land))
	camp.sunbreaks(land)
	add_child(cover)
	$HUD.add_child(help)
	help.position=Vector2(22.,20.)
	help.add_theme_font_size_override("font_size",17)
	help.add_theme_constant_override("outline_size",6)
	help.add_theme_color_override("font_outline_color",Color("132329cc"))
	help.text="Kiểm tra dữ liệu riêng trong MD2_RESEARCH_ROOT"
	if not forest.grow(land,source.root):return
	player=Hero.new()
	player.name="Jade"
	$Actors.add_child(player)
	player.run_speed=4.8
	player.walk_speed=1.55
	player.floor_snap_length=.265
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	player.collision_mask=1
	if not player.primary_ready:return
	presentation.setup()
	for m in player.find_children("*","MeshInstance3D",true,false):m.hide()
	jade=Appearance.new()
	if not jade.setup(player,"Jade"):
		jade.free()
		return
	jade.show_skin(true)
	for m in jade.meshes:m.set_layer_mask_value(2,true)
	cover.land=land
	if not cover.grow(player):push_warning("Missing private Forest cover")
	var sphere:=SphereShape3D.new()
	sphere.radius=.21
	probe.shape=sphere
	probe.collision_mask=1
	probe.exclude=[player.get_rid()]
	help.hide()
	$HUD.add_child(clock)
	clock.changed.connect(_set_time)
	clock.select(0)
	ready_to_walk=true
	travel(0)
	print("FIRST_MORNING blocks=",Valley.SIDE," trees=",forest.count," species=",cover._meshes.size()," lighting=",cover._lighting.active)

func _set_time(value:int)->void:
	idle=0.
	cycle.apply(self,value)

func _exit_tree()->void:
	Engine.max_fps=saved_fps

func travel(index:int)->void:
	var t:float=STOPS[index]
	var x:=Valley.trail(t)
	var at:=land.point(x,-t) if index else Vector3(-2.74,0.,3.48)
	yaw=-atan2(Valley.trail(t+6.)-x,6.) if index else -.32
	if index==3:yaw=.23
	pitch=.27 if index else .278
	zoom=4.45 if index else 4.65
	aerial=false
	still=false
	player.steps.reset()
	player._reset_map_actor_at(at+Vector3.UP*.072,yaw+PI)
	floor_height=at.y
	cover.refresh(at,true)
	look(at,0.)

func _unhandled_input(e:InputEvent)->void:
	if not ready_to_walk:return
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		yaw-=e.relative.x*.005
		pitch=clampf(pitch+e.relative.y*.004,-.65,1.2)
		idle=0.
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(1.65,zoom*.895)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(12.,zoom/.895)
		idle=0.
	elif e is InputEventKey and e.pressed and not e.echo:
		idle=0.
		if e.keycode>=KEY_1 and e.keycode<=KEY_4:travel(e.keycode-KEY_1)
		match e.keycode:
			KEY_T:clock.visible=not clock.visible
			KEY_LEFT:clock.slider.value-=1
			KEY_RIGHT:clock.slider.value+=1
			KEY_R:travel(0)
			KEY_F:still=not still
			KEY_H:help.visible=not help.visible
			KEY_Z:cap=120 if cap==60 else 60
			KEY_B:aerial=not aerial

func _process(dt:float)->void:
	if not ready_to_walk:return
	var p:=presentation.player_position()
	if p.y< -38.:travel(0);return
	idle=idle+dt if player.velocity.length_squared()<.012 else 0.
	var limit:=10 if not get_window().has_focus() else (30 if idle>6. else cap)
	if Engine.max_fps!=limit:Engine.max_fps=limit
	if player.is_on_floor() or player.smooth_step_active:
		floor_height=lerpf(floor_height,p.y,1.-exp(-15.*dt))
	look(p,dt)
	sky_dome.position=camera.position
	if aerial or overview_active:
		overview_active=aerial
		forest.canopy.set_shader_parameter("overlook",p-camera.position if aerial else Vector3.ZERO)
	cycle.adapt(self,p)
	cover.refresh(p,false)
	camp.tick(dt)
	if help.visible:
		help.text="FIRST MORNING    /    %d FPS\nWASD  Chạy     Shift  Đi bộ     Space  Nhảy\nChuột phải  Xoay     Lăn chuột  Thu phóng\n1  Trại     2  Lối mòn     3  Bìa rừng     4  Đồng hoa\nB  Toàn cảnh     F  Ẩn Jade     Z  60 / 120 FPS     H  Đóng\nT  Thanh giờ     ← / →  Chỉnh phút"%limit

func look(p:Vector3,dt:float)->void:
	var orbit:=Basis(Vector3.UP,yaw)
	var arm:=orbit*Vector3(0.,sin(pitch),cos(pitch))
	if aerial:
		var tilt:=clampf(.69+pitch*.34,.55,1.34)
		camera.basis=orbit*Basis(Vector3.RIGHT,-tilt)
		camera.position=p+camera.basis.z*(zoom*8.3)
		jade.visible=not still
		glow.visible=false
		return
	var eye:=Vector3(p.x,floor_height+1.48,p.z)
	var motion:=arm*zoom+orbit.x*minf(.21*zoom,1.2)
	probe.transform=Transform3D(Basis.IDENTITY,eye)
	probe.motion=motion
	var want:=get_world_3d().direct_space_state.cast_motion(probe)[0]*motion.length()
	distance=minf(want,lerpf(distance,want,1.-exp(-9.*dt))) if dt>0. else want
	camera.global_position=eye+motion.normalized()*distance
	camera.basis=orbit*Basis(Vector3.RIGHT,-pitch)
	glow.position=p+arm*1.7+Vector3.UP*1.81
	jade.visible=not still and distance>.79
	glow.visible=jade.visible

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
	SkyField.update_sky(env.sky.sky_material,Color("b9d2fb"),.39)
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.14
	env.tonemap_white=4.4
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=13.
	env.fog_depth_end=182.
	env.fog_depth_curve=1.04
	env.fog_light_color=Color("7b9eb8")
	env.fog_light_energy=1.
	env.fog_sun_scatter=.084
	env.glow_enabled=true
	env.glow_intensity=.55
	env.glow_bloom=.021
	env.glow_hdr_threshold=1.06
	sun.rotation_degrees=Vector3(-31,112,0)
	sun.light_color=Color("ffdb94")
	sun.light_energy=3.02
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=86.
	sun.shadow_blur=1.32
	sun.shadow_normal_bias=.25
	sun.shadow_bias=.04
	sun.directional_shadow_blend_splits=true
	add_child(sun)
	get_viewport().msaa_3d=Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	var dome:=sky_dome
	var shell:=SphereMesh.new()
	shell.radius=460
	shell.height=920
	dome.mesh=shell
	dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky_mat:=ShaderMaterial.new()
	sky_mat.shader=preload("sky.gdshader")
	sky_mat.set_shader_parameter("sun_ray",sun.global_basis.z)
	dome.material_override=sky_mat
	add_child(dome)
	glow.light_cull_mask=2
	glow.light_color=Color("ffe5c4")
	glow.light_energy=.62
	glow.omni_range=4.2
	add_child(glow)

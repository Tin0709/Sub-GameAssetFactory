extends Node3D
## Level 01. Isolated traversal study with the same walking camera as MechanicLab.
const Hero = preload("res://scenes/dev/first_morning/hiker.gd")
const JadeSkin = preload("res://scripts/mechanic_lab_player_skin.gd")
const SkyRecipe = preload("res://scripts/world_map_ambient_recipe.gd")
const ARM := Vector3(12,15,16)
const DEFAULT_SIZE := 14.5
var presentation := preload("res://scripts/world_map_presentation.gd").new()
var land := preload("basin.gd").new()
var forest := preload("pines.gd").new()
var cover := preload("grass.gd").new()
var player: Hero
var jade: JadeSkin
var sun := DirectionalLight3D.new()
var env := Environment.new()
var loaded := false
var overview := false
var zoom := DEFAULT_SIZE
var yaw := 0.
var camera_floor := 0.
var cutaway := 0.
var previous_fps := Engine.max_fps
var idle := 0.
var hud_visible := true
var panel := PanelContainer.new()
var label := Label.new()
@onready var camera:Camera3D = $Camera
@onready var plan:Control = $HUD/Plan

func _ready() -> void:
	get_window().title="Map and Gameplay   /   01   Rừng thông"
	Engine.max_fps=60
	plan.process_mode=Node.PROCESS_MODE_DISABLED
	_hud()
	add_child(presentation)
	presentation.begin(self)
	_lighting()
	var root:=preload("res://scenes/dev/wilderness/windmill.gd").private_source().root
	add_child(land)
	land.build(root)
	add_child(forest)
	if not land.turf_verified or not forest.populate(land,root):
		_missing("địa hình hoặc thông ForestA1")
		return
	player=Hero.new()
	player.name="Jade"
	$Actors.add_child(player)
	player.run_speed=4.8
	player.walk_speed=1.55
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	player.collision_mask=1
	player.floor_snap_length=Hero.SNAP
	if not player.primary_ready:
		_missing("nhân vật")
		return
	presentation.setup()
	for m in player.find_children("*","MeshInstance3D",true,false):
		m.hide()
	jade=JadeSkin.new()
	if not jade.setup(player,"Jade"):
		jade.free()
		_missing("Jade")
		return
	jade.show_skin(true)
	cover.land=land
	add_child(cover)
	if not cover.grow(player):
		_missing("cỏ ForestA1")
		return
	loaded=true
	_reset()
	print("PINE VALLEY  |  trees ",forest.count,"  clusters ",forest.groups_used,"  meshes ",forest.meshes.size(),"  grass ",cover.FANS," fans  flowers ",cover.BLOOMS.size(),"  Jade ",jade.visible)

func _exit_tree()->void:
	get_viewport().disable_3d=false
	Engine.max_fps=previous_fps

func _missing(item:String)->void:
	label.text="Thiếu dữ liệu riêng cho "+item+"    ·    Kiểm tra MD2_RESEARCH_ROOT    ·    Tab  Sơ đồ"
	push_warning(label.text)

func _lighting()->void:
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("233f45")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.sky=SkyRecipe.create_sky()
	SkyRecipe.update_sky(env.sky.sky_material,Color("94cafa"),.39)
	env.ambient_light_sky_contribution=.52
	env.ambient_light_color=Color("eef6d7")
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.13
	env.tonemap_white=5.8
	env.glow_enabled=true
	env.glow_intensity=.77
	env.glow_hdr_threshold=.89
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_light_color=Color("92b7ba")
	env.fog_depth_begin=50.
	env.fog_depth_end=138.
	env.fog_depth_curve=1.25
	sun.rotation_degrees=Vector3(-39,126,0)
	sun.light_energy=2.1
	env.ambient_light_energy=.84
	sun.light_color=Color("ffe5b9")
	sun.shadow_enabled=true
	sun.shadow_blur=1.8
	sun.shadow_bias=.035
	sun.shadow_normal_bias=.26
	sun.directional_shadow_blend_splits=true
	add_child(sun)
	get_viewport().msaa_3d=Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)

func _hud()->void:
	var card:=StyleBoxFlat.new()
	card.bg_color=Color("102327df")
	card.set_corner_radius_all(10)
	card.content_margin_left=16
	card.content_margin_right=16
	card.content_margin_top=10
	card.content_margin_bottom=10
	panel.add_theme_stylebox_override("panel",card)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.position=Vector2(20,18)
	$HUD.add_child(panel)
	panel.add_child(label)
	label.add_theme_color_override("font_color",Color("edf4dc"))
	label.add_theme_font_size_override("font_size",15)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_fit_hud)
	_fit_hud()
	label.text="RỪNG THÔNG    /    Đang chuẩn bị địa hình…"

func _fit_hud()->void:
	var size:=get_viewport().get_visible_rect().size
	panel.scale=Vector2.ONE*minf(1.,(size.x-40.)/872.)
	if overview:camera.size=maxf(188.,230./size.aspect())

func _reset()->void:
	zoom=DEFAULT_SIZE
	yaw=0.
	camera_floor=0.
	cutaway=0.
	player._reset_map_actor_at(Vector3(0,.06,0),.55)
	cover.refresh(Vector3.ZERO,true)
	_view(false)
	_follow(Vector3.ZERO)

func _view(wide:bool)->void:
	overview=wide
	env.fog_enabled=not wide
	sun.directional_shadow_max_distance=380. if wide else 76.
	cover.visible=not wide
	if wide:
		camera.position=Vector3(0,240,108)
		camera.look_at(Vector3(0,4,0))
		_fit_hud()
		forest.canopy.set_shader_parameter("view_ray",Vector3.ZERO)
		_ridge_cutaway(0.)
		label.text="01   RỪNG THÔNG     /     Toàn cảnh     ·     B  Trở về     ·     Tab  Sơ đồ     ·     H  Ẩn"
	else:
		label.text="01   RỪNG THÔNG     /     WASD  Chạy    ·    Shift  Đi bộ    ·    Space  Nhảy    ·    B  Toàn cảnh    ·    Tab  Sơ đồ    ·    H  Ẩn"

func _ridge_cutaway(amount:float)->void:
	land.surface.set_shader_parameter("cutaway",amount)
	forest.canopy.set_shader_parameter("cutaway",amount)

func _follow(p:Vector3)->void:
	var floor_height:=clampf(land.height(p.x/land.B,p.z/land.B),0.,1.6)
	camera_floor=lerpf(camera_floor,floor_height,1.-exp(-12.*get_process_delta_time()))
	var ground:=Vector3(p.x,camera_floor,p.z)
	var arm:=ARM.rotated(Vector3.UP,yaw)*1.92
	# When looking through the ridge, lower the non-walkable tier and its
	# planting together. Leave all collision and the walkable steps intact.
	var axis:=Vector2(arm.x,arm.z).normalized()
	var at:=Vector2(p.x,p.z)
	var conceal:=0.
	for i in range(1,27):
		var probe:=at+axis*i
		var h:=land.height(probe.x/land.B,probe.y/land.B)
		if h>2.:
			conceal=maxf(conceal,1.-clampf((camera_floor+.75*i-2.5-1.12)/(h-1.12),.105,1.))
	cutaway=lerpf(cutaway,conceal,1.-exp(-10.*get_process_delta_time()))
	_ridge_cutaway(cutaway)
	camera.position=ground+arm
	camera.look_at(ground)
	camera.size=zoom
	forest.canopy.set_shader_parameter("focus",p+Vector3.UP)
	forest.canopy.set_shader_parameter("view_ray",arm.normalized())
	land.surface.set_shader_parameter("walker",p)

func _process(dt:float)->void:
	if not loaded:return
	var p:=presentation.player_position()
	if p.y < -3.:
		_reset()
		return
	idle=idle+dt if player.velocity.length_squared()<.01 else 0.
	var limit:=10 if not get_window().has_focus() else (30 if idle>6. else 60)
	if Engine.max_fps!=limit:Engine.max_fps=limit
	if overview or plan.visible:return
	_follow(p)
	cover.refresh(p,false)

func _input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_TAB:
		plan.visible=not plan.visible
		plan.process_mode=Node.PROCESS_MODE_INHERIT if plan.visible else Node.PROCESS_MODE_DISABLED
		get_viewport().disable_3d=plan.visible
		panel.visible=hud_visible and not plan.visible
		if loaded:
			player.process_mode=Node.PROCESS_MODE_DISABLED if plan.visible else Node.PROCESS_MODE_INHERIT
			plan.focus=Vector2(player.position.x,player.position.z)
			plan._select(0)
		get_viewport().set_input_as_handled()

func _unhandled_input(e:InputEvent)->void:
	if plan.visible or not loaded:return
	idle=0.
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_B:_view(not overview)
			KEY_H:
				hud_visible=not hud_visible
				panel.visible=hud_visible
			KEY_R:_reset()
			KEY_W,KEY_A,KEY_S,KEY_D:
				if overview:_view(false)
	elif not overview and e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(6.,zoom/1.14)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(39.,zoom*1.14)
	elif not overview and e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		yaw-=e.relative.x*.005

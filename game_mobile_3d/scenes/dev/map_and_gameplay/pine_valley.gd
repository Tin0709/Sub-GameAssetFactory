extends Node3D
## Level 01. Isolated traversal study with the same walking camera as MechanicLab.
const ACTIVE_FPS := 120
const ZOOM_STEP := 1.15

# Keep the valley step and jump solver. Greyford's shorter silhouette and
# shortened stride are specific to its buildings, not the MechanicLab arena.
class Hero extends "res://scenes/dev/first_morning/hiker.gd":
	const Motion = preload("res://scripts/mechanic_lab_locomotion.gd")
	# The map uses the basic locomotion branch without weapon overrides.
	const bow_equipped := false
	const crossbow_equipped := false
	const basic_gauntlets_equipped := false

	func _create_hybrid_motion() -> RefCounted:
		return Motion.new()

	func _use_composed_gait(key: String) -> bool:
		return key not in Motion.WALKS and super._use_composed_gait(key)

	func _outgoing_locomotion_sampler(key: String, phase: float) -> Callable:
		if key in Motion.WALKS:
			_outgoing_locomotion_state.clear()
			return Callable()
		return super._outgoing_locomotion_sampler(key, phase)

	func _ready() -> void:
		super._ready()
		if not primary_ready:return
		visual.scale = Vector3.ONE
		var capsule := $BodyCollision.shape as CapsuleShape3D
		capsule.height = 2.0
		$BodyCollision.position.y = capsule.height * 0.5
		render_presenter.reset_history()

const JadeSkin = preload("res://scripts/mechanic_lab_player_skin.gd")
var showcase:=preload("res://scripts/world_map_showcase.gd").new()
var look:=preload("res://scripts/world_map_look.gd").new()
var ambient:=preload("res://scripts/world_map_ambient.gd").new()
var clock:=preload("forest_clock.gd").new()
var clock_enabled:=true
var daylight:=preload("forest_track.gd").new()
# Shared flat-lab lighting contract, as in MechanicLab.
var grove:Node3D
var biome_controller:Node
var biome_lantern_shadow_yaw_degrees:=0.
var view_mode:="gameplay"
var spawn_position:=Vector3.ZERO
const ARM := Vector3(12,15,16)
const DEFAULT_SIZE := 14.5
var presentation := preload("res://scripts/world_map_presentation.gd").new()
var land := preload("basin.gd").new()
var forest := preload("pines.gd").new()
var cover := preload("grass.gd").new()
var player: Hero
var jade: JadeSkin
@onready var sun:DirectionalLight3D=$Sun
var env:Environment
var previous_msaa:int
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
@onready var camera:Camera3D = $Camera3D
@onready var plan:Control = $HUD/Plan

func _ready() -> void:
	get_window().title="Map and Gameplay   /   01   Rừng thông"
	Engine.max_fps=ACTIVE_FPS
	plan.process_mode=Node.PROCESS_MODE_DISABLED
	_hud()
	add_child(presentation)
	presentation.begin(self)
	previous_msaa=get_viewport().msaa_3d
	get_viewport().msaa_3d=Viewport.MSAA_2X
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
	# Retain the shared actor profile used by MechanicLab for running and walking.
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
	_lighting()
	loaded=true
	_reset()
	print("PINE VALLEY  |  trees ",forest.count,"  clusters ",forest.groups_used,"  meshes ",forest.meshes.size(),"  grass ",cover.FANS," fans  flowers ",cover.BLOOMS.size(),"  Jade ",jade.visible)

func _exit_tree()->void:
	get_viewport().msaa_3d=previous_msaa
	get_viewport().disable_3d=false
	Engine.max_fps=previous_fps

func _missing(item:String)->void:
	for component in [showcase,look,ambient,cover]:
		if not component.get_parent():component.free()
	label.text="Thiếu dữ liệu riêng cho "+item+"    ·    Kiểm tra MD2_RESEARCH_ROOT    ·    Tab  Sơ đồ"
	push_warning(label.text)

func _lighting()->void:
	# Use the gameplay time controller through its standalone terrain entry point.
	add_child(showcase)
	add_child(look)
	showcase.private_primary=player.primary_ready
	look.setup_flat_lab(self,ShaderMaterial.new())
	env=$WorldEnvironment.environment
	add_child(ambient)
	ambient.setup(self)
	showcase.setup_flat_lab(self)
	showcase.set_lab_sky_profile(cover.Forest)
	if not daylight.load_local():
		push_warning("Dùng ánh sáng lab mặc định. Chạy sample_day.gd để cập nhật thông số WorldMap.")
	clock.show()
	clock.changed.connect(_set_minutes)
	clock.select(1)

func _set_minutes(minutes:int)->void:
	idle=0.
	showcase.set_hour((minutes%1440)/60.)
	daylight.apply(self,minutes)
	ambient.refresh()
	cover.sync_flowers(showcase)
	_sync_camera_light()

func _sync_camera_light()->void:
	sun.directional_shadow_max_distance=380. if overview else 76.
	if overview:
		var aerial:=env.duplicate() as Environment
		aerial.fog_enabled=false
		camera.environment=aerial
	else:
		camera.environment=null

func _sync_hud()->void:
	panel.visible=hud_visible and not plan.visible
	clock.visible=panel.visible and clock_enabled and loaded

func _hud()->void:
	$HUD.add_child(clock)
	clock.hide()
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
	_sync_camera_light()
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
	var limit:=10 if not get_window().has_focus() else (30 if idle>6. else ACTIVE_FPS)
	if Engine.max_fps!=limit:Engine.max_fps=limit
	if overview or plan.visible:return
	_follow(p)
	cover.refresh(p,false)

func _input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_TAB:
		plan.visible=not plan.visible
		plan.process_mode=Node.PROCESS_MODE_INHERIT if plan.visible else Node.PROCESS_MODE_DISABLED
		get_viewport().disable_3d=plan.visible
		_sync_hud()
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
				_sync_hud()
			KEY_T:
				clock_enabled=not clock_enabled
				_sync_hud()
			KEY_LEFT,KEY_RIGHT:
				clock.nudge((60 if e.shift_pressed else 1)*(1 if e.keycode==KEY_RIGHT else -1))
			KEY_R:_reset()
			KEY_W,KEY_A,KEY_S,KEY_D:
				if overview:_view(false)
	elif not overview and e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(4.5,zoom/ZOOM_STEP)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(30.,zoom*ZOOM_STEP)
	elif not overview and e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		yaw-=e.relative.x*.005

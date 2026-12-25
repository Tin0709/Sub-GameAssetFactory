extends "res://scripts/mechanic_lab.gd"
## The arena scene owns the actor, weapons, hit resolution, FX and audio.
## This level supplies its own terrain, camera, clock and encounter controls.
const ACTIVE_FPS := 120
const WAVE_SIZE := 8
const MAX_ALIVE := 24
const DEFAULT_SIZE := 14.5
const ARM := CAMERA_OFFSET
var land := preload("basin.gd").new()
var forest := preload("pines.gd").new()
var cover := preload("grass.gd").new()
var clock := preload("forest_clock.gd").new()
var daylight := preload("forest_track.gd").new()
var clock_enabled := true
var hud_visible := true
var loaded := false
var overview := false
var zoom := DEFAULT_SIZE
var yaw := 0.
var camera_floor := 0.
var cutaway := 0.
var previous_fps := Engine.max_fps
var idle := 0.
var env:Environment
var wave := 0
var pending := 0
var spawn_delay := 0.
var gun_pending := Weapon.COPPER
var panel := PanelContainer.new()
var label := Label.new()
var toolbar := HBoxContainer.new()
var gun_buttons: Array[Button] = []
var wave_button := Button.new()
var notice := Label.new()
@onready var plan:Control = $MapHUD/Plan
@onready var sun:DirectionalLight3D = $Sun

func _setup_md2_grass() -> void:
	# The forest already streams its own grass and flowers.
	pass

func _ready() -> void:
	Engine.max_fps = ACTIVE_FPS
	plan.process_mode = Node.PROCESS_MODE_DISABLED
	$Ground/Mesh.hide()
	var floor_box := BoxShape3D.new()
	var extent:float = land.HALF * land.B * 2.
	floor_box.size = Vector3(extent, 1., extent)
	$Ground/Collision.shape = floor_box
	camera.far = 500.
	var root:=preload("res://scenes/dev/wilderness/windmill.gd").private_source().root
	add_child(land)
	land.build(root)
	add_child(forest)
	var trees_ready := land.turf_verified and forest.populate(land,root)
	$Zombies.basin = land
	$Zombies.trunks = forest.planted
	super._ready()
	# Only the five field guns are reachable here. Avoid background imports
	# of the arena's crossbow and gauntlet models while running through trees.
	_pending_crossbow_clips.clear()
	_pending_crossbow_mesh_loads.clear()
	_pending_crossbow_action.clear()
	_pending_gauntlet_clips.clear()
	get_window().title = "Map and Gameplay   /   01   Rừng thông"
	$HUD.hide()
	$CombatHUD/ViewMode.hide()
	$MapHUD.shortcut.connect(_map_shortcut)
	_hud()
	add_child(cover)
	cover.land = land
	if not trees_ready or _combat_audio == null or not cover.grow(player):
		_missing("địa hình, nhân vật hoặc bộ combat")
		return
	_select_skin(PlayerSkin.JADE)
	if _selected_skin != PlayerSkin.JADE:
		_missing("Jade")
		return
	player.auto_step_enabled = true
	# Retain the short forest jump. The lab adds its own swept takeoff lift.
	var jump:Dictionary = player.jump_runtime_profile.duplicate(true)
	if not jump.is_empty():
		var height:float = 1.015 - player.TAKEOFF_LIFT
		jump.vertical_acceleration_m_s2 = 2.*height / (.238*.238)
		jump.launch_speed_m_s = jump.vertical_acceleration_m_s2 * .238
		jump.normal_air_speed_m_s = player.run_speed
		player.jump_runtime_profile = jump
		player._apply_jump_settings(true)
	$HUD/CombatAudioToggle.set_pressed_no_signal(true)
	_set_combat_audio(true)
	# Silence the settings menu's test hit before the first draw.
	_combat_audio.reset()
	env = $WorldEnvironment.environment
	showcase.set_lab_sky_profile(cover.Forest)
	if not daylight.load_local():
		push_warning("Dùng ánh sáng lab mặc định. Chạy sample_day.gd để cập nhật thông số WorldMap.")
	clock.changed.connect(_set_minutes)
	clock.select(1)
	loaded = true
	_sync_hud()
	_reset_view()
	print("PINE COMBAT | trees ",forest.count," Jade ",_selected_skin," audio ",_combat_audio.enabled)

func _exit_tree() -> void:
	if plan.visible or overview:get_tree().paused = false
	get_viewport().disable_3d = false
	super._exit_tree()
	Engine.max_fps = previous_fps

func _missing(item:String) -> void:
	label.text = "Thiếu dữ liệu riêng cho " + item + "   ·   Kiểm tra MD2_RESEARCH_ROOT"
	push_warning(label.text)
	toolbar.hide()
	player.set_process_unhandled_input(false)

func _set_minutes(minutes:int)->void:
	idle=0.
	showcase.set_hour((minutes%1440)/60.)
	daylight.apply(self,minutes)
	$DirectionalAmbient.refresh()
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
	toolbar.visible=panel.visible and not overview and loaded
	notice.visible=toolbar.visible
	$CombatHUD.visible=(hud_visible or player_health<=0) and not plan.visible and not overview

func _hud()->void:
	$MapHUD.add_child(clock)
	clock.hide()
	var card:=StyleBoxFlat.new()
	card.bg_color=Color("102327ed")
	card.set_corner_radius_all(10)
	card.content_margin_left=14
	card.content_margin_right=14
	card.content_margin_top=10
	card.content_margin_bottom=10
	panel.add_theme_stylebox_override("panel",card)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.position=Vector2(18,16)
	$MapHUD.add_child(panel)
	panel.add_child(label)
	label.add_theme_color_override("font_color",Color("edf4dc"))
	label.add_theme_font_size_override("font_size",15)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$MapHUD.add_child(toolbar)
	toolbar.add_theme_constant_override("separation",5)
	for slot:int in FIELD_SET:
		var button:=Button.new()
		button.text="%d  %s" % [slot-Weapon.FLINT+1,FIELD_SET[slot]]
		button.toggle_mode=true
		button.pressed.connect(_choose_gun.bind(slot))
		gun_buttons.append(button)
		toolbar.add_child(button)
	wave_button.pressed.connect(_start_wave)
	toolbar.add_child(wave_button)
	for b:Button in toolbar.get_children():
		b.focus_mode=Control.FOCUS_NONE
		b.custom_minimum_size=Vector2(94,40)
		b.add_theme_font_size_override("font_size",15)
		b.add_theme_stylebox_override("normal",card)
		var selected:=card.duplicate() as StyleBoxFlat
		selected.bg_color=Color("f6c66a")
		b.add_theme_stylebox_override("pressed",selected)
		b.add_theme_color_override("font_pressed_color",Color("192823"))
	wave_button.custom_minimum_size.x=164
	wave_button.text="Z   Thêm zombie"
	$MapHUD.add_child(notice)
	notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	notice.add_theme_constant_override("outline_size",5)
	notice.add_theme_color_override("font_outline_color",Color("14251b"))
	var ammo:Label=$CombatHUD/CrossbowAmmo
	ammo.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	ammo.add_theme_font_size_override("font_size",18)
	ammo.add_theme_constant_override("outline_size",5)
	ammo.add_theme_color_override("font_outline_color",Color("14251b"))
	get_viewport().size_changed.connect(_fit_hud)
	_fit_hud()

func _fit_hud()->void:
	var size:=get_viewport().get_visible_rect().size
	var s:=minf(1.,(size.x-30.)/1160.)
	panel.scale=Vector2.ONE*s
	toolbar.scale=Vector2.ONE*s
	toolbar.position=Vector2(18,size.y-64*s)
	notice.position=toolbar.position-Vector2(0,69*s)
	notice.scale=toolbar.scale
	$CombatHUD/CrossbowAmmo.position=toolbar.position-Vector2(0,34*s)
	$CombatHUD/CrossbowAmmo.scale=toolbar.scale
	$CombatHUD/LiveFPS.position=Vector2(size.x-110,44)
	if overview:camera.size=maxf(188.,230./size.aspect())

func _choose_gun(slot:int)->void:
	if not loaded or player_health<=0:return
	gun_pending=slot
	_try_equip()

func _try_equip()->void:
	if gun_pending<0 or player_health<=0 or not player.has_ground_support() or player.smooth_step_active:return
	var slot:=gun_pending
	gun_pending=-1
	_select_weapon(slot)
	$HUD/Weapon.select(_equipped_weapon)
	for i in gun_buttons.size():
		gun_buttons[i].set_pressed_no_signal(_equipped_weapon==Weapon.FLINT+i)
	notice.text="" if _equipped_weapon==slot else $HUD/SpawnStatus.text

func _start_wave()->void:
	if player_health<=0 or pending>0 or not loaded or overview or plan.visible or not player.rifle:return
	pending=mini(WAVE_SIZE,MAX_ALIVE-$Zombies.living())
	if pending<=0:return
	wave+=1
	notice.text=""
	spawn_delay=0.
	_combat_audio.queue_mossy()

func _encounter(dt:float)->void:
	_try_equip()
	var alive:int=$Zombies.living()
	wave_button.disabled=pending>0 or alive>=MAX_ALIVE or player_health<=0
	wave_button.text="Z   +8   ·   %d zombie" % alive if alive<=MAX_ALIVE-WAVE_SIZE else "Z   +%d   ·   %d zombie" % [MAX_ALIVE-alive,alive]
	if player_health<=0 or player.rifle==null:return
	if wave==0 and (player.current_speed>.5 or player.rifle.held or player.rifle.shots>0):
		_start_wave()
	if pending==0:return
	spawn_delay-=dt
	if spawn_delay>0.:return
	var baby:=pending==4
	var mossy:=pending==2
	if mossy:_combat_audio.prepare_mossy()
	var ok:bool=$Zombies.spawn(player, Basis(Vector3.UP,player.visual.rotation.y),$CombatEffects,true,baby,mossy)
	if not ok:
		notice.text="Không tạo được zombie. Kiểm tra dữ liệu hoặc thử ở chỗ trống."
		pending=0
		return
	pending-=1
	spawn_delay=.12

func _restart()->void:
	for mob in $Zombies.get_children():
		mob.queue_free()
	wave=0
	pending=0
	notice.text=""
	player.release_inputs()
	reset_player()
	player._reset_map_actor_at(SPAWN,0.)
	_reset_view()
	_sync_hud()

func _reset_view()->void:
	zoom=DEFAULT_SIZE
	yaw=0.
	camera_floor=0.
	cutaway=0.
	cover.refresh(Vector3.ZERO,true)
	_view(false)
	_follow(Vector3.ZERO)

func _view(wide:bool)->void:
	overview=wide
	_pause_review()
	_sync_camera_light()
	cover.visible=not wide
	if wide:
		camera.position=Vector3(0,240,108)
		camera.look_at(Vector3(0,4,0))
		_fit_hud()
		forest.canopy.set_shader_parameter("view_ray",Vector3.ZERO)
		_ridge_cutaway(0.)
		label.text="01   RỪNG THÔNG    /    Tạm dừng     ·     B  Trở về     ·     Tab  Sơ đồ     ·     H  Ẩn"
	else:
		label.text="RỪNG THÔNG    /    Trái  Bắn    ·    Phải  Ngắm    ·    R  Nạp    ·    V  Chế độ    ·    I  Xem súng    ·    Shift + R  Chơi lại\nWASD  Chạy    ·    Shift  Đi bộ    ·    Space  Nhảy    ·    B  Toàn cảnh    ·    Tab  Sơ đồ    ·    T  Giờ    ·    H  Ẩn"
		_follow(presentation.player_position())

func _pause_review()->void:
	var paused:=overview or plan.visible
	if paused:player.release_inputs()
	get_tree().paused=paused
	_sync_hud()

func _ground_surface_contact(body:CollisionObject3D, point:Vector3, normal:Vector3)->Dictionary:
	if body != null and body.is_in_group(&"morning_ground"):
		return {"position":point, "normal":normal, "surface":"grass", "receiver":body}
	return super._ground_surface_contact(body,point,normal)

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


func _frame_player(focus:Vector3,_delta:float)->void:
	if not overview:_follow(focus)

func _process(dt:float)->void:
	if not loaded:return
	super._process(dt)
	if player_health<=0 and not $CombatHUD.visible:_sync_hud()
	_encounter(dt)
	idle=idle+dt if player.velocity.length_squared()<.01 and pending==0 and $Zombies.living()==0 and (not player.rifle or not player.rifle.held) else 0.
	var limit:=10 if not get_window().has_focus() else (30 if idle>6. else ACTIVE_FPS)
	if Engine.max_fps!=limit:Engine.max_fps=limit
	cover.refresh(presentation.player_position(),false)

func _map_shortcut(e:InputEventKey)->void:
	if not loaded:return
	var code:=e.physical_keycode if e.physical_keycode!=0 else e.keycode
	match code:
		KEY_TAB:
			plan.visible=not plan.visible
			plan.process_mode=Node.PROCESS_MODE_INHERIT if plan.visible else Node.PROCESS_MODE_DISABLED
			get_viewport().disable_3d=plan.visible
			_pause_review()
			if plan.visible:
				plan.focus=Vector2(player.position.x,player.position.z)
				plan._select(0)
		KEY_B:
			if plan.visible:return
			_view(not overview)
		KEY_W,KEY_A,KEY_S,KEY_D:
			if plan.visible or not overview:return
			_view(false)
		KEY_R:
			if plan.visible or (not e.shift_pressed and player_health>0 and not overview):return
			_restart()
		_:
			if plan.visible:return
			match code:
				KEY_H,KEY_F1:
					hud_visible=not hud_visible
					_sync_hud()
				KEY_T:
					clock_enabled=not clock_enabled
					_sync_hud()
				KEY_LEFT,KEY_RIGHT:
					clock.nudge((60 if e.shift_pressed else 1)*(1 if code==KEY_RIGHT else -1))
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
					if not overview:_choose_gun(Weapon.FLINT+code-KEY_1)
				KEY_Z:_start_wave()
				_:return
	get_viewport().set_input_as_handled()

func _unhandled_input(event:InputEvent)->void:
	if not loaded or plan.visible or overview:return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
		yaw-=event.relative.x*.005
		player.get_node("CombatAudioListener").global_basis=camera.global_basis
		return
	super._unhandled_input(event)
	if event is InputEventMouseButton:zoom=camera.size

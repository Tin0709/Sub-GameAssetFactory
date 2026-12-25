extends "pine_render.gd"
## The arena scene owns the actor, weapons, hit resolution, FX and audio.
## This level supplies its own terrain, camera, clock and encounter controls.
const ACTIVE_FPS := 120
const WAVE_SIZE := 8
const MAX_ALIVE := 24
const DEFAULT_SIZE := 14.5
const ARM := CAMERA_OFFSET
const CANOPY_BACKOFF := 0.0
const QUICK_WEAPONS := {
	KEY_1:Weapon.FLINT, KEY_2:Weapon.COPPER, KEY_3:Weapon.BIRCH, KEY_4:Weapon.MOSS, KEY_5:Weapon.SLATE,
	KEY_6:Weapon.SABRE, KEY_7:Weapon.SWORD, KEY_8:Weapon.CURVED_GREATSWORD,
	KEY_9:Weapon.BOW, KEY_0:Weapon.CROSS_POLLINATOR
}
## Re-enable Pine Hollow before launching to restore the connected town and both passes.
@export var include_town:=false
const Town=preload("pine_hollow.gd")
var town:Town
var town_button:Button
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
var cutaway := 0.
var previous_fps := Engine.max_fps
var idle := 0.
var env:Environment
var wave := 0
var pending := 0
var spawn_delay := 0.
var weapon_pending := Weapon.COPPER
var last_weapon := Weapon.SABRE
var armory := preload("armory.gd").new()
var armory_button := Button.new()
var weapon_name := Label.new()
var panel := PanelContainer.new()
var label := Label.new()
var toolbar := HBoxContainer.new()
var gun_buttons: Array[Button] = []
var wave_button := Button.new()
var grass_button := Button.new()
var notice := Label.new()
@onready var plan:Control = $MapHUD/Plan
@onready var sun:DirectionalLight3D = $Sun

func _setup_md2_grass() -> void:
	# Replace the arena-only controls before MechanicLab builds the drawer.
	$HUD/ArenaLayout.hide()
	$HUD/FloorSurface.hide()
	$HUD.world_rows=[
		["ZOMBIE"], ["ZombieGait"], ["ZombieSight"], ["BaseZombieToggle"],
		["CrowdComposition"], ["CrowdSpawnCount","SpawnCrowd"],
		["RỪNG THÔNG"], ["MD2GrassToggle"], ["MapClock"]
	]
	var toggle:CheckButton=$HUD/MD2GrassToggle
	toggle.text="G   Cây, cỏ và hoa"
	toggle.tooltip_text="Hiện hoặc ẩn thực vật và va chạm thân cây."
	toggle.set_pressed_no_signal(true)
	toggle.toggled.connect(_set_vegetation)
	var time_toggle:=CheckButton.new()
	time_toggle.name="MapClock"
	time_toggle.text="T   Thanh thời gian"
	time_toggle.set_pressed_no_signal(clock_enabled)
	time_toggle.toggled.connect(_set_clock_visible)
	$HUD.add_child(time_toggle)
	var count:OptionButton=$HUD/CrowdSpawnCount
	count.clear()
	for n in [1,5,8,10,16,MAX_ALIVE]:count.add_item(str(n),n)
	count.select(count.get_item_index(WAVE_SIZE))
	_set_crowd_spawn_label(count.selected)

func _apply_tuning(settings:Dictionary)->bool:
	if not super._apply_tuning(settings):return false
	$HUD/MD2GrassToggle.button_pressed=settings.get("md2_grass",true)
	return true

func _set_clock_visible(enabled:bool)->void:
	clock_enabled=enabled
	$HUD/MapClock.set_pressed_no_signal(enabled)
	_sync_hud()

func _enter_tree()->void:
	land.include_town=include_town
	$MapHUD/Plan.include_town=include_town
	super._enter_tree()

func _ready() -> void:
	Engine.max_fps = ACTIVE_FPS
	plan.process_mode = Node.PROCESS_MODE_DISABLED
	$Ground/Mesh.hide()
	var floor_box := BoxShape3D.new()
	var extent:float = land.N * land.B
	var impact_floor := BoxMesh.new()
	impact_floor.size = Vector3(land.width*land.B,1.,extent)
	$Ground/Mesh.position.x=(land.east-land.HALF)*land.B*.5
	$Ground/Mesh.mesh = impact_floor
	# Keep the tested forest floor at its original origin and precision.
	floor_box.size = Vector3(extent,1.,extent)
	$Ground/Collision.shape = floor_box
	if include_town:
		var east_floor:=CollisionShape3D.new()
		var east_box:=BoxShape3D.new()
		east_box.size=Vector3((land.east-land.HALF)*land.B,1.,extent)
		east_floor.shape=east_box
		east_floor.position.x=(extent+east_box.size.x)*.5
		$Ground.add_child(east_floor)
	var root:=preload("res://scenes/dev/wilderness/windmill.gd").private_source().root
	add_child(land)
	land.build(root)
	add_child(forest)
	var trees_ready := land.turf_verified and forest.populate(land,root)
	$Zombies.basin = land
	$Zombies.trunks = forest.planted
	tuning_preset_directory="user://pine_valley_presets"
	add_child(cover)
	cover.land = land
	var grass_ready := trees_ready and cover.grow(player)
	super._ready()
	if include_town:
		town=Town.new()
		town.assemble(self)
	if town and town.ready:
		if live_graphics:look.materials[&"pine_hollow"]=town.mat
		var walls:Array[Node]=[town.world.get_node("Solids")]
		$Zombies.set_lab_spawn_obstacles(town.bounds,walls)
	get_window().title = "Map and Gameplay   /   Rừng thông"+("  ·  Pine Hollow" if include_town else "")
	$HUD/Title.text="Rừng thông"
	$HUD/Title.tooltip_text="Map and Gameplay"
	$HUD/Settings.toggled.connect(func(_open:bool):_sync_hud())
	if $HUD/Weapon.item_selected.is_connected(_select_weapon):
		$HUD/Weapon.item_selected.disconnect(_select_weapon)
		$HUD/Weapon.item_selected.connect(_choose_weapon)
	$CombatHUD/ViewMode.hide()
	$MapHUD.shortcut.connect(_map_shortcut)
	_hud()
	if not grass_ready or _combat_audio == null:
		_missing("địa hình, nhân vật hoặc bộ combat")
		return
	_select_skin(PlayerSkin.JADE)
	$HUD/PlayerSkin.select($HUD/PlayerSkin.get_item_index(_selected_skin))
	if _selected_skin != PlayerSkin.JADE:
		_missing("Jade")
		return
	# Keep the MechanicLab jump profile and rig. Adapt only supported terrain steps.
	player._auto_step = preload("pine_steps.gd").new(^"BodyCollision", 0.5, 0.075, true)
	player.auto_step_enabled = true
	$HUD/CombatAudioToggle.set_pressed_no_signal(true)
	_set_combat_audio(true)
	# Silence the settings menu's test hit before the first draw.
	_combat_audio.reset()
	env = $WorldEnvironment.environment
	if not live_graphics:
		showcase.set_lab_sky_profile(cover.Forest)
		daylight.load_local()
	clock.changed.connect(_set_minutes)
	clock.select(1)
	loaded = true
	_sync_hud()
	_reset_view()
	print("PINE COMBAT | trees ",forest.count," Jade ",_selected_skin," audio ",_combat_audio.enabled)

func _exit_tree() -> void:
	if plan.visible or overview or armory.visible:get_tree().paused = false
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
	if live_graphics:showcase.cycle_enabled=false
	showcase.set_hour((minutes%1440)/60.)
	_update_time_label()
	if not live_graphics:daylight.apply(self,minutes)
	$DirectionalAmbient.refresh()
	if live_graphics:cover.grass_light.sync()
	else:cover.sync_flowers(showcase)
	_sync_camera_light()

func _sync_camera_light()->void:
	if overview:
		camera.near=0.05
		camera.far=500.
		sun.directional_shadow_max_distance=380.
		var aerial:=env.duplicate() as Environment
		aerial.fog_enabled=false
		camera.environment=aerial
	else:
		# WorldMap's 80 m depth range keeps shadow texels local to the play
		# area. Keep the near plane behind the camera for foreground peaks.
		camera.near=-8.0
		camera.far=72.0
		sun.directional_shadow_max_distance=29.0+CANOPY_BACKOFF
		camera.environment=null


func _graphics_changed()->void:
	if loaded:
		player.release_inputs()
		_sync_hud()

func _follow_graphics_time()->void:
	if env!=$WorldEnvironment.environment:
		env=$WorldEnvironment.environment
		_sync_camera_light()
	var t:=roundi(showcase.hour*60.)%1440
	if t!=roundi(clock.slider.value)%1440:
		clock.slider.set_value_no_signal(t)
		for i in clock.buttons.size():clock.buttons[i].set_pressed_no_signal(t==clock.PRESETS[i])
		clock.queue_redraw()
		_update_time_label()

func _select_skin(id:int)->void:
	var first_use:=live_graphics and CUSTOM_SKINS.has(id) and not _custom_skins.has(id)
	if live_graphics:showcase.toolbar_skin(id)
	super._select_skin(id)
	if live_graphics:
		showcase._active_skin=showcase._skin_picker.selected if id!=0 else 0
	if first_use and _custom_skins.has(id):
		look.register_alternate_materials(_custom_skins[id].meshes,CUSTOM_SKINS[id],showcase._skin_picker.selected)
	if live_graphics and _custom_skins.has(_selected_skin):
		var actor:Node3D=_custom_skins[_selected_skin]
		canopy_player_cue.set_alternate(actor,actor.meshes)
	if live_graphics:player_light.refresh(true)

func _set_combat_audio(enabled:bool)->void:
	super._set_combat_audio(enabled)
	if live_graphics and showcase.panel:
		showcase.audio_enabled=enabled
		showcase._settings._widgets["enable-test-audio-default-off"].set_pressed_no_signal(enabled)

func _sync_hud()->void:
	var show_ui:=hud_visible and not plan.visible and not armory.visible
	panel.visible=show_ui and (overview or not loaded)
	$HUD.visible=show_ui and not overview and loaded
	if live_graphics:graphics_hud.visible=$HUD.visible and not $HUD/Settings.button_pressed
	var drawer:bool=$HUD.visible and ($HUD/Settings.button_pressed or (live_graphics and showcase.panel.visible))
	clock.visible=show_ui and clock_enabled and loaded and not drawer
	toolbar.visible=$HUD.visible and not drawer
	if town_button:town_button.visible=toolbar.visible
	notice.visible=toolbar.visible
	weapon_name.visible=toolbar.visible and not $CombatHUD/CrossbowAmmo.visible
	$CombatHUD.visible=(hud_visible or player_health<=0) and not plan.visible and not overview and not armory.visible
	$CombatHUD/CrossbowAmmo.modulate.a=0. if drawer else 1.

func _toggle_combat_view()->void:
	for popup in _combat_view_popups:
		if popup.visible:popup.hide()
	hud_visible=not hud_visible
	_sync_hud()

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
	grass_button.name="GrassToggle"
	grass_button.text="G   Ẩn cây cỏ"
	grass_button.tooltip_text="Bật hoặc tắt cây thông, cỏ và hoa"
	grass_button.pressed.connect(_toggle_vegetation)
	label.add_theme_color_override("font_color",Color("edf4dc"))
	label.add_theme_font_size_override("font_size",15)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$MapHUD.add_child(toolbar)
	if town and town.ready:
		town_button=Button.new()
		town_button.text="P   Pine Hollow"
		town_button.tooltip_text="Đến trạm xăng · Shift + R về rừng"
		town_button.focus_mode=Control.FOCUS_NONE
		town_button.add_theme_stylebox_override("normal",card)
		town_button.pressed.connect(_visit_town)
		$MapHUD.add_child(town_button)
	toolbar.add_theme_constant_override("separation",5)
	armory_button.text="F   Vũ khí"
	armory_button.pressed.connect(_toggle_armory)
	toolbar.add_child(armory_button)
	for slot:int in FIELD_SET:
		var button:=Button.new()
		button.text="%d  %s" % [slot-Weapon.FLINT+1,FIELD_SET[slot]]
		button.toggle_mode=true
		button.pressed.connect(_choose_weapon.bind(slot))
		gun_buttons.append(button)
		toolbar.add_child(button)
	wave_button.pressed.connect(_start_wave)
	toolbar.add_child(wave_button)
	toolbar.add_child(grass_button)
	for b:Button in toolbar.get_children():
		b.focus_mode=Control.FOCUS_NONE
		b.custom_minimum_size=Vector2(78,40)
		b.add_theme_font_size_override("font_size",15)
		b.add_theme_stylebox_override("normal",card)
		var selected:=card.duplicate() as StyleBoxFlat
		selected.bg_color=Color("f6c66a")
		b.add_theme_stylebox_override("pressed",selected)
		b.add_theme_color_override("font_pressed_color",Color("192823"))
	grass_button.custom_minimum_size.x=135
	wave_button.custom_minimum_size.x=160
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
	$MapHUD.add_child(weapon_name)
	weapon_name.mouse_filter=Control.MOUSE_FILTER_IGNORE
	weapon_name.add_theme_font_size_override("font_size",18)
	weapon_name.add_theme_constant_override("outline_size",5)
	weapon_name.add_theme_color_override("font_outline_color",Color("14251b"))
	$MapHUD.add_child(armory)
	if _combat_audio!=null:
		armory.setup($HUD/Weapon,{
			"SÚNG":FIELD_SET.keys(),
			"LƯỠI KIẾM & RÌU":[Weapon.SABRE,Weapon.SWORD,Weapon.CURVED_GREATSWORD,Weapon.CLEAVER,Weapon.AXE],
			"GĂNG TAY & DỤNG CỤ":[Weapon.BASIC_GAUNTLETS,Weapon.GAUNTLETS,Weapon.PICKAXE,Weapon.SHOVEL],
			"CUNG & NỎ":[Weapon.BOW,Weapon.CROSS_POLLINATOR]
		},QUICK_WEAPONS)
		armory.chosen.connect(_choose_weapon)
		armory.dismissed.connect(_toggle_armory)
	else:
		armory.hide()
	get_viewport().size_changed.connect(_fit_hud)
	_fit_hud()

func _toggle_vegetation()->void:
	_set_vegetation(not $HUD/MD2GrassToggle.button_pressed)

func _set_vegetation(enabled:bool)->void:
	$HUD/MD2GrassToggle.set_pressed_no_signal(enabled)
	_set_trees(enabled and (not live_graphics or showcase.tree_enabled))
	cover.visible=enabled and not overview
	grass_button.text="G   Ẩn cây cỏ" if enabled else "G   Hiện cây cỏ"

func _set_trees(enabled:bool)->void:
	forest.visible=enabled
	$Zombies.trunks=forest.planted if enabled else ([] as Array[Vector2])
	# The forest owns the static trunk colliders. Remove them from physics
	# while hidden so movement and shots cannot hit invisible trees.
	forest.process_mode=Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
	land.surface.set_shader_parameter("trees_visible",enabled)

func _fit_hud()->void:
	var size:=get_viewport().get_visible_rect().size
	var s:=minf(1.,minf(size.x/1280.,size.y/720.))
	$HUD.scale=Vector2.ONE*s
	$HUD.offset=Vector2(roundf((size.x-1280.*s)*.5),0.)
	$CombatHUD/PlayerHealth.scale=$HUD.scale
	$CombatHUD/PlayerHealth.position=$HUD.offset+Vector2(1086,17)*s
	panel.scale=Vector2.ONE*s
	toolbar.scale=Vector2.ONE*s
	toolbar.position=Vector2(18,size.y-64*s)
	if town_button:
		town_button.position=Vector2(18,79*s)
		town_button.scale=toolbar.scale
	notice.position=toolbar.position-Vector2(0,69*s)
	notice.scale=toolbar.scale
	$CombatHUD/CrossbowAmmo.position=toolbar.position-Vector2(0,34*s)
	$CombatHUD/CrossbowAmmo.scale=toolbar.scale
	weapon_name.position=$CombatHUD/CrossbowAmmo.position+Vector2(0,4*s)
	weapon_name.scale=toolbar.scale
	$CombatHUD/LiveFPS.position=Vector2(size.x-110,119)
	if overview:camera.size=maxf(197.,405./size.aspect()) if include_town else maxf(188.,230./size.aspect())

func _toggle_armory()->void:
	if armory.visible:
		armory.hide()
	elif loaded and player_health>0 and not overview and not plan.visible:
		armory.open(_equipped_weapon)
	else:
		return
	_pause_review()

func _choose_weapon(slot:int)->void:
	if not loaded or player_health<=0:return
	$HUD/Weapon.select(_equipped_weapon)
	if armory.visible:_toggle_armory()
	weapon_pending=slot
	_try_equip()

func _try_equip()->void:
	if weapon_pending<0 or player_health<=0:return
	if not player.has_ground_support() or player.smooth_step_active or player.combo.active() or player.combo.held or player.bow_busy():
		notice.text="Chờ đổi sang "+$HUD/Weapon.get_item_text(weapon_pending)
		return
	var slot:=weapon_pending
	weapon_pending=-1
	var previous:int=_equipped_weapon
	_select_weapon(slot)
	if _equipped_weapon!=previous:last_weapon=previous
	$HUD/Weapon.select(_equipped_weapon)
	for i in gun_buttons.size():
		gun_buttons[i].set_pressed_no_signal(_equipped_weapon==Weapon.FLINT+i)
	notice.text="" if _equipped_weapon==slot else $HUD/SpawnStatus.text
	weapon_name.text=$HUD/Weapon.get_item_text(_equipped_weapon)
	_update_controls()
	_sync_hud()

func _update_controls()->void:
	var action:="Trái  Đánh    ·    Phải  Hướng đánh    ·    Nhảy + đánh  Bổ xuống"
	if player.rifle!=null:
		action="Trái  Bắn    ·    Phải  Ngắm    ·    R  Nạp"
		if _rifle.stats.modes.size()>1:action+="    ·    V  Chế độ"
		if _rifle.motion.clips.has("inspect"):action+="    ·    I  Xem súng"
	elif player.bow_equipped:
		action="Giữ trái  Kéo cung    ·    Thả  Bắn    ·    Phải  Ngắm"
	elif player.crossbow_equipped:
		action="Trái  Bắn nỏ    ·    Phải  Ngắm"
	elif not player.aerial_melee_enabled:
		action="Trái  Đánh    ·    Phải  Hướng đánh"
	$HUD/Controls.text=action+"    ·    F  Vũ khí    ·    X  Đổi nhanh    ·    Z  Thêm zombie\nWASD  Chạy    ·    Shift  Đi bộ    ·    Space  Nhảy    ·    B  Toàn cảnh    ·    Tab  Sơ đồ    ·    H  Ẩn    ·    Shift + R  Chơi lại"

func _start_crowd_spawn()->void:
	if pending>0 or _crowd_spawns_left>0:return
	var room:int=MAX_ALIVE-$Zombies.living()
	if $HUD/CrowdSpawnCount.get_selected_id()>room:
		$HUD/SpawnStatus.text="Còn chỗ cho %d zombie. Hãy chọn nhóm nhỏ hơn." % room
		return
	super._start_crowd_spawn()

func _start_wave()->void:
	if player_health<=0 or pending>0 or _crowd_spawns_left>0 or not loaded or overview or plan.visible or armory.visible:return
	pending=mini(WAVE_SIZE,MAX_ALIVE-$Zombies.living())
	if pending<=0:return
	wave+=1
	notice.text=""
	spawn_delay=0.
	_combat_audio.queue_mossy()

func _encounter(dt:float)->void:
	_try_equip()
	var alive:int=$Zombies.living()
	var busy:=pending>0 or _crowd_spawns_left>0
	wave_button.disabled=busy or alive>=MAX_ALIVE or player_health<=0
	$HUD/SpawnCrowd.disabled=wave_button.disabled
	$HUD/CrowdSpawnCount.disabled=busy or player_health<=0
	$HUD/CrowdComposition.disabled=busy or player_health<=0
	$HUD/SpawnZombie.disabled=wave_button.disabled
	$HUD/SpawnBabyZombie.disabled=wave_button.disabled
	$HUD/SpawnMossy.disabled=wave_button.disabled
	wave_button.text="Z   +8   ·   %d zombie" % alive if alive<=MAX_ALIVE-WAVE_SIZE else "Z   +%d   ·   %d zombie" % [MAX_ALIVE-alive,alive]
	# Only manual requests queue a wave.
	if player_health<=0 or pending==0:return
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

func _visit_town()->void:
	if not town or not town.ready or plan.visible or armory.visible or not loaded or player_health<=0:return
	player.release_inputs()
	player._reset_map_actor_at(town.Plan.ARRIVAL,0.)
	_reset_view()

func _restart()->void:
	for mob in $Zombies.get_children():
		mob.queue_free()
	wave=0
	$HUD/SpawnStatus.text=""
	weapon_pending=-1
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
	cutaway=0.
	cover.refresh(player.position,true)
	_view(false)

func _view(wide:bool)->void:
	overview=wide
	_pause_review()
	_sync_camera_light()
	cover.visible=$HUD/MD2GrassToggle.button_pressed and not wide
	if wide:
		var center:=Town.Plan.CENTER if include_town else Vector3.ZERO
		camera.position=center+Vector3(0,240,108)
		camera.look_at(center+Vector3(0,4,0))
		if town:town.reveal(Vector3.ZERO,Vector3.ZERO,true)
		_fit_hud()
		forest.canopy.set_shader_parameter("view_ray",Vector3.ZERO)
		_ridge_cutaway(0.)
		label.text="01   RỪNG THÔNG    /    Tạm dừng     ·     B  Trở về     ·     Tab  Sơ đồ     ·     H  Ẩn"
	else:
		_update_controls()
		_frame_player(presentation.player_position(),0.)

func _pause_review()->void:
	var paused:=overview or plan.visible or armory.visible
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

func _frame_player(p:Vector3,delta:float)->void:
	if overview:return
	# Match WorldMap depth at the player. Moving back adds 23 m of false mist.
	var arm:=ARM.rotated(Vector3.UP,yaw)*(1.0+CANOPY_BACKOFF/ARM.length())
	camera.size=zoom
	camera.basis=Basis.looking_at(-arm)
	super._frame_player(p,delta)
	var ground:=camera.position-CAMERA_OFFSET
	camera.position=ground+arm
	if town:town.reveal(p,arm,false)
	# When looking through the ridge, lower the non-walkable tier and its
	# planting together. Leave all collision and the walkable steps intact.
	var axis:=Vector2(arm.x,arm.z).normalized()
	var at:=Vector2(p.x,p.z)
	var conceal:=0.
	for i in range(1,27):
		var probe:=at+axis*i
		var h:=land.height(probe.x/land.B,probe.y/land.B)
		if h>2.:
			conceal=maxf(conceal,1.-clampf((ground.y+.75*i-2.5-land.RIM_HEIGHT)/(h-land.RIM_HEIGHT),.105,1.))
	cutaway=lerpf(cutaway,conceal,1.-exp(-10.*delta))
	_ridge_cutaway(cutaway)
	forest.canopy.set_shader_parameter("focus",p+Vector3.UP)
	forest.canopy.set_shader_parameter("view_ray",arm.normalized())
	land.surface.set_shader_parameter("walker",p)


func _process(dt:float)->void:
	if not loaded:return
	super._process(dt)
	if live_graphics:sync_canopy_player_cue()
	if player_health<=0:
		weapon_pending=-1
		if not $CombatHUD.visible:_sync_hud()
	_encounter(dt)
	idle=idle+dt if player.velocity.length_squared()<.01 and pending==0 and $Zombies.living()==0 and (not player.rifle or not player.rifle.held) else 0.
	var cap:=_frame_rate_override if _frame_rate_override>0 else ACTIVE_FPS
	var limit:=10 if not get_window().has_focus() else (30 if idle>6. else cap)
	if Engine.max_fps!=limit:Engine.max_fps=limit
	cover.refresh(presentation.player_position(),false)

func _map_shortcut(e:InputEventKey)->void:
	if not loaded:return
	var code:=e.physical_keycode if e.physical_keycode!=0 else e.keycode
	if live_graphics and showcase.panel.is_visible_in_tree():
		if code==KEY_ESCAPE:showcase._settings.handle_escape()
		elif get_viewport().gui_get_focus_owner() is LineEdit:return
		elif code==KEY_B:showcase._compare_from_settings()
		else:return
		get_viewport().set_input_as_handled()
		return
	if live_graphics and not plan.visible and not overview and not armory.visible:
		var action:CheckButton
		if code==KEY_G and e.ctrl_pressed:action=showcase._spruce_toggle
		elif code==KEY_T and e.shift_pressed:action=showcase._cycle_button
		elif code==KEY_F6:action=showcase._weather_button
		if action!=null:
			action.button_pressed=not action.button_pressed
			get_viewport().set_input_as_handled()
			return
	if QUICK_WEAPONS.has(code) and not plan.visible and not overview:
		_choose_weapon(QUICK_WEAPONS[code])
		get_viewport().set_input_as_handled()
		return
	if armory.visible:
		match code:
			KEY_F,KEY_ESCAPE:_toggle_armory()
			KEY_X:_choose_weapon(last_weapon)
			_:return
		get_viewport().set_input_as_handled()
		return
	match code:
		KEY_P:_visit_town()
		KEY_F:_toggle_armory()
		KEY_X:
			if not plan.visible and not overview:_choose_weapon(last_weapon)
		KEY_TAB:
			plan.visible=not plan.visible
			plan.process_mode=Node.PROCESS_MODE_INHERIT if plan.visible else Node.PROCESS_MODE_DISABLED
			get_viewport().disable_3d=plan.visible
			_pause_review()
			if plan.visible:
				plan.focus=Vector2(player.position.x,player.position.z)
				plan.here=plan.focus
				plan._select(0)
		KEY_B:
			if plan.visible:return
			_view(not overview)
		KEY_W,KEY_A,KEY_S,KEY_D:
			if plan.visible or not overview:return
			_view(false)
		KEY_R:
			if plan.visible:return
			if not e.shift_pressed and player_health>0 and not overview:
				if player.rifle==null:get_viewport().set_input_as_handled()
				return
			_restart()
		_:
			if plan.visible:return
			match code:
				KEY_H,KEY_F1:_toggle_combat_view()
				KEY_T:_set_clock_visible(not clock_enabled)
				KEY_G:_toggle_vegetation()
				KEY_LEFT,KEY_RIGHT:
					clock.nudge((60 if e.shift_pressed else 1)*(1 if code==KEY_RIGHT else -1))
				KEY_Z:_start_wave()
				_:return
	get_viewport().set_input_as_handled()

func _unhandled_input(event:InputEvent)->void:
	if not loaded or plan.visible or overview or armory.visible:return
	if live_graphics and showcase.panel.visible:return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
		yaw-=event.relative.x*.005
		player.get_node("CombatAudioListener").global_basis=camera.global_basis
		return
	super._unhandled_input(event)
	if event is InputEventMouseButton:zoom=camera.size

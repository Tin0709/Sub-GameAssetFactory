extends "res://scenes/dev/art_direction_v3/study.gd"
const Town=preload("res://scenes/dev/greyford_v2/town.gd")
const CoverStream=preload("res://scenes/dev/greyford_v2/cover.gd")
const Atlas=preload("res://scenes/dev/greyford_v2/atlas.gd")
const Forager=preload("res://scenes/dev/greyford_v2/forager.gd")
var forager:Forager
const Mira = preload("res://scenes/dev/greyford_v2/mira.gd")
var mira: Mira
var previous_run_speed: float
var previous_air_speed: float
var sword_mouse := false
var sword_key := false
var sword_hint: Label
var sword_aim_mouse := false
var sword_cursor := Vector2.ZERO
var town:=Town.new()
var cover:=CoverStream.new()
var atlas:Control
var hidden_trees:Array=[]
var nearby:Array=[]
var street_pool:Array[OmniLight3D]=[]
var region:Vector2i=Vector2i(999,999)
var current_lot:=""
var room_lamps:Array[OmniLight3D]=[]
var lit_site:Node3D
var lit_upper:=false
var follow_floor := 0.
const Encounter := preload("res://scenes/dev/greyford_v2/mart_encounter.gd")
var encounter: Encounter
const Field := preload("res://scripts/world_map_ambient_recipe.gd")
var fill_sky: Sky

func _ready() -> void:
	DisplayServer.window_set_title("Greyford V2   /   Orchard Lane")
	district=town
	add_child(presentation)
	presentation.begin(self)
	lighting()
	camera.far=135.
	add_child(town.build(1))
	update_market_lights()
	shops.append(town)
	ui()
	player=preload("res://scenes/dev/greyford_v2/jade_actor.gd").new()
	player.name="Jade"
	player.position=Vector3(17,.08,6)
	$Actors.add_child(player)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	if not player.get("primary_ready"):
		failure()
		return
	presentation.setup()
	for mesh in player.find_children("*","MeshInstance3D",true,false):mesh.hide()
	jade=Appearance.new()
	if not jade.setup(player,"Jade"):
		jade.free()
		jade=null
		failure()
		return
	jade.show_skin(true)
	portrait=OmniLight3D.new()
	portrait.light_cull_mask=2
	portrait.light_color=Color("ffdeb8")
	portrait.omni_range=4.8
	portrait.light_specular=0.
	for piece in jade.meshes:piece.set_layer_mask_value(2,true)
	add_child(portrait)
	turf=cover
	cover.town=town
	add_child(cover)
	if not cover.grow(player,town.grass_sites):push_warning("ForestA1 unavailable")
	for i in 6:
		var light:=OmniLight3D.new()
		light.light_color=Color("ffbf79")
		light.omni_attenuation=1.18
		add_child(light)
		street_pool.append(light)
	for i in 4:
		var lamp_node:=OmniLight3D.new()
		lamp_node.light_specular=.13
		lamp_node.omni_attenuation=1.27
		lamp_node.hide()
		add_child(lamp_node)
		room_lamps.append(lamp_node)
	# Lab path sweeps exclude the supporting body. Keep walls on Solids.
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)
	$Greyford/Solids/Terrain.reparent(ground)
	$Ground/Terrain.name = "Collision"
	encounter = Encounter.new()
	add_child(encounter)
	encounter.setup(self)
	travel(0)
	print("GREYFORD_V2_READY")

func weather() -> void:
	super.weather()
	region=Vector2i(999,999)
	env.tonemap_exposure=1.045
	update_market_lights()
	if fog_mode==0:
		sun.rotation_degrees=Vector3(-32,54,0)
		sun.shadow_blur=1.285
		sun.light_energy=1.28
		sun.light_color=Color("ffdab4")
		env.ambient_light_color=Color("b7c1d5")
		env.ambient_light_energy=.46
		env.tonemap_exposure=.945
		mist.set_shader_parameter("strength",.24)
	# Use WorldMap's sky/ground separation with Greyford's weather colours.
	if RenderingServer.get_current_rendering_method() == "mobile" and RenderingServer.get_rendering_device() != null:
		if not fill_sky and not env.sky and env.background_mode in [Environment.BG_COLOR,Environment.BG_CLEAR_COLOR]:
			fill_sky = Field.create_sky()
			env.sky = fill_sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.ambient_light_sky_contribution = 1.
			env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		if fill_sky: Field.update_sky(fill_sky.sky_material,env.ambient_light_color,env.ambient_light_energy)

func update_market_lights() -> void:
	for paint in town.market_materials:
		paint.set_shader_parameter("street_power",.01 if fog_mode==0 else 1.)

func travel(k:int) -> void:
	_release_sword()
	stage=k
	var point:Array=Town.STOPS[k]
	entry=Vector3(point[1],.096,point[2])
	follow_floor=entry.y
	player._reset_map_actor_at(entry,.15)
	if mira and mira.sword.visible: mira.sword.reset()
	encounter.restart()
	manual=false
	inside=false
	door=0.
	overview=0.
	heading=.28
	tilt=.54
	zoom=15.6 if k<3 else 21.
	if k==7:heading=.33
	if k==8:
		zoom=30.
		overview=1.
	if k==10:heading=PI+.19
	if k==8:tilt=.44
	if k==11:heading=-1.13
	if k==12:
		heading=-.36
		tilt=.55
		zoom=13.36
	camera.size=zoom
	pivot=focus(entry)
	aim()
	cover.refresh(entry,true)
	update_view(1.)
	mist.set_shader_parameter("focus",entry)
	atlas.hide()

func left_entry() -> bool:
	return Vector2(player.position.x-entry.x,player.position.z-entry.z).length_squared() > .53*.53

func focus(p:Vector3) -> Vector3:
	# The displayed mesh can still be in the air on the first grounded tick.
	# Keep interpolated XZ, and let the follow filter ease onto the new floor.
	if player.is_on_floor() or player.smooth_step_active:
		follow_floor = player.position.y
	p.y = minf(follow_floor, p.y + .65) # Follow a long drop before touchdown.
	if stage==8:return (p+Vector3.UP*1.46).lerp(Vector3(62,8.5,-279),overview)
	return p+Vector3.UP*lerpf(.91,1.46,smoothstep(3.6,6.,zoom))

func swap_survivor() -> void:
	if not jade:return
	if not forager:
		forager=Forager.new()
		if not forager.setup():
			forager.free()
			forager=null
			push_warning("Missing or incompatible local The Forager.glb")
			return
		forager.name="Forager"
		forager.scale=Vector3.ONE/player.visual.scale
		player.visual.add_child(forager)
		forager.hide()
	if mira: _set_mira_active(false)
	forager.visible=not forager.visible
	jade.show_skin(not forager.visible)

func toggle_mira() -> void:
	if not jade: return
	if not mira:
		mira = Mira.new()
		if not mira.setup():
			mira.free()
			mira = null
			push_warning("Missing or incompatible local Mira.glb")
			return
		mira.name = "Mira"
		mira.scale = Vector3.ONE / player.visual.scale
		player.visual.add_child(mira)
		mira.bind_actor(player)
		mira.sword.surface_at = encounter.surface
		mira.hide()
	if forager: forager.hide()
	_set_mira_active(not mira.visible)
	jade.show_skin(not mira.visible)

func _set_mira_active(active: bool) -> void:
	if mira.visible == active: return
	if not active: _release_sword()
	if active or mira.sword.visible: mira.sword.equip(player,active)
	# The shared controller has a separate horizontal speed for running jumps.
	var jump: Dictionary = player.jump_runtime_profile
	if active:
		previous_run_speed = player.run_speed
		previous_air_speed = jump.get("normal_air_speed_m_s", previous_run_speed)
		mira.reset_motion(player.visual.rotation.y)
	player.run_speed = Mira.RUN_SPEED if active else previous_run_speed
	if jump.has("normal_air_speed_m_s"):
		jump.normal_air_speed_m_s = Mira.RUN_SPEED if active else previous_air_speed
	mira.visible = active
	player.mira_contacts = active
	encounter.refresh()

func _armed() -> bool:
	return mira != null and mira.visible and mira.sword.visible

func _release_sword() -> void:
	sword_key = false
	sword_mouse = false
	if _armed():
		player.combo.release_inputs()
		player.grounded_melee_aim = Callable()

func _sword_aim(_strike: int, _serial: int, stick: Vector3) -> Vector3:
	if not sword_aim_mouse:
		if encounter.hunting:
			var auto := encounter.aim_sabre(_strike,_serial,stick)
			if not auto.is_zero_approx(): return auto.normalized()
		return stick
	var point := sword_cursor
	if mira.sword.target:
		var center: Vector3 = mira.sword.target.global_position
		var screen := camera.unproject_position(center+Vector3.UP*.90)
		if point.distance_to(screen) < get_viewport().get_visible_rect().size.y * .66 / camera.size:
			return Vector3(center.x-player.global_position.x,0.,center.z-player.global_position.z).normalized()
	var hit = Plane(Vector3.UP,player.global_position.y).intersects_ray(camera.project_ray_origin(point),camera.project_ray_normal(point))
	if hit == null or hit.distance_to(player.global_position)<.15: return stick
	return (hit-player.global_position).normalized()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready(): _release_sword()

func _input(event: InputEvent) -> void:
	if sword_aim_mouse and event is InputEventMouseMotion:
		sword_cursor = event.position
	if not _armed() or not (sword_mouse or sword_key): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		sword_mouse = false
		player.attack(sword_key)
	if event is InputEventKey and event.keycode == KEY_E and not event.pressed:
		sword_key = false
		player.attack(sword_mouse)

func _unhandled_input(event:InputEvent) -> void:
	if player.is_dead:
		if event is InputEventKey and event.pressed and event.keycode == KEY_R: travel(stage)
		return
	if mira and mira.visible and not atlas.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_X:
			_release_sword()
			mira.sword.equip(player,not mira.sword.visible)
			return
		if _armed():
			if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
				mira.sword.toggle_target(player)
				encounter.refresh()
				return
			var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
			var key: bool = event is InputEventKey and event.keycode == KEY_E and event.pressed and not event.echo
			if click or key:
				sword_aim_mouse = click
				if click: sword_cursor = event.position
				sword_mouse = sword_mouse or click
				sword_key = sword_key or key
				player.grounded_melee_aim = _sword_aim
				player.attack(true)
				get_viewport().set_input_as_handled()
				return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_9:
			travel(event.keycode-KEY_1)
			return
		match event.keycode:
			KEY_Z:
				if not atlas.visible:
					encounter.enabled = not encounter.enabled
					encounter.restart()
				return
			KEY_P:
				travel(12)
				return
			KEY_B:
				toggle_mira()
				return
			KEY_N:
				if mira and mira.visible and mira.bounce_run:
					mira.cycle_stride()
				return
			KEY_V:
				swap_survivor()
				return
			KEY_M:
				_release_sword()
				$HUD.show()
				atlas.visible=not atlas.visible
				return
			KEY_ESCAPE:
				atlas.hide()
				return
			KEY_TAB:
				travel(posmod(stage+(-1 if event.shift_pressed else 1),Town.STOPS.size()))
				return
			KEY_L:
				illuminated=not illuminated
				for light in practicals:light.visible=illuminated
				for light in street_pool:light.visible=illuminated
				for light in room_lamps:light.visible=illuminated and lit_site!=null
				mist.set_shader_parameter("lamp_power",float(illuminated))
				for mesh in town.world.find_children("*","MeshInstance3D",true,false):
					if mesh.material_override and mesh.material_override.shader==Town.Weathered:
						mesh.material_override.set_shader_parameter("power",float(illuminated))
				return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
		zoom=maxf(3.45,zoom*.88)
		return
	super._unhandled_input(event)

func fade(node:Node3D,hidden:bool,dt:float) -> void:
	# Both anchor partitions belong to one cutaway, even from the east bedroom.
	if node==town.divider and not town.rooms.is_empty():
		hidden=hidden or town.rooms[0].bounds.has_point(player.position+Vector3.UP)
	super.fade(node,hidden,dt)

func update_view(dt:float,switching:=false) -> void:
	super.update_view(dt,switching)
	fade(town.world.get_node("MartBoards"),cut,dt)
	var p:=player.position
	var eye:=p+Vector3.UP*1.01
	var dir:=camera.global_basis.z
	current_lot=("Quick Mart" if eye.x>8 else "Orchard Lane") if inside else ""
	var cell:=Vector2i(floori(p.x/24),floori(p.z/24))
	if cell!=region:
		region=cell
		nearby.clear()
		for x in range(-2,3):
			for z in range(-2,3):
				nearby.append_array(town.forest.get(cell+Vector2i(x,z),[]))
		var points:=town.fixed_lamps+town.furniture_lights
		points.sort_custom(func(a:Vector3,b:Vector3):return a.distance_squared_to(p)<b.distance_squared_to(p))
		for i in street_pool.size():
			var light:=street_pool[i]
			light.position=points[i]
			light.omni_range=9. if light.position.y>5 else 5.
			light.light_energy=(5. if light.position.y>5 else 2.2)*(.08 if fog_mode==0 else 1.)
	var entered:=false
	var room_view:=AABB()
	for site in town.sites:
		var bounds:AABB=site.bounds
		if bounds.get_center().distance_squared_to(p)>3600. and not site.get("open",false):continue
		var occupied:=bounds.has_point(eye)
		var upstairs:=occupied and site.has("upper_parts") and p.y>Town.Plan.LEVEL-.88
		if occupied:
			inside=true
			current_lot=site.kind.capitalize()
			entered=true
			room_view=AABB(Vector3(bounds.position.x,Town.Plan.LEVEL if upstairs else 0.,bounds.position.z),Vector3(bounds.size.x,1.7,bounds.size.z))
			if upstairs:current_lot+="  /  Căn hộ"
			if lit_site!=site.node or lit_upper!=upstairs:light_interior(site,upstairs)
		var open:=occupied or bounds.intersects_segment(eye,eye+dir*32)!=null or (manual and bounds.grow(5).has_point(eye))
		# Clear only the upper storey when its roof clips the lower frame.
		var fringe:=false
		if not open and site.has("upper_parts"):
			var up:=camera.global_basis.y
			var top:float=(bounds.get_center()-pivot).dot(up)+bounds.size.dot(up.abs())*.5
			fringe=top < -camera.size*.28 and top > -camera.size*.65
		if not open and not fringe and not site.get("open",false):continue
		var active:=false
		var s:float=site.sign
		for i in site.parts.size():
			var hide_piece:bool=open or (fringe and i==4)
			if i<4:hide_piece=open and dir.dot([Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK][i])*s>.01
			if i==5:hide_piece=open
			var paint:ShaderMaterial=site.parts[i].material_override
			var alpha:=move_toward(float(paint.get_shader_parameter("fade")),0. if hide_piece else 1.,dt*7.)
			paint.set_shader_parameter("fade",alpha)
			active=active or alpha<1.
		if site.has("upper_parts"):
			for i in site.upper_parts.size():
				var hide_piece:bool=(open or fringe) and not upstairs
				if upstairs:
					hide_piece=i==1 or (i>=2 and dir.dot([Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK][i-2])*s>.01)
				var paint:ShaderMaterial=site.upper_parts[i].material_override
				var alpha:=move_toward(float(paint.get_shader_parameter("fade")),0. if hide_piece else 1.,dt*7.)
				paint.set_shader_parameter("fade",alpha)
				active=active or alpha<1.
		site.open=active
	if not entered and lit_site:
		lit_site=null
		for light in room_lamps:light.hide()
	for item in town.occluders:
		var blocked:bool=item.bounds.intersects_segment(eye,eye+dir*32)!=null or item.bounds.has_point(eye)
		item.mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if blocked else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var next:Array=[]
	# Include the four hand-placed foreground oaks as well as streamed tree instances.
	if entered:
		for tree_data in town.groves:
			if covers_room(tree_data.p,tree_data.scale,room_view,dir):
				fade(tree_data.wood,true,1.)
				fade(tree_data.leaves,true,1.)
	for tree_data in nearby:
		var base:Vector3=tree_data.point
		var k:float=tree_data.size
		var offset:=base+Vector3.UP*5.2*k-eye
		if offset.length_squared()>950.:continue
		var nearest:=offset-dir*maxf(offset.dot(dir),0.)
		var obstructs:bool=(nearest*Vector3(1,1.25,1)).length_squared()<20.*k*k
		if entered and not obstructs:obstructs=covers_room(base,k,room_view,dir)
		if not obstructs and AABB(base-Vector3(.71,0,.71)*k,Vector3(1.42,4.3,1.42)*k).intersects_segment(eye,eye+dir*30)==null:continue
		for mesh in tree_data.meshes:
			next.append(mesh)
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for mesh in hidden_trees:
		if not next.has(mesh):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	hidden_trees=next

# Project the crown towards the occupied floor, not just Jade's head.
func covers_room(base:Vector3,k:float,room:AABB,dir:Vector3) -> bool:
	var crown:=base+Vector3.UP*5.22*k
	if crown.y+3.6*k<room.position.y:return false
	return room.grow(4.11*k).intersects_segment(crown,crown-dir*29.)!=null

func _process(dt:float) -> void:
	# Lead the horizontal filter only. The floor under Mira drives elevation.
	if mira and mira.visible and stage != 8:
		pivot += mira.planar_travel(presentation.player_position()) * 0.74
	super._process(dt)
	var p:=player.position
	encounter.present(dt)
	if mira and mira.visible:
		mira.present(dt, presentation.player_position())
	# Short screen-plane impulse. Never move the player or the follow pivot.
	var kick := mira.sword.camera_kick() if _armed() and not atlas.visible and stage != 8 else Vector3.ZERO
	camera.h_offset = camera.global_basis.x.dot(kick)
	camera.v_offset = camera.global_basis.y.dot(kick)
	if forager and forager.visible:
		var v:Vector3=player.velocity
		forager.advance(dt,Vector2(v.x,v.z).length(),player.jump_active)
	cover.refresh(p,false)
	if atlas.visible:atlas.queue_redraw()
	var distance:=INF
	var label:=""
	for point in Town.STOPS:
		var d:=Vector2(p.x-point[1],p.z-point[2]).length_squared()
		if d<distance:
			distance=d
			label=point[0]
	if current_lot!="":label=current_lot
	var survivor := "The Forager" if forager and forager.visible else "Jade"
	sword_hint.visible = mira != null and mira.visible and not atlas.visible
	if sword_hint.visible:
		sword_hint.text = "  KESTREL    /    Chuột trái hoặc E   Đánh    ·    Giữ   Liên hoàn    ·    Nhảy + E   Bổ kiếm    ·    T   Bia tập    ·    X   Cất kiếm  " if _armed() else "  X   Rút kiếm  "
		if _armed() and mira.sword.target:
			sword_hint.text += "  /  Trúng %d  " % mira.sword.target.hits
	if mira and mira.visible:
		survivor = "Mira"
		if mira.bounce_run: survivor += "   ·   N   " + mira.stride_name()
	status_text.text="  GREYFORD  /  "+label+"     ·     "+["Nắng muộn","Nhiều mây","Sương tối"][fog_mode]+"     ·     M   Bản đồ     ·     B   Mira    V   Forager     /     "+survivor+"  "

func ui() -> void:
	sword_hint = Label.new()
	sword_hint.position = Vector2(18,60)
	sword_hint.add_theme_stylebox_override("normal",plate("152329df",9))
	sword_hint.add_theme_color_override("font_color",Color("b6f7ea"))
	sword_hint.add_theme_font_size_override("font_size",14)
	$HUD.add_child(sword_hint)
	status_text=Label.new()
	status_text.position=Vector2(18,16)
	status_text.add_theme_stylebox_override("normal",plate("152329e8",11))
	status_text.add_theme_color_override("font_color",Color("ffe4ae"))
	$HUD.add_child(status_text)
	var keys:=Label.new()
	keys.text="WASD   Di chuyển    Shift   Đi chậm    Chuột phải   Xoay    Cuộn   Zoom    Z   Zombie    Tab   Đổi khu    P   Phố Chợ    G   Thời tiết    L   Đèn    F   Mái    R   Về điểm    H   Ẩn"
	keys.add_theme_font_size_override("font_size",14)
	keys.add_theme_stylebox_override("normal",plate("101b22da",13))
	$HUD.add_child(keys)
	keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	keys.position.y-=14
	atlas=Atlas.new()
	atlas.lab=self
	$HUD.add_child(atlas)
	atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atlas.hide()

# Four shared soft pools, in local metres, reused as Jade changes buildings.
func light_interior(site:Dictionary,upstairs:bool) -> void:
	lit_upper=upstairs
	lit_site=site.node
	var size:Vector3=site.bounds.size
	var home:bool=upstairs or site.kind in ["HOUSE","CABIN","RANGER","HOTEL"]
	var sterile:bool=site.kind in ["CLINIC","PHARMA","DENTAL"]
	var width:=maxf(size.x,size.z)
	for i in room_lamps.size():
		var light:=room_lamps[i]
		var h:=2.47 if home else (3.21 if size.y<6 else 4.16)
		if site.has("upper_parts"):h=Town.Plan.LEVEL+2.48 if upstairs else 3.05
		var at:=Vector3(size.x*(.26 if i%2 else -.26),h,size.z*(.256 if i>=2 else -.256))
		light.position=lit_site.to_global(at)
		light.omni_range=clampf(width*.35,5.6,12.)
		light.light_color=Color("d8f3ff" if sterile else ("ffca92" if home else "ffe2ba"))
		light.light_energy=(2.12 if home else (2.87 if size.y<6. else 3.51))*(.38 if site.kind=="CINEMA" else 1.)
		light.visible=illuminated



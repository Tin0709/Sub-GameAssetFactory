extends Node3D
const Mill=preload("res://scenes/dev/wilderness/windmill.gd")
const Meadow=preload("res://scenes/dev/wilderness/meadow.gd")
const Terrain=preload("res://scripts/world_map_distant_terrain.gd")
# UV0 of the upward faces in overworld_fidelity_v001, Grass block 1 and 2.
const GRASS_TOPS:=[Vector2i(832,656),Vector2i(912,656)]
const PATCH:=32
const BLOCKS:=768
const PanelUI=preload("res://scenes/dev/architecture/inspector.gd")
const Library=preload("res://scenes/dev/architecture/references.gd")
const VIEWS:=["Toàn cảnh","Mặt đứng","Mặt bên","Mái"]
var library:=Library.new()
var furniture:=preload("res://scenes/dev/architecture/furniture.gd").new()
var furniture_bounds:AABB
var jade:=preload("res://scenes/dev/architecture/jade_scale.gd").new()
var jade_enabled:=true
const Visit=preload("res://scenes/dev/architecture/cottage_visit.gd")
var home:Visit
const Street=preload("res://scenes/dev/architecture/main_street.gd")
var street:Street
var home_error:=""
var building:=0
var preview:MeshInstance3D
var bounds:AABB
var reference_arrays:Array
var reference_pixels:Image
var ref_count:=0
var focus:=Vector3.ZERO
var camera_distance:=14.
var zoom_limit:=21.
var base_render_scale:=1.
const PARTS:=["Toàn bộ","Chân tháp","Thân và mái","Cánh quạt"]
const FOCUS:=[Vector3(.0,4.17,1.48),Vector3(0,1.4,0),Vector3(0,5.7,0),Vector3(0,6.5,3.)]
const SPAN:=[12.6,7.25,9.65,9.6]
var lighting:=preload("res://scenes/dev/architecture/study_light.gd").new()
var mill:=Mill.new()
var ground:=MeshInstance3D.new()
var material:=ShaderMaterial.new()
var atlas:Texture2D
var original_aspect:=-1
var workbench
var panel:=PanelUI.new()
var geometry:Array[Array]=[]
var counts:=[0]
var mode:=0
var part:=0
var outdoors:=true
var sample:Dictionary={}
var match_tile:=false
var yaw:=-.74
var pitch:=.675
var size:=12.45
var shift:=Vector3.ZERO
var grass_ready:=false
@onready var camera:Camera3D=$Orbit

# Limit redraws in this viewer only. Physics, asset sampling and light quality
# are independent of this budget. Respect a stricter cap set by the caller.
const ANIMATED_FPS:=30
const STILL_FPS:=15
const BACKGROUND_FPS:=10
var fps_settings_path:="user://architecture_lab_fps.cfg"
var active_fps:=60
var saved_low_power:=false
var saved_fps:=-1
var foreground:=true
var active_until:=0

func _enter_tree()->void:
	if DisplayServer.get_name()=="headless":
		set_process(false)
		set_process_input(false)
		return
	if not get_meta("legacy_inspector",false):
		original_aspect=get_window().content_scale_aspect
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	saved_fps=Engine.max_fps
	saved_low_power=OS.low_processor_usage_mode
	var config:=ConfigFile.new()
	if config.load(fps_settings_path)==OK and config.get_value("viewer","fps",60)==120:
		active_fps=120
	var window:=get_window()
	window.focus_entered.connect(set_foreground.bind(true))
	window.focus_exited.connect(set_foreground.bind(false))
	set_foreground(window.has_focus())

func _exit_tree()->void:
	if saved_fps<0:return
	var window:=get_window()
	window.focus_entered.disconnect(set_foreground.bind(true))
	window.focus_exited.disconnect(set_foreground.bind(false))
	if original_aspect>=0:
		if window.size_changed.is_connected(view):window.size_changed.disconnect(view)
		window.content_scale_aspect=original_aspect
	Engine.max_fps=saved_fps
	OS.low_processor_usage_mode=saved_low_power
	saved_fps=-1

func set_foreground(focused:bool)->void:
	foreground=focused
	active_until=0
	apply_budget()

func _input(event:InputEvent)->void:
	if workbench and (workbench.menu!="" or workbench.inspector) and (event is InputEventMouse or event is InputEventKey):active_until=Time.get_ticks_msec()+300
	if workbench and workbench.route_input(event):
		get_viewport().set_input_as_handled()
		return
	if not foreground:return
	if event is InputEventMouseMotion and not event.button_mask:return
	if event is InputEventMouse or event is InputEventKey or event is InputEventScreenDrag:
		active_until=Time.get_ticks_msec()+300

func toggle_fps()->void:
	active_fps=120 if active_fps==60 else 60
	if saved_fps>=0:apply_budget()
	panel.queue_redraw()

func wake_camera()->void:
	active_until=Time.get_ticks_msec()+600
	if saved_fps>=0:apply_budget()

func frame_budget()->int:
	if not foreground:return BACKGROUND_FPS
	if workbench and workbench.inspector and workbench.inspector.view.auto:return active_fps
	if Time.get_ticks_msec()<active_until:return active_fps
	if street:return active_fps if street.moving() else ANIMATED_FPS
	if home and home.walking:
		if home.player.current_speed>.01 or not home.player.is_on_floor():return active_fps
		return ANIMATED_FPS
	if is_instance_valid(mill) and mill.visible and not mill.paused:return ANIMATED_FPS
	return STILL_FPS

func apply_budget()->void:
	var limit:=frame_budget()
	# Let Godot skip unchanged frames, including idle UI, while still polling
	# for hover, slider input and window resizes. Keep animated views live.
	var on_demand:=saved_low_power or limit==STILL_FPS or not foreground
	if OS.low_processor_usage_mode!=on_demand:OS.low_processor_usage_mode=on_demand
	if saved_fps>0:limit=mini(limit,saved_fps)
	if Engine.max_fps!=limit:Engine.max_fps=limit

func _process(_delta:float)->void:
	apply_budget()

# Register each furnished yard once. Both Lab menus use the same lot ID.
const YARD_STUDIES=preload("../world/cp14/garden_sites.gd").SITES

func _ready()->void:
	var tree=get_tree()
	var yard=tree.get_meta("architecture_yard","")
	tree.remove_meta("architecture_yard")
	if "--bowen-yard" in OS.get_cmdline_user_args() and not tree.has_meta("bowen_seen"):
		tree.set_meta("bowen_seen",true)
		yard="Oak-1"
	if YARD_STUDIES.has(yard):
		set_process_unhandled_input(false)
		for unused in [mill,jade,panel.clock,panel,ground]:unused.free()
		var garden=preload("bowen_study.gd").new()
		garden.name="Bowen" if yard=="Oak-1" else yard
		add_child(garden)
		garden.open(self,yard)
		return
	DisplayServer.window_set_title("Architecture Lab   /   01   •   Cối xay gió")
	jade.name="JadeScale"
	jade.hide()
	add_child(jade)
	if not mill.setup(false):
		mill.free()
		var notice:=Label.new()
		notice.text="Thiếu bộ cối xay PlainsA1 trong MD2 Research.\nKiểm tra MD2_RESEARCH_ROOT và các tệp tham chiếu."
		$Interface.add_child(notice)
		notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel.free()
		ground.free()
		set_process_unhandled_input(false)
		return
	add_child(mill)
	base_render_scale=get_viewport().scaling_3d_scale
	library.scan()
	furniture.scan()
	preview=MeshInstance3D.new()
	preview.name="LocalReference"
	preview.visible=false
	preview.material_override=material
	add_child(preview)
	get_viewport().msaa_3d=Viewport.MSAA_4X
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	lighting.setup($Atmosphere,$Daylight)
	atlas=mill.surface.get_shader_parameter("atlas")
	material.shader=preload("res://scenes/dev/architecture/surface.gdshader")
	material.set_shader_parameter("atlas",atlas)
	for piece in mill.parts:
		piece.material_override=material
		var arrays:=piece.mesh.surface_get_arrays(0)
		geometry.append(arrays)
		counts.append(arrays[Mesh.ARRAY_VERTEX].size()/3)
		counts[0]+=counts.back()
	grass_ready=setup_ground()
	add_child(ground)
	var contact:=MeshInstance3D.new()
	contact.mesh=PlaneMesh.new()
	contact.mesh.size=Vector2(14,14)
	contact.position=Vector3(0,.009,0)
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://scenes/dev/architecture/contact.gdshader")
	contact.material_override=shadow
	mill.get_node("Yard").add_child(contact)
	panel.lab=self
	$Interface.add_child(panel)
	get_viewport().size_changed.connect(view)
	reset()
	if not get_meta("legacy_inspector",false):
		workbench=preload("res://scenes/dev/architecture/workbench.gd").new()
		panel.clock.hide()
		$Interface.add_child(workbench)
		workbench.setup(self)
		if tree.has_meta("architecture_pick_lot"):
			var grouped=tree.get_meta("architecture_pick_lot")
			tree.remove_meta("architecture_pick_lot")
			workbench.toggle.call_deferred("dest",grouped)
	if "--homes" in OS.get_cmdline_user_args() or "--alder" in OS.get_cmdline_user_args() or "--fuel" in OS.get_cmdline_user_args():
		get_tree().process_frame.connect(open_alder,CONNECT_ONE_SHOT)
	print("ARCHITECTURE triangles=",counts," profiles=",lighting.active," grass=",grass_ready)

func open_alder()->void:
	if not street and not home:command("street")
	if street and "--homes" in OS.get_cmdline_user_args():command("block")
	if street and "--fuel" in OS.get_cmdline_user_args() and not street.at_finch:command("fuel")

# One flat surface. Each 16px repeat spans one mill block, with the grid
# anchored at the mill origin. Extract before mip generation to avoid bleed.
func setup_ground()->bool:
	ground.name="GrassFloor"
	ground.position=mill.position
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*BLOCKS*Meadow.BLOCK
	ground.mesh=plane
	var mat:=StandardMaterial3D.new()
	ground.material_override=mat
	mat.roughness=1.
	mat.metallic_specular=0.
	mat.albedo_color=Color("515955")
	var source:=Mill.private_source()
	var path:=source.root.path_join(Terrain.ROOT).path_join(Terrain.ATLAS_PATH)
	if not source.permitted(path) or not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=Terrain.ATLAS_SHA:
		push_warning("Grass floor unavailable: missing or changed private Overworld atlas.")
		return false
	var image:=Image.load_from_file(path)
	if not image or image.get_size()!=Vector2i(1024,1024):return false
	# The private Overworld meadow uses 82% primary turf. Keep the pattern
	# deterministic when switching parts, hour or zoom.
	var tile:=Image.create_empty(PATCH*16,PATCH*16,false,image.get_format())
	var rng:=RandomNumberGenerator.new()
	rng.seed=7202
	for z in PATCH:
		for x in PATCH:
			var corner:Vector2i=GRASS_TOPS[0 if rng.randf()<.82 else 1]
			tile.blit_rect(image,Rect2i(corner,Vector2i(16,16)),Vector2i(x,z)*16)
	tile.generate_mipmaps()
	mat.albedo_color=Color.WHITE
	mat.albedo_texture=ImageTexture.create_from_image(tile)
	mat.texture_repeat=true
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_scale=Vector3(BLOCKS/PATCH,BLOCKS/PATCH,1.)
	return true

func title()->String:
	if furniture.group>=0:return furniture.SETS[furniture.group].title
	return Library.ENTRIES[building].title

func switch_category()->void:
	if furniture.group>=0:
		change_building(building)
		return
	for step in furniture.SETS.size():
		var i:=posmod(furniture.last+step,furniture.SETS.size())
		if furniture.available[i] and show_set(i):return
	push_warning("No verified furniture set available in MD2 Research.")
	panel.queue_redraw()

func show_set(index:int)->bool:
	if index<0 or index>=furniture.available.size() or not furniture.available[index]:return false
	if index!=furniture.group and not furniture.open(index,mill,self,material.shader):
		panel.queue_redraw()
		return false
	mill.visible=false
	mill.paused=true
	preview.visible=false
	preview.mesh=null
	reference_arrays=[]
	reference_pixels=null
	preview_quality(true)
	DisplayServer.window_set_title("Architecture Lab   /   Nội thất   •   "+title())
	isolate(-1)
	return true

func isolate(index:int,compare:=false)->void:
	if furniture.group<0 or index< -1 or index>=furniture.SETS[furniture.group].items.size():return
	var keep_frame:=jade.visible and furniture.group==furniture.HEARTH and index>=0 and not compare
	var previous_size:=size
	if compare and furniture.can_pair(index):
		if not furniture.pair(index,mill,self,material.shader):
			panel.queue_redraw()
			return
	else:furniture.unpair()
	furniture_bounds=furniture.arrange(index,mill.global_position)
	bounds=AABB(Vector3.ZERO,furniture_bounds.size/mill.scale)
	ref_count=0
	for i in furniture.pieces.size():
		if furniture.pieces[i].visible:ref_count+=furniture.arrays[i][Mesh.ARRAY_INDEX].size()/3
	atlas=furniture.textures[maxi(0,index)]
	select(part if keep_frame else 0)
	if keep_frame:
		size=previous_size
		view()

func change_building(index:int)->void:
	if (index==building and furniture.group<0) or index<0 or index>=library.available.size() or not library.available[index]:return
	if index>0:
		var mesh:=library.read(index,mill)
		if mesh==null:
			library.available[index]=false
			push_warning("Could not open verified reference: "+Library.ENTRIES[index].file)
			panel.queue_redraw()
			return
		preview.mesh=mesh
		bounds=mesh.get_aabb()
		preview.scale=mill.scale
		var base:=bounds.get_center()
		base.y=bounds.position.y
		preview.position=mill.position-base*mill.scale
		reference_arrays=mesh.surface_get_arrays(0)
		ref_count=reference_arrays[Mesh.ARRAY_INDEX].size()/3
		atlas=mesh.surface_get_material(0).albedo_texture
		reference_pixels=atlas.get_image()
		if reference_pixels.is_compressed():reference_pixels.decompress()
	else:
		preview.mesh=null
		reference_arrays=[]
		reference_pixels=null
		atlas=mill.surface.get_shader_parameter("atlas")
	furniture.clear()
	building=index
	preview_quality(index!=0)
	mill.visible=index==0
	mill.paused=true
	preview.visible=index!=0
	material.set_shader_parameter("indexed_reference",index!=0)
	material.set_shader_parameter("atlas",atlas)
	DisplayServer.window_set_title("Architecture Lab   /   %02d   •   %s"%[index+1,title()])
	select(0)

func preview_quality(indexed:bool)->void:
	# Avoid MSAA crossing adjacent UV islands on indexed references.
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if indexed else Viewport.MSAA_4X
	get_viewport().scaling_3d_scale=clampf(2160./get_viewport().size.x,1.,1.5) if indexed else base_render_scale

func cycle(direction:int)->void:
	if furniture.group>=0:
		for j in range(1,furniture.available.size()):
			var i:=posmod(furniture.group+j*direction,furniture.available.size())
			if furniture.available[i] and show_set(i):return
		return
	for j in range(1,library.available.size()):
		var i:=posmod(building+j*direction,library.available.size())
		if library.available[i]:
			change_building(i)
			return

func frame_reference()->void:
	jade.hide()
	if furniture.group>=0:
		yaw=[-.52,0.,-PI*.5,0.][part]
		if not furniture.pair_row.is_empty():
			if part==0:yaw=-.27
			furniture_bounds=furniture.arrange(furniture.solo,mill.global_position,yaw)
		pitch=[.52 if furniture.solo>=0 else .65,0.,0.,PI*.5][part]
		if furniture.group==furniture.HEARTH and jade_enabled and furniture.solo>=0 and furniture.pair_row.is_empty() and jade.prepare():
			if part==0:
				yaw=-.39
				pitch=.29
			jade.show()
			jade.beside(furniture_bounds,yaw)
		if furniture.group==furniture.HEARTH and furniture.solo<0 and part==0:
			yaw=0.
			pitch=.76
		var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-pitch)
		var origin:=furniture_bounds.get_center()
		var projected_box:=AABB()
		for i in furniture.pieces.size():
			var piece:=furniture.pieces[i]
			if piece.visible:
				for vertex:Vector3 in furniture.arrays[i][Mesh.ARRAY_VERTEX]:
					projected_box=projected_box.expand((piece.to_global(vertex)-origin)*basis)
		camera_distance=16. if furniture.group==furniture.HEARTH and furniture.solo<0 else 10.
		if jade.visible:
			var feet:Vector3=(jade.global_position-origin)*basis
			projected_box=projected_box.expand(feet+Vector3(.53,1.74*cos(pitch)+.46*sin(pitch),0))
			projected_box=projected_box.expand(feet+Vector3(0,-.46*sin(pitch),0))
		focus=origin+basis*projected_box.get_center()
		size=maxf(.45,maxf(projected_box.size.y*1.47,projected_box.size.x*1.12))
		if jade.visible:size=4.25
		zoom_limit=maxf(9.,size*1.75)
		return
	var row:Dictionary=Library.ENTRIES[building]
	yaw=[row.yaw,row.front,row.front-PI*.5,0.][part]
	pitch=[.48,.0,.0,PI*.5][part]
	var rot:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-pitch)
	var center:=preview.to_global(bounds.get_center())
	var projected:=AABB()
	for vertex:Vector3 in reference_arrays[Mesh.ARRAY_VERTEX]:
		projected=projected.expand((preview.to_global(vertex)-center)*rot)
	camera_distance=maxf(14.,(bounds.size*mill.scale).length()*.5+3.)
	focus=center+rot*projected.get_center()
	size=maxf(projected.size.y*1.39,projected.size.x*1.04)
	zoom_limit=maxf(21.,size*1.6)

func reset()->void:
	mode=0
	outdoors=true
	mill.paused=true
	mill.fan.rotation.z=Mill.PHOTO_ANGLE
	lighting.set_phase(1)
	if furniture.group>=0:
		isolate(-1)
		return
	select(0)

func select(index:int)->void:
	part=index
	jade.hide()
	sample.clear()
	shift=Vector3.ZERO
	if furniture.group>=0 or building!=0:
		frame_reference()
		refresh()
		return
	focus=mill.to_global(FOCUS[part])
	camera_distance=14.
	zoom_limit=21.
	size=SPAN[part]
	yaw=-.26 if part==3 else -.74
	pitch=.18 if part==3 else .675 if part==0 else .44
	for i in mill.parts.size():mill.parts[i].visible=part==0 or i==part-1
	refresh()

func refresh()->void:
	var landscape:=outdoors and (part==0 or building!=0 or furniture.group>=0)
	ground.visible=landscape
	mill.get_node("Yard").visible=landscape
	material.set_shader_parameter("mode",mode)
	if sample.is_empty():match_tile=false
	furniture.shade(mode,match_tile,sample)
	material.set_shader_parameter("highlight",match_tile)
	lighting.set_display(landscape,mode!=1)
	view()
	panel.queue_redraw()

func view()->void:
	if street:
		street.frame_view()
		panel.queue_redraw()
		return
	if home:
		if not home.walking:home.orbit()
		return
	var basis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-pitch)
	var centre:=focus+shift
	var viewport:=get_viewport().get_visible_rect().size
	camera.size=size*maxf(1.,viewport.y*1.32/viewport.x)
	camera.global_transform=Transform3D(basis,centre+basis.z*camera_distance-basis.y*size*.035)
	panel.queue_redraw()

func enter_home()->void:
	if home:return
	home=Visit.new()
	add_child(home)
	if not home.prepare(self):
		home.free()
		home=null
		home_error="Thiếu bộ Hearth hoặc Meadow"
		panel.queue_redraw()
		return
	home_error=""
	mill.hide()
	preview.hide()
	jade.hide()
	for piece in furniture.pieces:piece.hide()
	ground.show()
	lighting.set_display(false,true)
	preview_quality(true)
	DisplayServer.window_set_title("Architecture Lab   /   Nhà gỗ đồng quê")
	panel.queue_redraw()

func leave_home()->void:
	if not home:return
	home.free()
	home=null
	$Interface.show()
	camera.make_current()
	mill.visible=furniture.group<0 and building==0
	preview.visible=furniture.group<0 and building!=0
	preview_quality(not mill.visible)
	if furniture.group>=0:furniture.arrange(furniture.solo,mill.global_position,yaw)
	DisplayServer.window_set_title("Architecture Lab   /   "+title())
	select(part)

func visit_command(action:String)->void:
	match action:
		"back":leave_home()
		"scale0","scale1","scale2","scale3":home.switch_profile(action.right(1).to_int())
		"walk":
			if home.walking:home.overview(false)
			else:home.spawn()
		"plan":home.overview(not home.plan)
		"eyes":
			if home.walking:home.first_person=not home.first_person
		"lamps":
			home.lamps_on=not home.lamps_on
			home.update_lights()
		"finish":
			home.show_finish=not home.show_finish
			home.house.mat.set_shader_parameter("finish_on",home.show_finish)
		"light":lighting.next_phase()
		"hide":$Interface.visible=not $Interface.visible
		"reset":
			if home.walking:home.go(0)
			else:home.overview(false)
		_:
			if action.begins_with("time"):lighting.set_phase(action.right(1).to_int())
			if action.begins_with("stop"):home.go(action.right(1).to_int())
	panel.queue_redraw()

func command(action:String)->void:
	if action=="fps":
		toggle_fps()
		var config:=ConfigFile.new()
		config.set_value("viewer","fps",active_fps)
		if config.save(fps_settings_path)!=OK:push_warning("Không lưu được giới hạn FPS của Architecture Lab.")
		return
	if street:
		if action=="back":
			street.restore()
			remove_child(street)
			street.queue_free()
			street=null
			camera.make_current()
			panel.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
			panel.layout_clock()
			if not workbench:panel.clock.show()
			$Interface.show()
			refresh()
		else:street.command(action)
		panel.queue_redraw()
		return
	if home:
		visit_command(action)
		return
	match action:
		"street","finch":
			street=Street.new()
			add_child(street)
			street.prepare(self)
			if action=="finch":street.command("finch")
			panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
			panel.clock.hide()
			panel.queue_redraw()
			return
		"home":
			enter_home()
			return
		"category":switch_category()
		"stay":return
		"jade":
			if furniture.group!=furniture.HEARTH:return
			if furniture.solo<0 or not furniture.pair_row.is_empty():
				jade_enabled=true
				isolate(4 if furniture.solo<0 else furniture.solo)
			else:
				jade_enabled=not jade_enabled
				select(part)
			return
		"compare":
			var index:int=furniture.solo if furniture.solo>=0 else (5 if furniture.group==furniture.HEARTH else 0)
			if furniture.can_pair(index):isolate(index,furniture.pair_row.is_empty())
			return
		"isolate":
			if furniture.solo>=0:isolate(-1)
			elif furniture.group>=0 and not sample.is_empty():isolate(sample.index)
		"reset":reset()
		"motion":
			if building!=0 or furniture.group>=0:return
			mill.paused=not mill.paused
			if not mill.paused and sample.get("index",-1)==2:sample.clear()
		"yard":
			if furniture.group<0 and building==0 and part!=0:
				outdoors=true
				select(0)
			else:outdoors=not outdoors
		"hide":$Interface.visible=not $Interface.visible
		"close":sample.clear()
		"match":
			if not sample.is_empty():match_tile=not match_tile
		"material":mode=(mode+1)%4
		"light":lighting.next_phase()
		_:
			var index:=action.right(1).to_int()
			if action.begins_with("set"):
				show_set(index)
				return
			if action.begins_with("prop"):
				isolate(action.trim_prefix("prop").to_int()-1,not furniture.pair_row.is_empty())
				return
			if action.begins_with("item"):
				change_building(index)
				return
			if action.begins_with("part"):select(index)
			if action.begins_with("time"):lighting.set_phase(index)
			if action.begins_with("mode"):mode=index
	refresh()

func _unhandled_input(event:InputEvent)->void:
	if workbench and (workbench.pause_motion or workbench.drag_ui):return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Z:
		command("fps")
		return
	if street:
		street.handle(event)
		return
	if home:
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_9,KEY_ESCAPE:command("back")
				KEY_J:command("walk")
				KEY_B:command("plan")
				KEY_R:command("reset")
				KEY_V:command("eyes")
				KEY_H:command("hide")
				KEY_L:command("light")
				KEY_K:command("lamps")
				KEY_T:command("finish")
				KEY_F1,KEY_F2,KEY_F3,KEY_F4:command("scale"+str(event.keycode-KEY_F1))
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8:command("stop"+str(event.keycode-KEY_1))
		elif event is InputEventMouseMotion:
			if event.button_mask&MOUSE_BUTTON_MASK_RIGHT:home.rotate_by(event.relative)
			elif $Interface.visible:panel.hover(event.position)
		elif event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT and $Interface.visible:panel.press(event.position)
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				home.scroll(event.button_index==MOUSE_BUTTON_WHEEL_UP)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_9:command("home")
			KEY_M:command("street")
			KEY_F:command("category")
			KEY_7:show_set(furniture.ORIGINAL)
			KEY_8:show_set(furniture.HEARTH)
			KEY_J:command("jade")
			KEY_C:command("compare")
			KEY_I:command("isolate")
			KEY_1,KEY_2,KEY_3,KEY_4:select(event.keycode-KEY_1)
			KEY_Q:cycle(-1)
			KEY_E:cycle(1)
			KEY_P,KEY_SPACE:command("motion")
			KEY_T:command("material")
			KEY_L:command("light")
			KEY_G:command("yard")
			KEY_H:command("hide")
			KEY_R:command("reset")
			KEY_ESCAPE:command("close")
			KEY_A:command("match")
	elif event is InputEventMouseMotion:
		if event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
			yaw-=event.relative.x*.006
			pitch=clampf(pitch+event.relative.y*.005,.02 if part==0 and outdoors else -1.47,1.52)
			if jade.visible:
				var old:=jade.global_position
				jade.beside(furniture_bounds,yaw)
				focus+=(jade.global_position-old)*.5
			if not furniture.pair_row.is_empty():
				furniture_bounds=furniture.arrange(furniture.solo,mill.global_position,yaw)
				focus=furniture_bounds.get_center()
			view()
		elif event.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
			shift+=camera.basis*Vector3(-event.relative.x,event.relative.y,0)*camera.size/get_viewport().get_visible_rect().size.y
			view()
		elif $Interface.visible:panel.hover(event.position)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				size=clampf(size*(.88 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.88),.14 if furniture.group>=0 else 1.,zoom_limit)
				view()
			MOUSE_BUTTON_LEFT:
				if panel.is_visible_in_tree() and panel.press(event.position):return
				pick(event.position)

# Inspect the source index buffer directly. Only the original mill has
# a pre-expanded triangle list with atlas bounds.
func pick(point:Vector2)->void:
	var origin:=camera.project_ray_origin(point)
	var direction:=camera.project_ray_normal(point)
	sample.clear()
	var nearest:=INF
	var pieces:Array=[preview] if building!=0 else mill.parts
	var props:=furniture.group>=0
	if props:pieces=furniture.pieces
	var indexed:=props or building!=0
	for i in pieces.size():
		var piece:MeshInstance3D=pieces[i]
		if not piece.visible:continue
		var inverse:=piece.global_transform.affine_inverse()
		var start:=inverse*origin
		var ray:=inverse.basis*direction
		var arrays:Array=furniture.arrays[i] if props else (geometry[i] if building==0 else reference_arrays)
		var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if indexed else PackedInt32Array()
		for j in range(0,ids.size() if indexed else v.size(),3):
			var a:=ids[j] if indexed else j
			var b:=ids[j+1] if indexed else j+1
			var c:=ids[j+2] if indexed else j+2
			if indexed and (v[b]-v[a]).cross(v[c]-v[a]).dot(ray)<=0.:continue
			var hit:Variant=Geometry3D.ray_intersects_triangle(start,ray,v[a],v[b],v[c])
			if hit==null:continue
			var dist:=start.distance_squared_to(hit)
			if dist>=nearest:continue
			var bary:=Geometry3D.get_triangle_barycentric_coords(hit,v[a],v[b],v[c])
			var coord:=uv[a]*bary.x+uv[b]*bary.y+uv[c]*bary.z
			if not indexed:
				var lower:=uv[a].min(uv[b]).min(uv[c])
				var upper:=uv[a].max(uv[b]).max(uv[c])
				var inset:=((upper-lower)*.25).min(Vector2.ONE*(.20/128.))
				coord=coord.clamp(lower+inset,upper-inset)
			var texel:=(coord.posmod(1.)*128.).floor().min(Vector2(127,127))
			if indexed:
				var pixels:Image=furniture.pixels[i] if props else reference_pixels
				if pixels.get_pixelv(Vector2i(texel)).a<.5:continue
			nearest=dist
			var area:=(v[b]-v[a]).cross(v[c]-v[a]).length()
			var uv_area:=absf((uv[b]-uv[a]).cross(uv[c]-uv[a]))
			sample={"index":i,"piece":piece,"triangle":j/3,"position":Vector3(hit),"pixel":texel,
				"density":128.*sqrt(uv_area/maxf(area,.0000001)),"uv":PackedVector2Array([uv[a],uv[b],uv[c]]),
				"face":PackedVector3Array([v[a],v[b],v[c]])}
	if not sample.is_empty():
		if props:atlas=furniture.textures[sample.index]
		mill.paused=true
		$Interface.show()
		material.set_shader_parameter("tile_index",(sample.pixel/16.).floor())
	refresh()

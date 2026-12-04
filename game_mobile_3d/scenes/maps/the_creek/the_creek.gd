extends Node3D

const Layout = preload("res://scenes/maps/the_creek/creek_layout.gd")
const Terrain = preload("res://scenes/maps/the_creek/creek_terrain.gd")
const Sources = preload("res://scenes/maps/the_creek/creek_sources.gd")
const Graphics = preload("res://scenes/maps/the_creek/creek_graphics.gd")
const Dressing = preload("res://scenes/maps/the_creek/creek_dressing.gd")
const ShadowCull = preload("res://scenes/maps/the_creek/creek_shadow_cull.gd")
const ShutterMaterial = preload("res://scenes/maps/the_creek/creek_shutter.gdshader")
const PlayerFactory = preload("res://scripts/world_map_player_factory.gd")
const Presentation = preload("res://scripts/world_map_presentation.gd")
const DayNight = preload("res://scripts/biome_day_night.gd")
const CAMERA_OFFSET := Vector3(12, 15, 16)
const CAMERA_ZOOM_STEP := 0.84
const REVIEW_HOURS := [6., 12., 18.5, 22.]
const MD2_HOUSE_PLOT := Vector2(109.5, -18.5)
const MD2_HOUSE_VIEW := Vector2(102., -14.)
const MD2_HOUSE_HELP := "   ·   K So tỷ lệ nhà MD2"
const LINTEL_CLEARANCE := {
	"gas_station": AABB(Vector3(-1.904,1.872,-.31),Vector3(.918,.30,.68)),
	"farmhouse": AABB(Vector3(-.585,2.102,2.15),Vector3(.944,.27,.55)),
}

var hour := 12.
var cycle_enabled := false
var map_ready := false
var build_msec := 0
var placed_buildings := 0
var review_enabled := true
var quiet_review := false
var terrain: Terrain
var presentation: Presentation
var player: CharacterBody3D
var sources := Sources.new()
var graphics: Graphics
var dressing: Dressing
var _districts: Dictionary[String, Node3D] = {}
var _overview := false
var _raised_focus := 0.
var _roof_cutaway := false
var _review_index := 0
var _overview_fit_size := 0.0
var _roofs: Array[Dictionary] = []
var _doors: Array[Dictionary] = []
var _shutters: Array[Dictionary] = []
var _house_comparison: Node3D
var _comparison_return := Vector2.ZERO
var _comparison_zoom := 0.
var _comparison_overview := false
var _shadow_cull: ShadowCull

@onready var gameplay_camera: Camera3D = $Camera3D
@onready var overview_camera: Camera3D = $OverviewCamera
@onready var _sun: DirectionalLight3D = $Sun
@onready var _gameplay_size := gameplay_camera.size
@onready var _overview_home := overview_camera.position
@onready var _review_help: String = $HUD/Help.text


func _enter_tree() -> void:
	presentation = Presentation.new()
	presentation.name = "RenderPresentation"
	add_child(presentation)
	presentation.begin(self)
	var private_player := PlayerFactory.uses_private_player() and OS.has_feature("editor")
	player = PlayerFactory.create(private_player)
	player.name = "Player"
	$Actors.add_child(player)


func _ready() -> void:
	var started := Time.get_ticks_msec()
	if RenderingServer.get_current_rendering_method() == "mobile" \
			and OS.get_environment("GAF_THE_CREEK_SHADOW_CULL") != "baseline":
		_shadow_cull = ShadowCull.new()
	_set_review_title.call_deferred()
	get_viewport().msaa_3d = Viewport.MSAA_2X
	for district: String in Layout.DISTRICTS:
		var node := Node3D.new()
		node.name = district
		$Districts.add_child(node)
		_districts[district] = node
	terrain = Terrain.new()
	terrain.name = "Terrain"
	add_child(terrain)
	var materials := sources.landscape_materials(terrain)
	terrain.build(materials, {&"grass": .83, &"dirt": .75, &"rock": 1.0, &"sidewalk": 1.8, &"farmland": 1.15})
	for item: Array in Layout.BUILDINGS:
		_place_building(item)
	dressing = Dressing.new()
	dressing.name = "LandscapeDetails"
	add_child(dressing)
	dressing.build(self,materials)
	_build_map_limits()
	graphics = Graphics.new()
	graphics.name = "MapGraphics"
	add_child(graphics)
	graphics.setup($Sun, $WorldEnvironment, gameplay_camera)
	get_viewport().size_changed.connect(_fit_overview)
	_fit_overview()
	if is_instance_valid(player.get("visual")):
		presentation.setup()
	set_overview(false)
	set_hour(hour)
	move_player(Layout.from_reference(Layout.SPAWN))
	build_msec = Time.get_ticks_msec() - started
	map_ready = true
	sources.release()
	if review_enabled and OS.has_feature("editor"):
		$HUD/Help.text = _review_help + MD2_HOUSE_HELP
	print("THE_CREEK_READY districts=%d buildings=%d oak_variants=%d trees=%d terrain_md2=%s water_md2_inputs=%s time_ms=%d missing=%s" %
			[_districts.size(), placed_buildings, sources.oak_variants, dressing.tree_count, sources.terrain_verified,
			sources.water_verified, build_msec, sources.missing])


func _build_map_limits() -> void:
	var limits := StaticBody3D.new()
	limits.name = "PlayableBoundary"
	limits.collision_mask = 0
	add_child(limits)
	for edge: Vector3 in [Vector3(Terrain.X_MIN,0,0), Vector3(Terrain.X_MAX,0,0),
			Vector3(0,0,Terrain.Z_MIN), Vector3(0,0,Terrain.Z_MAX)]:
		var outside := edge.normalized()
		var shape := WorldBoundaryShape3D.new()
		shape.plane = Plane(-outside, -edge.length())
		var collision := CollisionShape3D.new()
		collision.shape = shape
		limits.add_child(collision)


func surface_height(x: float, z: float) -> float:
	return terrain.height_at(x,z)


func district(which: String) -> Node3D:
	return _districts[which]


func _place_building(item: Array) -> void:
	var spot := Layout.building_site(item)
	var id: String = item[1]
	var model: Node3D
	var walk_in: bool = item[7]
	var use_md2_furniture := OS.get_environment("GAF_THE_CREEK_FURNITURE") != "authored"
	var use_scale_study := OS.get_environment("GAF_THE_CREEK_COTTAGES") != "baseline" \
		and OS.get_environment("GAF_THE_CREEK_MATERIALS") != "original"
	var deeper_cottage := false
	if id in Layout.DEEPER_COTTAGES and use_scale_study:
		if id != "house_charcoal" or use_md2_furniture:
			if OS.get_environment("GAF_THE_CREEK_COTTAGE_FRONTAGES") != "baseline":
				model = sources.model("cottage_frontages/buildings",id,true)
			if model == null:
				model = sources.model("cottage_scale/buildings",id,true)
			deeper_cottage = model != null
	if id == "farmhouse" and use_md2_furniture \
			and OS.get_environment("GAF_THE_CREEK_FARMHOUSE") != "baseline" \
			and OS.get_environment("GAF_THE_CREEK_MATERIALS") != "original":
		model = sources.model("farmhouse_scale/buildings",id,true)
		if model != null:
			model.set_meta(&"farmhouse_extended",true)
	if model == null and id in ["farmhouse","house_charcoal","house_garage"] and use_md2_furniture:
		model = sources.model("md2_preview/buildings",id,true)
	if Layout.COTTAGE_ROOMS.has(id) or id == "house_garage":
		if model == null:
			model = sources.model("furnished/buildings",id,true)
		walk_in = model != null
	if model == null and id in ["gas_station","small_motel"] \
			and OS.get_environment("GAF_THE_CREEK_ROADSIDE") != "baseline" \
			and OS.get_environment("GAF_THE_CREEK_MATERIALS") != "original":
		if id == "gas_station" and OS.get_environment("GAF_THE_CREEK_GAS_STORE") != "baseline":
			if OS.get_environment("GAF_THE_CREEK_GAS_FORECOURT") != "baseline":
				model = sources.model("gas_forecourt/buildings",id,true)
				if model != null:
					model.set_meta(&"gas_forecourt",true)
			if model == null:
				model = sources.model("gas_store_scale/buildings",id,true)
			if model != null:
				model.set_meta(&"gas_store_extended",true)
		if id == "small_motel" and OS.get_environment("GAF_THE_CREEK_MOTEL") != "baseline":
			if OS.get_environment("GAF_THE_CREEK_MOTEL_FLOOR") != "baseline":
				if OS.get_environment("GAF_THE_CREEK_MOTEL_ROOMS") != "baseline":
					model = sources.model("motel_guest_rooms/buildings",id,true)
					if model != null:
						model.set_meta(&"motel_guest_rooms",true)
				if model == null:
					model = sources.model("motel_floor_materials/buildings",id,true)
			if model == null:
				model = sources.model("motel_circulation/buildings",id,true)
			if model != null:
				model.set_meta(&"motel_circulation",true)
		if model == null:
			model = sources.model("roadside_clearance/buildings",id,true)
		if model != null:
			model.set_meta("roadside_clearance",true)
	if id == "church" and OS.get_environment("GAF_THE_CREEK_CHURCH") != "baseline" \
			and OS.get_environment("GAF_THE_CREEK_MATERIALS") != "original":
		model = sources.model("church_nave/buildings",id,true)
		if model != null:
			model.set_meta(&"nave_extended",true)
	if id == "clinic" and OS.get_environment("GAF_THE_CREEK_CLINIC") != "baseline" \
			and OS.get_environment("GAF_THE_CREEK_MATERIALS") != "original":
		model = sources.model("clinic_rooms/buildings",id,true)
		if model != null:
			model.set_meta(&"clinic_rooms",true)
	if id == "fire_station" and OS.get_environment("GAF_THE_CREEK_FIRE") != "baseline" \
			and OS.get_environment("GAF_THE_CREEK_MATERIALS") != "original":
		model = sources.model("fire_clearances/buildings",id,true)
		if model != null:
			model.set_meta(&"fire_clearances",true)
	if model == null:
		model = sources.model("buildings",id)
	if model == null:
		return
	model.name = str(item[2]).replace(" ", "")
	model.position = Vector3(spot.x, terrain.height_at(spot.x, spot.y) + .017, spot.y)
	model.set_meta("building_asset",id)
	model.set_meta("walk_in",walk_in)
	model.set_meta("deeper_cottage",deeper_cottage)
	district(item[0]).add_child(model)
	placed_buildings += 1
	if walk_in:
		var rear_extension := Layout.COTTAGE_DEPTH_EXTENSION if deeper_cottage else 0.0
		if model.get_meta(&"nave_extended",false):
			rear_extension = Layout.CHURCH_NAVE_EXTENSION
		if model.get_meta(&"farmhouse_extended",false):
			rear_extension = Layout.FARMHOUSE_DEPTH_EXTENSION
		if model.get_meta(&"gas_store_extended",false):
			rear_extension = Layout.GAS_STORE_DEPTH_EXTENSION
		var roof_site := spot - Vector2(0.0,rear_extension * .5)
		var roof_radius := Vector2(item[5],item[6] + rear_extension) * .5
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var label := str(mesh.name)
			if label.begins_with("Shell_") or label.begins_with("Floor_"):
				_attach_structure_collision(mesh,model,id)
			elif label.begins_with("Roof_"):
				_roofs.append({"node":mesh, "site":roof_site, "radius":roof_radius})
			elif label.begins_with("Interior_"):
				mesh.visibility_range_end = 41.
			elif label.begins_with("Door_"):
				var room_swing := 0.0
				if model.get_meta(&"clinic_rooms",false):
					room_swing = Layout.CLINIC_SWINGS.get(label,0.)
				elif model.get_meta(&"fire_clearances",false) and label == "Door_Office_Passage":
					room_swing = -1.39
				elif model.get_meta(&"gas_forecourt",false) and label == "Door_Rear":
					room_swing = -1.39
				_register_door(mesh,room_swing,model.get_meta(&"fire_clearances",false))
		_attach_furnishing_collision(model,id)
	elif id == "silo" and model.get_meta(&"calibrated_scale",false):
		var shaft := CylinderShape3D.new()
		shaft.radius = 1.47
		shaft.height = 8.40
		var collider := CollisionShape3D.new()
		collider.shape = shaft
		collider.position.y = shaft.height*0.5
		var body := StaticBody3D.new()
		body.name = "SiloShaft"
		body.collision_mask = 0
		body.add_child(collider)
		model.add_child(body)
	else:
		dressing_collision(model, Vector3(minf(item[5] - .8, 5.6), 2.4, minf(item[6] - .7, 3.65)),
			Vector3(0.,1.18,0.))
	if _shadow_cull != null:
		_shadow_cull.add_building(model)


func _attach_furnishing_collision(model: Node3D, id: String) -> void:
	var furniture: Array = Layout.INTERIOR_COLLISION.get(id, [])
	if model.get_meta(&"shops_rooms",false):
		furniture = Layout.SHOPS_ROOM_COLLISION
	if model.get_meta(&"workshop_layout",false):
		furniture = Layout.WORKSHOP_COLLISION
	if model.get_meta(&"motel_circulation",false):
		furniture = furniture.duplicate()
		furniture[1] = [Vector3(-1.183,.559,-1.730),Vector3(1.500,1.071,2.258)]
		furniture.append([Vector3(-1.681,.327,.178),Vector3(.488,.607,.507)])
		furniture.append([Vector3(-1.423,.498,1.286),Vector3(.444,.950,.399)])
	if model.get_meta(&"motel_guest_rooms",false):
		furniture[0] = [Vector3(-5.475,.559,-1.613),Vector3(1.500,1.071,2.258)]
		furniture[2] = [Vector3(3.070,.559,-1.613),Vector3(1.500,1.071,2.258)]
		furniture.append([Vector3(-5.981,.327,.188),Vector3(.488,.607,.507)])
		furniture.append([Vector3(-4.623,.498,1.356),Vector3(.444,.950,.399)])
		furniture.append([Vector3(2.823,.179,1.270),Vector3(.623,.297,.539)])
	if id == "gas_station" and model.get_meta("roadside_clearance",false):
		furniture = Layout.GAS_STATION_WIDER_AISLE_COLLISION
		if model.get_meta(&"gas_store_extended",false):
			furniture = furniture + Layout.GAS_STORE_REAR_FURNITURE_COLLISION
	if model.get_meta(&"clinic_rooms",false):
		furniture = furniture + Layout.CLINIC_COUCH_COLLISION
	if model.get_meta(&"fire_clearances",false):
		furniture = furniture.duplicate()
		furniture[0] = Layout.FIRE_ENGINE_COLLISION
	if id == "church" and model.get_meta(&"nave_extended",false):
		furniture = furniture.duplicate()
		var altar: Array = furniture[-1]
		furniture[-1] = [altar[0]-Vector3(0.,0.,Layout.CHURCH_NAVE_EXTENSION),altar[1]]
	if id == "barn" and model.get_meta(&"calibrated_scale",false):
		var s := Layout.BARN_PLAN_SCALE
		var portal := Layout.BARN_PORTAL_Z
		var stalls: Array = furniture[0]
		var center: Vector3 = stalls[0]
		var size: Vector3 = stalls[1]
		furniture = [[Vector3(center.x*s.x,center.y,portal+(center.z-portal)*s.y),
			Vector3(size.x*s.x,size.y,size.z*s.y)]]
	if id == "farmhouse":
		var source_furniture := model.find_children("Interior_MD2_*","MeshInstance3D",true,false)
		if not source_furniture.is_empty():
			furniture = Layout.FARMHOUSE_KITCHEN_COLLISION.duplicate()
			if model.get_meta(&"farmhouse_extended",false):
				var cabinet: Array = furniture[0]
				furniture[0] = [cabinet[0]-Vector3(0.,0.,Layout.FARMHOUSE_DEPTH_EXTENSION),cabinet[1]]
				furniture.append(Layout.FARMHOUSE_BED_COLLISION)
			var to_building := model.global_transform.affine_inverse()
			for mesh: MeshInstance3D in source_furniture:
				var bounds := (to_building * mesh.global_transform) * mesh.get_aabb()
				furniture.append([bounds.get_center(),bounds.size])
	if Layout.COTTAGE_ROOMS.has(id):
		var side: float = Layout.COTTAGE_ROOMS[id][1]
		var rear_shift := Layout.COTTAGE_FURNITURE_REAR_SHIFT if model.get_meta("deeper_cottage",false) else 0.0
		furniture = [
			[Vector3(1.66*side,.58,-.58-rear_shift),Vector3(1.31,.75,2.35)],
			[Vector3(-1.46*side,.83,-1.14-rear_shift),Vector3(1.93,1.25,1.25)],
			[Vector3(-1.46*side,.48,-.03-rear_shift),Vector3(.80,.55,.81)],
			[Vector3(1.70*side,.44,.80-rear_shift),Vector3(.97,.48,.38)],
		]
		var source_bed := model.find_child("Interior_MD2_SM_Bed_Red",true,false) as MeshInstance3D
		if source_bed:
			var to_building := model.global_transform.affine_inverse()
			var bounds := (to_building * source_bed.global_transform) * source_bed.get_aabb()
			furniture[0] = [bounds.get_center(),bounds.size]
	if furniture.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "FixedFurniture"
	body.collision_mask = 0
	for row: Array in furniture:
		var shape := BoxShape3D.new()
		shape.size = row[1]
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = row[0]
		body.add_child(collider)
	model.add_child(body)


func _attach_structure_collision(visual: MeshInstance3D, model: Node3D, id: String) -> void:
	if visual.mesh == null:
		return
	var shape: ConcavePolygonShape3D
	if LINTEL_CLEARANCE.has(id) and str(visual.name).begins_with("Shell_") \
			and not model.get_meta("roadside_clearance",false):
		var opening: AABB = LINTEL_CLEARANCE[id]
		var source := visual.mesh.get_faces()
		var kept := PackedVector3Array()
		var to_building := model.global_transform.affine_inverse() * visual.global_transform
		var back_to_mesh := to_building.affine_inverse()
		for i in range(0,source.size(),3):
			var a := to_building * source[i]
			var b := to_building * source[i+1]
			var c := to_building * source[i+2]
			var triangle_bounds := AABB(a,Vector3.ZERO).expand(b).expand(c)
			if not opening.grow(.001).intersects(triangle_bounds):
				kept.append(source[i])
				kept.append(source[i+1])
				kept.append(source[i+2])
				continue
			_append_around_opening(kept,[a,b,c],opening,back_to_mesh)
		shape = ConcavePolygonShape3D.new()
		shape.set_faces(kept)
	else:
		shape = visual.mesh.create_trimesh_shape()
	if shape == null:
		return
	shape.backface_collision = true
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.add_child(collider)
	visual.add_child(body)


func _append_around_opening(faces: PackedVector3Array,remaining: Array[Vector3],
		opening: AABB,back_to_mesh: Transform3D) -> void:
	# Remove the collision volume over the two low lintels without changing
	# their visual mesh or the walls on either side of the door.
	for axis in 3:
		for sign: float in [-1.,1.]:
			if remaining.size() < 3:
				return
			var limit := opening.position[axis] if sign < 0. else opening.end[axis]
			var inside: Array[Vector3] = []
			var outside: Array[Vector3] = []
			for i in remaining.size():
				var a := remaining[i]
				var b := remaining[(i+1)%remaining.size()]
				var from := (a[axis]-limit)*sign
				var to := (b[axis]-limit)*sign
				if from <= 0.:
					inside.append(a)
				else:
					outside.append(a)
				if (from < 0. and to > 0.) or (from > 0. and to < 0.):
					var point := a.lerp(b,from/(from-to))
					inside.append(point)
					outside.append(point)
			for i in range(1,outside.size()-1):
				faces.append(back_to_mesh*outside[0])
				faces.append(back_to_mesh*outside[i])
				faces.append(back_to_mesh*outside[i+1])
			remaining = inside


func _register_door(mesh: MeshInstance3D, room_swing := 0.0, behind_header := false) -> void:
	var bounds := mesh.get_aabb()
	var shutter := str(mesh.name).begins_with("Door_Shutter")
	var height_limit := 4.6 if shutter and behind_header else 2.9
	if bounds.size.y > height_limit or bounds.size.y < 1.1 or (not shutter and (bounds.size.x > 2.6 or bounds.size.z > 2.6)):
		return
	if shutter:
		_register_shutter(mesh,behind_header)
		return
	var long_axis := 0 if bounds.size.x >= bounds.size.z else 2
	var right_leaf := str(mesh.name).ends_with("_Right")
	var hinge := bounds.get_center()
	var far_edge := right_leaf or room_swing != 0.
	hinge[long_axis] = bounds.end[long_axis] if far_edge else bounds.position[long_axis]
	hinge.y = bounds.position.y
	var pivot := Node3D.new()
	pivot.name = mesh.name + "Hinge"
	var old_parent := mesh.get_parent() as Node3D
	var hinge_position := mesh.transform * hinge
	old_parent.add_child(pivot)
	pivot.position = hinge_position
	mesh.reparent(pivot, true)
	var angle := -1.39 if (long_axis == 0) != right_leaf else 1.39
	_doors.append({"pivot":pivot,"radius":2.35,"angle":room_swing if room_swing != 0. else angle})


func _register_shutter(mesh: MeshInstance3D, behind_header: bool) -> void:
	var closed_bounds := mesh.transform * mesh.get_aabb()
	if behind_header:
		var cutoff := (mesh.global_transform * mesh.get_aabb()).end.y + .012
		for slot in mesh.mesh.get_surface_count():
			var original := mesh.get_active_material(slot) as BaseMaterial3D
			if original == null or original.albedo_texture == null:
				continue
			var material := ShaderMaterial.new()
			material.shader = ShutterMaterial
			material.set_shader_parameter("base_color",original.albedo_texture)
			material.set_shader_parameter("tint",original.albedo_color)
			material.set_shader_parameter("vertex_tint",original.vertex_color_use_as_albedo)
			material.set_shader_parameter("roughness",original.roughness)
			material.set_shader_parameter("metalness",original.metallic)
			material.set_shader_parameter("header_world_y",cutoff)
			mesh.set_surface_override_material(slot,material)
	var body := AnimatableBody3D.new()
	body.name = mesh.name + "Lift"
	body.collision_mask = 0
	body.sync_to_physics = false
	body.position = Vector3(closed_bounds.get_center().x,closed_bounds.position.y,closed_bounds.get_center().z)
	mesh.get_parent().add_child(body)
	mesh.reparent(body,true)
	var shape := BoxShape3D.new()
	shape.size = closed_bounds.size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = closed_bounds.size.y * .5
	body.add_child(collider)
	_shutters.append({"body":body,"leaf":mesh,"collider":collider,
		"closed_y":closed_bounds.position.y,"travel":closed_bounds.size.y * .96})


func _physics_process(delta: float) -> void:
	if not map_ready:
		return
	var spot := Vector2(player.global_position.x,player.global_position.z)
	var blend := 1. - exp(-delta * 8.)
	for shutter: Dictionary in _shutters:
		var body: AnimatableBody3D = shutter.body
		var here := Vector2(body.global_position.x,body.global_position.z)
		var open := spot.distance_squared_to(here) < 2.35 * 2.35
		var target: float = shutter.closed_y + (shutter.travel if open else 0.)
		body.position.y = lerpf(body.position.y,target,blend)
		var retracted: bool = body.position.y >= shutter.closed_y + shutter.travel * .92
		shutter.leaf.visible = not retracted
		var collider: CollisionShape3D = shutter.collider
		if collider.disabled != retracted:
			collider.set_deferred("disabled",retracted)


func dressing_collision(parent: Node3D, size: Vector3, offset: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.position = offset
	body.rotation.y = yaw
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)


func move_player(spot: Vector2) -> void:
	var ground := surface_height(spot.x, spot.y)
	if not is_finite(ground):
		return
	var target := Vector3(spot.x,ground + .12,spot.y)
	if player.has_method("_reset_map_actor_at") and is_instance_valid(player.get("visual")):
		player._reset_map_actor_at(target)
	else:
		player.global_position = target
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
	_raised_focus = ground
	_follow_camera(0.)


func set_hour(next: float) -> void:
	hour = fposmod(next,24.)
	if is_instance_valid(graphics):
		graphics.apply_hour(hour)
		if _overview:
			_overview_environment()
	if is_instance_valid(dressing):
		dressing.set_hour(hour)


func set_overview(active: bool) -> void:
	_overview = active
	district("Cliffs").get_node("ScenicPerimeter").visible = not active
	if active:
		overview_camera.make_current()
	else:
		gameplay_camera.make_current()
	if is_instance_valid(graphics):
		graphics.apply_hour(hour)
		if active:
			_overview_environment()


func _overview_environment() -> void:
	# The overhead survey is outside the distance used for the gameplay fog.
	var clear := ($WorldEnvironment.environment as Environment).duplicate() as Environment
	clear.fog_enabled = false
	overview_camera.environment = clear


func _fit_overview() -> void:
	var dimensions := get_viewport().get_visible_rect().size
	var width := Terrain.X_MAX - Terrain.X_MIN
	var depth := Terrain.Z_MAX - Terrain.Z_MIN
	_overview_home.x = (Terrain.X_MIN + Terrain.X_MAX) * .5
	_overview_fit_size = maxf(depth*.95, (width+13.) / maxf(1.,dimensions.x / maxf(1.,dimensions.y)))
	overview_camera.position = _overview_home
	overview_camera.size = _overview_fit_size


func _zoom_camera(steps: float, screen_point: Vector2) -> void:
	var factor := pow(CAMERA_ZOOM_STEP, steps)
	if not _overview:
		gameplay_camera.size = clampf(gameplay_camera.size * factor, _gameplay_size * .36, _gameplay_size * 1.85)
		return
	var next := clampf(overview_camera.size * factor, _overview_fit_size * .10, _overview_fit_size * 1.15)
	if is_equal_approx(overview_camera.size,next):
		return
	# Keep the pointed-at location under the cursor as the orthographic frame changes.
	var anchor := overview_camera.project_ray_origin(screen_point)
	overview_camera.size = next
	overview_camera.position += anchor - overview_camera.project_ray_origin(screen_point)


func _set_review_title() -> void:
	DisplayServer.window_set_title("The Creek | GameAssetFactory")


func _toggle_house_comparison() -> void:
	if not OS.has_feature("editor"):
		return
	if is_instance_valid(_house_comparison):
		remove_child(_house_comparison)
		_house_comparison.queue_free()
		_house_comparison = null
		gameplay_camera.size = _comparison_zoom
		move_player(_comparison_return)
		set_overview(_comparison_overview)
		$HUD/Help.text = _review_help + MD2_HOUSE_HELP
		return
	var reference := sources.town_house_scale_reference()
	var visual := reference as MeshInstance3D
	if reference != null and visual == null:
		var meshes := reference.find_children("*", "MeshInstance3D", true, false)
		visual = meshes.front() as MeshInstance3D if not meshes.is_empty() else null
	if visual == null:
		if reference != null:
			reference.free()
		$HUD/Help.text = _review_help + "\nK Thử lại đối chiếu MD2 · Thiếu file mẫu đã xác thực"
		return
	var bounds := visual.get_aabb()
	var ground := surface_height(MD2_HOUSE_PLOT.x, MD2_HOUSE_PLOT.y)
	var cottage := district("Neighborhood").get_node("EastFarmCottage") as Node3D
	_house_comparison = Node3D.new()
	_house_comparison.name = "MD2HouseScaleComparison"
	add_child(_house_comparison)
	_house_comparison.add_child(reference)
	reference.position = Vector3(MD2_HOUSE_PLOT.x, ground - bounds.position.y, MD2_HOUSE_PLOT.y)
	reference.rotation.y = PI
	visual.create_trimesh_collision()
	_add_house_comparison_label("The Creek · Terracotta Cottage", cottage.position + Vector3(0., .06, 4.15))
	_add_house_comparison_label("MD2 · Town House D", Vector3(MD2_HOUSE_PLOT.x, ground + .06, MD2_HOUSE_PLOT.y + 4.15))
	_comparison_return = Vector2(player.position.x, player.position.z)
	_comparison_zoom = gameplay_camera.size
	_comparison_overview = _overview
	set_overview(false)
	gameplay_camera.size = 18.
	move_player(MD2_HOUSE_VIEW)
	$HUD/Help.text = _review_help + "   ·   K Kết thúc đối chiếu"


func _add_house_comparison_label(caption: String, where: Vector3) -> void:
	var label := Label3D.new()
	label.text = caption
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = .0085
	label.position = where + Vector3.UP * .38
	_house_comparison.add_child(label)


func _follow_camera(delta: float) -> void:
	var jump_active: bool = player.get("jump_active") == true
	if delta > 0. and player.is_on_floor() and not jump_active:
		_raised_focus = lerpf(_raised_focus, player.global_position.y, 1. - exp(-delta / .16))
	var focus := presentation.player_position() if presentation.enabled else player.global_position
	var height := _raised_focus + (3.35 if is_instance_valid(_house_comparison) else 0.)
	gameplay_camera.position = Vector3(focus.x, height, focus.z) + CAMERA_OFFSET


func _process(delta: float) -> void:
	if not map_ready:
		return
	if cycle_enabled:
		set_hour(DayNight.advance(hour, delta, Graphics.PROFILE.cycle_minutes * 60.))
	_follow_camera(delta)
	if _shadow_cull != null:
		if gameplay_camera.is_current():
			_shadow_cull.update(gameplay_camera, _sun)
		else:
			_shadow_cull.restore()
	var spot := Vector2(player.global_position.x, player.global_position.z)
	var near_edge := spot.x < Terrain.X_MIN+2.0 or spot.x > Terrain.X_MAX-2.0 \
		or spot.y < Terrain.Z_MIN+2.0 or spot.y > Terrain.Z_MAX-2.0
	$HUD/MapLimit.visible = near_edge and not _overview
	for item: Dictionary in _roofs:
		var difference: Vector2 = (spot - item.site).abs()
		item.node.visible = not (_roof_cutaway and difference.x < item.radius.x and difference.y < item.radius.y)
	for item: Dictionary in _doors:
		var pivot: Node3D = item.pivot
		var here := Vector2(pivot.global_position.x, pivot.global_position.z)
		var opening: bool = spot.distance_squared_to(here) < item.radius * item.radius
		var blend := 1. - exp(-delta * 8.)
		var angle: float = item.angle if opening else 0.
		pivot.rotation.y = lerpf(pivot.rotation.y, angle, blend)
	dressing.update_access(spot)
	if player.global_position.y < -8.:
		move_player(Layout.from_reference(Layout.SPAWN))


func _unhandled_input(event: InputEvent) -> void:
	if not map_ready or not review_enabled:
		return
	if event is InputEventMouseButton and event.pressed:
		var wheel_up: bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
		if wheel_up or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var steps: float = event.factor if event.factor > 0.0 else 1.0
			_zoom_camera(steps if wheel_up else -steps,event.position)
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_V: set_overview(not _overview)
		KEY_EQUAL, KEY_KP_ADD: _zoom_camera(1.0,get_viewport().get_visible_rect().get_center())
		KEY_MINUS, KEY_KP_SUBTRACT: _zoom_camera(-1.0,get_viewport().get_visible_rect().get_center())
		KEY_0:
			if _overview:
				_fit_overview()
			else:
				gameplay_camera.size = _gameplay_size
		KEY_T: _roof_cutaway = not _roof_cutaway
		KEY_Y: set_hour(DayNight.next_hour(hour, REVIEW_HOURS))
		KEY_U: cycle_enabled = not cycle_enabled
		KEY_K:
			if not OS.has_feature("editor"):
				return
			_toggle_house_comparison()
		KEY_M:
			_review_index = (_review_index + 1) % Layout.REVIEW_POINTS.size()
			var site: Vector2 = Layout.REVIEW_POINTS.values()[_review_index]
			set_overview(false)
			move_player(Layout.from_reference(site))
		KEY_R: move_player(Layout.from_reference(Layout.SPAWN))
		_: return
	get_viewport().set_input_as_handled()

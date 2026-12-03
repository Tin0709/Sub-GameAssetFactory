extends SceneTree

const Map = preload("res://scenes/maps/the_creek/TheCreek.tscn")
const Layout = preload("res://scenes/maps/the_creek/creek_layout.gd")
const CASES := [
	["01-main-street-noon",Vector2(-42,-5.4),12.],
	["02-shops-dawn",Vector2(-47,-8.3),6.8],
	["03-farms-noon",Vector2(27,27),12.],
	["04-creek-sunset",Vector2(-24.7,27.4),18.],
	["05-town-night",Vector2(6,-7.95),22.],
	["06-church-dawn",Vector2(-69,-34.7),6.],
	["07-cliffs-noon",Vector2(48,-30),12.],
]
const EDGE_CASES := [
	["74-west-street-edge",Vector2(-86.8,-4.0),12.0],
	["75-east-street-edge",Vector2(86.6,-4.0),12.0],
	["76-south-field-edge",Vector2(39.5,53.9),12.0],
	["77-south-creek-edge",Vector2(9.4,54.0),18.4],
	["78-northeast-ridge-edge",Vector2(69.6,-53.5),8.2],
	["79-west-creek-edge",Vector2(-86.4,2.3),12.0],
]
const GRAPHICS_CASES := [
	["80-town-predawn",Vector2(-30.0,-8.1),2.5],
	["81-church-morning",Vector2(-69.5,-34.2),7.0],
	["82-town-noon",Vector2(-30.0,-8.1),12.0],
	["83-creek-twilight",Vector2(-24.7,27.4),19.7],
	["84-town-night",Vector2(-30.0,-8.1),22.0],
	["85-farm-morning",Vector2(19.4,26.3),7.0],
	["86-farm-noon",Vector2(19.4,26.3),12.0],
	["87-farm-evening",Vector2(19.4,26.3),17.1],
]
const WATER_CASES := [
	["10-footbridge-noon",Vector2(-24.7,27.4),12.],
	["11-creek-bend-noon",Vector2(-51,17),12.],
	["12-pond-noon",Vector2(70,36),12.],
	["30-creek-bend-dusk",Vector2(-51,17),18.5],
	["31-pond-crossing-dawn",Vector2(72.4,36.65),6.8],
]
const RIDGE_CASES := [
	["13-ridge-approach",Vector2(63.5,-22.0),12.],
	["14-ridge-footpath",Vector2(69.2,-27.2),12.],
	["15-ridge-eastern-turn",Vector2(73.9,-34.3),16.],
	["16-ridge-northern-saddle",Vector2(68.0,-48.7),8.0],
]
const TOWN_CASES := [
	["18-park-entry",Vector2(-24.0,-16.4),12.0],
	["19-park-court",Vector2(-27.0,-25.55),12.0],
	["20-civic-passage",Vector2(-7.75,-16.8),16.0],
	["21-park-evening",Vector2(-26.0,-20.0),19.4],
	["22-park-entry-path",Vector2(-26.8,-16.8),12.0],
	["23-cottage-stone-steps",Vector2(-32.0,-29.1),11.4],
]
const FARM_CASES := [
	["25-farmyard-entrance",Vector2(19.3,26.6),12.0],
	["26-field-headland",Vector2(34.1,38.1),16.0],
	["27-pond-crossing",Vector2(72.4,36.65),12.0],
	["28-pasture-edge",Vector2(58.4,16.0),8.8],
	["49-orchard-gate",Vector2(-24.7,27.3),12.0],
	["50-orchard-aisle",Vector2(-15.9,19.4),12.0],
	["51-barn-dusk",Vector2(29.9,26.3),18.4],
	["52-workshop-morning",Vector2(55.3,29.0),8.2],
	["53-farmhouse-noon",Vector2(11.0,26.1),12.0],
	["71-farm-street-crossing-noon",Vector2(53.0,-3.5),12.0],
	["72-farm-court-noon",Vector2(19.4,26.3),12.0],
	["73-farm-court-morning",Vector2(19.4,26.3),8.2],
]
const CHURCH_CASES := [
	["32-church-trailhead",Vector2(-60.8,-10.2),12.0],
	["33-church-stair-foot",Vector2(-69.25,-22.45),12.0],
	["34-church-forecourt",Vector2(-69.5,-34.2),12.0],
	["35-churchyard-at-dusk",Vector2(-61.0,-37.9),19.5],
]
const MATERIAL_CASES := [
	["37-clinic-materials-noon",Vector2(-18.0,-9.3),12.0],
	["38-fire-station-materials-noon",Vector2(4.7,-9.1),12.0],
	["39-shops-materials-noon",Vector2(-45.5,-9.2),12.0],
	["40-clinic-materials-dusk",Vector2(-18.0,-9.3),18.6],
	["41-fire-station-materials-dusk",Vector2(8.45,-9.1),18.6],
	["42-shops-materials-morning",Vector2(-40.6,-9.2),8.1],
]
const NEIGHBORHOOD_MATERIAL_CASES := [
	["43-gas-station-noon",Vector2(-69.4,-8.8),12.0],
	["44-motel-noon",Vector2(31.3,-15.8),12.0],
	["45-north-cottages-morning",Vector2(-32.0,-29.15),9.0],
	["46-east-cottages-noon",Vector2(55.15,-10.5),12.0],
	["47-motel-dusk",Vector2(31.3,-15.8),18.6],
	["48-gas-station-dusk",Vector2(-69.4,-8.8),18.6],
]
const INTERIOR_CASES := [
	["55-clinic-reception","clinic",Vector2(-0.6,1.9),Vector2(0.0,0.2),10.2,12.0],
	["56-shops-diner","shops",Vector2(0.55,1.3),Vector2(0.55,0.3),7.6,12.0],
	["57-church-nave","church",Vector2(1.45,1.75),Vector2(1.27,0.0),8.25,12.0],
	["58-church-sanctuary-dusk","church",Vector2(1.45,0.4),Vector2(1.27,-1.2),7.7,18.5],
	["59-clinic-treatment-morning","clinic",Vector2(1.45,0.85),Vector2(0.7,-1.25),9.1,8.5],
	["60-gas-station-store","gas_station",Vector2(0.4,-0.4),Vector2(0.0,-0.95),8.9,10.0],
	["61-motel-rooms","small_motel",Vector2(0.1,0.3),Vector2(-0.4,-0.5),12.0,12.0],
	["62-fire-station-dispatch","fire_station",Vector2(8.3,2.2),Vector2(6.8,0.0),12.0,17.0],
	["63-farmhouse-kitchen","farmhouse",Vector2(-0.2,2.0),Vector2(0.0,-0.25),7.3,12.0],
	["64-barn-stalls","barn",Vector2(0.15,1.0),Vector2(0.0,0.0),10.5,12.0],
	["65-workshop-bench","workshop",Vector2(-0.2,1.0),Vector2(-0.3,-0.4),8.9,15.0],
	["66-greenhouse-beds","greenhouse",Vector2(0.0,1.5),Vector2(0.0,0.0),6.7,12.0],
]
const INTERIOR_GAMEPLAY_CASES := [
	["67-gameplay-diner","shops",Vector2(0.55,1.3),12.0],
	["68-gameplay-clinic","clinic",Vector2(0.2,0.9),8.5],
	["69-gameplay-church","church",Vector2(1.5,1.0),18.5],
	["70-gameplay-barn","barn",Vector2(.3,.9),12.0],
]

var _output: String


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_output = OS.get_environment("GAF_THE_CREEK_REVIEW")
	if _output.is_empty():
		push_error("GAF_THE_CREEK_REVIEW must name a local output directory.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_output)
	var world := Map.instantiate()
	world.quiet_review = true
	root.add_child(world)
	current_scene = world
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	world.get_node("HUD").hide()
	for i in 35:
		await process_frame
	world.set_hour(12.)
	world.set_overview(true)
	await _settle(30)
	await _save("00-the-creek-overview")
	world.set_overview(false)
	var readings: Array[Dictionary] = []
	var args := OS.get_cmdline_user_args()
	var quick := args.has("--quick")
	var cases := CASES.duplicate()
	if args.has("--edges"):
		cases.append_array(EDGE_CASES)
	if args.has("--graphics"):
		cases.append_array(GRAPHICS_CASES)
	if args.has("--water"):
		cases.append_array(WATER_CASES)
	if args.has("--ridge"):
		cases.append_array(RIDGE_CASES)
	if args.has("--town"):
		cases.append_array(TOWN_CASES)
	if args.has("--farms"):
		cases.append_array(FARM_CASES)
	if args.has("--church"):
		cases.append_array(CHURCH_CASES)
	if args.has("--materials"):
		cases.append_array(MATERIAL_CASES)
	if args.has("--neighborhood-materials"):
		cases.append_array(NEIGHBORHOOD_MATERIAL_CASES)
	for item: Array in cases:
		world.move_player(Layout.from_reference(item[1]))
		world.set_hour(item[2])
		await _settle(30 if quick else 75)
		await _save(item[0])
		readings.append(await _measure(item[0],world,24 if quick else 156))
	world.set_hour(12.)
	world.set("_roof_cutaway",true)
	world.move_player(Vector2(-1.1,-1.5)+Layout.building_site(Layout.BUILDINGS[1]))
	await _settle(40)
	await _save("08-shops-interior")
	world.set("_roof_cutaway",false)
	world.set_overview(true)
	var wide := world.get_node("OverviewCamera") as Camera3D
	var focus := Vector3(-11.,0.,-15.)
	wide.position = focus + Vector3(34.,58.,65.)
	wide.look_at(focus)
	wide.size = 46.
	await _settle(36)
	await _save("09-town-and-neighborhood")
	if args.has("--interiors"):
		for item: Array in INTERIOR_CASES:
			await _interior(world,wide,item)
		world.set_overview(false)
		for item: Array in INTERIOR_GAMEPLAY_CASES:
			await _interior_gameplay(world,item)
		world.set_overview(true)
	if args.has("--ridge"):
		var ridge := Layout.from_reference(Vector2(57.7,-39.1))
		var crown := Vector3(ridge.x,0.8,ridge.y)
		wide.position = crown + Vector3(30.0,41.0,45.0)
		wide.look_at(crown)
		wide.size = 27.0
		await _settle(36)
		await _save("17-ridge-overview")
	if args.has("--town"):
		var park := Layout.from_reference(Vector2(-31.0,-22.0))
		var commons := Vector3(park.x,0.0,park.y)
		wide.position = commons + Vector3(21.0,46.0,38.0)
		wide.look_at(commons)
		wide.size = 28.0
		await _settle(36)
		await _save("24-town-park-overview")
	if args.has("--farms"):
		var farm := Layout.from_reference(Vector2(48.5,31.0))
		var view := Vector3(farm.x,0.0,farm.y)
		wide.position = view + Vector3(35.0,77.0,54.0)
		wide.look_at(view)
		wide.size = 54.0
		await _settle(36)
		await _save("29-farms-overview")
		var orchard := Layout.from_reference(Vector2(-19.5,22.5))
		view = Vector3(orchard.x,0.0,orchard.y)
		wide.position = view + Vector3(19.0,44.0,32.0)
		wide.look_at(view)
		wide.size = 28.0
		await _settle(36)
		await _save("54-orchard-overview")
	if args.has("--church"):
		var hill := Layout.from_reference(Vector2(-68.3,-31.4))
		var subject := Vector3(hill.x,3.15,hill.y)
		wide.position = subject + Vector3(21.0,45.0,45.0)
		wide.look_at(subject)
		wide.size = 38.0
		await _settle(36)
		await _save("36-church-hill-overview")
	var report := {"engine":Engine.get_version_info().string,
		"renderer":RenderingServer.get_current_rendering_method(),
		"gpu":RenderingServer.get_video_adapter_name(),
		"resolution":[root.size.x,root.size.y],
		"building_instances":world.placed_buildings,"trees":world.dressing.tree_count,
		"scenic_trees":world.dressing.scenic_tree_count,
		"terrain_source":world.sources.terrain_verified,"water_source_inputs":world.sources.water_verified,
		"caustics_source":world.sources.caustics_verified,
		"refined_assets":world.sources.refined_assets,
		"shared_color_textures":world.sources.shared_color_textures,
		"md2_fence":world.sources.fence_verified,
		"build_ms":world.build_msec,"recordings":readings,
		"scope":"Desktop camera stops. GPU and render CPU times are Godot viewport measurements. Callback intervals can be shorter than total frame latency."}
	FileAccess.open(_output.path_join("desktop-performance.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("THE_CREEK_CAPTURED ",_output)
	world.queue_free()
	await process_frame
	quit()


func _settle(frames: int) -> void:
	for i in frames:
		await RenderingServer.frame_post_draw


func _interior(world: Node3D,camera: Camera3D,item: Array) -> void:
	for building: Array in Layout.BUILDINGS:
		if building[1] != item[1]:
			continue
		var site := Layout.building_site(building)
		world.set("_roof_cutaway",true)
		world.move_player(site + item[2])
		world.set_hour(item[5])
		var point: Vector2 = site + item[3]
		var focus := Vector3(point.x,world.surface_height(site.x,site.y) + 0.75,point.y)
		camera.position = focus + Vector3(10.0,24.0,13.0)
		camera.look_at(focus)
		camera.size = item[4]
		await _settle(44)
		await _save(item[0])
		world.set("_roof_cutaway",false)
		return


func _interior_gameplay(world: Node3D,item: Array) -> void:
	for building: Array in Layout.BUILDINGS:
		if building[1] != item[1]:
			continue
		world.set("_roof_cutaway",true)
		world.move_player(Layout.building_site(building) + item[2])
		world.set_hour(item[3])
		await _settle(44)
		await _save(item[0])
		world.set("_roof_cutaway",false)
		return


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var status := image.save_png(_output.path_join(name+".png"))
	if status != OK:
		push_error("Render save failed: "+name)


func _measure(name: String,world: Node3D,frames: int) -> Dictionary:
	var frame_ms: Array[float] = []
	var gpu_ms: Array[float] = []
	var cpu_ms: Array[float] = []
	var viewport := root.get_viewport_rid()
	var previous := Time.get_ticks_usec()
	for i in frames:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frame_ms.append(float(now-previous)/1000.)
		gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
		previous=now
	frame_ms.sort()
	gpu_ms.sort()
	cpu_ms.sort()
	var middle := floori(frames*.5)
	var tail := ceili(frames*.95)-1
	return {"view":name, "hour":world.hour, "frames":frames,
		"callback_p50_ms":frame_ms[middle], "callback_p95_ms":frame_ms[tail],
		"gpu_p50_ms":gpu_ms[middle], "gpu_p95_ms":gpu_ms[tail],
		"render_cpu_p50_ms":cpu_ms[middle], "render_cpu_p95_ms":cpu_ms[tail],
		"draw_calls":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"primitives":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		"shadow_draw_calls":root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"video_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"post":world.graphics.finish_status()}

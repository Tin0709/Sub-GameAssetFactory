extends Node3D

const Layout = preload("res://scenes/maps/the_creek/creek_layout.gd")
const Terrain = preload("res://scenes/maps/the_creek/creek_terrain.gd")
const Geography = preload("res://scenes/maps/the_creek/creek_geography.gd")
const DayNight = preload("res://scripts/biome_day_night.gd")
const Lighting = preload("res://assets/graphics/biomes/humid_woodland.tres")
const TREE_SPACING := 4.4
const TREE_CELL := 18.
const CIVIC_LAMPS := [Vector2(-7.45,-8.55), Vector2(-6.15,-20.45)]
const ORCHARD_EXIT_VIEW := Rect2(-5.3,24.0,2.05,2.85)
const OAK_ORIENTATIONS: Array[Basis] = [
	Basis.IDENTITY,
	Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),
	Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD),
	Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),
]
const OAK_BLOCK_OFFSETS: Array[Vector2] = [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]
const OUTLYING_WOODLANDS := [
	[Vector2(-130,-48),Vector2(28,34)], [Vector2(-139,30),Vector2(24,34)],
	[Vector2(-90,77),Vector2(33,22)], [Vector2(-29,-84),Vector2(53,16)],
	[Vector2(66,-83),Vector2(41,20)], [Vector2(135,-51),Vector2(24,37)],
	[Vector2(137,44),Vector2(24,32)], [Vector2(63,81),Vector2(46,20)],
]
const EAST_WOODLAND_ANCHORS: Array[Vector2] = [
	# The inside of the north loop is an old windbreak, with gaps to read both entrances.
	Vector2(122.0,-14.9), Vector2(126.7,-17.3), Vector2(130.3,-20.3),
	Vector2(132.7,-24.1), Vector2(136.0,-22.05),
	Vector2(133,-35), Vector2(141,-32.8), Vector2(148.8,-37.5),
	Vector2(152.5,-24.5), Vector2(154.5,-15.0), Vector2(150,-51.1),
	Vector2(143,-56.5), Vector2(152.6,-67.0), Vector2(145.9,-73.3),
	# Frame the farm trail from one side while keeping the south meadow open.
	Vector2(130.3,12.8), Vector2(127.7,18.2), Vector2(133.2,21.3),
	Vector2(137.0,6.9), Vector2(149.5,9.7), Vector2(138.5,17.0),
	Vector2(152.3,18.1), Vector2(149.1,29.6), Vector2(142.5,34.8),
	Vector2(147.6,43.5), Vector2(151.5,50.2), Vector2(139.2,53.3),
	Vector2(150.3,64.1), Vector2(140.9,71.2), Vector2(152.1,75.2),
]

var tree_count := 0
var scenic_tree_count := 0
var _world: Node3D
var _terrain: Terrain
var _fence_mesh: Mesh
var _lamp_data: Array[Dictionary] = []
var _lamp_phase := -1.0
var _civic_lamp_phase := -1.0
var _lamp_glass: StandardMaterial3D
var _civic_lamp_glass: StandardMaterial3D
var _lit_glass_color := Color.WHITE
var _lit_glass_energy := 0.0
var _creek_audio: Array[AudioStreamPlayer3D] = []


func build(world: Node3D, materials: Dictionary) -> void:
	_world = world
	_terrain = world.terrain
	_fence_mesh = _world.sources.fence_mesh()
	var water := _world.sources.water_material() as ShaderMaterial
	_water(water)
	var perimeter := _terrain.scenic_perimeter(materials,water)
	_world.district("Cliffs").add_child(perimeter)
	_creek_ambience()
	_road_paint(perimeter)
	_places()
	_access_ramps(materials[&"sidewalk"])
	_plant_oaks(perimeter)


func _places() -> void:
	for item: Array in Layout.PROPS:
		place("kit", item[1], item[0], Vector2(item[2],item[3]), float(item[4]))
	_churchyard()
	_civic_service_yard()
	_east_trailhead()
	_orchard_harvest()
	var motel_sign := place("kit","motel_sign","Town",Vector2(17.96,-9.95),0.0)
	if motel_sign != null:
		motel_sign.name = "MotelSign"
		var raised: bool = motel_sign.get_meta(&"town_scale_calibrated",false)
		var post_x := .707 if raised else .56
		var board_bottom := 1.85 if raised else 1.375
		var panel := Vector3(2.12,.757,.30) if raised else Vector3(1.68,.60,.30)
		var footing := Vector3(.35,.162,.40) if raised else Vector3(.28,.162,.40)
		_place_sign_collision(motel_sign,post_x,board_bottom,panel,footing)
	var motel_bins := place("kit","civic_service_waste","Town",Vector2(38.22,-27.08),90.0)
	if motel_bins != null:
		motel_bins.name = "MotelWasteCollection"
		_world.dressing_collision(motel_bins,Vector3(1.43,1.01,.84),Vector3.UP*.505)
	var lights: Array[Vector2] = [
		Vector2(-29.9,-16.3),Vector2(-23.65,-22.05),Vector2(-6.15,-20.45),Vector2(-35.0,-25.35),
		Vector2(23.4,Geography.EAST_SERVICE_BACK_Z-2.85),
		Vector2(36.8,Geography.EAST_SERVICE_BACK_Z-2.85),
		Vector2(19.87,-19.75),Vector2(38.8,-19.48),
	]
	for x in [-78.,-61.,-46.,-26.,-7.45,11.,16.78,46.65,62.,81.]:
		lights.append(Vector2(x,-8.55))
	for point: Vector2 in lights:
		_place_lamp("Town",point,point.y < -15.0)
	for row: Array in [
		["Farms","farm_tractor",24.,24.7,-34.], ["Farms","farm_well",48.,30.,0.],
		["Farms","farm_water_tower",-36.,19.,0.], ["Farms","pasture_shelter",62.,13.,0.],
		["Town","town_pickup",-62.4,-11.2,90.], ["Town","town_pickup",35.75,-16.16,0.],
		["Farms","farm_wagon",63.1,27.1,-14.], ["Farms","hay_bales",25.8,25.2,0.],
		["Farms","hay_bales",43.8,40.7,0.], ["Farms","hay_bales",56.1,45.5,90.],
		["Farms","hay_bales",49.4,48.0,90.],
		["CreekValley","pasture_shelter",-34.8,10.1,90.],
	]:
		place("buildings", row[1], row[0], Vector2(row[2], row[3]), row[4])
	_fence("Neighborhood", [Vector2(-49,-30), Vector2(-49,-38), Vector2(-4,-38), Vector2(-4,-30)])
	_fence("Neighborhood", [Vector2(52.92,-11), Vector2(46,-11), Vector2(46,-24),
		Vector2(62,-24), Vector2(62,-17.12)])
	_fence("Neighborhood",[Vector2(62,-15.22),Vector2(62,-11),Vector2(61.26,-11)])
	_fence("Neighborhood",[Vector2(55.46,-11),Vector2(56.94,-11)])
	_fence("Neighborhood", [Vector2(72,-11), Vector2(67,-11), Vector2(67,-24),
		Vector2(85,-24), Vector2(85,-11), Vector2(81,-11)])
	_fence("Farms", [Vector2(-32,16), Vector2(-32,25), Vector2(-27,28), Vector2(-25.9,27.88)])
	_fence("Farms", [Vector2(-23.55,27.64), Vector2(-8,26), Vector2(-5.5,22.95)])
	_fence("Farms", [Vector2(-8.75,18.35), Vector2(-8.62,15.04), Vector2(-17,15)])
	_fence("Farms", [Vector2(-8.62,15.04), Vector2(-4.14,15.04)])
	_fence("Farms", [Vector2(46,17),Vector2(43,14),Vector2(49,9),Vector2(65,9),
		Vector2(72,13),Vector2(71,18),Vector2(66,20),Vector2(52,18)])
	_fence("Farms", [Vector2(16.1,33.85),Vector2(8.25,33.85),Vector2(8.25,50.9),
		Vector2(32.6,50.9),Vector2(32.6,33.85),Vector2(19.3,33.85)])
	_fence("Farms", [Vector2(47.15,33.85),Vector2(35.55,33.85),Vector2(35.55,50.7),
		Vector2(63.75,50.7),Vector2(63.75,33.85),Vector2(50.65,33.85)])


func _orchard_harvest() -> void:
	var station := place("kit","orchard_harvest_station","Farms",Vector2(-6.18,16.83),0.0)
	if station != null:
		station.name = "OrchardHarvestStation"
		_world.dressing_collision(station,Vector3(1.57,.951,.65),Vector3(0,.475,.075))
		_world.dressing_collision(station,Vector3(.51,.28,.445),Vector3(-.945,.14,.50))
		_world.dressing_collision(station,Vector3(.62,.36,.47),Vector3(.895,.18,-.44))
	var sign := place("kit","orchard_wayfinding","Farms",Vector2(-21.65,28.23),0.0)
	if sign != null:
		var bottom := 1.454 if sign.get_meta(&"town_scale_calibrated",false) else 1.052
		_place_sign_collision(sign,.51,bottom,Vector3(1.56,.386,.17),Vector3(.18,.15,.206))
	var picked := place("kit","orchard_picked_crate","Farms",Vector2(-23.65,24.52),0.0)
	if picked != null:
		_world.dressing_collision(picked,Vector3(.63,.35,.48),Vector3.UP*.175)


func _east_trailhead() -> void:
	var marker := place("kit","east_trail_notice","Neighborhood",Vector2(146.65,-9.59),0.0)
	if marker != null:
		var height := 2.0 if marker.get_meta(&"town_scale_calibrated",false) else 1.5
		_world.dressing_collision(marker,Vector3(1.42,height,.24),Vector3.UP*(height*.5))
	place("buildings","farm_wagon","Neighborhood",Vector2(149.5,-12.92),90.0)
	place("kit","park_bench","Neighborhood",Vector2(135.0,-27.15),0.0)
	_fence("Neighborhood",[Vector2(151.05,-12.65),Vector2(151.05,-19.15),Vector2(149.65,-19.65)])
	_place_lamp("Neighborhood",Vector2(139.85,-8.92),false)
	_place_lamp("Neighborhood",Vector2(144.11,-14.95),true)


func _civic_service_yard() -> void:
	# Place the service fixtures on the clinic side, clear of the through route.
	var fixtures: Array[Array] = [
		["civic_aid_sign", Layout.to_reference(Vector2(-16.05,-9.02)), Vector3(.97,.974,.53)],
		["civic_relief_supplies", Vector2(-9.62,-15.85), Vector3(1.56,.927,1.02)],
		["civic_service_waste", Vector2(-9.62,-18.85), Vector3(1.43,1.01,.84)],
	]
	for fixture: Array in fixtures:
		var id: String = fixture[0]
		var model := place("kit",id,"Town",fixture[1],0.0)
		if model != null:
			var size: Vector3 = fixture[2]
			model.set_meta(&"civic_fixture",id)
			_world.dressing_collision(model,size,Vector3(0.0,size.y*0.5,0.0))


func _churchyard() -> void:
	var columns := [-62.3,-59.8,-57.3,-54.8]
	var rows := [-42.35,-40.6,-36.3]
	for column in columns.size():
		for row in rows.size():
			var model := "headstone_a" if (column + row) % 2 == 0 else "headstone_b"
			var facing := 0.0 if row < 2 else 180.0
			place("kit",model,"ChurchHill",Vector2(columns[column],rows[row]),facing)
	_fence("ChurchHill",[Vector2(-63.1,-35.15),Vector2(-53.35,-35.15),
		Vector2(-53.35,-43.35),Vector2(-64.35,-43.35)])
	place("kit","park_bench","ChurchHill",Vector2(-73.05,-34.9),0.0)
	for point: Vector2 in [Vector2(-61.15,-13.05),Vector2(-67.15,-22.65),Vector2(-66.75,-33.92)]:
		_place_lamp("ChurchHill",point,true)


func _place_lamp(district: String, point: Vector2, pedestrian: bool) -> void:
	var pole := place("kit","lamppost",district,point,0.)
	if pole == null:
		return
	var civic := district == "Town" and point in CIVIC_LAMPS \
		and OS.get_environment("GAF_THE_CREEK_CIVIC_LIGHTS") != "baseline"
	for mesh: MeshInstance3D in pole.find_children("*","MeshInstance3D",true,false):
		for index: int in mesh.mesh.get_surface_count():
			var surface := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			if surface == null or not surface.emission_enabled:
				continue
			if _lamp_glass == null:
				_lamp_glass = surface.duplicate() as StandardMaterial3D
				_lit_glass_color = surface.albedo_color
				_lit_glass_energy = surface.emission_energy_multiplier
			if civic and _civic_lamp_glass == null:
				_civic_lamp_glass = surface.duplicate() as StandardMaterial3D
			mesh.set_surface_override_material(index,_civic_lamp_glass if civic else _lamp_glass)
	var light := OmniLight3D.new()
	var glass_y := 3.246 if pole.get_meta(&"town_scale_calibrated",false) else 2.69
	light.position = Vector3(.08,glass_y,0.)
	light.light_color = Color("ffc47c")
	light.light_energy = .0
	light.omni_range = 6.2 if pedestrian else 6.8
	light.shadow_enabled = false
	light.visible = false
	pole.add_child(light)
	_lamp_data.append({"light":light,"point":Vector2(pole.position.x,pole.position.z),
		"night_energy":1.04 if pedestrian else 0.63,"night_range":light.omni_range,"civic":civic})


func _access_ramps(stone_paving: Material) -> void:
	# Low sloped collision follows the visible thresholds and treads. This keeps
	# the existing character controller and the approved stepped silhouettes.
	var gas := _world.district("Town").get_node_or_null("GasStation") as Node3D
	var entrance_width := 1.27 if gas != null and gas.get_meta("roadside_clearance",false) else 1.07
	_building_ramp("Town", "gas_station", -69.445, entrance_width, -12.38, -.01, -12.77, .054, -13.05)
	_building_ramp("Town", "clinic", -17.84, 2.15, -9.31, -.01, -10.42, .490, -10.92)
	_clinic_side_approach()
	var fire := _world.district("Town").get_node_or_null("FireStation") as Node3D
	if fire != null and fire.get_meta(&"fire_clearances",false):
		var entry := fire.position
		_ramp("Town",entry.x+8.17,1.30,entry.z+7.20,
			_terrain.height_at(entry.x+8.17,entry.z+7.20)-.01,entry.z+6.60,entry.y+.107,entry.z+5.91)
	var storehouse := _world.district("Neighborhood").get_node_or_null("EastTrailStorehouse") as Node3D
	if storehouse != null:
		var entry := storehouse.position
		_ramp("Neighborhood",entry.x,1.40,entry.z+3.19,-.01,entry.z+2.90,entry.y+.086)
	var start := Layout.from_reference(Geography.CHURCH_ASCENT_START)
	var end := Layout.from_reference(Geography.CHURCH_ASCENT_END)
	var church_grade := Geography.CHURCH_PLATFORM_HEIGHT
	_ramp("ChurchHill",start.x,2.83,start.y,-.01,end.y,church_grade+.015,Layout.from_reference(Vector2(0,-35.4)).y)
	_stone_steps("ChurchHill","ChurchStoneSteps",start,end,2.83,church_grade,stone_paving)
	_building_ramp("ChurchHill", "church", -68.58, 1.84, -34.79, church_grade-.01, -35.75, church_grade+.395, -36.44)
	_building_ramp("Farms", "farmhouse", 10.887, 1.05, 26.30, -.01, 25.53, .218, 25.15)
	var barn := _world.district("Farms").get_node_or_null("RedBarn") as Node3D
	var portal_scale := Layout.BARN_PLAN_SCALE.x if barn != null and barn.get_meta(&"calibrated_scale",false) else 1.0
	_building_ramp("Farms", "barn", 31.0-.045*portal_scale, 2.54*portal_scale, 24.04, -.01, 23.34, .113)
	_building_ramp("Farms", "workshop", 55.965, 1.78, 28.22, -.01, 27.58, .146)
	_building_ramp("Farms", "greenhouse", -24.995, .88, 25.3, -.01, 24.37, .176)
	var garage := _world.district("Neighborhood").get_node_or_null("EastCottageGarage") as Node3D
	if garage != null and garage.get_meta("walk_in",false):
		var entry := garage.position
		_ramp("Neighborhood",entry.x,3.2,entry.z+2.24,
			_terrain.height_at(entry.x,entry.z+2.24)-.01,entry.z+1.78,entry.y+.071,entry.z+1.62)
	var home_grade := Geography.HOME_PLATFORM_HEIGHT
	for landing: Vector2 in Layout.HOME_STAIR_LANDINGS:
		var low := landing + Vector2(0.0,1.95)
		var high := landing - Vector2(0.0,0.03)
		_stone_steps("Neighborhood","CottageStoneSteps",low,high,1.46,home_grade,stone_paving)
		_ramp("Neighborhood",landing.x,1.46,low.y,-0.01,high.y,home_grade+0.015,high.y-0.33)
	for item: Array in Layout.BUILDINGS:
		var id: String = item[1]
		if not Layout.COTTAGE_ROOMS.has(id):
			continue
		var home := _world.district("Neighborhood").get_node_or_null(str(item[2]).replace(" ","")) as Node3D
		if home == null or not home.get_meta("walk_in",false):
			continue
		var entry := Layout.building_site(item) + (Layout.COTTAGE_ROOMS[id][0] as Vector2)
		var floor_y := home.position.y + .202
		_ramp("Neighborhood",entry.x,1.18,entry.y+.83,_terrain.height_at(entry.x,entry.y+.83)-.01,
			entry.y+.085,floor_y,entry.y-.29)


func _clinic_side_approach() -> void:
	var town := _world.district("Town") as Node3D
	var clinic := town.get_node_or_null("Clinic") as Node3D
	if clinic == null or not clinic.get_meta(&"clinic_rooms", false) \
			or OS.get_environment("GAF_THE_CREEK_CLINIC_APPROACH") == "baseline":
		return
	var approach := _world.sources.model("clinic_approach/kit", "clinic_side_ramp", true) as Node3D
	if approach == null:
		return
	approach.name = "ClinicSideApproach"
	approach.transform = clinic.transform
	town.add_child(approach)
	for mesh: MeshInstance3D in approach.find_children("*", "MeshInstance3D", true, false):
		mesh.create_trimesh_collision()


func _stone_steps(district: String, label: String, start: Vector2, end: Vector2,
		width: float, top: float, paving: Material) -> void:
	var steps := roundi(top / 0.2)
	var tread := BoxMesh.new()
	tread.size = Vector3(width,1.10,absf(end.y-start.y)/steps+0.003)
	tread.material = paving
	var treads: Array[Transform3D] = []
	for i in steps:
		var along := (float(i) + 0.5) / steps
		var height := i * top / steps
		treads.append(Transform3D(Basis.IDENTITY,Vector3(start.x,height-tread.size.y*0.5-0.007,lerpf(start.y,end.y,along))))
	var stair := _multimesh(tread,treads)
	stair.name = label
	_world.district(district).add_child(stair,true)


func _building_ramp(district: String,id: String,x: float,width: float,low_z: float,low: float,
		high_z: float,high: float, landing_z := INF) -> void:
	var shift := Layout.building_delta(id)
	_ramp(district, x + shift.x, width, low_z + shift.y, low, high_z+shift.y,high,landing_z+shift.y)


func _ramp(district: String, x: float, width: float, low_z: float, low: float,
		high_z: float, high: float, landing_z := INF) -> void:
	var a := Vector3(x-width*.5,low,low_z)
	var b := Vector3(x+width*.5,low,low_z)
	var c := Vector3(x+width*.5,high,high_z)
	var d := Vector3(x-width*.5,high,high_z)
	var shape := ConcavePolygonShape3D.new()
	var faces := PackedVector3Array([a,c,b,a,d,c])
	if is_finite(landing_z):
		var e := Vector3(c.x,high,landing_z)
		var f := Vector3(d.x,high,landing_z)
		faces.append_array(PackedVector3Array([d,e,c,d,f,e]))
	shape.set_faces(faces)
	shape.backface_collision = true
	var hitbox := CollisionShape3D.new()
	hitbox.shape = shape
	var body := StaticBody3D.new()
	body.name = "WalkableThreshold"
	body.collision_mask = 0
	body.add_child(hitbox)
	_world.district(district).add_child(body)


func place(folder: String, id: String, district: String, p: Vector2, yaw: float) -> Node3D:
	var model: Node3D = _world.sources.model(folder,id)
	if model == null:
		return null
	p = Layout.from_reference(p)
	var y := _terrain.height_at(p.x,p.y)
	if id == "footbridge":
		var left := _terrain.height_at(p.x,p.y - 2.7)
		var right := _terrain.height_at(p.x,p.y + 2.7)
		y = minf(left,right) - .16
	elif id == "culvert":
		# Embed the sill in the ditch so the original 1.334 m deck meets the track.
		y = -1.31
	if not is_finite(y):
		model.free()
		return null
	model.position = Vector3(p.x,y,p.y)
	model.rotation_degrees.y = yaw
	_world.district(district).add_child(model)
	if id in ["footbridge", "slide", "picnic", "swing", "culvert"]:
		for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			if mesh.mesh != null:
				mesh.create_trimesh_collision()
	elif id in ["park_bench","park_notice"]:
		if id == "park_bench":
			for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
				var aabb := mesh.transform * mesh.get_aabb()
				var seat := Vector3(aabb.size.x,.55,aabb.size.z)
				_world.dressing_collision(model,seat,Vector3(aabb.get_center().x,.275,aabb.get_center().z))
		else:
			var notice := Vector3(1.656,2.138,.52) if model.get_meta(&"town_scale_calibrated",false) \
				else Vector3(1.48,1.68,.52)
			_world.dressing_collision(model,notice,Vector3(0.,notice.y*.5,0.))
	elif id in ["headstone_a","headstone_b"]:
		_world.dressing_collision(model,Vector3(.70,.92,.98),Vector3(0.0,.46,0.0))
	elif id == "town_pickup":
		_world.dressing_collision(model,Vector3(2.05,1.22,4.565),Vector3(0,.61,-.028))
		_world.dressing_collision(model,Vector3(1.77,.79,1.59),Vector3(0,1.615,.034))
	elif id == "farm_tractor":
		# The mesh includes a baked diagonal yaw. Fit the wide rear axle and
		# the narrower engine separately so the front corners stay passable.
		var axle_yaw := deg_to_rad(-37.815)
		var axes := Basis(Vector3.UP,axle_yaw)
		_world.dressing_collision(model,Vector3(1.79,1.25,1.438),axes*Vector3(-.035,.625,-.495),axle_yaw)
		_world.dressing_collision(model,Vector3(1.263,1.22,1.345),axes*Vector3(-.035,.61,.85),axle_yaw)
	elif id == "farm_wagon":
		var size := Vector3(1.16,1.20,2.28) if model.get_meta(&"town_scale_calibrated",false) \
			else Vector3(1.04,.81,2.28)
		_world.dressing_collision(model,size,Vector3.UP*size.y*.5)
	elif id == "hay_bales":
		var size := Vector3(1.,1.,.94) if model.get_meta(&"town_scale_calibrated",false) \
			else Vector3(.79,.88,.69)
		_world.dressing_collision(model,size,Vector3.UP*size.y*.5)
	return model


func _place_sign_collision(model: Node3D, post_x: float, bottom: float,
		panel: Vector3, footing: Vector3) -> void:
	_world.dressing_collision(model,panel,Vector3.UP*(bottom+panel.y*.5))
	for x: float in [-post_x,post_x]:
		_world.dressing_collision(model,footing,Vector3(x,footing.y*.5,0.))
		_world.dressing_collision(model,Vector3(.14,bottom-footing.y,.14),
			Vector3(x,(bottom+footing.y)*.5,0.))


func _fence(district: String, points: Array[Vector2]) -> void:
	if _fence_mesh == null:
		return
	var bounds := _fence_mesh.get_aabb()
	var alignment := Vector3(-bounds.get_center().x,-bounds.position.y,-bounds.get_center().z)
	var positions: Array[Transform3D] = []
	var blockers := StaticBody3D.new()
	blockers.name = "FenceCollision"
	blockers.collision_mask = 0
	for j in range(points.size()-1):
		var first := Layout.from_reference(points[j])
		var delta := Layout.from_reference(points[j+1]) - first
		var count := maxi(1,roundi(delta.length()/bounds.size.x))
		var length := delta.length()/float(count)
		var angle := -delta.angle()
		var basis := Basis(Vector3.UP,angle).scaled_local(Vector3(length/bounds.size.x,1.,1.))
		for i in range(count):
			var point := first + delta * (float(i) + .5) / float(count)
			var ground := _fence_ground(point, delta / count)
			if not is_finite(ground):
				continue
			positions.append(Transform3D(basis,Vector3(point.x,ground,point.y) + basis * alignment))
			var shape := BoxShape3D.new()
			shape.size = Vector3(length,bounds.size.y,bounds.size.z)
			var collider := CollisionShape3D.new()
			collider.shape = shape
			collider.transform = Transform3D(Basis(Vector3.UP,angle),Vector3(point.x,ground+bounds.size.y*.5,point.y))
			blockers.add_child(collider)
	if positions.is_empty():
		blockers.free()
		return
	var batch := _multimesh(_fence_mesh,positions)
	batch.name = "FieldFence"
	_world.district(district).add_child(batch,true)
	_world.district(district).add_child(blockers,true)


func _fence_ground(point: Vector2, span: Vector2) -> float:
	var bottom := INF
	var top := -INF
	for fraction: float in [-0.5,-0.43,-0.25,0.0,0.25,0.43,0.5]:
		var sample := point + span * fraction
		var height := _terrain.height_at(sample.x,sample.y)
		if not is_finite(height) or is_finite(_terrain.water_height_at(sample.x,sample.y)):
			return NAN
		bottom = minf(bottom,height)
		top = maxf(top,height)
	return bottom if top - bottom <= 0.35 else NAN


func _multimesh(mesh: Mesh, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var grouped := MultiMesh.new()
	grouped.transform_format = MultiMesh.TRANSFORM_3D
	grouped.mesh = mesh
	grouped.instance_count = transforms.size()
	for i in transforms.size():
		grouped.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = grouped
	return node


func _creek_ambience() -> void:
	if DisplayServer.get_name() == "headless" or _world.quiet_review:
		return
	var stream: AudioStreamOggVorbis = _world.sources.waterfall_audio()
	if stream == null:
		return
	var riffle := Geography.site_to_world(Geography.UPPER_RIFFLE)
	var player := AudioStreamPlayer3D.new()
	player.name = "UpperRiffle"
	player.stream = stream
	player.unit_size = 5.0
	player.max_distance = 24.0
	player.volume_db = -18.0
	player.position = Vector3(riffle.x,_terrain.water_height_at(riffle.x,riffle.y),riffle.y)
	_world.district("CreekValley").add_child(player)
	_creek_audio.append(player)
	player.play()


func _exit_tree() -> void:
	for player: AudioStreamPlayer3D in _creek_audio:
		if is_instance_valid(player):
			player.stop()
			player.stream = null


func _water(material: ShaderMaterial) -> void:
	var channel := Terrain.creek_points_world()
	var water := Node3D.new()
	water.name = "Water"
	add_child(water)
	for start_z in range(Terrain.Z_MIN,Terrain.Z_MAX+1,24):
		for start_x in range(Terrain.X_MIN,Terrain.X_MAX,24):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			var has_water := false
			for z in range(start_z,mini(start_z+24,Terrain.Z_MAX+1)):
				var sample_z := minf(z,Terrain.Z_MAX-0.1)
				for x in range(start_x,mini(start_x+24,Terrain.X_MAX)):
					var y := _terrain.water_height_at(x+.5,sample_z)
					if not is_finite(y):
						continue
					var near_z := maxf(float(z)-.5,Terrain.Z_MIN)
					var far_z := minf(float(z)+.5,Terrain.Z_MAX)
					var pond := _terrain.water_kind_at(x+.5,sample_z) == &"pond"
					var center_grade := Geography.creek_grade(Vector2(x+.5,z)) if not pond else y
					var level := y - center_grade
					var near_y := y if pond else Geography.creek_grade(Vector2(x+.5,near_z)) + level
					var far_y := y if pond else Geography.creek_grade(Vector2(x+.5,far_z)) + level
					var corners: Array[Vector3] = [
						Vector3(x,near_y,near_z), Vector3(x+1,near_y,near_z),
						Vector3(x+1,far_y,far_z), Vector3(x,far_y,far_z),
					]
					var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
					var fields: Array[Color] = []
					for corner: Vector3 in corners:
						fields.append(_water_fields(corner, channel, pond, absf(normal.z)))
					_water_quad(surface, corners, normal, fields)
					var next_z := _terrain.water_height_at(x+.5,minf(z+1,Terrain.Z_MAX-0.1))
					var delta_z := next_z - y
					if not pond and z < Terrain.Z_MAX:
						delta_z -= Geography.creek_grade(Vector2(x+.5,z+1)) - center_grade
					if is_finite(delta_z) and absf(delta_z) > 0.22:
						_waterfall(surface,corners[3],corners[2],delta_z,Vector3.BACK)
					var next_x := _terrain.water_height_at(x+1.5,sample_z)
					var delta_x := next_x - y
					if is_finite(delta_x) and absf(delta_x) > 0.22:
						_waterfall(surface,corners[1],corners[2],delta_x,Vector3.RIGHT)
					has_water = true
			if has_water:
				surface.generate_tangents()
				var patch := MeshInstance3D.new()
				patch.name = "WaterPatch_%d_%d" % [start_x,start_z]
				patch.mesh = surface.commit()
				patch.material_override = material
				patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				water.add_child(patch)


## The water field is shared at cell corners inside each elevation. Red is
## mean water depth over 2 metres, green/blue encode X/Z current and alpha encodes acceleration.
## Pond (0), open creek (0.30–0.85) and falls (1) share an opaque material.
func _water_fields(corner: Vector3, channel: PackedVector2Array, pond: bool, slope: float) -> Color:
	var total_depth := 0.0
	var rapids := slope * 3.4
	for offset: Vector2 in [Vector2(-0.25,-0.25), Vector2(0.25,-0.25),
			Vector2(-0.25,0.25), Vector2(0.25,0.25)]:
		var x := clampf(corner.x + offset.x, Terrain.X_MIN + 0.1, Terrain.X_MAX - 0.1)
		var z := clampf(corner.z + offset.y, Terrain.Z_MIN + 0.1, Terrain.Z_MAX - 0.1)
		var adjacent := _terrain.water_height_at(x,z)
		if not is_finite(adjacent):
			continue
		total_depth += _terrain.water_depth_at(x,z)
		if adjacent > corner.y + 0.22:
			rapids = 1.0
		elif adjacent < corner.y - 0.22:
			rapids = maxf(rapids, 0.32)
	var flow := Vector2.ZERO if pond else _channel_direction(Vector2(corner.x,corner.z), channel)
	return Color(minf(total_depth / 8.0,1.0), flow.x * 0.5 + 0.5, flow.y * 0.5 + 0.5,
			0.0 if pond else lerpf(0.30,0.85,rapids))


func _channel_direction(point: Vector2, channel: PackedVector2Array) -> Vector2:
	var nearest := INF
	var flow := Vector2.ZERO
	for i in range(channel.size()-1):
		var start := channel[i]
		var segment := channel[i+1] - start
		var along := clampf((point - start).dot(segment) / segment.length_squared(),0.0,1.0)
		var distance := point.distance_squared_to(start + segment * along)
		if distance >= nearest:
			continue
		nearest = distance
		var upstream := channel[i+1] - channel[maxi(i-1,0)]
		var downstream := channel[mini(i+2,channel.size()-1)] - start
		flow = upstream.normalized().lerp(downstream.normalized(),along).normalized()
	return flow


func _waterfall(s: SurfaceTool, a: Vector3, b: Vector3, drop: float, normal: Vector3) -> void:
	var corners: Array[Vector3] = [a,b,b+Vector3.UP*drop,a+Vector3.UP*drop]
	var fall := Color(0.0,0.5,0.5,1.0)
	_water_quad(s,corners,normal if drop < 0.0 else -normal,[fall,fall,fall,fall])


func _water_quad(s: SurfaceTool, corners: Array[Vector3], n: Vector3, fields: Array[Color]) -> void:
	var fall_base := minf(minf(corners[0].y,corners[1].y),minf(corners[2].y,corners[3].y))
	var fall_height := maxf(maxf(corners[0].y,corners[1].y),maxf(corners[2].y,corners[3].y)) - fall_base
	for i: int in [0,1,2,0,2,3]:
		s.set_normal(n)
		s.set_color(fields[i])
		var point: Vector3 = corners[i]
		var uv := Vector2(point.x,point.z)
		if is_zero_approx(n.y):
			uv = Vector2(point.x if n.z != 0. else point.z,(point.y-fall_base)/fall_height)
		s.set_uv(uv)
		s.add_vertex(point)


func _paint(s: SurfaceTool, x: float,z: float,w: float,d: float,color: Color) -> void:
	for pair: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),
			Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
		var xx := x + w * pair.x * .5
		var zz := z + d * pair.y * .5
		s.set_normal(Vector3.UP)
		s.set_color(color)
		s.add_vertex(Vector3(xx,.008,zz))


func _road_paint(perimeter: Node3D) -> void:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crossings: Array[float] = [Geography.WEST_MAIN_CROSSING_X, Geography.PARK_MAIN_CROSSING_X,
		Geography.FARM_ENTRY_X, Geography.EAST_TRAILHEAD_X]
	for i in crossings.size():
		crossings[i] *= Layout.REFERENCE_X_SCALE
	for x in range(Terrain.X_MIN+3,Terrain.X_MAX-1,4):
		var crossed := false
		for crossing: float in crossings:
			if absf(x - crossing) <= 2.0:
				crossed = true
				break
		if not crossed:
			_paint(batch, x, Terrain.ROAD_Z, 1.72, .105, Color("daac3d"))
	for x: float in crossings:
		for i in range(11):
			_paint(batch,x,Terrain.ROAD_Z - 3.15 + i*.63, 1.85,.20, Color("d4cdbb"))
	# The striped gap beside the unloading stall leads onto the guest walk.
	for x: float in [25.05,27.77,30.49,33.21,35.93,37.07,39.79,42.51,45.23,47.95]:
		_paint(batch,x,-20.43,.09,1.58,Color("c4baa1"))
		_paint(batch,x,-18.96,.082,1.23,Color("b4a992"))
		_paint(batch,x,-17.26,.09,2.08,Color("c4baa1"))
	for i in range(7):
		_paint(batch,36.50,-20.81+i*.67,1.04,.094,Color("b6a37b"))
	# The clinic lot occupies five terrain cells across. Keep all three stripes on asphalt.
	for x: float in [-14.85,-12.50,-10.15]:
		_paint(batch,x,-13.08,.067,1.76,Color("9e9076"))
		_paint(batch,x,-11.07,.067,2.16,Color("a79a7e"))
	var east_junction := Layout.from_reference(Vector2(Geography.EAST_SERVICE_X,-10.40))
	_paint(batch,east_junction.x-1.44,east_junction.y,2.32,.15,Color("c3b9a4"))
	var crossing_z := Terrain.ROAD_Z - Geography.ROAD_HALF_WIDTH - Geography.SIDEWALK_WIDTH * .5
	var west_junction := Layout.from_reference(Vector2(Geography.WEST_JUNCTION_X,Geography.WEST_SIDE_CROSSING_Z))
	var fire_exit := Geography.FIRE_APRON_EXIT_X * Layout.REFERENCE_X_SCALE
	for i in range(-3,4):
		_paint(batch,west_junction.x+i*.68,crossing_z,.24,1.46,Color("bdb49e"))
		_paint(batch,west_junction.x+i*.68,west_junction.y,.24,1.66,Color("bdb49e"))
		_paint(batch,east_junction.x+i*.71,crossing_z,.27,1.46,Color("c3b9a4"))
		_paint(batch,fire_exit+i*.75,crossing_z,.23,1.46,Color("bdb49e"))
	var trailhead_x := Geography.EAST_TRAILHEAD_X * Layout.REFERENCE_X_SCALE
	_paint(batch,trailhead_x-1.37,-10.6,2.23,.12,Color("bdb49e"))
	for side in [-1.0,1.0]:
		for i in range(3):
			_paint(batch,fire_exit+side*2.64,-10.18-i*1.21,.075,.89,Color("aa8541"))
	var north_crossing := Layout.from_reference(Vector2(-33.5,-28.0))
	for i in range(-3,4):
		_paint(batch,north_crossing.x,north_crossing.y+i*0.56,1.72,0.18,Color("d4cdbb"))
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = .94
	var paint := MeshInstance3D.new()
	paint.name = "StreetAndParkingPaint"
	paint.mesh = batch.commit()
	paint.material_override = material
	paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(paint)
	for stripe_range: Vector2i in [Vector2i(Terrain.X_MIN-Terrain.SCENIC_DEPTH,Terrain.X_MIN),
			Vector2i(Terrain.X_MAX,Terrain.X_MAX+Terrain.SCENIC_DEPTH)]:
		var scenic_lines := SurfaceTool.new()
		scenic_lines.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x in range(stripe_range.x+3,stripe_range.y-1,4):
			_paint(scenic_lines,x,Terrain.ROAD_Z,1.72,.105,Color("daac3d"))
		var stripes := MeshInstance3D.new()
		stripes.name = "HinterlandCenterline"
		stripes.mesh = scenic_lines.commit()
		stripes.material_override = material
		stripes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		perimeter.add_child(stripes,true)


func _plant_oaks(perimeter: Node3D) -> void:
	var variants: Array[Array] = _world.sources.source_oaks()
	if variants.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2418311
	var anchors: Array[Vector2] = []
	var planting_plan: Array = Layout.TREE_ANCHORS + Layout.ORCHARD_TREES
	for reference: Vector2 in planting_plan:
		var p := Layout.from_reference(reference)
		if _plantable(p):
			anchors.append(p)
	var authored_count := anchors.size()
	var core := Geography.TOWN_CORE
	for z in range(int(core.position.y)+2,int(core.end.y)-1,5):
		for x in range(int(core.position.x)+2,int(core.end.x)-1,5):
			var p := Vector2(x+rng.randf_range(-1.72,1.72),z+rng.randf_range(-1.72,1.72))
			if not Layout.planting_allowed(p) or not _plantable(p) or rng.randf() > .63:
				continue
			var crowded := false
			for other: Vector2 in anchors:
				if other.distance_squared_to(p) < TREE_SPACING*TREE_SPACING:
					crowded = true
					break
			if not crowded:
				anchors.append(p)
	_append_outlying_oaks(anchors)
	for reference: Vector2 in EAST_WOODLAND_ANCHORS:
		var point := Layout.from_reference(reference)
		if _plantable(point):
			anchors.append(point)
	var batches := {}
	var fruiting_oaks := {}
	var bodies := {}
	var occupied := {}
	var trunk := CylinderShape3D.new()
	trunk.radius = .44
	trunk.height = 2.6
	for anchor_index in anchors.size():
		var p := _oak_block(anchors[anchor_index],occupied,anchor_index >= authored_count)
		var index := rng.randi_range(0,variants.size()-1)
		var quarter_turn := floori(rng.randf_range(0.0,4.0)) % OAK_ORIENTATIONS.size()
		if not p.is_finite():
			continue
		# Leave a sightline from the gameplay camera to the fork and sorting yard.
		if ORCHARD_EXIT_VIEW.has_point(Layout.to_reference(p)):
			continue
		occupied[p] = true
		var cell := Vector2i((p/TREE_CELL).floor())
		var y := _terrain.height_at(p.x,p.y)
		var transform := Transform3D(OAK_ORIENTATIONS[quarter_turn],Vector3(p.x,y,p.y))
		if Geography.ORCHARD_PLOT.has_point(Layout.to_reference(anchors[anchor_index])):
			if not fruiting_oaks.has(index):
				fruiting_oaks[index] = [] as Array[Transform3D]
			fruiting_oaks[index].append(transform)
		var key := Vector3i(cell.x,cell.y,index)
		if not batches.has(key):
			batches[key] = [] as Array[Transform3D]
		batches[key].append(transform)
		if not bodies.has(cell):
			var body := StaticBody3D.new()
			body.name = "OakTrunks_%d_%d" % [cell.x,cell.y]
			body.collision_mask = 0
			add_child(body)
			bodies[cell] = body
		var collision := CollisionShape3D.new()
		collision.shape = trunk
		collision.position = Vector3(p.x,y+1.30,p.y)
		bodies[cell].add_child(collision)
	tree_count = occupied.size()
	for key: Vector3i in batches:
		for part: Dictionary in variants[key.z]:
			var transforms: Array[Transform3D] = []
			for base: Transform3D in batches[key]:
				transforms.append(base * part.transform)
			var tree := _multimesh(part.mesh,transforms)
			tree.material_override = part.material
			tree.name = "MD2OakBatch"
			add_child(tree,true)
	for variant: int in fruiting_oaks:
		var fruit_id: String = "orchard_fruit_" + variants[variant][0].source_name
		var fruit := _world.sources.model("kit",fruit_id,true) as Node3D
		if fruit == null:
			continue
		var mesh := fruit as MeshInstance3D
		if mesh == null:
			var pieces := fruit.find_children("*","MeshInstance3D",true,false)
			mesh = pieces[0] as MeshInstance3D if not pieces.is_empty() else null
		if mesh != null:
			var orchard := _multimesh(mesh.mesh,fruiting_oaks[variant])
			orchard.name = "OrchardFruit"
			orchard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(orchard,true)
		fruit.free()
	_plant_scenic_oaks(perimeter,variants)


func _append_outlying_oaks(anchors: Array[Vector2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 784013
	for z in range(Terrain.Z_MIN+5,Terrain.Z_MAX-4,7):
		for x in range(Terrain.X_MIN+5,Terrain.EAST_COUNTRYSIDE_START-4,7):
			var p := Vector2(x+rng.randf_range(-1.0,1.0),z+rng.randf_range(-1.0,1.0))
			if Geography.TOWN_CORE.grow(5.0).has_point(p) or absf(p.y-Terrain.ROAD_Z) < 10.0:
				continue
			var density := .045
			for woodland: Array in OUTLYING_WOODLANDS:
				var relative: Vector2 = (p-woodland[0])/woodland[1]
				density = maxf(density,.54*(1.0-smoothstep(.50,1.12,relative.length())))
			if rng.randf() < density and Layout.planting_allowed(p) and _plantable(p) and _outlying_tree_clear(p):
				anchors.append(p)


func _outlying_tree_clear(point: Vector2) -> bool:
	for direction: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var toward_trail := point + direction * 2.7
		if _terrain.surface_at(toward_trail.x,toward_trail.y) == &"dirt":
			return false
	# Keep the fixed gameplay view open through the foreground of the new trails.
	for distance: float in [4.0,5.5,7.0]:
		var behind := point - Vector2(.6,.8)*distance
		if _terrain.surface_at(behind.x,behind.y) == &"dirt":
			return false
	return true


func _plant_scenic_oaks(perimeter: Node3D, variants: Array[Array]) -> void:
	# Sparse groups carry the existing hills and stream banks past the edge.
	# These clusters share the same source oak meshes without trunk colliders.
	var rng := RandomNumberGenerator.new()
	rng.seed = 17819
	var width := Terrain.X_MAX-Terrain.X_MIN
	var depth := Terrain.Z_MAX-Terrain.Z_MIN
	var districts := [
		Rect2(Terrain.X_MIN-21,Terrain.Z_MIN-18,18,depth-2),
		Rect2(Terrain.X_MAX+3,Terrain.Z_MIN-18,18,depth-1),
		Rect2(Terrain.X_MIN+9,Terrain.Z_MIN-19,width-20,15),
		Rect2(Terrain.X_MIN+9,Terrain.Z_MAX+3,width-20,17),
	]
	var groups := {}
	var group_size := 30.0
	for area: Rect2 in districts:
		for z: int in range(int(area.position.y),int(area.end.y),8):
			for x: int in range(int(area.position.x),int(area.end.x),8):
				if rng.randf() > .70:
					continue
				var spot := Vector2(x+.5+rng.randi_range(-2,2),z+rng.randi_range(-2,2))
				# Leave the camera-facing foreground clear at the south and east edges.
				if spot.x > Terrain.X_MAX and spot.x < Terrain.X_MAX+8.0:
					continue
				if spot.y > Terrain.Z_MAX and spot.y < Terrain.Z_MAX+9.0:
					continue
				if absf(spot.y-Terrain.ROAD_Z) < 9.0:
					continue
				var height := _terrain.scenic_tree_height(spot)
				if not is_finite(height):
					continue
				var sector := Vector2i((spot/group_size).floor())
				if not groups.has(sector):
					groups[sector] = [] as Array[Transform3D]
				var facing := OAK_ORIENTATIONS[rng.randi_range(0,OAK_ORIENTATIONS.size()-1)]
				groups[sector].append(Transform3D(facing,Vector3(spot.x,height,spot.y)))
				scenic_tree_count += 1
	for sector: Vector2i in groups:
		var variant := posmod(sector.x*3 + sector.y,variants.size())
		for part: Dictionary in variants[variant]:
			var transforms: Array[Transform3D] = []
			for base: Transform3D in groups[sector]:
				transforms.append(base * part.transform)
			var tree := _multimesh(part.mesh,transforms)
			tree.name = "ScenicMD2OakBatch"
			tree.material_override = part.material
			tree.visibility_range_end = 64.0
			tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			perimeter.add_child(tree,true)


func _oak_block(point: Vector2, occupied: Dictionary, generated: bool) -> Vector2:
	var closest := Vector2.INF
	var distance := INF
	for offset: Vector2 in OAK_BLOCK_OFFSETS:
		var option := _terrain.full_block_center(point+offset)
		if not _plantable(option) or occupied.has(option) or (generated and not Layout.planting_allowed(option)):
			continue
		var error := point.distance_squared_to(option)
		if error < distance:
			closest = option
			distance = error
	return closest


func _plantable(p: Vector2) -> bool:
	if not p.is_finite() or not Layout.building_clearance(p) or _terrain.surface_at(p.x,p.y) != &"grass":
		return false
	for offset in [Vector2(1.,0.),Vector2(-1.,0.),Vector2(0.,1.),Vector2(0.,-1.)]:
		if is_finite(_terrain.water_height_at(p.x+offset.x,p.y+offset.y)):
			return false
	return true


func set_hour(value: float) -> void:
	var phase := clampf(DayNight.sample_curve(Lighting.path_fixture_by_hour,value/24.0,0.0),0.0,1.0)
	var civic_phase := phase
	if _civic_lamp_glass != null:
		var early_dusk := smoothstep(17.95,18.75,value) * (1.0-smoothstep(20.25,20.9,value))
		civic_phase = maxf(phase,0.72*early_dusk)
	if is_equal_approx(phase,_lamp_phase) and is_equal_approx(civic_phase,_civic_lamp_phase):
		return
	_lamp_phase = phase
	_civic_lamp_phase = civic_phase
	_apply_lamp_glass(_lamp_glass,phase)
	_apply_lamp_glass(_civic_lamp_glass,civic_phase)
	for lamp: Dictionary in _lamp_data:
		var light: OmniLight3D = lamp.light
		light.light_energy = (civic_phase if lamp.civic else phase) * float(lamp.night_energy)
		if lamp.civic:
			# Before the regular night schedule, keep these pools on the footway.
			light.omni_range = lerpf(4.4,float(lamp.night_range),smoothstep(.18,.65,phase))


func _apply_lamp_glass(glass: StandardMaterial3D, phase: float) -> void:
	if glass != null:
		var unlit := _lit_glass_color * Color(0.53,0.51,0.48)
		glass.albedo_color = unlit.lerp(_lit_glass_color,phase)
		glass.emission_energy_multiplier = _lit_glass_energy*phase


func update_access(spot: Vector2) -> void:
	for lamp: Dictionary in _lamp_data:
		var light: OmniLight3D = lamp.light
		var phase := _civic_lamp_phase if lamp.civic else _lamp_phase
		light.visible = phase > .02 and spot.distance_squared_to(lamp.point) < 400.

extends SceneTree

const Map := preload("res://scenes/maps/the_creek/TheCreek.tscn")
const Layout := preload("res://scenes/maps/the_creek/creek_layout.gd")
const Terrain := preload("res://scenes/maps/the_creek/creek_terrain.gd")
const DOORS := [
	["Gas Station","gas_station",Vector2(-69.445,-12.884)],
	["Shops grocery","shops",Vector2(-49.115,-10.58)],
	["Shops diner","shops",Vector2(-41.415,-10.58)],
	["Shops garage west","shops",Vector2(-35.737,-10.59)],
	["Shops garage east","shops",Vector2(-32.446,-10.59)],
	["Clinic","clinic",Vector2(-17.84,-11.61)],
	["Fire Station","fire_station",Vector2(7.76,-13.18)],
	["Small Motel 01","small_motel",Vector2(28.02,-21.4)],
	["Church","church",Vector2(-68.58,-36.81)],
	["Farmhouse","farmhouse",Vector2(10.887,24.415)],
	["Barn","barn",Vector2(30.955,23.70)],
	["Workshop","workshop",Vector2(55.965,27.90)],
	["Greenhouse","greenhouse",Vector2(-24.995,24.78)],
	["East Trail Storehouse","east_trail_storehouse",Vector2(146.7,-15.09)],
]

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_verify")


func _verify() -> void:
	var world := Map.instantiate()
	root.add_child(world)
	current_scene = world
	var player: CharacterBody3D = world.player
	if not player.get("primary_ready") == true:
		push_error("The current private gameplay actor is required for the access checks.")
		quit(2)
		return
	player.scripted_input = true
	for row: Array in DOORS:
		var door: Vector2 = row[2] + Layout.building_delta(row[1])
		var initial := door + Vector2(0,1.52)
		world.move_player(initial)
		await _ticks(37)
		player.requested_direction = Vector2.UP
		await _ticks(100)
		player.requested_direction = Vector2.ZERO
		await _ticks(8)
		var destination := player.global_position
		if destination.z >= door.y - .23 or not player.is_on_floor():
			failures.append("%s entry blocked: %s (door z %.2f; on_floor=%s)" %
				[row[0],destination,door.y,player.is_on_floor()])
			_diagnose(world,player,door)
		print("THE_CREEK_ENTRY ",row[0]," start=",initial," end=",destination," floor=",player.is_on_floor())
	var bridge := Layout.from_reference(Vector2(-23,31))
	world.move_player(bridge + Vector2(0,-3.0))
	await _ticks(14)
	player.requested_direction = Vector2.DOWN
	await _ticks(205)
	player.requested_direction = Vector2.ZERO
	await _ticks(8)
	print("THE_CREEK_BRIDGE player=",player.global_position," floor=",player.is_on_floor())
	if player.global_position.z <= bridge.y + 2.65 or player.global_position.y < -.35:
		failures.append("Bridge crossing did not reach the south bank.")
	var church_route := Layout.from_reference(Vector2(-59.3,-7.65))
	world.move_player(church_route)
	await _ticks(18)
	await _walk_route(player,[Vector2(-59.3,-11.9),Vector2(-60.6,-15.9),
		Vector2(-64.25,-18.6),Vector2(-67.8,-21.0),Vector2(-69.52,-23.65),
		Vector2(-69.52,-29.9),Vector2(-69.52,-34.35)],"Main Street to Church Hill")
	print("THE_CREEK_HILL player=",player.global_position," floor=",player.is_on_floor())
	if player.global_position.y < 4.92 or not player.is_on_floor():
		failures.append("Church hill approach did not reach the upper terrace.")
	await _walk_route(player,[Vector2(-68.15,-34.9),Vector2(-64.8,-35.15),
		Vector2(-63.9,-38.45),Vector2(-55.0,-38.45)],"Church forecourt to the far end of the churchyard")
	if player.global_position.y < 4.92 or not player.is_on_floor():
		failures.append("Churchyard walk descended below the cemetery terrace.")
	world.move_player(Vector2(Terrain.X_MIN+9.0,Layout.STREET_Z))
	await _ticks(18)
	player.requested_direction = Vector2.RIGHT
	player.requested_run = true
	var road_crossed := false
	for i in 3550:
		await physics_frame
		if player.global_position.x > Terrain.X_MAX-14.0:
			road_crossed = true
			break
	player.requested_direction = Vector2.ZERO
	player.requested_run = false
	await _ticks(8)
	print("THE_CREEK_STREET player=",player.global_position," floor=",player.is_on_floor())
	if not road_crossed or absf(player.global_position.z-Layout.STREET_Z) > .1 or not player.is_on_floor():
		failures.append("Main Street could not be followed from west to east.")
	world.move_player(Layout.from_reference(Vector2(142.75,-4.0)))
	await _ticks(18)
	await _walk_route(player,[Vector2(142.75,0.2),Vector2(142.65,7.1),Vector2(145.6,14.9),
		Vector2(143.5,22.8),Vector2(138.8,29.5),Vector2(132.0,32.6),Vector2(124.0,29.8),
		Vector2(117.0,25.0)],"East Trailhead to the existing farm path")
	var farm_route: Array[Vector2] = [
		Vector2(53,0),Vector2(53,6),Vector2(50,9),Vector2(39,13),Vector2(31,14),
	]
	world.move_player(Layout.from_reference(Vector2(53,-10.4)))
	await _ticks(20)
	await _walk_route(player,farm_route,"Main Street to Farms")
	world.move_player(Layout.from_reference(Vector2(11.75,26.0)))
	await _ticks(20)
	await _walk_route(player,[Vector2(15.5,26.35),Vector2(19.0,26.75),Vector2(24.0,27.25)],
		"Farmhouse through the shared court to Barn")
	world.move_player(Layout.from_reference(Vector2(34.1,31.4)))
	await _ticks(20)
	await _walk_route(player,[Vector2(34.1,34.0),Vector2(34.1,43.5),Vector2(34.1,49.0)],"Farm court to field headland")
	world.move_player(Layout.from_reference(Vector2(65.0,30.4)))
	await _ticks(20)
	await _walk_route(player,[Vector2(65.9,32.7),Vector2(69.0,35.5),Vector2(72.9,36.65),
		Vector2(76.1,36.65),Vector2(78.0,36.65),Vector2(82.8,37.35),
		Vector2(84.55,43.0),Vector2(84.6,47.05),Vector2(81.0,50.9)],"Farmyard across pond culvert")
	world.move_player(bridge + Vector2(0.0,3.1))
	await _ticks(20)
	await _walk_route(player,[Vector2(-23.0,31.0),Vector2(-23.0,28.0),Vector2(-24.65,28.05),
		Vector2(-24.8,27.2),Vector2(-25.0,25.7)],"South bank across footbridge to Greenhouse")
	world.move_player(Layout.from_reference(Vector2(-24.8,27.2)))
	await _ticks(20)
	await _walk_route(player,[Vector2(-22.0,26.0),Vector2(-21.3,22.9),Vector2(-20.0,19.9),
		Vector2(-16.35,19.8),Vector2(-10.3,19.85),Vector2(-7.95,20.35),Vector2(-5.35,21.55),
		Vector2(-1.9,23.65),Vector2(1.55,25.55)],"Greenhouse through Orchard to Farmstead")
	world.move_player(Layout.from_reference(Vector2(64.2,-6.2)))
	await _ticks(20)
	player.requested_run = true
	await _walk_route(player,[Vector2(64.2,-8.0),Vector2(63.8,-17.0),Vector2(63.5,-22.0),
		Vector2(67.3,-25.5),Vector2(71.5,-29.2),Vector2(73.9,-34.3),Vector2(74.8,-40.2),
		Vector2(72.5,-45.5),Vector2(68.0,-48.7),Vector2(62.7,-49.8)],"Main Street through Eastern Ridge")
	player.requested_run = false
	world.move_player(Layout.from_reference(Vector2(-53.65,3.5)))
	await _ticks(20)
	await _walk_route(player,[Vector2(-52.4,1.25),Vector2(-52.4,-3.8),Vector2(-52.4,-7.75),
		Vector2(-59.3,-7.75),Vector2(-59.3,-12.25),Vector2(-60.6,-15.9)],
		"Creek trail across Main Street and the west side street towards Church Hill")
	world.move_player(Layout.from_reference(Vector2(-24.0,3.0)))
	await _ticks(20)
	await _walk_route(player,[Vector2(-24.0,1.25),Vector2(-24.0,-3.8),Vector2(-24.0,-7.5)],
		"East creek trail across Main Street to Town Park")
	world.move_player(Layout.from_reference(Vector2(-24.0,-7.5)))
	await _ticks(20)
	await _walk_route(player,[Vector2(-24.0,-11.9),Vector2(-26.1,-14.55),Vector2(-26.8,-16.8),Vector2(-26.5,-18.7),
		Vector2(-25.6,-20.6),Vector2(-25.2,-23.5),Vector2(-27.0,-25.55),Vector2(-33.5,-26.05),Vector2(-33.5,-28.0)],
		"Main Street through Town Park")
	world.move_player(Layout.from_reference(Vector2(-7.45,-7.5)))
	await _ticks(20)
	await _walk_route(player,[Vector2(-7.45,-13.8),Vector2(-7.75,-16.8),Vector2(-7.75,-23.85),
		Vector2(-5.0,-26.4)],"Main Street through Civic Passage")
	await _walk_perimeter(world,player)
	for x: float in [-43.0,-32.0,-21.0,-10.0]:
		var frontage := Layout.from_reference(Vector2(x,-28.0))
		var edge := -31.5 if x < -40.0 else -35.5
		world.move_player(Vector2(frontage.x,edge+2.45))
		await _ticks(15)
		player.requested_direction = Vector2.UP
		await _ticks(110)
		player.requested_direction = Vector2.ZERO
		await _ticks(8)
		var landing := player.global_position
		if landing.z >= edge-0.11 or landing.y < 0.98 or not player.is_on_floor():
			failures.append("North cottage stair at %s could not reach the landing: %s" % [x,landing])
		print("THE_CREEK_COTTAGE_APPROACH ",x," landing=",landing)
	for failure in failures:
		push_error(failure)
	print("The Creek access checks, failures=",failures.size())
	world.queue_free()
	await process_frame
	quit(int(not failures.is_empty()))


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _walk_route(player: CharacterBody3D,points: Array[Vector2],label: String) -> void:
	for point: Vector2 in points:
		var target := Layout.from_reference(point)
		var reached := false
		for i in 585:
			var here := Vector2(player.global_position.x,player.global_position.z)
			if here.distance_squared_to(target) < .51*.51:
				reached = true
				break
			player.requested_direction = (target-here).normalized()
			await physics_frame
		if not reached:
			failures.append("%s blocked before %s (actor %s)" % [label,target,player.global_position])
			break
	player.requested_direction = Vector2.ZERO
	await _ticks(10)
	if not player.is_on_floor() or player.global_position.y < -0.1:
		failures.append("%s ended off the walkable grade (actor %s)" % [label,player.global_position])
	print("THE_CREEK_ROUTE ",label," player=",player.global_position," floor=",player.is_on_floor())


func _walk_perimeter(world: Node3D, player: CharacterBody3D) -> void:
	for edge: Array in [
		[Vector2(Terrain.X_MIN+2.2,-4.0),Vector2.LEFT,-float(Terrain.X_MIN)],
		[Vector2(Terrain.X_MAX-2.2,-4.0),Vector2.RIGHT,float(Terrain.X_MAX)],
		[Vector2(51.5,Terrain.Z_MAX-2.2),Vector2.DOWN,float(Terrain.Z_MAX)],
		[Vector2(25.5,Terrain.Z_MIN+2.2),Vector2.UP,-float(Terrain.Z_MIN)],
	]:
		world.move_player(edge[0])
		await _ticks(30)
		player.requested_direction = edge[1]
		await _ticks(145)
		player.requested_direction = Vector2.ZERO
		await _ticks(8)
		var position := player.global_position
		var distance := float(edge[2])-Vector2(position.x,position.z).dot(edge[1])
		if distance < 0.0 or distance > 0.95 or not player.is_on_floor():
			failures.append("Map boundary at %s did not keep the player safely on the edge: %s" % [edge[0],position])
		if not world.get_node("HUD/MapLimit").visible:
			failures.append("Map boundary at %s should tell the player why the route stops" % edge[0])
		print("THE_CREEK_EDGE ",edge[1]," position=",position," distance=",distance)


func _diagnose(world: Node3D,player: CharacterBody3D,door: Vector2) -> void:
	var space := world.get_world_3d().direct_space_state
	var foot := player.global_position
	var params := PhysicsTestMotionParameters3D.new()
	params.from = player.global_transform
	params.motion = Vector3.FORWARD * .46
	params.max_collisions = 8
	var result := PhysicsTestMotionResult3D.new()
	if PhysicsServer3D.body_test_motion(player.get_rid(), params, result):
		for i in range(result.get_collision_count()):
			var collider := result.get_collider(i) as Node3D
			print("  MOTION ",collider.get_path()," ",result.get_collision_point(i)," ",result.get_collision_normal(i))
	for y: float in [.04,.16,.62,1.2]:
		var from := foot + Vector3.UP*y
		var trace := PhysicsRayQueryParameters3D.create(from,from + Vector3.FORWARD*1.9,1,[player.get_rid()])
		var hit := space.intersect_ray(trace)
		if not hit.is_empty():
			print("  HIT ",y," ",hit.collider.get_parent().name," ",hit.position)
	var floor: Array = []
	for i in range(9):
		var z := door.y+1.6-i*.24
		var trace := PhysicsRayQueryParameters3D.create(Vector3(door.x,foot.y+1.25,z),
			Vector3(door.x,foot.y-1.8,z),1,[player.get_rid()])
		var hit := space.intersect_ray(trace)
		floor.append([snappedf(z,.001),"none"] if hit.is_empty() else [snappedf(z,.001),snappedf(hit.position.y,.001),str(hit.collider.get_parent().name)])
	print("  FLOORS ",floor)

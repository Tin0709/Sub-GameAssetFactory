extends "check_mill_block.gd"
## Measure the actual surfaces in a rendered build and the unobstructed
## player / vehicle lanes in physics. Grass can hide an otherwise clear drive.
const TRIPS=[
	[Vector2(-79.,147.08),Vector2(-64.34,147.08),Vector2(-64.34,163.),Vector2(-70.2,163.),Vector2(-70.2,159.)],
	[Vector2(-70.3,161.5),Vector2(-70.3,163.),Vector2(-64.34,163.),Vector2(-64.34,172.1)],
	[Vector2(-28.,147.08),Vector2(-13.68,147.08),Vector2(-13.68,149.81),Vector2(-15.79,149.81),Vector2(-15.79,152.31),Vector2(-13.68,152.31)],
	[Vector2(-13.68,149.81),Vector2(-16.,149.81),Vector2(-16.,150.67),Vector2(-20.,150.67),Vector2(-20.,164.5)],
	[Vector2(-20.,158.),Vector2(-28.,158.),Vector2(-28.,169.4)],
	[Vector2(31.28,144.),Vector2(31.28,147.08),Vector2(22.24,147.08),Vector2(22.24,164.3),Vector2(13.9,164.3),Vector2(13.9,159.)],
	[Vector2(13.9,159.),Vector2(13.9,164.3),Vector2(22.24,164.3),Vector2(22.24,169.)]]

func driveways(plan):
	var inspected=0
	var misses=0
	for row in plan.yards:
		var house=row[2]
		if house.spec[7]!="car":continue
		var plates:Array[AABB]=[]
		for node in house.layers.outside.get_children():
			if node is not MultiMeshInstance3D:continue
			var mm=node.multimesh
			for i in mm.instance_count:
				var box=node.transform*mm.get_instance_transform(i)*mm.mesh.get_aabb()
				if box.size.x>3.45 and box.size.z>3.9 and box.end.y<.025:plates.append(box)
		var missed=0
		for j in 60:
			var foot=Vector3(house.width+1.79,0,lerpf(house.depth+.02,10.99,j/59.))
			var point=house.to_global(foot)
			var grade=world.valley.ground(point.x,point.z)
			var visible=false
			for box in plates:
				if box.position.z<=foot.z and box.end.z>=foot.z and box.position.x<foot.x and box.end.x>foot.x and box.end.y>grade+.001:visible=true
			if not visible:missed+=1
		if missed:
			print("MILL apron ",house.address," buried ",missed)
			misses+=missed
		inspected+=1
	print("MILL aprons ",inspected," samples ",inspected*60," buried ",misses)
	if inspected!=10 or misses:failed+=1

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	var plan=world.street.plan
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		driveways(plan)
		if "slabs" in OS.get_cmdline_user_args():
			quit(int(failed>0))
			return
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	var produce=plan.get_node("Webb harvest")
	for i in 3:
		if plan.market.aged!=(i==1):world.cycle_state()
		world.teleport(-18.,147.)
		for frame in 10:await physics_frame
		if produce.visible==(i==1) or plan.outbreak.get_child_count()!=5:failed+=1
		section("Sidewalk",[Vector2(-81.,147.08),Vector2(32.,147.08)],1.39,.53,1.98)
		section("Mann",[Vector2(-70.38,144.),Vector2(-70.38,170.5)],2.31,5.26,2.1)
		section("Webb",[Vector2(-27.98,144.),Vector2(-27.98,170.)],2.18,4.78,2.)
		section("Boyd",[Vector2(15.27,144.),Vector2(15.27,168.4)],2.31,5.26,2.08)
		section("Turnout",[Vector2(15.27,149.),Vector2(14.86,151.3),Vector2(13.16,154.5),Vector2(12.16,157.)],2.13,4.62,1.79)
		if i<2:
			for route in TRIPS:await walk(route)
	print("MILL Elm ",count," sweeps, ",TRIPS.size()*2," Jade routes, ",failed," failures")
	quit(int(failed>0))

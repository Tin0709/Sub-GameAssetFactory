extends "check_roads.gd"
const Water=preload("slate_wagon.gd")

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	world.teleport(718.,-96.)
	for i in 15:await physics_frame
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	var tr=Transform3D(Basis(Vector3.UP,Water.ANGLE),Water.ROOT)
	for side in [-1.,1.]:
		for axle in [-2.908,-1.675,2.997]:
			var p=tr*Vector3(side,0.,axle)
			if absf(world.valley.ground(p.x,p.z)-p.y)>.01 or not Water.wheel_bed(floori(p.x),floori(p.z)):
				print("WAGON floating tyre or missing contact ",p)
				quit(1)
				return
	for phase in 2:
		# At -112 m the road rises half a block. Sample the grade with
		# the rear axle on that step, then the level shelf at its own datum.
		section("Grade",[Vector2(712.,-112.),Vector2(714.,-107.)],2.65,8.,3.3,1.5)
		section("Southbound",[Vector2(714.,-107.),Vector2(719.,-91.),Vector2(721.5,-79.)],2.65,8.,3.3,1.)
		var path=[]
		for step in [Vector3(-2.,0.,4.7),Vector3(-2.,0.,-4.8),Vector3(1.95,0.,-4.8),Vector3(1.95,0.,4.7),Vector3(-2.,0.,4.7)]:
			var p=tr*step
			path.append(Vector2(p.x,p.z))
		section("Inspection",path,.72,.72,1.8,1.)
		if phase==0:
			world.cycle_state()
			for i in 10:await physics_frame
	print("WAGON probes ",count," failed ",failed)
	quit(int(failed>0))

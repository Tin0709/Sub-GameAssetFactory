extends "check_roads.gd"
## Forward run through the surviving lane. Verify the other lane really
## closes in the outbreak and reopens on a second 1996 load.
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	var n=0
	for phase in [false,true,false]:
		if world.street.plan.market.aged!=phase:world.cycle_state()
		for b in world.street.plan.outbreak.get_children():
			var mid=b.global_position
			var lane=mid-b.global_basis.x*3.72
			var off=b.global_basis.z*7.
			world.teleport(lane.x,lane.z)
			for i in 4:await physics_frame
			section("PASS "+str(mid),[Vector2(lane.x-off.x,lane.z-off.z),Vector2(lane.x+off.x,lane.z+off.z)],2.33,5.1,2.76)
			hull.size=Vector3(.46,1.39,.46)
			probe.transform=Transform3D(Basis.IDENTITY,mid+Vector3.UP*.81)
			var blocked=not world.get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty()
			if blocked!=phase:
				print("Barrier mismatch ",mid," phase ",phase)
				failed+=1
			n+=1
	print("GATES ",n," state probes ",count," lane sweeps ",failed," failures")
	quit(int(failed>0 or n!=15))

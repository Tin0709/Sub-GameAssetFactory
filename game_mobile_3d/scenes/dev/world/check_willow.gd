extends "check_roads.gd"
const Rise=preload("willow_rise.gd")
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	var root_plan=world.street.plan
	var kit=root_plan.get_node("Willow draw")
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	for site in [Rise.PUMP,Rise.BEES]:
		world.teleport(site.x+4.,site.z)
		for phase in [false,true,false]:
			if root_plan.market.aged!=phase:world.cycle_state()
			for i in 8:await physics_frame
			if kit.visible!=phase:failed+=1
			if site==Rise.PUMP:
				for x in [-1,1]:
					for z in [-1,1]:check_at(site+Vector3(x*1.15,0,z*1.15),root_plan.solid)
				check_at(site+Vector3(1.33,0,2.923),root_plan.solid)
				check_at(site+Vector3(1.698,0,1.234),kit.solid,phase)
				section("Pump access",[Vector2(-613.,400.),Vector2(-613.,404.)],.82,.55,1.89,16.)
			else:
				for dz in [1.547,.547,-.432,-1.396]:check_at(site+Vector3(0,0,dz),root_plan.solid)
				section("Hive fronts",[Vector2(-597.65,579.54),Vector2(-597.65,583.19)],.82,.55,1.89,8.5)
	print("WILLOW contact and approach probes ",count," errors ",failed)
	quit(int(failed!=0))

func check_at(base:Vector3,body,expected:=true):
	hull.size=Vector3(.07,.07,.07)
	probe.transform=Transform3D(Basis.IDENTITY,base+Vector3.UP*.39)
	var hits=world.get_world_3d().direct_space_state.intersect_shape(probe)
	var y=world.valley.ground(base.x,base.z)
	count+=1
	if y!=base.y or hits.any(func(found):return found.collider==body)!=expected:
		print("WILLOW error ",base," elevation ",y," expected ",expected)
		failed+=1

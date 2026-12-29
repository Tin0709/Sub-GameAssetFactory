extends "check_roads.gd"
## Probe the real world physics space on each side of the outbreak switch.
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var plan=w.street.plan
	var kit=plan.get_node("Slate Run wash water")
	world=w
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[w.street.player.get_rid()]
	w.teleport(688.5,-176.5)
	for phase in [false,true,false]:
		if plan.market.aged!=phase:w.cycle_state()
		for i in 5:await physics_frame
		if kit.visible!=phase or plan.outbreak.get_child_count()!=5:failed+=1
		for target in [Vector3.ZERO,Vector3(1.46,0,-.15)]:
			var centre=kit.to_global(target)
			var ray=PhysicsRayQueryParameters3D.create(centre+Vector3.UP*3.,centre+Vector3.UP*.1,1)
			var hit=kit.get_world_3d().direct_space_state.intersect_ray(ray)
			if (hit.get("collider")==kit.solid)!=phase:failed+=1
		for x in range(694,701):
			var ray=PhysicsRayQueryParameters3D.create(Vector3(x,6.,-180.),Vector3(x,2.12,-180.),1)
			if not kit.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():failed+=1
		section("Bypass",[Vector2(697.,-174.),Vector2(697.,-194.)],2.55,7.6,3.42,2.)
		section("Scale",[Vector2(681.5,-174.),Vector2(681.5,-194.)],2.55,7.6,3.42,2.)
		var delivery=[Vector2(699.,-174.),Vector2(706.,-174.)]
		for j in 17:
			var angle=j*PI/32.
			delivery.append(Vector2(706.5+5.*sin(angle),-169.-5.*cos(angle)))
		delivery.append(Vector2(711.5,-164.6))
		section("Parts",delivery,2.2,5.4,2.95,2.)
		section("Loader",[Vector2(703.,-186.),Vector2(716.,-186.)],2.47,6.2,3.12,2.)
		for side in [-1,1]:
			var path=[Vector2(681.5,-184.5+side*6.5)]
			for j in 17:
				var t=j*PI/32.
				path.append(Vector2(686.6-5.1*cos(t),-184.5+side*(7.34+5.1*sin(t))))
			path.append(Vector2(692.,-184.5+side*12.44))
			section("Turn "+str(side),path,2.45,6.2,3.12,2.)
		print("SCALE hull samples ",count)
		print("SCALE outbreak ",phase," wash ",kit.visible," errors ",failed)
	quit(int(failed!=0))

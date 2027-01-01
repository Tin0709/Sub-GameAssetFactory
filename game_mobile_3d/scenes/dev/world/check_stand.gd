extends "check_roads.gd"
## Approach from town, stop beside the stand, then merge onto County 6.
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	world.teleport(26.5,432.)
	for i in 12:await physics_frame
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	var bay=[]
	for i in 65:
		var z=413.+i*.5
		bay.append(Vector2(preload("oakes_honor.gd").wheel(z),z))
	for phase in 2:
		section("Pickup",bay,2.12,5.32,2.05)
		section("Farm truck",[Vector2(36.,430.5),Vector2(30.1,427.),Vector2(23.5,423.9),Vector2(17.1,421.6)],2.6,7.8,3.25)
		section("Customer aisle",[Vector2(26.78,427.6),Vector2(26.78,434.7)],1.46,.8,1.9)
		if phase==0:
			world.cycle_state()
			for j in 8:await physics_frame
	print("STAND probes ",count," blocked ",failed)
	quit(int(failed>0))

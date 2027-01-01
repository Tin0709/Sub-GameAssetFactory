extends "check_mill_block.gd"
## Patient paths and service clearances on the active site. Do not
## substitute bare apron dimensions for a pass through the loaded scene.
const VISITS=[
	[Vector2(-150,19),Vector2(-150,4),Vector2(-150,-10)],
	[Vector2(-111.3,19),Vector2(-111.3,7.6),Vector2(-114.89,7.6),Vector2(-114.89,-7.22),Vector2(-129.92,-7.22),Vector2(-129.92,-5.87),Vector2(-142.,-5.87),Vector2(-142.,-6.95),Vector2(-150,-6.95)],
	[Vector2(-125,-22),Vector2(-125,-9),Vector2(-125,-7.2),Vector2(-114.92,-7.2)],
	[Vector2(-185.,18.82),Vector2(-150.,18.82),Vector2(-111.3,18.82)],
	[Vector2(-158,7.3),Vector2(-158,5),Vector2(-150,5),Vector2(-150,-8)]]

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	var plan=world.street.plan
	if not (plan.clinic or plan.community):
		print("MILL missing Clinic GLB")
		quit(1)
		return
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	var loop=[Vector2(-178.83,24)]
	for i in 21:loop.append(Vector2(-172.83,11)+Vector2.from_angle(PI+i*PI/40.)*6)
	for i in 21:loop.append(Vector2(-127.11,11)+Vector2.from_angle(-PI*.5+i*PI/40.)*6)
	loop.append(Vector2(-121.11,24))
	for phase in 3:
		var aged=phase==1
		if plan.market.aged!=aged:world.cycle_state()
		world.teleport(-150,2)
		for i in 12:await physics_frame
		if plan.get_node("Forgotten satchel").visible!=aged or plan.outbreak.get_child_count()!=5:failed+=1
		section("Path between planters and curb",[Vector2(-130.8,-5.8),Vector2(-138.2,-5.8)],1.43,.28,1.92)
		section("Patients",loop,2.22,4.85,1.95)
		section("Ambulance departure",[Vector2(-122.26,-16.95),Vector2(-121.75,-6.4),Vector2(-121.75,24)],2.49,5.66,2.68)
		section("Ambulance transfer",[Vector2(-125.09,-25.),Vector2(-125.09,-20.)],1.32,2.22,1.98)
		for x in [-174,-166,-158,-154.78,-145,-141,-133,-129,-125]:
			section("North bay "+str(x),[Vector2(x,5),Vector2(x,-1.1)],2.17,4.72,1.89)
		for x in [-174,-170,-166,-162,-154.78,-145,-141,-137,-129]:
			section("South bay "+str(x),[Vector2(x,5),Vector2(x,11.)],2.17,4.72,1.89)
		# A lamp occupies the final 1.3 m of the east end bay.
		section("South compact",[Vector2(-125,5),Vector2(-125,10.34)],2.17,4.48,1.89)
		if plan.community:
			for side in [-1.,1.]:
				section("Wheelchair transfer",[Vector2(-150+side*3.9,-1.1),Vector2(-150,-1.1)],1.35,.87,1.82)
				if phase<2:await walk([Vector2(-150+side*4.86,-1.1),Vector2(-150,-1.1),Vector2(-150,-12)])
		if phase<2:
			for route in VISITS:await walk(route)
	print("MILL Clinic ",count," sweeps, ",VISITS.size()*2+(4 if plan.community else 0)," Jade routes, ",failed," failures")
	quit(int(failed>0))

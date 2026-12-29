extends "check_pond_meadow.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var jade=world.street.player
	var den=world.street.plan.get_node("West Pond willow lodge")
	var v=world.valley
	for x in [-1.3,0.,1.3]:
		for z in [-1.16,0.,1.16]:
			var anchor=den.position+Vector3(x,0,z)
			if v.kind(anchor.x,anchor.z)!=4 or v.ground(anchor.x,anchor.z)<anchor.y-1.05:
				print("POND unsupported lodge ",anchor)
				quit(1)
				return
	var stump=den.to_global(Vector3(1.2,.5,-4.05))
	for dx in [-.45,.45]:
		for dz in [-.45,.45]:
			if v.ground(stump.x+dx,stump.z+dz)!=stump.y:
				print("POND stump grade ",stump)
				quit(1)
				return
	var route=[Vector2(-463.5,320.5),Vector2(-462.5,316.5),Vector2(-458.5,315.5),Vector2(-448.5,315.5)]
	route.append_array(EAST.slice(1))
	world.teleport(route[0].x,route[0].y)
	for i in 16:await physics_frame
	jade.scripted_input=true
	for after in [false,true]:
		if after:
			world.cycle_state()
			world.set_hour(1260)
		if not await travel(v,jade,route,true,"Willow arm "+str(after)):
			quit(1)
			return
		route.reverse()
	print("POND den PASS")
	quit()

extends "check_glade.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var route=[[26.35,431.5],[30.,433.],[35.5,442.],[35.5,575.],[32.,582.],[15.,582.],[12.58,582.],[12.58,579.],[12.58,582.],[9.93,582.]]
	w.teleport(route[0][0],route[0][1])
	for i in 14:await physics_frame
	var p=w.street.player
	p.scripted_input=true
	for phase in 2:
		if not await traverse(w,p,route,false,"PRICE "+str(phase)):
			for i in p.get_slide_collision_count():
				print("PRICE ",p.get_slide_collision(i).get_collider().get_path())
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if phase==0:
			route.reverse()
			w.cycle_state()
			w.set_hour(1260)
			for j in 12:await physics_frame
	print("PRICE PASS")
	quit()

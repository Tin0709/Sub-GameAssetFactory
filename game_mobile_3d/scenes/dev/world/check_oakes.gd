extends "check_glade.gd"

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var site=w.street.plan.get_node("Oakes harvest")
	var route=[
		[37.0, 431.0], [30.1, 427.0], [23.5, 423.9], [17.1, 421.6],
		[10.9, 420.1], [4.9, 419.3], [-1.0, 419.2], [-6.7, 419.6],
		[-12.2, 420.6], [-17.7, 422.0], [-23.1, 423.9], [-28.4, 426.0],
		[-33.7, 428.4], [-38.9, 431.1], [-44.2, 433.9], [-49.4, 436.7],
		[-54.7, 439.6], [-60.1, 442.5], [-65.6, 445.2], [-71.1, 447.8],
		[-76.8, 450.2], [-82.6, 452.2], [-88.5, 454.0], [-94.5, 455.3],
		[-100.6, 456.2], [-106.7, 456.7],
		[-107.86,454.3],[-107.86,451.4],[-107.86,448.7],[-107.86,451.4],
		[-107.86,454.3],[-112.7, 456.7], [-118.7, 456.2],
		[-124.5, 455.1], [-130.2, 453.4], [-135.7, 451.1], [-141.0, 448.1],
		[-144.,446.]]
	w.teleport(route[0][0],route[0][1])
	for j in 14:await physics_frame
	var p=w.street.player
	p.scripted_input=true
	for phase in 2:
		if site.layers.market.visible==(phase==1) or site.layers.story.visible!=(phase==1) or not await traverse(w,p,route,false,"OAKES "+str(phase)):
			for j in p.get_slide_collision_count():
				print("OAKES ",p.get_slide_collision(j).get_collider().get_path())
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		if phase==0:
			route.reverse()
			w.cycle_state()
			w.set_hour(1260)
			for j in 12:await physics_frame
	print("OAKES PASS")
	quit()

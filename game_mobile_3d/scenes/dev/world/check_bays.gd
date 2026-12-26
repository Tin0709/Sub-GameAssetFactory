extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	for row in w.street.plan.yards:
		if row[2].spec[7]!="car":continue
		await tour(w,row[0])
		if failed:
			quit(1)
			return
		if w.street.plan.market.aged:w.cycle_state()
	quit()

var failed=false
func tour(w,key):
	var b=w.street.plan.yards.filter(func(row):return row[0]==key).front()[2]
	var player=w.street.player
	w.set_hour(1260)
	var x=b.width+1.79
	var z=b.depth
	var route=[Vector2(x,z+3.),Vector2(x,z-1.),Vector2(x,z-5.26),Vector2(x+.91,z-5.26),Vector2(x-.95,z-5.26),Vector2(x,z-3.),Vector2(x,z+2.)]
	for phase in 2:
		if phase:w.cycle_state()
		var start=b.to_global(Vector3(route[0].x,0.,route[0].y))
		w.teleport(start.x,start.z)
		for i in 12:await physics_frame
		player.scripted_input=true
		player.requested_run=true
		for v in route:
			var dest=b.to_global(Vector3(v.x,0,v.y))
			var arrived=false
			for step in 205:
				var diff=dest-player.position
				var d=Vector2(diff.x,diff.z)
				if d.length()<.16:
					arrived=true
					break
				player.requested_direction=d.normalized()
				await physics_frame
			if not arrived:
				print(key," BLOCKED ",phase," ",v," from ",b.to_local(player.position))
				failed=true
				return
			player.requested_direction=Vector2.ZERO
			for i in 6:await physics_frame
			if b.cut!=(v.y<z) or b.aged!=(phase==1) or (v.y<z and b.room(b.to_local(player.position)) not in ["Garage","Hiên xe"]):
				print(key," visibility mismatch ",phase," at ",v," cut ",b.cut," room ",b.room(b.to_local(player.position)))
				failed=true
				return
		player.scripted_input=false
		print(key," WALK ",phase," ",route.size()," points")
		route.reverse()

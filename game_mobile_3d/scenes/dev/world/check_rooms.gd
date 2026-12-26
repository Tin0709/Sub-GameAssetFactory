extends SceneTree
## Run real Jade through each private door without passing through another room.
func _initialize():
	run.call_deferred()

func visit(p,b,route):
	for pt in route:
		var dest=b.to_global(Vector3(pt.x,0.,pt.y))
		var prev=INF
		var stuck=0
		for i in 160:
			var v=dest-p.position
			var delta=Vector2(v.x,v.z)
			if delta.length()<.155:break
			if absf(prev-delta.length())<.002:stuck+=1
			else:stuck=0
			if stuck>9 or i==159:
				print("BLOCK ",b.address," ",pt," @ ",b.to_local(p.position))
				p.requested_direction=Vector2.ZERO
				return false
			prev=delta.length()
			p.requested_direction=delta.normalized()
			await physics_frame
		p.requested_direction=Vector2.ZERO
		for i in 3:await physics_frame
	return true

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var p=world.street.player
	var pass_count=0
	var count=0
	for row in world.street.plan.yards:
		var b=row[2]
		if not b.address in preload("homestead.gd").LOTS:continue
		var start=b.to_global(Vector3(b.entrance,0,b.depth+1))
		world.teleport(start.x,start.z)
		for i in 10:await physics_frame
		var hall=Vector2(-.28,.88)
		var back=b.bedroom_door()
		var front=b.flex_door()
		var plan=[Vector2(b.entrance,b.depth-1.),Vector2(-.28,front),Vector2(-2.88,front),
			Vector2(-.28,front),hall,Vector2(-.28,back),Vector2(-2.89,back),
			Vector2(-.28,back),Vector2(-.28,-b.depth+2.28),hall,Vector2(1.01,.74),
			Vector2(1.78,-.04),Vector2(1.94,-b.depth*.39)]
		if b.address in b.DINING_ROOMS:
			# Enter from the central corridor, then return through the serving door.
			plan.resize(10)
			var door=(b.width+1.064)*.5+.21
			plan.append_array([Vector2(.58,.67),Vector2(.59,-.68),Vector2(1.94,-.74),
				Vector2(door,-.62),Vector2(door,.87)])
		p.scripted_input=true
		p.requested_run=true
		count+=1
		if await visit(p,b,plan):pass_count+=1
		p.scripted_input=false
	print("HOME ROUTES ",pass_count," / ",count)
	quit(int(pass_count!=count))

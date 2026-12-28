extends SceneTree
const HallHouse=preload("hall_house.gd")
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
		if b.address=="Ridge-1" and pt.x>2. and pt.y>b.depth:
			if not b.cut or b.room(b.to_local(p.position))!="Góc đàn":
				print("Lost spinet room at ",pt)
				return false
		if b.address=="Oak-2" and pt.x<-2.6 and pt.y>b.depth:
			if not b.cut or b.room(b.to_local(p.position))!="Phòng ngủ":
				print("Lost bedroom cutaway at ",pt)
				return false
	return true

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var p=world.street.player
	var args=OS.get_cmdline_user_args()
	if "--after" in args:world.cycle_state()
	var pass_count=0
	var count=0
	for row in world.street.plan.yards:
		var b=row[2]
		if not b.address in preload("homestead.gd").LOTS:continue
		if "--select" in args and b.address not in args:continue
		if "halls" in args and not b is HallHouse:continue
		var start=b.to_global(Vector3(b.entrance,0,b.depth+1))
		world.teleport(start.x,start.z)
		for i in 10:await physics_frame
		p.scripted_input=true
		p.requested_run=true
		if b.address=="Ridge-4":
			var door=Vector2(b.entrance,5.92)
			var tea=Vector2(-3.01,5.92)
			if not await visit(p,b,[door,tea,Vector2(-2.62,8.),tea,door]):quit(1);return
		if b.address=="Ridge-3":
			var turn=Vector2(-b.width-1.,b.depth+1.21)
			var door=Vector2(b.entrance,turn.y)
			if not await visit(p,b,[door,turn,Vector2(turn.x,.72),turn,door]):quit(1);return
		if b.address=="Laurel-1":
			var from_door=Vector2(b.entrance,b.depth+1.665)
			var screen=Vector2(5.821,from_door.y)
			var seat=Vector2(4.31,from_door.y)
			if not await visit(p,b,[from_door,screen,seat,from_door]):quit(1);return
		if b.address=="Elm-4":
			var door=Vector2(b.entrance,b.depth+1.72)
			if not await visit(p,b,[door,Vector2(-3.09,door.y),door]):quit(1);return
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
		if b.address=="Ridge-1":
			plan.insert(1,Vector2(.09,4.097))
			plan.insert(2,Vector2(3.347,4.146))
			plan.insert(3,Vector2(3.704,5.528))
			plan.insert(4,Vector2(3.347,4.146))
			plan.insert(5,Vector2(.09,4.097))
		if b.address=="Six-1":
			# Approach the new rail from the hall and pass the foot of the bed.
			plan.insert(7,Vector2(-3.37,-1.41))
			plan.insert(8,Vector2(-2.71,-2.59))
			plan.insert(9,Vector2(-2.71,-4.55))
			plan.insert(10,Vector2(-2.71,back))
		if b.address=="Oak-3":
			plan.insert(3,Vector2(-3.58,4.57))
			plan.insert(4,Vector2(-2.88,front))
		if b.address=="Oak-2":
			plan.insert(3,Vector2(-2.897,5.57))
			plan.insert(4,Vector2(-2.88,front))
		if b.address in b.GALLEYS and not b is HallHouse:
			plan.append_array([Vector2(1.91,1.26-b.depth),Vector2(2.14,-b.depth),Vector2(2.14,-b.depth-2.49),Vector2(2.14,-b.depth),Vector2(1.91,1.26-b.depth)])
		if b.spec[10]=="child" and not b is HallHouse:
			var rear=b.address in b.FRONT_BEDS
			var middle=(b.split_z()-b.depth)*.5 if rear else front
			var start_index=plan.find(Vector2(-2.89,back)) + 1 if rear else 3
			plan.insert(start_index,Vector2(-2.89,middle))
			plan.insert(start_index+1,Vector2(-3.45,middle))
			plan.insert(start_index+2,Vector2(-2.89,middle))
			plan.insert(start_index+3,Vector2(-2.89,back if rear else front))
		count+=1
		if b is HallHouse:
			if await stairs(p,b):pass_count+=1
		elif await visit(p,b,plan):pass_count+=1
		p.scripted_input=false
	print("HOME ROUTES ",pass_count," / ",count)
	quit(int(count==0 or pass_count!=count))

func stairs(p,b):
	var landing=Vector2(0,-3.68)
	var front=Vector2(0,3.68)
	if not await visit(p,b,[front,Vector2(-2.31,3.68),front,Vector2(2.01,3.68),front,landing]):return false
	if absf(b.to_local(p.position).y-b.H)>.09 or b.low or b.floor_index!=1:
		print(b.address," ascent failed ",b.to_local(p.position)," ",b.low)
		return false
	if not await visit(p,b,[Vector2(-2.52,-3.68),landing,Vector2(3.17,-3.68),Vector2(1.67,-3.68),
			Vector2(1.67,3.68),Vector2(3.16,3.68),Vector2(-2.48,3.68),Vector2(1.67,3.68),Vector2(1.67,-3.68),landing,front]):return false
	if absf(b.to_local(p.position).y)>.09 or not b.low or b.floor_index!=0:
		print(b.address," descent failed ",b.to_local(p.position)," ",b.low)
		return false
	print("STAIRS ",b.address," ok")
	return true

extends "check_roads.gd"
const Yard=preload("station_yard.gd")
const SCALE_ROUTE=[
	[Vector2(-827.9,-89.),Vector2(-827.9,-172.),Vector2(-804,-172.)],
	[Vector2(-838,-90),Vector2(-838,-147.7),Vector2(-808,-147.7)],
	[Vector2(-831,-121),Vector2(-831,-168)],
	[Vector2(-771.75,21),Vector2(-771.75,-56.),Vector2(-768,-88.),Vector2(-768,-107.)],
	[Vector2(-713,-52),Vector2(-713,-73.)],
	[Vector2(-768,-133.),Vector2(-768,-144.)],
	[Vector2(-690,-98.),Vector2(-686,-98.),Vector2(-686,-109.)]]
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	for phase in 2:
		var plan=world.street.plan
		if plan.market.aged!=(phase==1):world.cycle_state()
		var checks=Yard.GATE.walk_routes()+Yard.COOL.walk_routes()+Yard.EAST.walk_routes()+SCALE_ROUTE
		for points in checks:
			world.teleport(points[0].x,points[0].y)
			for i in 12:await physics_frame
			for p in points:
				if world.valley.ground(p.x,p.y)<1.48 and p.y< -29:
					failed+=1
					print("BLOCKED ground ",p)
			if not "sweeps" in OS.get_cmdline_user_args():await traverse(points)
		for route in [
				[Vector2(-771.75,-31),Vector2(-771.75,-92)],
				[Vector2(-764.25,-92),Vector2(-764.25,-31)],
				[Vector2(-809.5,-98),Vector2(-657,-98)],
				[Vector2(-809.5,-98),Vector2(-809.5,-171),Vector2(-729,-171)],
				[Vector2(-729,-98),Vector2(-729,-173)],
				[Vector2(-729,-132),Vector2(-597,-132)],
				[Vector2(-768,-56),Vector2(-680,-56),Vector2(-680,-98)],
				[Vector2(-838,-84),Vector2(-838,-148)],
				[Vector2(-827.9,-84),Vector2(-827.9,-147.7)]]:
			var start=route[0]
			world.teleport(start.x,start.y)
			for j in 5:await physics_frame
			section("Station truck "+str(start),route,2.73,7.61,3.74,1.5)
		world.teleport(-768.,-108.4)
		for j in 15:await physics_frame
		if absf(world.street.player.position.y-7.5)>.18:
			print("BLOCKED transfer to control ",world.street.player.position)
			failed+=1
		print("MILL plant phase ",phase," ",checks.size()," routes, samples ",count," failures ",failed)
	quit(int(failed>0))

func traverse(points):
	var actor=world.street.player
	actor.scripted_input=true
	actor.requested_run=true
	for goal in points:
		var done=false
		var start=Vector2(actor.position.x,actor.position.z)
		for j in ceili(start.distance_to(goal)*18.)+60:
			var here=Vector2(actor.position.x,actor.position.z)
			if here.distance_to(goal)<.183:
				done=true
				break
			actor.requested_direction=here.direction_to(goal)
			await physics_frame
			var pos=actor.position
			if pos.y<-.1 or pos.y>1.83 or (pos.z< -30 and pos.y<1.4):break
		if not done:
			print("BLOCKED Jade ",start," to ",goal," stopped at ",actor.position)
			failed+=1
			break
	actor.requested_direction=Vector2.ZERO
	actor.scripted_input=false

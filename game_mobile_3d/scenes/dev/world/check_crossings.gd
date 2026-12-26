extends SceneTree
## Replay both approaches using the actual controller, including tile transitions.
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var p=world.street.player
	var failed=0
	for route in [
		["Mill",Vector2(626,25),Vector2(682,25)],
		["County",Vector2(-47,-215),Vector2(-47,-163)],
		["Timber",Vector2(214,-159),Vector2(214,-117)],
		["Ford",Vector2(660,390),Vector2(704,390)]]:
		for sign in [1,-1]:
			var start=route[1 if sign==1 else 2]
			var end=route[2 if sign==1 else 1]
			world.teleport(start.x,start.y)
			for i in 12:await physics_frame
			p.scripted_input=true
			p.requested_run=true
			var low=INF
			var high=-INF
			var miss=INF
			for step in 1000:
				var here=Vector2(p.position.x,p.position.z)
				miss=end.distance_to(here)
				low=minf(low,p.position.y)
				high=maxf(high,p.position.y)
				if miss<.23:break
				p.requested_direction=here.direction_to(end)
				await physics_frame
			p.requested_direction=Vector2.ZERO
			p.scripted_input=false
			var deck=route[0]!="Ford"
			var ok=miss<.23 and low>(-.18 if deck else -4.65) and (deck or low< -3.8)
			print("Crossing ",route[0]," ",sign," ",ok," min/max ",low," ",high," end ",p.position)
			if not ok:failed+=1
	quit(int(failed>0))

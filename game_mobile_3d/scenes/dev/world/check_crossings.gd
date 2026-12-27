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
		var walk="slow" in OS.get_cmdline_user_args()
		if walk and route[0]!="Ford":continue
		for sign in [1,-1]:
			var start=route[1 if sign==1 else 2]
			var end=route[2 if sign==1 else 1]
			world.teleport(start.x,start.y)
			var steps=world.wading.events
			for i in 12:await physics_frame
			p.scripted_input=true
			p.requested_run=not walk
			var low=INF
			var high=-INF
			var miss=INF
			for step in (2200 if walk else 1000):
				if "soles" in OS.get_cmdline_user_args() and step%6==0 and sign==1 and p.position.x>677. and p.position.x<681.:
					print("Gait ",step," ",p.movement_meter.sole_height," cycles ",p.movement_meter.gait_cycles)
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
			if world.wading.valley and world.wading.quality==0:
				var impacts=world.wading.events-steps
				print("Water contacts ",impacts)
				if (deck and impacts>0) or (not deck and (impacts<13 if walk else impacts<5)):ok=false
			if not ok:failed+=1
	if world.wading.valley and "switches" in OS.get_cmdline_user_args():
		var key=InputEventKey.new()
		key.keycode=KEY_U
		key.pressed=true
		world.teleport(682.,390.)
		for i in 40:await process_frame
		for q in [0,1,2]:
			if not world.wading.nearby or world.wading.quality!=q:failed+=1
			for material in [world.valley.mat,world.valley.park]:
				if material.get_shader_parameter("wading")!=(q!=2):failed+=1
			if q:
				for mark in world.wading.ripples:
					if mark.w<1.:failed+=1
			if q==0 and not world.wading.active:failed+=1
			world._unhandled_input(key)
			for i in 4:await process_frame
		world.set_camera(1)
		for i in 4:await process_frame
		if world.wading.quality!=0 or not world.wading.active:failed+=1
		world.set_camera(2)
		for i in 4:await process_frame
		if world.wading.active or world.wading.nearby:failed+=1
		world.set_camera(0)
		for i in 4:await process_frame
		if not world.wading.active:failed+=1
		world.teleport(675.,390.)
		for i in 20:await process_frame
		if world.wading.active:failed+=1
		print("Water switches errors ",failed)
	quit(int(failed>0))

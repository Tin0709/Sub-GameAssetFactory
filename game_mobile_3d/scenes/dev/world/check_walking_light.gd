extends SceneTree
## No electrical restoration, frame-lagged position or lighting in map views.
func _initialize():
	check.call_deferred()

func check():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	for i in 4:await process_frame
	var w=current_scene
	var s=w.street
	var lamp=s.trail_light
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_Y
	var runs=0
	var lamps=s.plan.lamps
	assert(s.plan.streetlamps.size()==19 and lamps.multimesh.instance_count>19)
	var grid=lamps.receivers[0].get_shader_parameter("fixture_grid").get_image()
	for bulb in s.plan.streetlamps:
		var q=(Vector2(bulb.position.x,bulb.position.z)+Vector2(352.,64.))*.25
		var cell=Vector2i(q)
		var c=grid.get_pixel(cell.x,cell.y)
		var offset=(Vector2(c.r8,c.g8)-Vector2.ONE*128.)*.125
		assert((((Vector2(cell)+Vector2.ONE*.5)-q)*4.-offset).length()<.09)
	for aged in [false,true]:
		if aged:w.cycle_state()
		for mode in [0,1,2,3,4,0]:
			w.set_camera(mode)
			for m in [0,390,720,1050,1140,1260,1440]:
				w.set_hour(m)
				await process_frame
				var live=not aged and m in [0,390,1140,1260,1440]
				assert(lamps.visible==live)
				for material in lamps.receivers:assert((material.get_shader_parameter("grid_energy")>0.)==live)
				for bulb in s.plan.streetlamps:assert(bulb.visible==live)
				var on=mode<2 and m in [0,390,1140,1260,1440]
				assert(lamp.visible==on)
				assert((lamp.light_energy>0.)==on and (lamp.bounce>0.)==on)
				assert(s.plan.market.aged==aged)
				for mesh in lamp.skin_masks:
					assert(mesh.layers==(2 if on else lamp.skin_masks[mesh]))
				runs+=1
		for loc in [Vector2(-20.,24.),Vector2(-666.,-9.),Vector2(34.,-35.)]:
			w.teleport(loc.x,loc.y)
			for i in 8:await process_frame
			assert(lamp.visible and (lamp.global_position-s.player.position-Vector3.UP*1.39).length()<.45)
			var env=s.view.environment
			w._unhandled_input(e)
			await process_frame
			assert(not lamp.visible and s.plan.market.ambient.previous_bounce==0.)
			w._unhandled_input(e)
			await process_frame
			assert(lamp.visible and env==s.view.environment and s.plan.market.ambient.previous_bounce>0.)
			assert(not aged or s.practicals.owners.is_empty())
	s.creek_light=false
	w.set_hour(1260)
	assert(not lamp.visible)
	print("WALK LIGHT ",runs," clock/camera states and 6 on/off pairs")
	quit()

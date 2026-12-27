extends SceneTree
## Matched ArchitectureLab review, independent of World streaming.
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	for i in 5:await process_frame
	var bench=current_scene.workbench
	var light=current_scene.lighting
	var original=Vector2(light.sun.shadow_blur,light.sun.shadow_opacity)
	for id in ["alder","house8","house9","finch"]:
		bench.navigate(id)
		var s=current_scene.street
		bench.nav.orient("eyes")
		for m in [390,720,1050,1170,1260]:
			light.set_minutes(m)
			s.lighting()
			for i in 6:await process_frame
			var env=s.view.environment
			assert(env.tonemap_exposure>0)
			if s.street_finish and s.street_finish.look.active:
				var pass_fx=s.street_finish.look
				assert(pass_fx.wide and not env.glow_enabled and pass_fx._exposure_effect.failure().is_empty())
				assert(s.view.compositor==pass_fx._exposure_compositor and pass_fx._exposure_effect.enabled)
			else:assert(env.glow_enabled)
			if DisplayServer.get_name()!="headless":
				preload("review_color.gd").capture(root).save_jpg(OS.get_cmdline_user_args()[0]+"/"+id+"-%04d.jpg"%m,.93)
	bench.navigate("cp12:Oak-PO")
	var street=current_scene.street
	light.set_minutes(1260)
	street.set_lens(3)
	street.next_stop(1)
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_Y
	for enabled in [false,true,false]:
		if street.trail_light.enabled!=enabled:current_scene._unhandled_input(key)
		for i in 12:await process_frame
		assert(street.trail_light.visible==enabled)
		assert(street.trail_light.bounce>0. if enabled else street.trail_light.bounce==0.)
		if DisplayServer.get_name()!="headless":
			preload("review_color.gd").capture(root).save_jpg(OS.get_cmdline_user_args()[0]+"/post-light-"+str(enabled)+".jpg",.94)
	bench.navigate("layout0")
	await process_frame
	assert(original==Vector2(light.sun.shadow_blur,light.sun.shadow_opacity))
	print("CP12 street light 20 views OK ",light.active)
	quit()

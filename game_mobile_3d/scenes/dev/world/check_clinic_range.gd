extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var district=w.street.plan
	if not district.clinic:
		print("SKIP clinic needs the original GLB")
		quit()
		return
	var proxy=district.clinic_range
	assert(proxy and proxy.mesh.get_surface_count()>0)
	var pieces=proxy.source.find_children("*","MeshInstance3D",true,false)
	var physics=proxy.source.find_children("*","CollisionShape3D",true,false)
	var original=physics.size()
	var visible=0
	for mesh in pieces:
		if mesh.visible:visible+=1
	assert(visible>0 and original>0)
	for m in proxy.mesh.get_surface_count():
		assert(proxy.mesh.surface_get_material(m)!=null)
	w.manual=true
	var eye=proxy.anchor
	for aged in [false,true]:
		if aged:w.cycle_state()
		for sample in [[28.,false],[89.,false],[102.,true],[251.,true],[590.,true],[91.,true],[79.,false]]:
			var at=eye+Vector3.UP*sample[0]
			district.update_houses(at,at,false)
			assert(proxy.visible==sample[1] and proxy.visible!=proxy.source.visible)
		district.update_houses(eye,eye+Vector3.UP*144.,true)
		assert(not proxy.visible and not district.clinic.roof.visible)
		district.update_houses(eye,eye,false)
		assert(district.clinic.roof.visible and proxy.source.visible)
		w.teleport(-150,2)
		assert(proxy.source.visible and not proxy.visible)
		assert(physics.all(func(c):return is_instance_valid(c) and not c.disabled))
		w.manual=false
		w.set_hour(1260)
		assert(district.clinic.get_node("RoomLighting").visible!=aged)
		assert(not district.clinic_lights.is_empty())
		for m in district.clinic_lights:assert((m.emission_energy_multiplier==0.)==aged)
		assert(district.clinic_footprint.is_equal_approx(Rect2(-22.,-36.,44.,36.)))
		var jade=w.street.player
		jade.scripted_input=true
		for target in [-5.,-11.,-16.,-11.,-5.,2.]:
			for i in 195:
				var delta=Vector2(-150.-jade.position.x,target-jade.position.z)
				if delta.length()<.16:break
				# Losing window focus releases held controls. Replay both
				# inputs together, keeping the same route and frame budget.
				jade.requested_run=true
				jade.requested_direction=delta.normalized()
				await physics_frame
			jade.requested_direction=Vector2.ZERO
			for i in 8:await physics_frame
			if proxy.masks:
				assert(proxy.tracking==(target> -7.))
				for mat in proxy.masks.values():assert(mat.get_shader_parameter("tracking")==proxy.tracking)
				for mat in proxy.lights.values():assert((mat.get_shader_parameter("lamp").length_squared()==0.)==aged)
			print(target," ",jade.position)
			if DisplayServer.get_name()!="headless":
				var tag="after" if aged else "before"
				root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0]+"/"+tag+str(int(target))+".jpg",.93)
			if absf(jade.position.z-target)>.45 or proxy.visible or district.clinic.roof.visible!=(target> -7.):
				printerr("Clinic traversal blocked or cutaway out of sync at ",target)
				quit(1)
				return
		jade.scripted_input=false
		w.manual=true
	w.cycle_state()
	assert(district.clinic.get_node("RoomLighting").visible)
	for m in district.clinic_lights:assert(m.emission_energy_multiplier==district.clinic_lights[m])
	print("PASS Clinic ",visible," source nodes, ",original," shapes, ",proxy.mesh.get_surface_count()," exterior surfaces")
	quit()

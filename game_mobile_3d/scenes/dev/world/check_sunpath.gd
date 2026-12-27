extends SceneTree
func _initialize():
	run.call_deferred()

func shot(tag):
	for i in 7:await process_frame
	if DisplayServer.get_name()!="headless":
		preload("review_color.gd").capture(root).save_jpg(OS.get_cmdline_user_args()[0]+"/"+tag+".jpg",.95)

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	w.set_camera(1)
	w.set_hour(390)
	await shot("base")
	var east=Vector3.ZERO
	var gameplay=w.look and w.look.active
	var wide_east=Vector3.ZERO
	var key=InputEventKey.new()
	key.keycode=KEY_G
	key.pressed=true
	for m in [390,480,720,930,1050,1140,1260,0,1440]:
		w.set_hour(m)
		var old=w.lighting.sun.global_basis.z
		var color=w.lighting.sun.light_color
		var power=w.lighting.sun.light_energy
		w._unhandled_input(key)
		assert(w.lighting.east_west)
		var axis=w.lighting.sun.global_basis.z
		assert(is_equal_approx(axis.y,old.y))
		assert(axis.x>0. if m in [390,480] else axis.x<0. if m in [930,1050,1140,1260] else absf(axis.x)<.001)
		assert(w.lighting.sun.light_color==color and is_equal_approx(w.lighting.sun.light_energy,power))
		assert(w.camera.environment.sky.sky_material.get_shader_parameter("sun_axis").is_equal_approx(axis))
		if m==390:
			east=axis
			await shot("east")
		if m==1050:await shot("west")
		assert(w.hud.get_parent().get_global_rect().end.x<=root.get_visible_rect().size.x+1.)
		w.hour_label.pressed.emit()
		assert(not w.lighting.east_west and w.lighting.sun.global_basis.z.is_equal_approx(old))
	# F5 has its own captured elevation. Verify the shared heading, and
	# verify the full legacy axis against the untouched Architecture Lab.
	wide_east=east
	if gameplay:
		w.set_hour(390)
		assert(is_equal_approx(w.look.row.light[0][0].z.y,east.y))
		w.air_choice(2)
		w.sunpath()
		east=w.lighting.sun.global_basis.z
		assert(Vector2(east.x,east.z).normalized().is_equal_approx(Vector2(wide_east.x,wide_east.z).normalized()))
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	for i in 5:await process_frame
	var lab=current_scene
	var b=lab.workbench
	b.nav.go("cp12:Maple-H")
	for i in 5:await process_frame
	b.open_section("light")
	lab.panel.scrub(390.)
	await shot("lab")
	b.action("sunpath")
	assert(lab.lighting.east_west and east.is_equal_approx(lab.lighting.sun.global_basis.z))
	await shot("lab-east")
	b.close()
	var saved=b.nav.snapshot()
	lab.command("back")
	assert(not lab.lighting.east_west)
	assert(b.nav.restore(saved))
	assert(lab.lighting.east_west)
	saved.settings.erase("east_west")
	assert(b.nav.restore(saved))
	assert(not lab.lighting.east_west)
	b.action("sunpath")
	if not lab.street.plan.market.aged:lab.street.command("age")
	b.open_world("Maple-H")
	await scene_changed
	w=current_scene
	assert(w.lighting.east_west and w.lighting.minutes==390 and w.street.plan.market.aged)
	assert(not has_meta("cp12_clock"))
	await shot("arrive")
	if gameplay:
		assert(w.look.active and w.lighting.sun.global_basis.z.is_equal_approx(wide_east))
	print("SUNPATH 9 energy and elevation pairs, same Lab and World axis, restore OK")
	quit()

extends SceneTree
var faults=0
## --headless --audio-driver Dummy --script res://scenes/dev/world/cp14/menu_check.gd
## With a renderer, set CREEK_MENU_SHOTS to an existing local preview folder.

func _initialize():go.call_deferred()

func frames(n):
	for i in n:await process_frame

func snap(label):
	await frames(6)
	var output=OS.get_environment("CREEK_MENU_SHOTS")
	if output.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var v=current_scene.camera.get_viewport()
	var im=preload("res://scenes/dev/world/review_color.gd").display(v.get_texture().get_image(),v.use_hdr_2d)
	check(im.save_png(output.path_join(label+".png"))==OK,label)
	print("SHOT ",label)


func check(ok,msg):
	if not ok:
		faults+=1
		printerr("FAIL ",msg)
	else:print("OK ",msg)

func click(control):
	await frames(2)
	var p=control.get_global_rect().get_center() if control is Control else control
	var motion=InputEventMouseMotion.new()
	motion.position=p
	root.push_input(motion,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=p
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
		await process_frame
	await frames(2)

func tap(code,letter=0):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=down
		e.unicode=letter
		root.push_input(e,true)
		await process_frame

func go():
	set_meta("cp14",true)
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	await frames(35)
	var m=w.dock
	await snap("Dock")
	print("speed ",w.speed_slider.value, " ",w.speed_value.text)
	check(is_equal_approx(w.street.player.walk_speed,w.jade_base_speed.x*1.25),"Jade speed default")
	check(m.bar.get_global_rect().end.x<=root.get_visible_rect().size.x,"bar in bounds")
	await click(m.places_button)
	check(m.typing() and m.matches.size()==w.dropdown.item_count,"Open list")
	check(m.panels[0].get_global_rect().end.y<root.get_visible_rect().size.y,"list in bounds")
	m.filter_places("bo suoi")
	check(m.matches.size()==1,"fold Vietnamese")
	m.filter_places("")
	await click(m.groups[1])
	check(m.matches.size()==46,"All 46 homes")
	await snap("Directory")
	await click(m.groups[2])
	check(m.matches.size()==46,"Other buildings")
	await click(m.groups[0])
	await click(m.find_box)
	await tap(KEY_B,98)
	await tap(KEY_O,111)
	await tap(KEY_W,119)
	check(m.matches.size()==1 and not w.street.player.is_physics_processing(),"Typing 'bow'")
	await tap(KEY_ENTER)
	check(w.dropdown.text.contains("Bowen") and w.street.player.is_physics_processing(),"Enter Bowen and resume")
	await frames(20)
	await click(m.time_button)
	await snap("Scene")
	var t=w.lighting.minutes
	await click(m.options[KEY_T])
	check(w.lighting.minutes==(t+90)%1440,"time step")
	w.set_hour(t)
	var aged=w.street.plan.market.aged
	await click(w.outbreak_button)
	check(aged!=w.street.plan.market.aged,"outbreak")
	await click(w.outbreak_button)
	var solar=w.lighting.east_west
	await click(w.hour_label)
	check(solar!=w.lighting.east_west,"sunlight")
	await click(w.hour_label)
	await click(m.tabs[1])
	await snap("Explore")
	await click(w.speed_slider.get_global_rect().end-Vector2(3,15))
	check(w.speed_slider.value>1.35,"scrub")
	w.speed_slider.value=1.25
	await click(m.tabs[2])
	await snap("Help")
	await tap(KEY_ESCAPE)
	check(not m.panels[1].visible,"close")
	await click(m.options[KEY_C])
	check(w.street.fixed_jade,"MD2")
	await click(m.options[KEY_F])
	check(w.lens_id==2,"fly")
	await click(m.places_button)
	await tap(KEY_M,109)
	check(w.lens_id==2,"type m in flight")
	await tap(KEY_ESCAPE)
	check(w.lens_id==2 and not m.typing(),"Esc flight")
	await click(m.options[KEY_M])
	check(w.lens_id==4,"atlas")
	await snap("Atlas")
	await click(m.places_button)
	await click(root.get_visible_rect().size*Vector2(0.85,0.53))
	check(w.lens_id==4 and not m.panels[0].visible,"dismiss without teleport")
	await tap(KEY_M)
	check(w.lens_id==2,"return to fly")
	await tap(KEY_F)
	await tap(KEY_P)
	await frames(20)
	check(w.readout.visible,"stats")
	await tap(KEY_H)
	check(not m.is_visible_in_tree(),"hide")
	await tap(KEY_H)
	check(m.is_visible_in_tree(),"show")
	await tap(KEY_P)
	await click(m.places_button)
	m.find_box.clear()
	m.select_group(1)
	await frames(5)
	var first=m.results.get_child(m.matches[0])
	var lot=first.get_child(1).text
	await click(first.get_child(2))
	await frames(18)
	check(current_scene and current_scene.scene_file_path.ends_with("ArchitectureLab.tscn") and current_scene.has_node("Bowen" if lot=="Oak-1" else lot),"Open yard")
	print("DONE ",faults)
	unload_current_scene()
	await frames(3)
	quit(1 if faults else 0)

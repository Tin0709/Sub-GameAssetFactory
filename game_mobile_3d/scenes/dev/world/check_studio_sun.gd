extends SceneTree
## Actual review camera and shader copies. Only use isolated test feedback.
const HOURS=[390,480,720,930,1050,1140,1260,0]
func choose(h):
	var match_button:Button
	for candidate in panel.rows.find_children("*","Button",true,false):
		if candidate.text==panel.time_label(h):
			match_button=candidate
			break
	assert(match_button and not match_button.disabled)
	assert(match_button.size.x>=match_button.get_minimum_size().x)
	match_button.pressed.emit()

var path
var panel
var light
var shots=0
func _initialize():
	run.call_deferred()

func shot(tag):
	for i in 5:await RenderingServer.frame_post_draw
	var texture=root.get_texture().get_image()
	assert(texture.save_jpg(path.path_join(tag+".jpg"),.945)==OK)
	shots+=1

func run():
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.size()<3:
		quit(2)
		return
	path=args[0]
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	for i in 5:await process_frame
	var bench=current_scene.workbench
	light=current_scene.lighting
	bench.nav.directory="user://cp12_isolated_test/studio_sun"
	bench.toggle("stage")
	bench.browse_homes()
	var place="cp12:"+args[1]
	bench.navigate(place)
	for i in 4:await process_frame
	var original=light.minutes
	var original_sun=light.sun.visible
	bench.inspect_furniture()
	for i in 4:await process_frame
	panel=bench.inspector
	var key=args[2]
	var choices=panel.catalog.items.keys().filter(func(id):return id.begins_with(place+"/creek."+key+"/"))
	assert(not choices.is_empty())
	panel.pick(choices[0])
	var two=place in ["cp12:Oak-4","cp12:Ridge-7","cp12:Six-4"]
	assert(panel.catalog.has_upper(place)==two)
	if two:
		var n=0
		for r in panel.catalog.items.values():
			if r.place!=place:continue
			for span in r.bins.values():
				if span[3]=="decor_up":
					assert(r.floor==2)
					n+=1
				elif span[3]=="decor":assert(r.floor==1)
		assert(n>0)
		if key=="bed":assert(panel.r.floor==2 and not panel.s.inspect_lower)
	if not panel.view.solo:panel.switch_mode(true)
	panel.set_tab(1)
	panel.style(0)
	panel.pose("Góc ¾")
	await shot(key+"-neutral")
	var view=panel.view
	var anchor=view.cam.global_transform
	var first=view.cam.h_offset
	assert(view.cam.environment==view.neutral and view.lighting.visible and not light.sun.visible)
	panel.style(1)
	for i in 3:await process_frame
	for h in HOURS:
		choose(h)
		await shot(key+"-solo-%04d"%h)
		assert(view.cam.current and light.minutes==h and view.cam.environment==panel.s.view.environment)
		assert(light.sun.visible==original_sun and not view.lighting.visible)
		assert(view.cam.global_transform.is_equal_approx(anchor) and is_equal_approx(view.cam.h_offset,first))
		assert(panel.r.uid==choices[0])
	panel.style(0)
	await shot(key+"-neutral-return")
	assert(view.cam.environment==view.neutral and view.lighting.visible and not light.sun.visible)
	panel.switch_mode(false)
	panel.set_tab(1)
	panel.reset()
	panel.toggle_flag("tint_selection")
	for i in 3:await process_frame
	for h in HOURS:
		choose(h)
		assert(view.overlay.get_child_count()==0)
		await shot(key+"-room-%04d"%h)
		assert(not view.solo and panel.s.view.current and light.minutes==h)
	if two:
		for level in [1,2]:
			panel.floor_to(level)
			for i in 34:await RenderingServer.frame_post_draw
			await shot(key+"-storey"+str(level))
			assert(panel.r.floor==level and panel.s.inspect_lower==(level==1))
			assert(panel.r.b.low==(level==1))
	panel.leave()
	for i in 5:await process_frame
	assert(bench.nav.current()==place and original==light.minutes and original_sun==light.sun.visible)
	print("SUN STUDIO ",key," ",shots," views and clock restored")
	quit()

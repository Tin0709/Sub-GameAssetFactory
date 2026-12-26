extends SceneTree
## Run from the project with --script and an optional absolute capture directory after --.
const Home=preload("homestead.gd")
var output=""
func _initialize():
	if OS.get_cmdline_user_args().size():output=OS.get_cmdline_user_args()[0]
	check.call_deferred()

func frames(count):
	for i in count:await process_frame

func shot(tag):
	if output=="" or DisplayServer.get_name()=="headless":return
	await frames(4)
	root.get_texture().get_image().save_jpg(output+"/"+tag+".jpg",.94)

func check():
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	await frames(4)
	var bench=current_scene.workbench
	var route=bench.nav
	bench.toggle("stage")
	bench.browse_homes()
	await shot("homes")
	assert(bench.first_match.begins_with("cp12:"))
	var tested=0
	for key in Home.LOTS:
		var id="cp12:"+key
		bench.navigate(id)
		var street=current_scene.street
		await frames(2)
		assert(route.current()==id and street.home().address==key)
		assert(route.snapshot().destination==id)
		if tested in [0,5,12,22,28,31,40]:await shot(key+"-lab")
		route.orient("eyes")
		for i in street.home().stops.size()+1:
			street.next_stop()
			assert(street.point==i%street.home().stops.size())
		street.command("age")
		assert(street.home().aged==street.plan.market.aged)
		route.orient("orbit")
		tested+=1
	bench.navigate("house0")
	await frames(3)
	assert(route.current()=="house0" and not current_scene.street.plan.review_pad)
	print("CP12 LAB OK ",tested)
	quit()

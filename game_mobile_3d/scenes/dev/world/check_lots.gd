extends SceneTree
const HallHouse=preload("hall_house.gd")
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
	route.directory="user://cp12_isolated_test/lot_inspector"
	var instances={}
	var total=0
	bench.toggle("stage")
	bench.browse_homes()
	await shot("homes")
	assert(bench.first_match.begins_with("cp12:"))
	var tested=0
	for key in Home.LOTS.keys()+Home.CIVIC.keys():
		var id="cp12:"+key
		bench.navigate(id)
		var street=current_scene.street
		await frames(2)
		assert(route.current()==id and street.home().address==key)
		assert(route.snapshot().destination==id)
		if key in ["Six-1","Ridge-0","Elm-3","Mill-1"] or tested in [0,5,12,22,28,31,40] or key in Home.CIVIC:await shot(key+"-lab")
		for item in street.home().furniture_rows:
			if not preload("../architecture/furniture_catalog.gd").CATEGORIES.has(item.category):
				printerr("Missing Inspector category ",id," ",item.id," ",item.category)
				quit(1)
				return
			var uid=id+"/"+item.id+"/"+item.slot
			if instances.has(uid):
				printerr("Duplicate key ",uid)
				quit(1)
				return
			instances[uid]=true
		if key=="Ridge-5":
			for part in ["creek.price_counterquilt/rail","creek.price_hems/trade"]:
				assert(instances.has(id+"/"+part))
		if key in ["Ridge-5","Mill-0","Elm-8","Laurel-1","Six-1","Ridge-0","Elm-3","Mill-1"] or tested in [0,5,28,31,40] or key in Home.CIVIC or street.home() is HallHouse:
			bench.inspect_furniture()
			await frames(3)
			var inspector=bench.inspector
			assert(inspector.r.place==id and inspector.r.uid.begins_with(id+"/"))
			assert(inspector.catalog.buildings[id]==street.home())
			for item in street.home().furniture_rows:
				assert(inspector.catalog.items.has(id+"/"+item.id+"/"+item.slot))
			for item in inspector.catalog.items.values():
				if item.place==id:
					assert(item.uid in instances)
					total+=1
			await shot(key+"-inspector")
			inspector.leave()
			await frames(3)
			assert(route.current()==id)
		route.orient("eyes")
		for i in street.home().stops.size()+1:
			street.next_stop()
			assert(street.point==i%street.home().stops.size())
		street.command("age")
		assert(street.home().aged==street.plan.market.aged)
		var b=street.home()
		for state in [true,false,b.aged]:
			b.condition(state)
			for layer_name in ["wear","greenery","story"]:assert(b.layers[layer_name].visible==state)
			for part in b.storm_shapes:assert(part.disabled!=state)
		if not b.storm_shapes.is_empty():
			var visible=b.layers.story.visible
			b.layers.story.visible=not visible
			for part in b.storm_shapes:assert(part.disabled==visible)
			b.layers.story.visible=visible
		route.orient("orbit")
		tested+=1
	bench.navigate("house0")
	await frames(3)
	assert(route.current()=="house0" and not current_scene.street.plan.review_pad)
	print("CP12 LAB OK ",tested," placements ",instances.size()," sampled ",total)
	quit()

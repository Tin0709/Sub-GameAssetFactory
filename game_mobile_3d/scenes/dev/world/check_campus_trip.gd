extends SceneTree
## Real Lab → county transfers. Exercise the same buttons, destination
## metadata, streaming, and minimap as a play session. Never save user views.
var faults=0
var archive={}
func _initialize():
	run.call_deferred()

func expect(test,where):
	if test:return
	faults+=1
	print("BLOCKED ",where)

func settle(n=24):
	for i in n:await physics_frame

func capture(tag):
	if DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false)
	var path=OS.get_cmdline_user_args()[0].path_join(tag+".jpg")
	expect(preload("review_color.gd").capture(root).save_jpg(path,.93)==OK,tag)

func run():
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	await settle(5)
	var bench=current_scene.workbench
	bench.sticky=false
	bench.nav.directory="user://cp13_isolated_test/lot_inspector"
	bench.toggle("stage")
	bench.browse_valley()
	bench.visit_station("SV-T",6)
	await settle()
	var hall=current_scene.street.home()
	expect(hall.address=="SV-T" and absf(hall.to_local(current_scene.street.player.position).y-6.)<.09,"Lab mezzanine")
	bench.open_world("SV-C")
	await scene_changed
	await settle(36)
	var w=current_scene
	var p=w.street.plan
	var jade=w.street.player
	expect(w.dropdown.text.begins_with("SV-C"),"Lab control room transfer")
	var sites={}
	for row in p.yards:
		if row[0].begins_with("SV-") or row[0]=="Mill-M":sites[row[0]]=row[2]
	expect(sites.size()==5 and not p.clinic,"One clinic, four station buildings")
	if sites.size()!=5:
		quit(1)
		return
	for aged in [false,true,false]:
		if p.market.aged!=aged:w.cycle_state()
		w.set_hour(1260 if aged else 930)
		for id in ["SV-C","SV-Y","SV-W","SV-A","SV-B","SV-T","Mill-M"]:
			var slot=w.PLACES.keys().find_custom(func(key):return key.begins_with(id+" · "))
			if slot<0:
				expect(false,id+" missing")
				continue
			if id!="SV-C" or not archive.is_empty():w.dropdown.item_selected.emit(slot)
			await settle()
			var pt=w.PLACES.values()[slot]
			expect(w.dropdown.selected==slot and jade.is_on_floor() and Vector2(jade.position.x,jade.position.z).distance_to(Vector2(pt[0],pt[1]))<.39,id+" landing "+str(jade.position))
			if id=="SV-C":
				var t=sites["SV-T"]
				var local=t.to_local(jade.position)
				expect(absf(local.y-6.)<.06 and t.cut and not t.low,"SV-C deck "+str(local))
				expect(w.minimap.vicinity.text.contains("điều khiển"),w.minimap.vicinity.text)
				expect(t.layers.story_shift.visible==aged,"watch shift")
				var pane=t.glass_mat.get_shader_parameter("industrial_floor")
				expect(pane is Vector2 and pane.is_equal_approx(Vector2(t.global_position.y+6.,1.)),"deck glass")
				for mat in [t.mat,t.upper]:
					expect(is_equal_approx(float(mat.get_shader_parameter("walk_height")),6.),"deck height")
					expect(Projection(mat.get_shader_parameter("to_store")).w.y< -1.4,"deck frame")
			if not archive.has(id):capture(id)
			if id=="SV-C":archive[id]=0
			if id in sites:
				var b=sites[id]
				var count=b.furniture_rows.size()
				expect(b.active and b.fitted and b.aged==aged and b.solid.can_process(),id+" live")
				expect(count>0 and archive.get(id,count)==count,id+" catalog")
				archive[id]=count
			if id=="Mill-M":
				var clinic=sites[id]
				expect(not sites["SV-T"].active and not sites["SV-T"].solid.can_process(),"hall stream out")
				for local in [Vector2(.18,12.9),Vector2(14.6,1.2),Vector2(24.,5.25),Vector2(0.,-16.5)]:
					var at=clinic.to_global(Vector3(local.x,0,local.y))
					w.teleport(at.x,at.z)
					await settle()
					expect(jade.is_on_floor() and clinic.cut and clinic.active and at.distance_to(jade.position)<.51,"clinic cover "+str(local)+" "+str(jade.position))
					expect(clinic.layers.before_shift.visible!=aged and clinic.layers.after_shift.visible==aged,"clinic shift")
				w.teleport(157,14)
				await settle()
				expect(not clinic.active and not clinic.solid.can_process() and not clinic.layers.decor.visible,"clinic stream out")
			elif id=="SV-Y":archive[id]=0
		print("MILL TRANSFER ",aged," catalog ",archive," failures ",faults)
	quit(int(faults>0))

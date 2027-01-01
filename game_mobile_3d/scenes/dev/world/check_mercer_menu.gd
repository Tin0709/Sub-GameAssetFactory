extends "check_campus_trip.gd"
## Native entry through the Lab toolbar. Do not persist a player's saved view.
func run():
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	await settle(10)
	var bench=current_scene.workbench
	bench.sticky=false
	bench.nav.directory="user://cp13_isolated_test/lot_inspector"
	var entry:Button
	for b in bench.find_children("*","Button",true,false):
		if b.text=="World · 3 km² · CP13+" and b.is_visible_in_tree():entry=b
	if not entry or not entry.tooltip_text.contains("CP13+"):
		print("BLOCKED missing CP13+ button")
		quit(1)
		return
	expect(root.get_visible_rect().encloses(entry.get_global_rect()),"button clipped")
	capture("lab")
	entry.pressed.emit()
	await scene_changed
	await settle(36)
	var w=current_scene
	expect(w.mode=="World" and w.valley.bolt_ridge,"full world")
	var jade=w.street.player
	var menu=w.lens_menu
	capture("world")
	var seen=0
	for i in menu.item_count:
		if not menu.get_item_text(i).contains("Mercer · "):continue
		var spot=w.VIEWS[i-6]
		var loc=spot[2]
		var previous=jade.position
		var state=w.street.plan.market.aged
		menu.select(i)
		menu.item_selected.emit(i)
		await settle(36)
		expect(w.lighting.minutes==spot[1] and state==w.street.plan.market.aged,"time and outbreak")
		if loc.size()==3:
			expect(w.lens_id==0 and jade.is_on_floor() and Vector2(jade.position.x,jade.position.z).distance_to(Vector2(loc[0],loc[1]))<.2,"footing")
		else:
			expect(w.lens_id==2 and w.fly.distance_to(Vector3(loc[0],loc[1],loc[2]))<.1 and previous.distance_to(jade.position)<.1,"flight")
		print("MERCER ",spot[0]," ",jade.position," ",w.lighting.minutes)
		capture("route"+str(seen))
		seen+=1
		if seen==1:w.cycle_state()
	expect(seen==3,"three bookmarks")
	menu.item_selected.emit(0)
	await settle()
	expect(w.lens_id==0 and jade.is_on_floor(),"return to Jade")
	print("MERCER faults ",faults)
	quit(1 if faults else 0)

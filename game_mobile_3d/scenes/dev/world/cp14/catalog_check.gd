extends SceneTree
## --headless --audio-driver Dummy --fixed-fps 30 --script res://scenes/dev/world/cp14/catalog_check.gd
## Never use live reviews. Validate the actual rendered objects in Studio.
## Add -- --audit-uids to verify each individual slot against its original Lab kit.
const Bridge=preload("catalog.gd")
var directory:String
var errors:=0
func _initialize():go.call_deferred()
func frames(n):
	for _i in n:await process_frame

func verify(ok,label):
	if not ok:
		errors+=1
		printerr("FAIL ",label)
	return ok

# Optional CP14 coverage. Select the actual installed objects through the
# district picker and check their meshes in Studio, using isolated feedback.
const LAUREL_ITEMS={
	"Laurel-0":"creek.lending_case/library",
	"Laurel-1":"creek.console_radio/receiver",
	"Laurel-2":"creek.dye_horse/swatch",
	"Laurel-3":"creek.seed_press/packets",
	"Laurel-4":"creek.changing_bench/boots",
}

const ELM_ITEMS={
	"Elm-0":"creek.art_bins/picnic",
	"Elm-1":"creek.dress_form/linen",
	"Elm-2":"creek.toolbox/saws",
	"Elm-3":"creek.pool_basket/swim",
	"Elm-4":"creek.canning/preserves",
	"Elm-5":"creek.rail_table/branch",
	"Elm-6":"creek.seed_frame/cuttings",
	"Elm-7":"creek.fabric_shop/cutting",
	"Elm-8":"creek.fair_chest/parade",
	"Elm-9":"creek.dog_cot/sleep",
}

const PARK_ITEMS={
	"Park-1":"creek.sand_bench/shore",
	"Park-2":"creek.flower_wrap/stall",
	"Park-3":"creek.quilt_ladder/patterns",
	"Park-4":"creek.grill_cart/smoker",
	"Six-1":"creek.ticket_case/station",
	"Six-2":"creek.chalk_desk/scores",
	"Six-3":"creek.plant_press/herbarium",
	"Six-4":"creek.weather_desk/records",
}

const RIDGE_ITEMS={
	"Ridge-0":"creek.sample_rack/grain",
	"Ridge-1":"creek.music_case/strings",
	"Ridge-2":"creek.fruit_scale/orchard",
	"Ridge-3":"creek.yarn_reel/warp",
	"Ridge-4":"creek.honey_counter/comb",
	"Ridge-5":"creek.glass_case/coldframe",
	"Ridge-6":"creek.field_pack/trail",
	"Ridge-7":"creek.fort_chest/blocks",
}

const HEIR_ITEMS={
	"SF-01":"creek.model_sloop/pond",
	"SF-02":"creek.linen_bin/fold",
	"SF-03":"creek.cine_reels/cine",
	"SF-10":"creek.pie_board/bake",
}

func go():
	directory="user://cp14_catalog_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(directory)!=OK:
		quit(2)
		return
	set_meta("cp14",true)
	change_scene_to_file(Bridge.WORLD)
	await scene_changed
	await frames(8)
	current_scene.set_meta("review_dir",directory)
	var entries={}
	for r in current_scene.valley.layout.buildings:
		var k=Bridge.destination(r.id)
		verify(not entries.has(k),"Duplicate "+k)
		entries[k]=r.id
		var e=current_scene.street.plan.settlement.entry(r.id)
		current_scene.street.player.position=e
		verify(Bridge.nearest(current_scene)==r.id,"Nearest "+r.id)
	verify(entries.size()==92,"Count")
	print("CHECK CP14 addresses ",entries.size())
	var trips=["Oak-1","SF-06","SV-T","SF-15","SF-14","SF-12"]
	if "--laurel" in OS.get_cmdline_user_args():trips.append_array(LAUREL_ITEMS.keys())
	if "--elm" in OS.get_cmdline_user_args():trips.append_array(ELM_ITEMS.keys())
	if "--park" in OS.get_cmdline_user_args():trips.append_array(PARK_ITEMS.keys())
	if "--ridge" in OS.get_cmdline_user_args():trips.append_array(RIDGE_ITEMS.keys())
	if "--heritage" in OS.get_cmdline_user_args():trips.append_array(HEIR_ITEMS.keys())
	for id in trips:
		if not await trip(id,entries):break
	if errors==0 and "--audit-uids" in OS.get_cmdline_user_args():await audit_uids(entries)
	if errors==0:
		for file in ["furniture/reviews.json","furniture","last.json"]:
			var known=directory.path_join(file)
			if FileAccess.file_exists(known) or DirAccess.dir_exists_absolute(known):
				verify(DirAccess.remove_absolute(known)==OK,"Clean "+file)
		verify(DirAccess.remove_absolute(directory)==OK,"Remove isolated folder")
	if errors>0:printerr("FAIL TEST folder ",directory)
	print("CHECK errors ",errors)
	quit(1 if errors else 0)

func trip(id,entries):
	var w=current_scene
	if not verify(w and w.scene_file_path==Bridge.WORLD and w.compact,"World"):return false
	var e=w.street.plan.settlement.entry(id)
	w.teleport(e.x,e.z)
	w.speed_slider.value=1.25
	w.set_fixed_jade(id in ["SF-06","SF-14"])
	var fixed=w.street.fixed_jade
	w.set_hour(1173)
	w.cycle_state()
	await frames(9)
	var pos=w.street.player.position
	if id=="SF-14":
		w.set_camera(2)
		w.fly=pos+Vector3(1.2,15.47,1.4)
		w.street.orbit=.742
		w.street.pitch=.48
		w.street.zoom=.869
		w.sunpath()
	var lens=w.lens_id
	var aim=Vector3(w.street.orbit,w.street.pitch,w.street.zoom)
	var fly=w.fly
	var east=w.lighting.east_west
	var aged=w.street.plan.market.aged
	var b=w.hud.get_node_or_null("CP14Furniture")
	if not verify(b and w.get_meta("review_dir","")==directory,"Button and sandbox"):return false
	b.pressed.emit()
	await scene_changed
	await frames(5)
	var ui=current_scene.workbench
	if not verify(ui and ui.inspector and ui.nav.directory==directory,"Lab and sandbox"):return false
	verify(current_scene.lighting.minutes==1173 and current_scene.lighting.east_west==east,"Lab clock "+id)
	var panel=ui.inspector
	if id=="SF-12":verify("house11/creek.railrun/mill_east" in panel.catalog.items,"County fence")
	if id=="Oak-1":
		for yard_uid in ["picnic_set/yard","potting_bench/nursery","tomato_bed/kitchen"]:
			verify("cp12:Oak-1/creek."+yard_uid in panel.catalog.items,"Bowen "+yard_uid)
	var key=Bridge.destination(id)
	for k in entries:verify(ui.nav.entries().has(k),"Route "+k)
	verify(panel.catalog.directory==directory.path_join("furniture"),"Isolated history")
	verify(panel.r.place==key and panel.r.uid.begins_with(key+"/"),"UID "+id)
	verify(panel.choices.size()>0 and panel.choices.all(func(uid):return uid.begins_with(key+"/")),"Scope "+id)
	var uid=panel.r.uid
	if id in ["SF-01","SF-03","SF-10","Ridge-1","Ridge-2","Ridge-4","Ridge-7","Park-1","Six-2","Six-4","Laurel-4","Elm-0","Elm-3","Elm-5","Elm-8"]:
		for part in ["plate","mug","chair"]:
			verify(key+"/creek."+part+"/seat-c" in panel.catalog.items,"Third place "+part)
	if id in ["Six-4","SF-10"]:
		for part in ["plate","mug","chair"]:
			verify(key+"/creek."+part+"/seat-d" in panel.catalog.items,"Fourth place "+part)
	var fit=LAUREL_ITEMS.get(id,ELM_ITEMS.get(id,PARK_ITEMS.get(id,RIDGE_ITEMS.get(id,HEIR_ITEMS.get(id,"")))))
	if not fit.is_empty():
		uid=key+"/"+fit
		if not verify(uid in panel.choices,"Missing "+uid):return false
		panel.pick(uid)
		await frames(2)
		verify(panel.r.uid==uid,"In place "+uid)
	panel.switch_mode(true)
	await frames(3)
	verify(panel.view.cam.current and panel.view.solo and panel.view.active.uid==uid,"Studio "+id)
	verify(panel.catalog.stats(panel.r).triangles>0,"Mesh "+id)
	if not verify(panel.catalog.directory==directory.path_join("furniture"),"Safe exit"):return false
	print("CHECK ",id," ",uid," ",panel.choices.size()," Studio")
	panel.leave()
	await scene_changed
	await frames(7)
	w=current_scene
	if not verify(w and w.scene_file_path==Bridge.WORLD and w.compact,"Return"):return false
	verify(w.street.player.position.distance_to(pos)<.12,"Position "+str(pos)+" -> "+str(w.street.player.position))
	verify(w.lighting.minutes==1173 and w.street.plan.market.aged==aged,"Clock and state "+id)
	verify(w.lighting.east_west==east and w.lens_id==lens,"Sun and lens "+id)
	verify(w.street.fixed_jade==fixed and is_equal_approx(w.speed_slider.value,1.25),"Jade preferences "+id)
	verify(is_equal_approx(w.street.player.run_speed,w.jade_base_speed.y*1.25),"Run speed "+id)
	if fixed and lens==0:verify(w.camera.projection==Camera3D.PROJECTION_PERSPECTIVE,"Jade perspective "+id)
	verify(Vector3(w.street.orbit,w.street.pitch,w.street.zoom).is_equal_approx(aim),"View "+id)
	if lens==2:verify(w.fly.is_equal_approx(fly),"Fly "+id)
	print("CHECK return ",id," lens ",lens," east ",east," ",w.street.player.position," ",w.lighting.minutes," ",aged)
	return true

func keys_for(place,house)->Dictionary:
	var keys={}
	for row in house.furniture_rows:
		var uid=place+"/"+row.id+"/"+row.slot
		verify(not keys.has(uid),"Duplicate "+uid)
		keys[uid]=true
	verify(not keys.is_empty(),"Empty "+place)
	return keys

func audit_uids(entries):
	var w=current_scene
	var registry={}
	var count=0
	var town=w.street.plan.settlement
	for key in entries:
		var id=entries[key]
		var pt=town.entry(id)
		w.street.plan.update_houses(pt,pt+Vector3(4,13,7),true)
		registry[key]=keys_for(key,town.at[id])
		count+=registry[key].size()
	var lab=load(Bridge.LAB).instantiate()
	lab.set_meta("review_dir",directory)
	lab.set_meta("review_gardens",preload("garden_sites.gd"))
	change_scene_to_node(lab)
	await scene_changed
	await frames(6)
	var ui=lab.workbench
	ui.sticky=false
	for key in entries:
		ui.nav.go(key)
		if key=="house11":Bridge._county_gate(ui.lab.street)
		await frames(1)
		if not verify(ui.nav.current()==key,"Route "+key):continue
		var s=ui.lab.street
		var b=s.plan.market if key=="alder" else s.plan.station if key=="finch" else s.home()
		var preview=keys_for(key,b)
		for uid in registry[key]:verify(preview.has(uid),"Absent from Lab "+uid)
		for uid in preview:verify(registry[key].has(uid),"Absent from CP14 "+uid)
	print("CHECK audit ",entries.size()," addresses ",count," furniture UIDs")

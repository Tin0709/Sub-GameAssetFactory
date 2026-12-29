extends SceneTree
## Run with a real renderer, --audio-driver Dummy --resolution 1280x720
## --script res://scenes/dev/world/check_campus_inspector.gd
## Use the actual Lab, including its preview-pad reload and Inspector controls.
const LAB=preload("../architecture/ArchitectureLab.tscn")
const CASES=[
	["SV-A",1,"creek.shift_logs/meeting"],
	["SV-W",1,"creek.works_lathe/bed"],
	["SV-B",1,"creek.valley_boiler/boiler-1"],
	["Mill-M",1,"creek.clinic_counter/intake"],
	["SV-T",1,"creek.valley_turbine/unit-1"],
	["SV-T",2,"creek.sv_console/TG-01"]]
var directory:String
var lab
var bench
var registry={}
var notes={}
var failures=0

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await process_frame

func check(ok,detail):
	if not ok:
		failures+=1
		printerr("CAMPUS INSPECTOR FAIL ",detail)
	return ok

func inventory(panel,place,home):
	var cat=panel.catalog
	var ids={}
	check(cat.buildings.get(place)==home,"building "+place)
	for row in home.furniture_rows:
		var uid=place+"/"+row.id+"/"+row.slot
		if not check(not ids.has(uid) and cat.items.has(uid),"missing or duplicate "+uid):continue
		var r=cat.items[uid]
		check(r.uid==uid and r.b==home and r.place==place and cat.ordered.count(uid)==1,"owner "+uid)
		check(r.category in cat.CATEGORIES and r.bounds.has_volume() and not r.boxes.is_empty(),"geometry "+uid)
		# A turbine casing is tall. Only the desk level belongs to the gallery.
		var deck=place=="cp12:SV-T" and row.bins.values().any(func(bin):return bin[3] in ["decor_up","story_shift","up"])
		check(r.floor==(2 if deck else 1),"level "+uid)
		ids[uid]=[r.variant,r.floor,r.room]
	for r in cat.items.values():
		if r.place==place:check(ids.has(r.uid),"stale entry "+r.uid)
	if registry.has(place):check(registry[place]==ids,"registry changed "+place)
	else:registry[place]=ids
	panel.set_scope(1)
	panel.change("browse",2)
	check(panel.choices.size()==ids.size() and panel.choices.all(func(uid):return ids.has(uid)),"building list "+place)

func check_studio(panel,uid):
	panel.switch_mode(true)
	panel.pose("Góc ¾")
	await frames(3)
	var v=panel.view
	if not check(v.cam.current and v.solo and v.active.uid==uid and v.world!=null,"studio "+uid):return
	var count=0
	for node in v.world.get_children():
		if node is MultiMeshInstance3D:count+=node.multimesh.instance_count
	var expected=0
	for bin in panel.r.bins.values():expected+=bin[1]-bin[0]
	check(count>0 and count==expected,"mesh ranges "+uid)
	# Project the eight corners of the assembled, oriented asset, not the
	# ground plane. Include camera offset and UI scaling when testing the dock.
	var area=panel.get_viewport_rect()
	area.end=Vector2(panel.dock.get_global_rect().position.x,area.end.y)
	for i in 8:
		var p=v.seat.to_global(panel.r.bounds.get_endpoint(i))
		var depth=-(v.cam.get_camera_transform().affine_inverse()*p).z
		var screen=v.cam.unproject_position(p)
		if not check(depth>v.cam.near and depth<v.cam.far and area.has_point(screen),
				"frame "+uid+" corner "+str(i)+" at "+str(screen)+" area "+str(area)):break
	panel.switch_mode(false)
	check(panel.s.view.current and panel.r.uid==uid and not v.solo,"return "+uid)

func exercise(row,reload):
	var place="cp12:"+row[0]
	var level=row[1]
	var uid=place+"/"+row[2]
	if bench.nav.current()!=place:bench.navigate(place)
	await frames(2)
	var street=lab.street
	if not check(bench.nav.current()==place and street.home() and street.home().address==row[0],"navigate "+place):return
	street.focus_level(level-1)
	await frames(3)
	if not check(bench.nav.directory==directory,"unsafe route"):return
	bench.inspect_furniture()
	await frames(3)
	var panel=bench.inspector
	if not check(panel and panel.catalog.directory==directory.path_join("furniture"),"unsafe catalogue"):return
	var cat=panel.catalog
	check(not cat.load_error and panel.r.place==place and panel.r.floor==level,"initial selection "+uid)
	inventory(panel,place,street.home())
	if place=="cp12:SV-T":
		check(cat.has_upper(place),"absent gallery")
		for floor_id in [3-level,level]:
			panel.floor_to(floor_id)
			check(panel.r.floor==floor_id and street.inspect_lower==(floor_id==1),"floor switch "+uid)
			var local=street.home().to_local(panel.view.point)
			check(is_equal_approx(local.y,6. if floor_id==2 else 0.),"floor anchor "+uid)
	if not check(uid in panel.choices,"instance list "+uid):
		panel.leave()
		return
	panel.page_to(panel.choices.find(uid))
	await frames(3)
	check(panel.r.uid==uid and panel.view.active.uid==uid and street.view.current,"in place "+uid)
	check(panel.r.floor==level and panel.s.inspect_lower==(level==1),"selected level "+uid)
	var stats=cat.stats(panel.r)
	check(stats.instance==uid and stats.triangles>0 and stats.materials>0,"mesh stats "+uid)
	var key="instance/"+uid
	if reload:
		var review=cat.review(panel.r,2)
		check(review.uid==uid and review.note==notes.get(key) and int(review.status)==2,"feedback reload "+uid)
		check(uid in cat.data.stars and cat.data.reviews.size()==CASES.size(),"favorites or cross-talk "+uid)
	else:
		await check_studio(panel,uid)
		check(not cat.data.reviews.has(key) and not uid in cat.data.stars,"nonempty fixture "+uid)
		panel.set_tab(2)
		panel.set_target(2)
		panel.rate(2)
		var editors=panel.rows.find_children("*","TextEdit",true,false)
		if check(editors.size()==1,"feedback editor "+uid):
			notes[key]="Thử nghiệm riêng · "+uid
			editors[0].text=notes[key]
			editors[0].text_changed.emit()
			panel.favorite()
			check(cat.data.reviews.has(key) and cat.save(),"feedback write "+uid)
	panel.leave()
	await frames(3)
	check(not bench.inspector and bench.nav.current()==place and street.view.current,"leave "+uid)
	print("CAMPUS INSPECTOR ",("reload" if reload else "write")," ",uid," entries ",registry[place].size())

func run():
	# Allocate exclusively before _ready, so even session restore stays isolated.
	directory="user://cp13_inspector_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(directory)!=OK:
		printerr("Cannot reserve private inspector directory")
		quit(2)
		return
	lab=LAB.instantiate()
	lab.set_meta("review_dir",directory)
	root.add_child(lab)
	current_scene=lab
	await frames(4)
	bench=lab.workbench
	if check(bench and bench.nav.directory==directory,"Lab startup or review directory"):
		bench.sticky=false
		bench.toggle("stage")
		bench.browse_valley()
		for reload in [false,true]:
			for row in CASES:await exercise(row,reload)
		check(notes.size()==CASES.size() and registry.size()==5,"incomplete pass")
	if failures==0:
		# Delete only the known files allocated by this run, never recurse.
		for leaf in ["furniture/reviews.json","furniture","last.json"]:
			var path=directory.path_join(leaf)
			if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
				check(DirAccess.remove_absolute(path)==OK,"cleanup "+path)
		check(DirAccess.remove_absolute(directory)==OK,"cleanup "+directory)
	if failures:printerr("Isolated data ",ProjectSettings.globalize_path(directory))
	print("CAMPUS INSPECTOR buildings ",registry.size()," notes ",notes.size()," failures ",failures)
	quit(int(failures!=0))

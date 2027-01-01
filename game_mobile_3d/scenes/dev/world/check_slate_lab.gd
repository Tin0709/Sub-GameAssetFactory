extends "check_lots.gd"
## Use the public ArchitectureLab picker, cameras and Inspector.
func check():
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	await frames(4)
	var bench=current_scene.workbench
	var route=bench.nav
	route.directory="user://cp12_isolated_test/lot_inspector"
	bench.toggle("stage")
	bench.browse_homes()
	var parts="--parts" in OS.get_cmdline_user_args()
	var lodge="--lodge" in OS.get_cmdline_user_args()
	var supper="--supper" in OS.get_cmdline_user_args()
	var craft="--craft" in OS.get_cmdline_user_args()
	var aid="--aid" in OS.get_cmdline_user_args()
	var wash="--wash" in OS.get_cmdline_user_args()
	var tower="--watch" in OS.get_cmdline_user_args()
	var id="cp12:Gap-R" if "--relay" in OS.get_cmdline_user_args() else "cp12:Pine-T" if tower else "cp12:Camp-A" if aid else "cp12:Camp-W" if wash else "cp12:Camp-S" if craft else "cp12:Camp-H" if supper else "cp12:Camp-L" if lodge else "cp12:Slate-P" if parts else "cp12:Slate-Q"
	assert(route.entries().has(id))
	bench.navigate(id)
	await frames(3)
	var house=current_scene.street.home()
	assert(route.current()==id and house.get_meta("review")=="pending")
	for lens in ["front","back","top","orbit"]:
		route.orient(lens)
		await shot(lens)
	bench.inspect_furniture()
	await frames(3)
	var inspector=bench.inspector
	assert(inspector.catalog.buildings[id]==house)
	var unique={}
	for item in house.furniture_rows:
		var uid=id+"/"+item.id+"/"+item.slot
		assert(not unique.has(uid) and inspector.catalog.items.has(uid))
		unique[uid]=true
	inspector.set_scope(1)
	inspector.change("browse",2)
	assert(inspector.choices.size()==unique.size())
	var studio_item={
		"cp12:Gap-R":"relay_base","cp12:Pine-T":"knob_finder","cp12:Camp-A":"juniper_kit","cp12:Camp-W":"willow_bench","cp12:Camp-S":"camp_scores",
		"cp12:Camp-H":"hickory_bell","cp12:Camp-L":"laurel_trail_board",
		"cp12:Slate-P":"slate_bench_vise","cp12:Slate-Q":"slate_indicator"}[id]
	if parts and "--press" in OS.get_cmdline_user_args():studio_item="slate_column_drill"
	var inspected=false
	for uid in unique:
		inspector.pick(uid)
		await frames(2)
		assert(inspector.r.uid==uid and inspector.view.active.uid==uid)
		assert(inspector.catalog.stats(inspector.r).triangles>0)
		if uid.contains("/creek."+studio_item+"/"):
			inspected=true
			await shot("inspector")
			inspector.switch_mode(true)
			inspector.pose("Góc ¾")
			await frames(3)
			assert(inspector.view.cam.current and inspector.view.solo)
			await shot("studio")
			inspector.switch_mode(false)
	assert(inspected)
	inspector.leave()
	await frames(3)
	for i in house.shots.size():
		bench.action("shot"+str(i))
		await frames(8)
		assert(current_scene.street.review.shot==i)
		await shot("view"+str(i))
	print("OFFICE ",route.current()," slots ",unique.size()," shots ",house.shots.size())
	quit()

extends SceneTree
const H=preload("homestead.gd")
func _initialize():
	run.call_deferred()

func snap(b,tag):
	for i in 6:await process_frame
	assert(b.sheet.get_global_rect().end.x<=root.get_visible_rect().size.x)
	assert(b.sheet.get_global_rect().end.y<=root.get_visible_rect().size.y)
	if DisplayServer.get_name()!="headless":
		root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0]+"/"+tag+".jpg",.94)

func run():
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	for i in 4:await process_frame
	var b=current_scene.workbench
	b.toggle("stage")
	b.browse_homes()
	await snap(b,"all")
	var count=0
	for i in range(1,b.county_tabs.get_child_count()):
		b.county_tabs.get_child(i).pressed.emit()
		await snap(b,"group"+str(i))
		# Infrastructure now has two chapter headers. Count destination
		# rows independently of the heading layout.
		var n=b.rows.get_children().filter(func(row):return not row is Label).size()
		assert(n>0 and b.first_match.begins_with("cp12:"))
		for row in b.rows.get_children():
			if row is Label:continue
			assert(row.get_child_count()==2 and row.get_child(1).text=="World")
			assert(row.get_child(0).size.x>220.)
		count+=n
	assert(count==H.CIVIC.size()+H.LOTS.size())
	b.search.text="thi chinh maple"
	b.filter_list(b.search.text)
	assert(b.first_match=="")
	await snap(b,"none")
	b.county_tabs.get_child(0).pressed.emit()
	assert(b.first_match=="cp12:Maple-H")
	await snap(b,"hall")
	b.open_first("")
	await snap_after_open(b)
	b.toggle("dest")
	b.filter_list("foods")
	assert(b.first_match=="alder")
	await snap(b,"normal")
	print("PASS CP12 browser ",count," plots, accents, categories and legacy destinations")
	quit()

func snap_after_open(b):
	for i in 4:await process_frame
	assert(b.nav.current()=="cp12:Maple-H")

extends "res://tests/creek_045.gd"
func run():
	out=OS.get_cmdline_user_args()[0]
	print("ARGS",OS.get_cmdline_user_args())
	mode=OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(out)
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("review_dir",out+"/local")
	root.add_child(lab)
	current_scene=lab
	lab.set_process(false)
	OS.low_processor_usage_mode=false
	u=lab.workbench
	u.sticky=false
	lab.foreground=true
	await wait_frames(10)
	if mode!="views":
		await exercise()
		if lab.street or lab.home:lab.command("back")
		print("FINISH ",out)
		quit(int(fail))
		return
	await capture_viewport("library")
	lab.command("street")
	s=lab.street
	await wait_frames(10)
	await capture_viewport("street")
	s.select_house(2)
	await wait_frames(12)
	await capture_viewport("hawkins")
	s.next_stop(6)
	await wait_frames(40)
	await capture_viewport("room")
	lab.command("back")
	print("FINISH ",out)
	quit(int(fail))

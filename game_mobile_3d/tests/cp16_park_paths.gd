extends SceneTree
var w
## CP16_OUT points to a folder outside res://. Use -- Park --cp16-ref.
## Drive each path from both sides, with a CP15 blocker as negative control.
var base=OS.get_environment("CP16_OUT")
func _initialize():run.call_deferred()
func wait(n):
	for i in n:await process_frame
func snap(note):
	await RenderingServer.frame_post_draw
	var vp=w.get_viewport()
	var frame=preload("res://scenes/dev/world/review_color.gd").display(vp.get_texture().get_image(),vp.use_hdr_2d)
	frame.save_jpg(base+"/"+note+".jpg",.95)
func run():
	var args=OS.get_cmdline_user_args()
	if base.is_empty() or args.is_empty():
		quit(2)
		return
	base=base.path_join(args[0])
	if DirAccess.make_dir_recursive_absolute(base)!=OK:
		quit(3)
		return
	set_meta("cp14",true)
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	w=current_scene
	w.get_node("Interface").hide()
	await wait(50)
	w.set_fixed_jade(true)
	var r=w.daylight.review
	var p=w.street.player
	p.scripted_input=true
	var originals=w.street.plan.solid.get_child_count()-2
	var failures=0
	for age in [false,true]:
		if age!=w.street.plan.market.aged:w.cycle_state()
		w.set_hour(1050 if age else 720)
		for tag in ["G10","J11"]:
			var center=Vector2(-118,-125.67) if tag=="G10" else Vector2(-67.33,24.2)
			var axis=Vector2.DOWN if tag=="G10" else Vector2.RIGHT
			for order in [0,1,2,3]:
				var enabled=order%2==1
				var sign=1. if order<2 else -1.
				var start=center-axis*sign*3.8
				w.teleport(start.x,start.y)
				await wait(19)
				if r.active!=enabled:w.command(KEY_F10)
				await wait(23)
				var count=w.street.plan.solid.get_child_count()-originals
				var note="%s_%d_%d"%[tag,int(age),order]
				await snap(note+"a")
				p.requested_direction=axis*sign
				p.requested_run=true
				var off=0
				var at=0.
				for f in 85:
					await process_frame
					var pt=Vector2(p.global_position.x,p.global_position.z)
					at=(pt-center).dot(axis)*sign
					if not p.is_on_floor():off+=1
					if f==43:await snap(note+"b")
					if at>2.85:break
				p.requested_direction=Vector2.ZERO
				p.requested_run=false
				await wait(5)
				if enabled!=(at>2.) or off or count!=int(enabled)*2 or r.alley._gates.size()!=2:failures+=1
				print("GATE ",note," ",enabled," to ",at," air ",off," extra ",count," gates ",r.alley._gates.size())
	print("RESULT ",failures)
	unload_current_scene()
	await wait(10)
	quit(1 if failures else 0)

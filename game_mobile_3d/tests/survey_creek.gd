extends SceneTree
## Native, muted CP14/CP15 visual audit. Arguments after -- are an absolute
## output directory, a JSON list of [id,x,z,scale] and optionally the hour
## (minutes), outbreak flag and view. Never writes QA data into the project.
## XZ are the centre of a 24 x 20 m cell in screen-aligned ground axes.
## Use 960 x 540 or another 16:9 resolution. Scale 2 groups four cells.
const Colour = preload("res://scenes/dev/world/review_color.gd")
const World = "res://scenes/dev/world/World.tscn"
var w
var focus: Vector3
var origin: Vector3
var pose: Transform3D
var adjust := false
var scale := 1.
var folder: String
var view := "play"
var records: FileAccess

class SurveyLens extends Node:
	var compose:Callable
	func _process(_dt):
		compose.call()

func _initialize():
	run.call_deferred()

func wait_for(n):
	for i in n:await process_frame

func fix_frame():
	if not adjust:return
	w.camera.global_transform = pose
	# The world tick computes roof fade for its normal gameplay arm.
	# Feed the survey eye back after pulling the lens out for a 2x2 shot.
	if view == "play" and scale > 1.:
		w.street.plan.update_houses(w.street.player.showcase_display_position(), w.camera.global_position, true)
	if view == "plan":
		w.camera.set_orthogonal(23.*scale,.1,200.)
	elif view == "back":
		w.camera.set_orthogonal(32.*scale,.1,200.)
	if w.daylight and w.daylight.bound:
		w.daylight.rig.frame(focus)

func floor_height(p:Vector2) -> float:
	var v = w.valley
	p = p.clamp(Vector2(v.offset)+Vector2.ONE*.05, Vector2(v.offset+v.span)-Vector2.ONE*.05)
	var i = v.index(p.x,p.y)
	if not is_nan(v.deck[i]):return v.deck[i]
	if not is_nan(v.water_height[i]):return v.water_height[i]
	return v.ground(p.x,p.y)

func footprint():
	var cam:Camera3D=w.camera
	var size=cam.get_viewport().get_visible_rect().size
	var ground=Plane(Vector3.UP,origin.y)
	var vertices=[]
	for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		var wp=ground.intersects_ray(cam.project_ray_origin(uv*size),cam.project_ray_normal(uv*size))
		# At deck height some corner rays point up into the sky.
		if wp==null:return
		var v:Vector3=wp-origin
		vertices.append([snappedf(v.dot(pose.basis.x),.01),snappedf(v.dot(pose.basis.x.cross(Vector3.UP)),.01)])
	print("FRAME ",size," ",vertices," camera ",pose.origin," fov ",cam.fov," height ",origin.y)

func capture(item):
	var label=String(item[0])
	if not label.is_valid_filename():return false
	var path=folder.path_join(label+".jpg")
	scale=float(item[3])
	var center=Vector2(item[1],item[2])
	var axes=Basis(Vector3.UP,w.street.FIXED_ANGLE)*Basis(Vector3.RIGHT,-w.street.FIXED_ANGLE)
	var h=axes.x
	var down=h.cross(Vector3.UP)
	var p=center+Vector2(down.x,down.z)*2.2*scale
	var v=w.valley
	var lo=Vector2(v.offset)
	var hi=lo+Vector2(v.span)
	var landing=p.clamp(lo+Vector2.ONE*1.25,hi-Vector2.ONE*1.25)
	adjust=false
	w.teleport(landing.x,landing.y)
	await wait_for(10)
	var y=floor_height(p)
	origin=Vector3(center.x,y,center.y)
	focus=Vector3(p.x,y,p.y)
	pose=Transform3D(axes,focus+Vector3.UP*w.street.JADE_ANCHOR*scale+axes.z*w.street.FIXED_ARM*scale)
	if view == "plan":
		pose=Transform3D(Basis(Vector3.UP,w.street.FIXED_ANGLE)*Basis(Vector3.RIGHT,-PI*.5),origin+Vector3.UP*85.)
	elif view == "back":
		var reverse=Basis(Vector3.UP,w.street.FIXED_ANGLE+PI)*Basis(Vector3.RIGHT,-1.06)
		pose=Transform3D(reverse,origin+reverse.z*45.*scale)
	elif view == "span":
		# Side view below the railing. Slot 4 selects the surveyed span.
		var b=v.survey.bridges[int(item[4])]
		var along=Vector3(b[2]-b[0],0,b[3]-b[1]).normalized()
		var under=Vector3(center.x,b[5]-.65,center.y)
		var eye=under+along.cross(Vector3.UP)*(b[4]*.5+10.)+along*4.
		var level=v.water_height[v.index(eye.x,eye.z)]
		eye.y=maxf(b[5]-.94,(v.ground(eye.x,eye.z) if is_nan(level) else level)+.36)
		pose=Transform3D(Basis.IDENTITY,eye).looking_at(under,Vector3.UP)
	adjust=true
	await wait_for(7)
	await RenderingServer.frame_post_draw
	if w.camera.global_position.distance_to(pose.origin)>.01:return false
	var vp=w.get_viewport()
	var im=Colour.capture(vp)
	if im.save_jpg(path,.91)!=OK:return false
	# Flag steep edges where land departs from the ideal reference plane.
	var misses=0
	var probes=0
	var bounds=Rect2(Vector2.ZERO,vp.get_visible_rect().size).grow(-1.)
	var limits=Rect2(lo,hi-lo)
	for i in range(-12,13):
		for j in range(-10,11):
			var pos=origin+(h*i+down*j)*scale
			var xz=Vector2(pos.x,pos.z)
			if not limits.has_point(xz):continue
			pos.y=floor_height(xz)
			probes+=1
			if w.camera.is_position_behind(pos) or not bounds.has_point(w.camera.unproject_position(pos)):misses+=1
	var actor:Vector3=w.street.player.position
	records.store_line(JSON.stringify([label,center.x,center.y,y,scale,misses,probes,actor.x,actor.y,actor.z,im.get_width(),im.get_height()]))
	records.flush()
	return true

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2 or not args[0].is_absolute_path() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	folder=args[0]
	var list=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	if not list is Array or list.is_empty() or DirAccess.make_dir_recursive_absolute(folder)!=OK:
		quit(2)
		return
	if args.size()>4:view=args[4]
	records=FileAccess.open(folder.path_join(args[1].get_file().get_basename()+".jsonl"),FileAccess.WRITE)
	if not records:
		quit(3)
		return
	set_meta("cp14",true)
	change_scene_to_file(World)
	await scene_changed
	w=current_scene
	w.get_node("Interface").hide()
	await wait_for(36)
	if not w.street.player.primary_ready or w.valley.layout.buildings.size()!=92 or w.valley.span!=Vector2i(1200,900):
		quit(3)
		return
	w.set_fixed_jade(true)
	w.street.player.scripted_input=true
	if args.size()>3 and int(args[3]):w.cycle_state()
	w.set_hour(int(args[2]) if args.size()>2 else 930)
	if view=="plan":w.valley.show_nature(2)
	var lens=SurveyLens.new()
	lens.compose=fix_frame
	lens.process_priority=10000
	w.add_child(lens)
	var count=0
	var start=Time.get_ticks_msec()
	for item in list:
		if not await capture(item):
			printerr("FAIL ",item)
			quit(4)
			return
		count+=1
		if count==1 or list.size()<10:footprint()
		if count%20==0:print("SCAN ",count," ",item[0]," ",Time.get_ticks_msec()-start)
	adjust=false
	records.close()
	print("COMPLETE ",count," ",Time.get_ticks_msec()-start)
	unload_current_scene()
	await wait_for(6)
	quit()

extends SceneTree
## CP16 layout audit. Native square viewport, north at the top, no atlas.
## --resolution 816x816 --script res://tests/cp16_overflight.gd -- Flight cells --cp16-ref [only A14 C21] [resume]
## CP16_OUT contains vantage20.json. Each image spans 51 m on a 50 m grid.
## For a read-only lens and grid check, use --headless and append check-geometry.
const Display=preload("res://scenes/dev/world/review_color.gd")
const WORLD:="res://scenes/dev/world/World.tscn"
const NW:=Vector2i(-600,-450)
const GRID:=Vector2i(24,18)
const SIDE:=50
const SPAN:=51.
const COUNT:=GRID.x*GRID.y
const AXES:=Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
const CORNERS:=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
var w
var cam:Camera3D
var pixels:Vector2i
var minute:=-1
var args:=OS.get_cmdline_user_args()

func _initialize():
	run.call_deferred()

func _fail(message:String):
	push_error("OVERFLIGHT "+message)
	quit(2)

func _key(i:int)->String:
	return String.chr(65+i/GRID.x)+("%02d"%(1+i%GRID.x))

func _page(i:int)->Vector2i:
	return NW+Vector2i(i%GRID.x,i/GRID.x)*SIDE

func _plan(path:String)->Array:
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.get("cells") is Array or data.cells.size()!=COUNT:return []
	var sorted:=[]
	sorted.resize(COUNT)
	for row in data.cells:
		var id:=int(row.get("id",-1))
		if id<0 or id>=COUNT or sorted[id]!=null or row.get("key")!=_key(id):return []
		sorted[id]=row
	# Serpentine order reuses adjacent terrain pages even at the ends of rows.
	var route:=[]
	for i in COUNT:
		var k:=i if (i/GRID.x)%2==0 else i+GRID.x-1-2*(i%GRID.x)
		if "only" in args and not sorted[k].key in args:continue
		route.append(sorted[k])
	return route

func _aim(center:Vector3):
	# The negative near plane is deliberate. Orthographic rays start above
	# all roofs but short-range vegetation sees the normal walking distance.
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.set_orthogonal(SPAN,-64.,180.)
	cam.h_offset=0.
	cam.v_offset=0.
	cam.global_transform=Transform3D(AXES,center+Vector3.UP*36.)
	cam.reset_physics_interpolation()

func _bounds(center:Vector3)->Array:
	# Measure the actual rendered camera rather than assuming a square
	# projection from the requested window dimensions.
	if root.get_camera_3d()!=cam or cam.projection!=Camera3D.PROJECTION_ORTHOGONAL:return []
	if not cam.global_basis.is_equal_approx(AXES) or not is_equal_approx(cam.size,SPAN):return []
	if cam.global_position.distance_to(center+Vector3.UP*36.)>.005:return []
	var size:=root.get_visible_rect().size
	if not size.is_equal_approx(Vector2(pixels)):return []
	var corners:=[]
	var plane:=Plane(Vector3.UP,center.y)
	for uv:Vector2 in CORNERS:
		var point=plane.intersects_ray(cam.project_ray_origin(uv*size),cam.project_ray_normal(uv*size))
		if point==null:return []
		var xz:=Vector2(point.x,point.z)
		var expected:=Vector2(center.x,center.z)+(uv-Vector2(.5,.5))*SPAN
		if xz.distance_to(expected)>.005:return []
		corners.append([snappedf(xz.x,.001),snappedf(xz.y,.001)])
	return corners

func _geometry(route:Array):
	cam=Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	for row in route:
		var page:=_page(int(row.id))
		var focus:=Vector3(page.x+25.,0.,page.y+25.)
		_aim(focus)
		var corners:=_bounds(focus)
		if corners.is_empty():
			_fail("Invalid projection "+str(row.key)+" size "+str(root.get_visible_rect()))
			return
		print("GRID ",JSON.stringify([row.key,row.id,corners]))
	print("GEOMETRY ",route.size()," of ",COUNT," overlap_m ",SPAN-SIDE)
	quit()

func _hour(slot:int):
	if minute==slot:return
	minute=slot
	if w.look:w.look.fog_on=false
	w.set_hour(slot)
	if w.look and w.look.mist:w.look.mist.suspend()
	cam.environment.fog_enabled=false
	cam.environment.volumetric_fog_enabled=false
	# Retain CP16 lighting on lens 0, with roofs closed and no avatar
	# cutouts. The chart and survey lenses unbind the gameplay light rig.
	w.daylight.review.doors.set_enabled(false)
	w.daylight.review.stairs.set_enabled(false)
	for material in w.valley.flora.leaf_materials():
		material.set_shader_parameter("follow",false)
		material.set_shader_parameter("hero",Vector3(0.,-900.,0.))

func _pending(page:Vector2i)->Dictionary:
	var v=w.valley
	var missing:=0
	# At 51 m, even the four diagonal neighbours contribute corner pixels.
	for y in range(-1,2):
		for x in range(-1,2):
			var key:=page+Vector2i(x,y)*SIDE
			if Rect2i(NW,GRID*SIDE).has_point(key) and not v.near.has(key):missing+=1
	return {"missing":missing,"terrain":v.queue.size(),"cover":v.pending.size(),
		"trees":v.flora.waiting.size(),"crops":w.street.plan.crops.waiting.size()}

func _capture(row:Dictionary,path:String)->bool:
	var page:=_page(int(row.id))
	var x:=page.x+SIDE*.5
	var z:=page.y+SIDE*.5
	var focus:=Vector3(x,w.valley.visible_ground(x,z),z)
	var street=w.street
	var plan=street.plan
	w.focus=focus
	w.fly=focus
	street.target=focus
	street.cam_y=focus.y
	# Absolute grid centre, including open water and roofs. The hidden
	# actor anchors the CP16 contact survey without seeking a landing.
	street.player.global_position=focus
	_aim(focus)
	_hour(int(row.t) if "survey-time" in args else 1260 if "night" in args else 720)
	w.daylight.rig.frame(focus)
	w.valley.refresh(focus,true)
	var viewer=w.valley.flora.viewer
	if viewer:viewer.sync_camera(focus,false,Vector3.ZERO)
	w.meter.track(focus,Vector3.ZERO,false)
	if w.look and w.look.active and w.look.canopy_filter:
		w.look.canopy_filter.follow(cam,focus,Vector3.ZERO,false,w.look.pockets.stronger)
	street.update_cover()
	plan.update_houses(focus,cam.global_position,false,false)
	# Full near crop batches have their own upload budget. Allow contact
	# probes and the local shoreline pass to settle after the forced load.
	var pending:={}
	for tick in 64:
		plan.crops.refresh(focus,plan.market.aged,false)
		await process_frame
		pending=_pending(page)
		if tick>=6 and pending.values().max()==0 and not street.settling and w.daylight.review.soil.delay<=0:break
		if street.settling:street.update_cover()
	await RenderingServer.frame_post_draw
	var corners:=_bounds(focus)
	var pos:=cam.global_position
	var review=w.daylight.review
	var record:={"key":row.key,"id":int(row.id),"minute":minute,"center":[x,focus.y,z],
		"camera":[pos.x,pos.y,pos.z],"projection":cam.projection,"size":cam.size,
		"bounds":corners,"cell":[page.x,page.y,page.x+SIDE,page.y+SIDE],
		"pixels":[pixels.x,pixels.y],"pending":pending,"lens":w.lens_id,"manual":w.manual,
		"active":review.active,"quality":review.quality,"fog":cam.environment.fog_enabled}
	if corners.is_empty() or pending.values().max()>0 or not review.active or cam.environment.fog_enabled:
		push_error("Invalid frame "+JSON.stringify(record))
		return false
	var image:Image=Display.capture(root)
	if not image or image.get_size()!=pixels or image.save_jpg(path,.927)!=OK:return false
	print("CELL ",JSON.stringify(record))
	return true

func run():
	var base:=OS.get_environment("CP16_OUT")
	if base.is_empty() or args.size()<2 or args[1]!="cells" or not args[0].is_valid_filename():
		_fail("Expected CP16_OUT and -- <folder> cells --cp16-ref [only A14 ...] [resume]")
		return
	var route:=_plan(base.path_join("vantage20.json"))
	if route.is_empty():
		_fail("Missing cells, invalid 24 x 18 plan or empty selection")
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	pixels=Vector2i.ONE*mini(root.size.x,root.size.y)
	root.size=pixels
	for i in 3:await process_frame
	if "check-geometry" in args:
		_geometry(route)
		return
	if RenderingServer.get_current_rendering_method()!=&"mobile" or RenderingServer.get_rendering_device()==null:
		_fail("Capture requires native Mobile rendering")
		return
	var folder:=base.path_join(args[0])
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		_fail("Cannot create "+folder)
		return
	set_meta("cp14",true)
	if change_scene_to_file(WORLD)!=OK:
		_fail("Cannot load "+WORLD)
		return
	await scene_changed
	w=current_scene
	w.get_node("Interface").hide()
	for i in 35:await process_frame
	if not w.daylight or not w.daylight.review or not w.daylight.review.active or not w.daylight.review.landscape:
		_fail("CP16 inactive. Use --cp16-ref or --cp16-mobile")
		return
	if w.valley.offset!=NW or w.valley.span!=GRID*SIDE:
		_fail("Survey grid mismatches World bounds")
		return
	# World._process and _physics_process both honour manual. Only the
	# terrain, foliage and lighting updates above may move the focus.
	w.manual=true
	w.set_fixed_jade(true)
	if "aged" in args and not w.street.plan.market.aged:w.cycle_state()
	w.street.player.set_physics_process(false)
	if w.street.actor:w.street.actor.hide()
	w.street.lens=2
	w.street.covered=true
	w.valley.flora.overview.hide()
	cam=w.camera
	cam.make_current()
	print("MODEL ",JSON.stringify({"count":route.size(),"total":COUNT,"projection":"orthographic",
		"overlap_m":SPAN-SIDE,"north":"-Z","renderer":RenderingServer.get_current_rendering_method(),
		"device":RenderingServer.get_video_adapter_name(),"size":[pixels.x,pixels.y]}))
	var count:=0
	var skipped:=0
	for row in route:
		var path:=folder.path_join(row.key+".jpg")
		if "resume" in args and FileAccess.file_exists(path):
			var previous:=Image.load_from_file(path)
			if previous and previous.get_size()==pixels:
				skipped+=1
				continue
		if not await _capture(row,path):
			_fail("Cannot capture "+str(row.key))
			return
		count+=1
	print("DONE ",count," skipped ",skipped," selected ",route.size()," of ",COUNT)
	unload_current_scene()
	for i in 7:await process_frame
	quit()

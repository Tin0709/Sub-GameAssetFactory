extends SceneTree
## Four tile corners, negative coordinates, turn, height and bilinear guards.
const Chart=preload("outlying_contacts.gd")
var errors=0
var compared=0

func address(image:Image,cell:Vector2i,high:bool)->Vector2i:
	var code=roundi(image.get_pixelv(cell+Chart.ORIGIN).r*255.)
	if code==0 or (code>127)!=high:
		errors+=1
		return Vector2i.ZERO
	var index=(code&127)-1
	return Vector2i(index%4*66+1,97+floori(index/4.)*66)

func run_case(center:Vector3,angle:float):
	var atlas=Chart.new()
	var frame=Transform3D(Basis(Vector3.UP,angle),center)
	atlas.stamp(frame,0.,0.,1.522,4.287,.62,.81)
	atlas.stamp(frame,.765,-1.39,.275,.411,.29,1.)
	var image=atlas.bake()
	if atlas.pages.size()!=4 or atlas.skipped:errors+=1
	var cell=Vector2i(int(center.x/16.),int(center.z/16.))
	var at=Vector2i(roundi(center.x*4.),roundi(center.z*4.))
	var inverse=frame.affine_inverse()
	for j in [-1,0]:
		for i in [-1,0]:
			var offset=Vector2i(i,j)
			var origin=address(image,cell+offset,center.y>1.)
			for v in range(-1,65):
				for u in range(-1,65):
					var pixel=Vector2i(u,v)
					var tile=at+offset*64+pixel
					var pt=inverse*Vector3((tile.x+.5)*.25,center.y,(tile.y+.5)*.25)
					var plane=Vector2(pt.x,pt.z)
					var body=(plane.abs()-Vector2(.761,2.1435)).max(Vector2.ZERO).length()
					var tyre=((plane-Vector2(.765,-1.39)).abs()-Vector2(.2005,.2215)).max(Vector2.ZERO).length()
					var expected=maxf(.5427*(1.-smoothstep(0.,.62,body)),.97*(1.-smoothstep(0.,.29,tyre)))
					if absf(image.get_pixelv(origin+pixel).r-expected)>.0041:errors+=1
					compared+=1

func _initialize():
	run.call_deferred()

func run():
	run_case(Vector3(-736.,1.5,-64.),deg_to_rad(179.))
	run_case(Vector3(-288.,0.,16.),.41)
	run_case(Vector3(336.,0.,-240.),-.71)
	if "live" in OS.get_cmdline_user_args():
		change_scene_to_file("res://scenes/dev/world/World.tscn")
		await scene_changed
		var plan=current_scene.street.plan
		for phase in 2:
			if plan.market.aged!=(phase==1):current_scene.cycle_state()
			await process_frame
			var texture=plan.clay.get_shader_parameter("rural_atlas")
			if texture==null:
				push_error("Missing compiled contact map")
				quit(1)
				return
			var image=texture.get_image()
			if image==null:
				push_error("Run live mode with a rendering device")
				quit(1)
				return
			var tires=0
			var lowest=1.
			for spot in [[-285.48,9.46,0.],[-734.84,-63.64,179.],[-691.5,-63.64,0.]]:
				var hub=Vector2(spot[0],spot[1])
				for axle in [-1.39,1.39]:
					for side in [-.765,.765]:
						var at=hub+Vector2(side,axle).rotated(-deg_to_rad(spot[2]))
						var cell=Vector2i((at/16.).floor())
						var pixel=address(image,cell,spot[0]< -600.)+Vector2i((at-Vector2(cell)*16.)*4.)
						var contact=image.get_pixelv(pixel).r
						lowest=minf(contact,lowest)
						if contact<.91:errors+=1
						tires+=1
			print("PAD phase ",phase," tyres ",tires," minimum ",lowest)
	print("PAD ",compared," samples including border texels, errors ",errors)
	quit(int(errors>0))

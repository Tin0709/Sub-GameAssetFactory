extends SceneTree
## Run on the Mobile renderer, then repeat with -- raised_lanes.
const Print=preload("res://scripts/ground_lane_print.gd")
var errors:=0

func check(value:bool,reason:String):
	if not value:
		errors+=1
		if errors<8:push_error(reason)

func sample(sheet:Image,uv:Vector4,pos:Vector2)->Color:
	var u=(pos.x-uv.x)*uv.z
	var v=(pos.y-uv.y)*uv.w
	if u<0. or u>=1. or v<0. or v>=1.:return Color.BLACK
	return sheet.get_pixel(floori(u*sheet.get_width()),floori(v*sheet.get_height()))

func test_print():
	var site=Print.new()
	check(site.bake().is_empty(),"Empty site")
	var p=Vector2(-15.75,22.75)
	var dir=Vector2(4.,3.).normalized()
	site.add(p,dir,Vector2(18.,2.))
	site.add(p,dir.orthogonal(),Vector2(18.,2.))
	site.add(p,dir,Vector2(18.,.4),true)
	var result=site.bake()
	var sheet=result.texture.get_image()
	check(sample(sheet,result.uv,p).g>.5,"Centre track")
	check(sample(sheet,result.uv,p+dir*6.).r>.85,"Rotated lane")
	check(sample(sheet,result.uv,p-dir.orthogonal()*6.).r>.85,"Crossing lane")
	check(sample(sheet,result.uv,p+dir*4.+dir.orthogonal()*3.).r==0.,"Spill beyond intersection")
	site.add(p,dir,Vector2(500.,5.))
	check(site.bake().is_empty(),"Oversized site should keep the original geometry")

# Read back the actual streamed vertices, including both sides of tile
# boundaries. The same interpolated ground is used for contact shadows.
func check_surface(w):
	var valley=w.valley
	var bed=valley.lane_surface
	check(bed!=null,"Missing lane profile")
	if not bed:return
	w.teleport(157.,14.)
	var seen=0
	var shoulders=0
	var count=0
	for key in valley.near:
		if not bed.area.intersects(Rect2i(key,Vector2i(50,50))):continue
		var verts:PackedVector3Array=valley.near[key].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0,verts.size(),4):
			var a=verts[i]
			var c=verts[i+2]
			if c.x<=a.x or c.z<=a.z or a.y<bed.bed-.001 or a.y>-.002:continue
			for x in range(int(a.x),int(c.x)):
				var z=int(a.z)
				if not bed.area.has_point(Vector2i(x,z)) or valley.kind(x,z)!=13:continue
				var u=(x+.5-a.x)/(c.x-a.x)
				var p=a.lerp(c,.5)+(verts[i+1]-a if u>.5 else verts[i+3]-a)*absf(u-.5)
				var y=valley.visible_ground(x+.5,z+.5)
				check(absf(p.y-y)<.0001,"Mesh / sole disagreement "+str(p))
				if y>-.006:seen+=1
				elif y>bed.bed+.001:shoulders+=1
				count+=1
	check(seen>300 and shoulders>100,"No lane tops or shoulders")
	check(absf(valley.visible_ground(157.,14.)+.004)<.001,"Yard gap")
	check(absf(valley.ground(157.,14.)+.113)<.001,"Changed survey")
	print("SURFACE ",count," crowns ",seen," shoulders ",shoulders)

func _initialize():
	run.call_deferred()

func run():
	test_print()
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var plan=w.street.plan
	var mat=w.valley.mat
	var original="raised_lanes" in OS.get_cmdline_user_args()
	check(not plan.map_tracks.is_empty(),"Minimap lost its tracks")
	check(plan.held_patches.is_empty() and plan.lane_print==null,"Temporary boxes still retained")
	var boxes=0
	for node in plan.get_children():
		if not node is MultiMeshInstance3D:continue
		var batch=node.multimesh
		if not batch or not batch.use_colors or batch.mesh.surface_get_material(0)!=plan.clay:continue
		for i in batch.instance_count:
			var tag=batch.get_instance_color(i).a
			if tag>.963 and tag<.991:boxes+=1
	check((boxes>0)==original,"Unexpected path geometry")
	var lanes=mat.get_shader_parameter("lane_chart")
	check((lanes==null)==original,"Chart or fallback missing")
	var tested=0
	var ruts=0
	if lanes:
		check(w.valley.park.get_shader_parameter("lane_chart")==lanes,"Copied page")
		var sheet:Image=lanes.get_image()
		var uv:Vector4=mat.get_shader_parameter("lane_uv")
		check(sheet.get_format()==Image.FORMAT_RG8,"Chart format")
		for segment in plan.map_tracks:
			var line:Vector2=segment[1]-segment[0]
			var side:=line.normalized().orthogonal()
			for i in range(1,20):
				var pos:Vector2=segment[0].lerp(segment[1],i*.05)
				# A sample 5% into a short walk is still inside the edge ramp.
				# Compare at the actual texel centre. A crossing may increase
				# this value, but must never erase an existing patch.
				var base:=Vector2(uv.x,uv.y)
				var cell:=base+(((pos-base)*Print.RATE).floor()+Vector2(.5,.5))/Print.RATE
				var delta:Vector2=cell-segment[0]
				var along:=delta.dot(line.normalized())
				var margin:=minf(segment[2]*.5-absf(delta.dot(side)),minf(along,line.length()-along))
				var expected:=clampi(roundi(128.+153.*margin),0,255)
				check(expected>128 and sample(sheet,uv,pos).r8>=expected-1,"Missing bed at "+str(pos))
				tested+=1
				if i<=3 or i>=17:continue
				for signum in [-1.,1.]:
					var tracks=sample(sheet,uv,pos+side*segment[2]*.193*signum)
					check(tracks.g>.48,"Missing tyre print at "+str(pos))
					ruts+=1
		if "flat_lanes" not in OS.get_cmdline_user_args():check_surface(w)
		for lens in [1,2,4,0]:
			w.set_camera(lens)
			for i in 5:await process_frame
			check(mat.get_shader_parameter("lane_chart")==lanes,"Lost chart changing lens")
	print("LANES ",plan.map_tracks.size()," samples ",tested," ruts ",ruts," boxes ",boxes," errors ",errors)
	quit(int(errors>0))

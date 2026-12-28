extends SceneTree
## Validate compact root positions against the streamed World survey.
const Pads=preload("res://scripts/lawn_tree_contacts.gd")
var errors:=0

func check(value:bool,label:String):
	if not value:
		errors+=1
		if errors<8:push_error(label)

func pivot(cell:Vector2i,tag:int)->Vector2:
	var code:=tag-101
	return Vector2(cell)+Vector2(code%12-3,floori(code/12.)-3)*.2

func test_grid():
	var pads:=Pads.new()
	var sheet:=Image.create(4,4,false,Image.FORMAT_RGBA8)
	sheet.fill(Color8(13,0,0,255))
	sheet.set_pixel(1,1,Color8(27,36,125,255))
	sheet.set_pixel(2,2,Color8(10,0,1,53))
	sheet.set_pixel(1,2,Color8(13,0,0,19))
	var heights:=PackedFloat32Array()
	heights.resize(16)
	heights[6]=.5
	var pos:=Vector3(-2.31,0.,-2.23)
	var offset:=Vector2i(-4,-4)
	check(pads.stamp(sheet,offset,heights,pos)>0,"Missing contact")
	var c:=sheet.get_pixel(1,1)
	check(c.r8==27 and c.g8==36 and c.b8==125,"Plot address overwritten")
	check(pivot(offset+Vector2i.ONE,c.a8).is_equal_approx(Vector2(-2.4,-2.2)),"Incorrect negative pivot")
	check(sheet.get_pixel(2,2).a8==53 and sheet.get_pixel(1,2).a8==19,"Track or orchard changed")
	check(sheet.get_pixel(2,1).a8==255,"Leaked across step")
	check(pads.stamp(sheet,offset,heights,Vector3(-4.,0.,-4.))==1,"Map corner")
	check(pads.stamp(sheet,offset,heights,Vector3(-1.,.5,-1.))==0,"Floating trunk")
	check(pads.stamp(sheet,offset,heights,Vector3.ZERO)==0,"Outside map")

func _initialize():
	run.call_deferred()

func run():
	test_grid()
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var v=current_scene.valley
	var texture=v.mat.get_shader_parameter("survey")
	check(texture==v.park.get_shader_parameter("survey"),"Lenses disagree")
	var sheet:Image=texture.get_image()
	var count:=0
	var cells:=0
	var plot:=0
	var pairs=v.mat.get_shader_parameter("lawn_pairs")
	check(pairs==v.park.get_shader_parameter("lawn_pairs"),"Different root pairs by lens")
	var shared:={}
	var enabled:=not OS.get_cmdline_user_args().has("clean_grove")
	for group in v.flora.catalog.values():
		for id in [2,3,4,5]:
			for tree:Transform3D in group.get(id,[]):
				var p:=tree.origin
				if v.kind(p.x,p.z)!=13 or absf(v.ground(p.x,p.z)-p.y)>.16:continue
				var base:=Vector2i(floori(p.x),floori(p.z))
				count+=1
				var ref:=Vector2(p.x,p.z).snapped(Vector2(.2,.2))
				for dz in range(-1,2):
					for dx in range(-1,2):
						var cell:=base+Vector2i(dx,dz)
						var uv:Vector2i=cell-v.offset
						if not Rect2i(Vector2i.ZERO,sheet.get_size()).has_point(uv):continue
						var sample:=sheet.get_pixelv(uv)
						if not enabled:
							check(sample.a8<101 or sample.a8>253,"Disabled contact present")
							continue
						if v.kind(cell.x,cell.y)!=13 or absf(v.ground(cell.x,cell.y)-v.ground(p.x,p.z))>.02:continue
						var dist:=(ref-Vector2(cell)-Vector2(.5,.5)).abs()
						if maxf(dist.x,dist.y)>1.12:continue
						check(sample.a8>=101 and sample.a8<=253,"Missing "+str(cell))
						if sample.a8>=245 and sample.a8<=253:
							var pair:Vector4=pairs[sample.a8-245]
							var delta:=Vector2(p.x,p.z)-Vector2(cell)
							check(minf(delta.distance_to(Vector2(pair.x,pair.y)),delta.distance_to(Vector2(pair.z,pair.w)))<.142,"Shared "+str(cell))
							shared[cell]=shared.get(cell,0)+1
						else:
							check(pivot(cell,sample.a8).distance_to(Vector2(p.x,p.z))<.142,"Misplaced "+str(cell))
						if sample.r8>=20:plot+=1
						cells+=1
	check(count>0 and (cells>0)==enabled,"Empty coverage")
	for cell in shared:check(shared[cell]==2,"Missing pair "+str(cell))
	print("LAWN stems ",count," shared ",shared.size()," contacts ",cells," packed plots ",plot," errors ",errors)
	quit(int(errors>0))

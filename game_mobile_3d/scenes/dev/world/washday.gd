extends RefCounted
## World-only. Reuse the 1996 yard batches and leave the studio recipes,
## collision shapes, inspector rows and the distant house shell at rest.
const Yards=preload("backyard.gd")
const BREEZE=Vector3(.45,0,.82)
# Local crosswind follows the Park Street frontage, still downwind of the mast.
const PARK_YAW=.55
var lines=[]
var banner:MeshInstance3D
var silk:ShaderMaterial
var in_wind=false

func raise_colors(school):
	var img=Image.create(120,65,false,Image.FORMAT_RGB8)
	for j in 13:
		img.fill_rect(Rect2i(0,5*j,120,5),Color("ae4035" if j%2==0 else "eee5d1"))
	img.fill_rect(Rect2i(0,0,48,35),Color("304970"))
	for row in 9:
		for column in 6-row%2:
			var x=4+column*8+4*(row%2)
			var y=2+roundi(row*3.75)
			img.fill_rect(Rect2i(x-1,y,3,1),Color("f5e8cb"))
			img.fill_rect(Rect2i(x,y-1,1,3),Color("f5e8cb"))
	img.generate_mipmaps()
	silk=ShaderMaterial.new()
	silk.shader=preload("park_flag.gdshader")
	silk.set_shader_parameter("stripes",ImageTexture.create_from_image(img))
	var fabric=QuadMesh.new()
	fabric.subdivide_width=19
	fabric.subdivide_depth=5
	banner=MeshInstance3D.new()
	banner.name="Park Street Colors"
	banner.mesh=fabric
	banner.material_override=silk
	banner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	banner.custom_aabb=AABB(Vector3(-.01,-1.66,-.34),Vector3(2.4,1.74,.68))
	var axis=BREEZE.normalized().rotated(Vector3.UP,PARK_YAW)
	school.get_parent().add_child(banner)
	banner.global_transform=Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),school.to_global(Vector3(-5.2,6.73,15.3))+axis*.060)

func flutter(eye:Vector3,forward:Vector3,overview:bool):
	var offset=banner.global_position-eye
	var d=offset.length()
	var watching=not overview and d<62. and offset.dot(forward)>d*.27-2.6
	if watching:nearby=true
	if not watching or quality==2:
		if in_wind:silk.set_shader_parameter("breeze",Vector2.ZERO)
		in_wind=false
		return
	in_wind=true
	var amount=(1.-smoothstep(34.,62.,d))*(1. if quality==0 else .43)
	silk.set_shader_parameter("breeze",Vector2(clock,amount))

var quality=0
var nearby=false
var clock=0.

class Rail:
	var home
	var frame:Transform3D
	var pivot:Vector3
	var axis:Vector3
	var center:Vector3
	var wind:float
	var phase:float
	var moved=false
	var clothes=[[],[],[],[],[]]
	var seams=[]
	var weights=[]
	var hinges=[]

	func _init(b,item):
		home=b
		frame=item.frame
		axis=frame.basis.x
		pivot=frame*Vector3(0,1.948,0)
		center=b.to_global(pivot)
		var crosswind=(b.global_basis*frame.basis.z).dot(BREEZE)
		wind=-signf(crosswind)*(.18+.82*absf(crosswind))
		phase=fposmod(center.dot(BREEZE)*.31,TAU)
		for i in 5:
			var z=.38 if i%2 else -.38
			hinges.append(frame*Vector3(0,Yards.CLIP,z))
			seams.append(frame*Vector3(0,Yards.fold(b.address,i),z))
			weights.append({"d":.68,"b":.84,"s":1.14,"t":1.0}[Yards.WASH[b.address][i][0]])
		var inv=frame.affine_inverse()
		for span in item.bins.values():
			var mesh:MultiMesh=b.shared_batches[span[4]]
			for j in range(span[0],span[1]):
				if roundi(mesh.get_instance_custom_data(j).g)!=b.CLOTH:continue
				var rest=mesh.get_instance_transform(j)
				if rest.basis.x.length()>1.1:continue # Both horizontal ropes stay taut.
				var local=inv*rest.origin
				# Sleeves can overlap the next piece in projection. Resolve
				# the rope first, then the nearest peg pair on that rope.
				var slot=1 if local.z>0. else 0
				for j2 in range(slot+2,5,2):
					if absf(local.x-Yards.PEG_X[j2])<absf(local.x-Yards.PEG_X[slot]):slot=j2
				clothes[slot].append([mesh,j,rest,local.y<Yards.fold(b.address,slot)])

	func reset():
		if not moved:return
		for group in clothes:
			for p in group:p[0].set_instance_transform(p[1],p[2])
		moved=false

	func swing(t:float,strength:float):
		# Pegs stay fixed. The second hinge follows the shoulder with a
		# small delay proportional to garment weight, including both cuffs.
		var pressure=.5+.5*sin(t*1.38+phase)
		for i in 5:
			var a=t-.124*i+phase
			var weight=weights[i]
			var wave=sin(a*(3.14+weight)+i*.19)+.42*sin(a*6.12+.73*i)
			var angle=wind*strength*weight*(.046+pressure*.108+(.022+pressure*.036)*wave)
			var hinge=hinges[i]
			var tilt=Basis(axis,angle)
			var turn=Transform3D(tilt,hinge-tilt*hinge)
			var lag=a-(.29-.12*weight)
			var tail_wave=sin(lag*(3.14+weight)+i*.19)+.42*sin(lag*6.12+.73*i)
			var bend=wind*strength*weight*(.024+.083*pressure)*(.25+tail_wave-.54*wave)
			var roll=Basis(axis,bend)
			var lower=turn*Transform3D(roll,seams[i]-roll*seams[i])
			for p in clothes[i]:p[0].set_instance_transform(p[1],(lower if p[3] else turn)*p[2])
		moved=true

func setup(yards,args):
	if DisplayServer.get_name()=="headless":return
	quality=2 if "still_cloth" in args else 0
	for row in yards:
		if row[0]=="Park-S" and "old_stripes" not in args:raise_colors(row[2])
		if not Yards.LINES.has(row[0]):continue
		for item in row[2].furniture_rows:
			if item.id=="creek.washline":lines.append(Rail.new(row[2],item))

func update(dt:float,eye:Vector3,forward:Vector3,overview:bool):
	clock+=dt
	nearby=false
	if banner:flutter(eye,forward,overview)
	for rail in lines:
		if overview or not rail.home.active:
			rail.reset()
			continue
		var offset:Vector3=rail.center-eye
		var d=offset.length()
		if d>=24. or offset.dot(forward)<d*.27-2.4:
			rail.reset()
			continue
		nearby=true
		if quality==2:rail.reset()
		else:rail.swing(clock,(1.-smoothstep(14.,24.,d))*(1. if quality==0 else .43))

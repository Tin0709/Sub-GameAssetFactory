extends RefCounted
## Original Holloway sweet corn. One 64² sheet, one material, one batch per tile.
## UV coordinates in source pixels, with inset to keep nearest sampling inside.
var ear_band=false
var count=0
var folds:Array[int]=[]
var st=SurfaceTool.new()
var ink=Image.create(64,64,false,Image.FORMAT_RGBA8)
const WHITE=Rect2(56,52,6,6)
const FLAG=Rect2(48,1,13,10)
const EAR=Rect2(40,2,6,11)
const STALK=Rect2(33,1,4,30)
const SILK=Rect2(41,16,6,6)

func paint():
	ink.fill(Color(0,0,0,0))
	ink.fill_rect(Rect2i(WHITE),Color.WHITE)
	for y in 30:
		for x in 4:
			var c=Color("465727").lerp(Color("78903d"),y/30.)
			if y%4==0:c=c.darkened(.087)
			elif x==2:c=c.lightened(.06)
			ink.set_pixel(33+x,1+y,c)
	for x in 22:
		var width=2 if x<2 or x>=18 else 3 if x<5 or x>=14 else 4
		if x>=20:width=1
		for y in range(4-width,4+width):
			var c=Color("527a35").lerp(Color("82a847"),floorf(x/5.)*.19)
			if y==4:c=c.lerp(Color("b7bf63"),.4)
			if y<3:c=c.darkened(.09)
			if y==4-width and x>=6:c=c.lightened(.075)
			ink.set_pixel(33+x,35+y,c)
	for y in 11:
		for x in 6:
			var skin=y<3+absi(x*2-5) or x==5
			var c=Color("618135") if x<3 else Color("93aa48")
			if not skin:c=Color("e7a138") if (x+2*y)%4==0 else Color("e7b24a")
			if y==10:c=Color("b7752f")
			ink.set_pixel(40+x,y+2,c)
	# Each branch shares a full pixel edge with its parent. The two
	# strips still read as a single crown when viewed edge-on.
	var flag=["......#......","....#####....","...##.#.##...","..##..#..##..",
		"###...#...###","#.#...#...#.#","..#...#...#..","......#......","......#......","......#......"]
	for y in flag.size():
		for x in 13:
			if flag[y][x]=="#":
				var color=Color("a57e36") if y<3 else Color("bc9f54")
				ink.set_pixel(48+x,1+y,color if x<7 else color.darkened(.095))
	var silk=[".####.",".####.",".###..","..###.","...#..","...##."]
	for y in silk.size():
		for x in 6:
			if silk[y][x]=="#":ink.set_pixel(41+x,16+y,Color("b97032") if y<3 else Color("d8a650"))
	# Far silhouette and the lightweight crossed-plane study share a sprite.
	for y in 34:
		for x in [15,16]:ink.set_pixel(x,y,ink.get_pixel(34,1+mini(29,y)))
	for j in 10:
		var side=1 if j%2==0 else -1
		var span=12 if j<7 else 8
		for i in span:
			var y=4+j*3+mini(i,5)-maxi(0,i-7)
			for h in (3 if i<span-2 else 2):
				ink.set_pixel(16+side*(i+1),y+h,ink.get_pixel(33+mini(21,i*2),38+h))
	for y in 7:
		for x in 3:ink.set_pixel(17+x+y/3,16+y,ink.get_pixel(41+x,2+y*3/2))
	ink.blit_rect(ink.get_region(Rect2i(FLAG)),Rect2i(0,0,13,10),Vector2i(9,34))
	# Folded strip for a distant group, roughly three plants across.
	for x in 30:
		var crest=12+int((x*7+x/4)%3)
		if x%9==2:crest+=2
		for y in crest:
			var tint=Color("536d2c") if y<7 else Color("809e3b") if y<14 else Color("ceaf50")
			ink.set_pixel(1+x,46+y,tint.darkened(.11 if (x/2+y/3)%4==1 else .0))
	# Nine small whorls share a crown. Richer troughs between rows,
	# broken ochre tips and no repeating outline around a 3 m tile.
	for y in 18:
		for x in 18:
			var band=y%6
			var c=Color(["597534","6a8c38","7c9e3e","87a544","78943e","658338"][band])
			var drift=posmod(x/2+3*(y/6)+x/7,5)
			if drift==0 and band<3:c=c.lerp(Color("92a84a"),.54)
			if drift==3 and band>=3:c=c.darkened(.085)
			if band==3 and x in [2,8,15]:c=Color("b7ae57")
			ink.set_pixel(34+x,45+y,c)
	ink.fix_alpha_edges()
	ink.generate_mipmaps()
	return ImageTexture.create_from_image(ink)

func face(a,b,c,d,rect:Rect2,kind:int,tint=Color.WHITE):
	var lo=rect.position+Vector2(.07,.07)
	var hi=rect.end-Vector2(.07,.07)
	var uv=[lo,Vector2(hi.x,lo.y),hi,Vector2(lo.x,hi.y)]
	var pts=[a,b,c,d]
	for i in [0,1,2,2,3,0]:
		st.set_color(tint.srgb_to_linear())
		st.set_uv(uv[i]/64.)
		st.set_uv2(Vector2(kind,1. if ear_band else 0.))
		st.set_normal(Vector3.UP)
		st.add_vertex(pts[i])
		count+=1

func box(a,b,width,depth,rect,tint=Color.WHITE,caps=true):
	var x=(b-a).normalized().cross(Vector3.FORWARD)
	if x.length_squared()<.01:x=(b-a).normalized().cross(Vector3.RIGHT)
	x=x.normalized()*width*.5
	var z=x.cross(b-a).normalized()*depth*.5
	var rim=[-x-z,x-z,x+z,-x+z]
	for j in 4:
		var u=rim[j]
		var v=rim[(j+1)%4]
		face(a+u,a+v,b+v,b+u,rect,0,tint.darkened(.085 if j%2 else 0.))
	if ear_band:
		face(b-x-z,b+x-z,b+x+z,b-x+z,WHITE,0,Color("c78937"))
	if caps:
		face(b-x-z,b+x-z,b+x+z,b-x+z,WHITE,0,tint)
		face(a-x-z,a+x-z,a+x+z,a-x+z,WHITE,0,tint)

func cross_cards(base,width,height,rect):
	for dir in [Vector3.RIGHT,Vector3.BACK]:
		var arm=dir*width*.5
		var end=base+Vector3.UP*height
		face(base-arm,base+arm,end+arm,end-arm,rect,3 if rect==FLAG else 2)

func folded(a,b,span,f0,f1,x,width,tint):
	# Two slopes joined along the lighter vein. Share both edge positions
	# across the bend to keep each blade closed under wind deformation.
	folds.append(count)
	face(a-span,b-span,b+Vector3.UP*f1,a+Vector3.UP*f0,Rect2(x,35,width,4),1,tint.darkened(.055))
	face(a+Vector3.UP*f0,b+Vector3.UP*f1,b+span,a+span,Rect2(x,39,width,4),1,tint)

func model(style:String,material):
	folds.clear()
	count=0
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if style!="C":
		var classic=style=="A"
		box(Vector3.DOWN*.04,Vector3.UP*1.88,.115,.115,STALK,Color.WHITE,false)
		for j in 9:
			var base=Vector3.UP*(.19+.178*j)
			var dir=Vector3.RIGHT.rotated(Vector3.UP,PI*.25*((j*3+1)%8))
			var side=dir.cross(Vector3.UP)
			var length=.63 if j<6 else .52 if j==6 else .415
			var joint=base+dir*length*.56+Vector3.UP*(.21+.014*j)
			var end=joint+dir*length*.44+Vector3.UP*(-.245 if j<3 else -.154 if j<7 else .087)
			if classic:
				box(base,joint,.195,.085,WHITE,Color("548037"))
				box(joint,end,.178,.08,WHITE,Color("84a946"))
			else:
				var span=(side+Vector3.UP*(.26 if j%2 else -.33)).normalized()*(.181 if j<7 else .155)
				var tint=Color("b3c590") if j<3 else Color.WHITE
				if j in [0,3,4,6,7,8]:
					var fold=.068 if j<7 else .056
					folded(base,joint,span,0.,fold,33,12,tint)
					folded(joint,end,span,fold,.015,45,10,tint)
				else:
					face(base-span,joint-span,joint+span,base+span,Rect2(33,35,12,8),1,tint)
					face(joint-span,end-span,end+span,joint+span,Rect2(45,35,10,8),1,tint)
		ear_band=true
		var ear=Vector3(.055,.94,.025)
		var head=ear+Vector3(.143,.36,.045)
		box(ear,head,.163,.152,EAR,Color.WHITE,false)

		cross_cards(head-Vector3.UP*.018,.128,.123,SILK)
		ear_band=false
		if classic:
			for j in [-1,0,1]:
				box(Vector3.UP*1.85,Vector3(.119*j,2.174-.11*abs(j),0.),.057,.05,WHITE,Color("dfb65d"))
		else:cross_cards(Vector3.UP*1.82,.364,.346,FLAG)
	var full=count
	cross_cards(Vector3.DOWN*.036,1.315,2.201,Rect2(0,0,32,44))
	st.index()
	var data=st.commit_to_arrays()
	var mesh=ArrayMesh.new()
	var indices=data[Mesh.ARRAY_INDEX]
	var far=indices.slice(full)
	if full>0:data[Mesh.ARRAY_INDEX]=indices.slice(0,full)
	var lods={.052:far} if full>0 else {}
	if not folds.is_empty():
		# Flatten each pair of half-blades into a single quad at middle distance.
		# Keep the outside vertices and their original atlas coordinates.
		var middle=PackedInt32Array()
		var cursor=0
		for start in folds:
			middle.append_array(indices.slice(cursor,start))
			for corner in [0,1,8,8,10,0]:
				middle.append(indices[start+corner])
			cursor=start+12
		middle.append_array(indices.slice(cursor,full))
		lods[.027]=middle
		mesh.set_meta("mid_indices",middle)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
	mesh.surface_set_material(0,material)
	mesh.set_meta("far_indices",far)
	return mesh

# Stands cover up to 9 m² of corn or 18 m² of wheat. The two crossed strips and
# leaf crown share a single mesh, also used by partial rows at the edges.
func skyline(grove,world,material,species:=7):
	var root=Node3D.new()
	grove.add_child(root)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	cross_cards(Vector3.DOWN*.14,3.,2.29,Rect2(1,46,30,16))
	face(Vector3(-1.5,1.48,-1.5),Vector3(1.5,1.48,-1.5),
		Vector3(1.5,1.48,1.5),Vector3(-1.5,1.48,1.5),Rect2(34,45,18,18),1)
	st.index()
	var cluster=st.commit()
	cluster.surface_set_material(0,material)
	var cells={}
	var stride:int=world.span.x
	var land:PackedByteArray=world.land
	var heights:PackedFloat32Array=world.top
	var used=PackedByteArray()
	used.resize(heights.size())
	# Scan only hits in the packed survey. Wheat can span six metres along
	# a drill, keeping the same three-metre cross section and splitting on terraces, borders and changes of row direction.
	var hit=land.find(species)
	while hit>=0:
		var i:int=hit/3
		var crop=hit%3==0
		hit=land.find(species,hit+1)
		if not crop or used[i]:continue
		var x:=i%stride
		var z:=i/stride
		var east_west=land[3*i+2]>127
		var width=1
		var depth=1
		for j in range(1,mini(6 if species==6 and east_west else 3,stride-x)):
			var at=i+j
			if used[at] or land[3*at]!=species or heights[at]!=heights[i] or (land[3*at+2]>127)!=east_west:break
			width+=1
		for row in range(1,mini(6 if species==6 and not east_west else 3,world.span.y-z)):
			var clear_row=true
			for j in width:
				var at=i+row*stride+j
				if used[at] or land[3*at]!=species or heights[at]!=heights[i] or (land[3*at+2]>127)!=east_west:
					clear_row=false
					break
			if not clear_row:break
			depth+=1
		for row in depth:
			for j in width:used[i+row*stride+j]=1
		var p=Vector3(world.offset.x+x+width*.5,heights[i],world.offset.y+z+depth*.5)
		var key=Vector2i(floori(p.x/75.),floori(p.z/75.))
		if not cells.has(key):cells[key]=[]
		var span=Vector3(width/3.,1.,depth/3.)
		cells[key].append(Transform3D(Basis(Vector3.UP,0. if east_west else PI*.5).scaled(span),p))
	for cell in cells:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=cluster
		mm.instance_count=cells[cell].size()
		for j in mm.instance_count:
			var stand:Transform3D=cells[cell][j]
			var p=stand.origin
			# Share the same stress field as the close plants on both dates.
			var pigment=preload("corn_rows.gd").pigment(p,false,true)
			stand.basis.y*=1.04-.43*pigment.g+.035*pigment.r
			if species==6:stand.basis.y*=.52
			mm.set_instance_transform(j,stand)
			mm.set_instance_custom_data(j,pigment)
		var patch=MultiMeshInstance3D.new()
		patch.multimesh=mm
		patch.visibility_range_end=348.
		patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(patch)
	return root

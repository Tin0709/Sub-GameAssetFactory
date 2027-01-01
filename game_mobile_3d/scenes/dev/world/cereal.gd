extends RefCounted
## UV.x=1.25 marks crops, 1.3125 all rush parts. Above 1.33 is cutout grass. The wind mask uses height from the
## soil for *all* organs, including where the blade and stem meet.
static func point(st:SurfaceTool,pos:Vector3,col:Color,scale:float,kind:float,normal:=Vector3.UP):
	st.set_normal(normal)
	st.set_uv(Vector2(kind,maxf(0.,pos.y)*scale))
	st.set_color(col)
	st.add_vertex(pos)

static func ribbon(st,p,q,span,tip,a,b,scale,kind:=1.25,normal:=Vector3.UP,fold:=0.):
	for i in [0,1,2,2,3,0]:
		var width=tip if i>=2 else span
		var side=1. if i==1 or i==2 else -1.
		# Roll the two margins around the same sky cone. Interpolated normals
		# round the light across a blade without splitting its silhouette.
		var edge:Vector3=normal
		if fold>0. and normal.y<1.:
			edge=normal.rotated(Vector3.UP,-side*.58*fold)
		point(st,(p if i<2 else q)+width*side,a if i<2 else b,scale,kind,edge)

# Sedge and cattail. Twin strips share one wind mask from the lake
# bed to the starchy heads. Leaves bend out in two distinct planes.
const CATTAIL_TOP:=1.04+.246+.059

# Map-independent. The caller supplies metres from the bed to the actual
# surface. Keep stem spacing fixed as the submerged section grows.
static func cattail_scale(depth:float,exposed:float,seed_bits:int)->Vector3:
	var variation:=.14*(float((seed_bits>>10)&255)/255.-.5)
	var width:=.96+.08*float((seed_bits>>18)&63)/63.
	return Vector3(width,(depth+exposed+variation)/CATTAIL_TOP,width)

static func rushes(spikes:bool,tilt:=0.,fold:=0.)->ArrayMesh:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (8 if spikes else 6):
		var dir=Vector3(cos(i*2.4),0,sin(i*2.4))
		var side=Vector3(dir.z,0,-dir.x)
		var foot=dir*(.105 if i%2 else .148)
		var tip=Color(["b4c75a","819944","d8be54","859d38"][i%4]).srgb_to_linear()
		var length=[.65,.81,.57,1.13,.85,.6,1.05,.91][i]*(1. if spikes else .79)
		var radius=.147 if i==3 or i==6 else .24+i*.021
		var width=side*(.0625 if i%2 else .078125)
		var joint=foot+Vector3.UP*(length*.7)+dir*radius*.29
		var end=foot+Vector3.UP*length+dir*radius
		var mid=(tip*.64).lerp(tip*Color(.48,.54,.61,1.),fold)
		var bend=(tip*.78).lerp(mid,fold) if fold<1. else mid
		var normal=(Vector3.UP+dir*tilt).normalized()
		ribbon(st,foot-Vector3.UP*.045,joint,width*.7,width,Color("344322").srgb_to_linear(),mid,.66,1.3125,normal,fold)
		ribbon(st,joint,end,width,width*.86,bend,tip,.66,1.3125,normal,fold)
	if spikes:
		for i in 2:
			var root=Vector3(-.15,0,-.13) if i==0 else Vector3(.106,0,.102)
			var foot=root-Vector3.UP*.045
			var stem=root*1.32+Vector3.UP*(1.04 if i==0 else .82)
			var end=stem+Vector3.UP*(.246 if i==0 else .185)
			for side in [Vector3.RIGHT,Vector3.FORWARD]:
				ribbon(st,foot,stem,side*.025,side*.025,Color("3a431b").srgb_to_linear(),Color("a29b51").srgb_to_linear(),.66,1.3125)
				ribbon(st,stem,end,side*.0625,side*.0625,Color("512c21").srgb_to_linear(),Color("9c5f2f").srgb_to_linear(),.66,1.3125)
				ribbon(st,end,end+Vector3.UP*.059,side*.024,side*.024,Color("bc8643").srgb_to_linear(),Color("ecd480").srgb_to_linear(),.66,1.3125)
	st.index()
	return st.commit()

# Flat ends and whole colour bands. Keep the same budgets as the old
# triangular leaves, including on the close gameplay camera.
static func wheat(st,base,axis,h,c,slot):
	var foot=base-Vector3.UP*.04
	var joint=base+Vector3.UP*snappedf(h,.0625)+axis*.0625
	if slot<4:
		var side=Vector3(axis.z,0.,-axis.x)
		ribbon(st,foot,joint,side*.035,side*.035,c*.34,c*.81,1.)
		var gold=Color("f7c35a" if slot%2==0 else "ecaf50").srgb_to_linear()
		ribbon(st,joint,joint+Vector3.UP*.1875,side*.0625,side*.0625,gold*.84,Color("ffe69b").srgb_to_linear(),1.)
	elif slot<9:
		ribbon(st,foot,joint+axis*.125,axis*.072,axis*.0625,c*.39,c*.97,1.)

static func maize(st):
	var gold=Color("dca357").srgb_to_linear()
	var green=Color("8a922f").srgb_to_linear()
	var ridge=Color("ccbe59").srgb_to_linear()
	# Crossed stem, then the seven leaf collars and the ear. All
	# neighbouring bands use one wind weight at their common edge.
	for axis in [Vector3.RIGHT,Vector3.FORWARD]:
		ribbon(st,Vector3.DOWN*.045,Vector3.UP*1.9375,axis*.0625,axis*.0625,green*.31,green,.5)
		ribbon(st,Vector3.UP*1.9375,Vector3.UP*2.125,axis*.0625,axis*.0625,gold*.79,ridge,.5)
	for j in 7:
		var root=Vector3.UP*(.25+.1875*j)
		var dir=Vector3.RIGHT.rotated(Vector3.UP,PI*.25*((3*j)%8))
		var side=dir.cross(Vector3.UP)
		var color=Color("395024").lerp(Color("91b643"),j*.14).srgb_to_linear()
		var elbow=root+dir*.3125+Vector3.UP*.25
		ribbon(st,root,elbow,side*.09375,side*.125,color*.58,color,.5)
		if j<6:
			ribbon(st,elbow,elbow+dir*.25-Vector3.UP*.125,side*.125,side*.09375,color,color*1.12,.5)
		if j==4:
			var high=root+dir*.125+Vector3.UP*.375
			ribbon(st,root,high,side*.0625,side*.0625,green*.74,ridge,.5)
			ribbon(st,root,high,dir*.0625,dir*.0625,green*.63,gold,.5)

# Reuse vertices, normals, colours and wind weights for the far cut.
static func cut(all:PackedInt32Array,crop:int):
	var far=PackedInt32Array()
	if crop==7:
		assert(all.size()==38*3)
		far.append_array(all.slice(0,8*3))
		# Keep four intact leaves. The fifth collar precedes the ear.
		for start in [12,20,24,32]:far.append_array(all.slice(start*3,(start+4)*3))
	elif crop==6:
		assert(all.size()==26*3)
		far.append_array(all.slice(0,12*3))
		far.append_array(all.slice(16*3,22*3))
	elif crop==8:
		assert(all.size()==16*3)
		far=all.slice(0,24)
	return far

static func ranges(mesh:ArrayMesh,crop:int):
	if crop<6 or crop>8:return mesh
	var surface=mesh.surface_get_arrays(0)
	var far=cut(surface[Mesh.ARRAY_INDEX],crop)
	var lod=ArrayMesh.new()
	lod.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface,[],{.053:far})
	return lod

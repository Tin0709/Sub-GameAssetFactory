extends RefCounted
## Trunk and main boughs are part of all detail levels. Remove only
## small shoots and bark at distance, keeping the same silhouette.
const Ecology=preload("ecology.gd")
var g
var bark:Color
var core:int

func build(grove,id:int)->ArrayMesh:
	g=grove
	g.batch=SurfaceTool.new()
	g.batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	bark=Color("70452f") if id>=8 else Color(["60412f","70442a","674932","5f4531","ad9d78","6a4932","645043"][id])
	if id<8:g.timber(0,3.,0,.55,7.39,.55,bark)
	if id>=8:fruit_tree(id)
	elif id<2:pine(id)
	elif id>=3 and id<=5 and g.forking:forked(id)
	elif id<6:hardwood(id)
	elif g.weathered:storm()
	else:
		g.timber(.04,7.,0,.31,1.85,.38,bark.lightened(.07))
		for j in 4:
			var s=1. if j%2 else -1.
			g.timber(.52*s,2.2+j,.08,1.26,.27,.3,bark.darkened(.15))
			g.timber(.97*s,2.48+j,.08,.21,.53,.23,bark)
		core=0
	if id>=8 and g.orchard_flare:flare(id)
	else:g.timber(0,.17,0,.77,.65,.74,bark.darkened(.24))
	if id<8:
		g.timber(.218,1.62,.21,.215,3.08,.195,bark.darkened(.16))
		g.timber(-.219,.79,-.219,.222,1.78,.219,bark.darkened(.12))
	g.batch.index()
	var data=g.batch.commit_to_arrays()
	# Keep warm autumn foliage eligible for cutaway regardless of green ratio.
	var coords=data[Mesh.ARRAY_TEX_UV]
	var colors=data[Mesh.ARRAY_COLOR]
	var points=data[Mesh.ARRAY_VERTEX]
	var stepped=g.map!=null and g.map.cover_profile!=null and g.map.cover_profile.block_planting
	for index in coords.size():
		if coords[index].x>.5:continue
		var c=colors[index]
		if id>=8 and c.r>.32:
			# All three shades of fruit, including the darker red apples.
			coords[index]=Vector2(-.42,0.)
		elif coords[index].x==-.25 or c.g>c.r or (id==5 and c.g>c.b*4.8):
			# Pruned trees have limbs just above eye level. The free
			# camera can move beneath them without entering the crown.
			coords[index]=Vector2(-.3 if id>=8 else -.25,1. if id<2 else 0.)
			# Work in tree space so near and far share the same steps.
			# Keep the fruit, bark and breakaway branches untouched.
			if stepped:
				points[index]=points[index].snapped(Vector3.ONE*.125)
		elif id>=8:coords[index]=Vector2(.125,coords[index].y)
	data[Mesh.ARRAY_TEX_UV]=coords
	var full=data[Mesh.ARRAY_INDEX]
	if stepped:separate_shelves(points,full,coords)
	data[Mesh.ARRAY_VERTEX]=points
	var mesh=ArrayMesh.new()
	var lods={}
	if core>0:lods[.18]=full.slice(0,core*36)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
	return mesh

# Quantizing two overlapping shelves can leave two different leaf colours
# competing for the same pixels. Extend only the later shelf at the shared
# plane, in whole steps. The far mesh is a prefix, so it stays identical.
func separate_shelves(points:PackedVector3Array,ids:PackedInt32Array,uv:PackedVector2Array):
	var placed:Array[AABB]=[]
	var rest=points.duplicate() # Several triangles reuse each corner.
	var n=0
	while n<ids.size():
		var tag=uv[ids[n]].x
		if tag<-.1 and tag>-.36:
			var box=AABB(points[ids[n]],Vector3.ZERO)
			for k in range(n,n+36):box=box.expand(points[ids[k]])
			var lo=box.position
			var hi=box.end
			var changed=true
			while changed:
				changed=false
				for other in placed:
					if not AABB(lo,hi-lo).intersects(other):continue
					for axis in 3:
						if lo[axis]==other.position[axis]:
							lo[axis]-=.125
							changed=true
						if hi[axis]==other.end[axis]:
							hi[axis]+=.125
							changed=true
			placed.append(AABB(lo,hi-lo))
			for k in range(n,n+36):
				var i=ids[k]
				var p=rest[i]
				for axis in 3:
					p[axis]=lo[axis] if p[axis]==box.position[axis] else hi[axis]
				points[i]=p
		elif tag<-.36:
			# The centre fruit under a limb hangs from its new bottom
			# plane. Outer fruit sit on the sides of the limb.
			var fruit=AABB(points[ids[n]],Vector3.ZERO)
			for k in range(n,n+36):fruit=fruit.expand(points[ids[k]])
			var center=fruit.get_center()
			if maxf(absf(center.x),absf(center.z))<2.:
				var bottom=INF
				for leaf in placed:
					if leaf.intersects(fruit):bottom=minf(bottom,leaf.position.y)
				if is_finite(bottom):
					for k in range(n,n+36):
						var i=ids[k]
						points[i].y=rest[i].y+(bottom-center.y)-fruit.size.y*.11
		n+=12 if tag>1.5 else 36

# A broken leader over a living collar. The two primary limbs spring
# from different heights and planes. End grain only where the bark tore.
func splinter(start:Vector3,end:Vector3,root:float,tip:float,color:Color,clearance:=0.):
	# A squared shaft, tapered towards the fracture. The join is
	# embedded in the previous section, so no exposed axis-aligned cap.
	var span=end-start
	var axis=span.abs().max_axis_index()
	var up=span.normalized()
	var edge=(Vector3.FORWARD if axis==1 else Vector3.UP).cross(up).normalized()
	var frame=Basis(edge,up,edge.cross(up))
	var c=color.srgb_to_linear()
	var a=g.base.get_mesh_arrays()
	for index in a[Mesh.ARRAY_INDEX]:
		var p:Vector3=a[Mesh.ARRAY_VERTEX][index]
		var t=p.y+.5
		var w=lerpf(root,tip,t)
		var normal:Vector3=a[Mesh.ARRAY_NORMAL][index]
		if normal.y==0.:normal.y=(root-tip)*.5/span.length()
		g.batch.set_normal((frame*normal).normalized())
		g.batch.set_uv2(Vector2(clearance,0.))
		g.batch.set_uv(Vector2(.0625 if clearance>0. else 0.,[-1.,0.,-2.][axis]))
		g.batch.set_color(c*(.81+.19*t))
		g.batch.add_vertex(start+span*t+frame*Vector3(p.x*w,0.,p.z*w))

func storm():
	var pale=Color("89664e")
	var split=Color("bc965c")
	var twig=Color("604334")
	splinter(Vector3(0.,6.31,0.),Vector3(.16,7.83,-.19),.485,.293,pale)
	splinter(Vector3(0.,4.96,0.),Vector3(-.26,5.48,-1.28),.34,.262,bark,4.76)
	splinter(Vector3(-.26,5.38,-1.25),Vector3(-.39,6.56,-1.92),.27,.147,twig,4.76)
	splinter(Vector3(0.,3.58,0.),Vector3(1.31,3.86,.07),.38,.294,bark,3.37)
	splinter(Vector3(1.23,3.77,.06),Vector3(1.84,4.6,.47),.312,.239,bark,3.37)
	splinter(Vector3(1.78,4.52,.42),Vector3(2.64,4.87,.53),.241,.164,twig,3.37)
	splinter(Vector3(-.08,5.78,.045),Vector3(-.9,6.44,.31),.266,.181,twig,5.58)
	core=8
	splinter(Vector3(1.8,4.54,.44),Vector3(1.85,5.31,.63),.151,.094,pale,3.37)
	splinter(Vector3(-.25,5.46,-1.24),Vector3(-.68,5.51,-1.95),.175,.119,pale,4.76)
	splinter(Vector3(.02,2.58,.04),Vector3(-.23,2.78,.74),.264,.173,twig,2.42)
	splinter(Vector3(.204,7.63,-.2),Vector3(.231,8.15,-.231),.132,.081,split)
	splinter(Vector3(-.163,6.36,.092),Vector3(-.216,7.052,.22),.193,.112,split)
	splinter(Vector3(-.22,2.76,.72),Vector3(-.3,2.809,.834),.134,.091,split,2.42)
	splinter(Vector3(2.56,4.835,.5),Vector3(2.83,5.02,.49),.108,.052,split,3.37)

func flare(id:int):
	# Roots are part of the same near mesh. The main post and walkable
	# aisle still use the existing StreetKit collision.
	g.timber(0,.032,0,.637,.538,.62,bark.darkened(.16))
	if g.orchard_flare==1:
		g.timber(.035,-.067,.024,.85,.386,.79,bark.darkened(.21))
		return
	var side=1. if id==8 else -1.
	if g.orchard_flare==3:
		for i in 4:
			var out=Vector3.RIGHT.rotated(Vector3.UP,PI*.5*i).snapped(Vector3.ONE)
			var lateral=out.cross(Vector3.UP)*side
			var top=out*.22+lateral*[.128,.056,-.105,-.11][i]
			top.y=[.245,.195,.274,.132][i]
			var toe=out*[.475,.457,.406,.363][i]+lateral*[.088,.095,-.038,-.167][i]
			toe.y=-.26
			spur(toe,top,[.19,.183,.21,.15][i],bark.darkened(.098+i*.03))
		return
	g.timber(.346*side,-.044,.107,.336,.410,.291,bark.darkened(.164))
	g.timber(-.348*side,-.032,-.113,.279,.44,.247,bark.darkened(.245))
	g.timber(.057,-.075,-.369,.233,.363,.373,bark.darkened(.173))
	g.timber(-.11,-.057,.326,.296,.298,.314,bark.darkened(.225))

# Short angular buttresses. Shear a square post and apply the inverse
# transpose to its side normals. Sink the toe through the orchard pad.
func spur(toe:Vector3,top:Vector3,width:float,paint:Color):
	var mesh=g.base.get_mesh_arrays()
	var axis=(top-toe)/(top.y-toe.y)
	g.batch.set_color(paint.srgb_to_linear())
	g.batch.set_uv(Vector2.ZERO)
	for index in mesh[Mesh.ARRAY_INDEX]:
		var point:Vector3=mesh[Mesh.ARRAY_VERTEX][index]
		var normal:Vector3=mesh[Mesh.ARRAY_NORMAL][index]
		if normal.y==0.:normal.y=-normal.dot(axis)
		g.batch.set_normal(normal.normalized())
		g.batch.set_uv2(Vector2(point.x,point.y))
		g.batch.add_vertex(toe.lerp(top,point.y+.5)+Vector3(point.x,0.,point.z)*width)

func fruit_tree(id:int):
	# Low open centre, with four fruiting limbs and a pruned leader.
	var leaf=Color("6b9038" if id==8 else "648645")
	var flesh=Color("c93722" if id==8 else "ed8c43")
	g.timber(0,1.26,0,.493,2.86,.492,bark)
	g.timber(0,3.21,0,2.21,2.02,2.15,leaf.darkened(.18))
	g.timber(.16,4.28,-.05,1.61,1.,1.64,leaf)
	for i in 4:
		var a=i*PI*.5
		var x=cos(a)
		var z=sin(a)
		var h=2.65+.19*((i+id)%3)
		g.timber(x*.518,1.79,z*.518,.238+absf(x)*1.03,.28,.237+absf(z)*1.03,bark)
		g.timber(x*.956,2.04,z*.956,.262,.73,.265,bark.darkened(.07))
		g.timber(x*1.386,h,z*1.386,1.81,1.357,1.82,leaf.darkened(.17-.036*i))
		g.timber(x*1.187-z*.514,h+.728,z*1.187+x*.514,1.428,1.14,1.39,leaf)
	core=19
	for i in 4:
		var a=i*PI*.5
		var v=Vector3(cos(a),0,sin(a))
		var b=Vector3(-v.z,0,v.x)
		var h=2.65+.19*((i+id)%3)
		var p=v*1.386+Vector3.UP*h
		g.timber((p+b*.813).x,h-.128,(p+b*.813).z,.946,1.032,.913,leaf.darkened(.21))
		for j in 3:
			var spot=p+v*(.907 if j!=1 else .443)+b*(.513*j-.57)
			spot.y+=(-.706 if j==1 else .192*sin(i+j)-.317)
			g.timber(spot.x,spot.y,spot.z,.178,.194,.181,flesh.darkened(.054*((i+j)%3)))
		for s in [-1,1]:Ecology.frond(g.batch,p+v*.648+b*.584*s,a+s*.394,1.097,.871,leaf.lightened(.068))

func pine(id:int):
	var shadow=Color("234c39" if id==0 else "2c5342")
	var sun=Color("769748" if id==0 else "679154")
	var wide=1. if id==0 else 1.16
	g.timber(0,8.57,0,.294,4.33,.308,bark.darkened(.15))
	for j in 7:
		var a=j*2.399+id
		var r=(2.29-j*.28)*wide
		var y=3.27+j*1.24
		var hue=shadow.lerp(sun,.07+j*.114)
		g.timber(.127*cos(a),y,.142*sin(a),r*1.71,.94+j*.049,r*1.54,hue)
		g.timber(.34*r*cos(a),y+.31,.34*r*sin(a),1.26*r,.94,1.35*r,hue.darkened(.115))
	g.timber(0,11.48,0,.54,1.21,.51,sun)
	core=17
	for j in 6:
		var y=3.27+j*1.24
		var r=(2.29-j*.28)*wide
		for s in 2:
			var a=2.399*j+id+1.78+s*2.45
			var hue=shadow.lerp(sun,.135+j*.115+s*.14)
			var v=Vector3(cos(a)*r*.81,y-.25+s*.31,sin(a)*r*.77)
			g.timber(v.x,v.y,v.z,.69*r,.67,.73*r,hue)
			for sign_side in [-1,1]:
				Ecology.frond(g.batch,v+Vector3.UP*.14,a-PI*.5+sign_side*.58,1.26+r*.3,.51+r*.33,hue)
	for j in 4:
		var s=1. if j%2==1 else -1.
		g.timber(.57*s,2.8+j*1.24,0,1.33,.215,.21,bark.darkened(.15))

# Four leaders, each carrying an inner shelf and an upper crown. The
# distant mesh keeps all forks, including the gaps between their tips.
# Entries are attachment height, shoot xyz and shelf width/depth/height.
const LEADERS={
	3:[[3.93,-2.32,5.27,.23,2.65,3.15,1.85],[4.56,.69,5.73,-2.13,3.37,2.6,1.98],
		[5.08,1.94,6.32,1.43,3.07,2.93,2.43],[6.12,-.58,8.06,.42,3.44,3.1,2.24]],
	4:[[3.82,-2.39,5.57,-.77,2.43,2.79,1.68],[4.31,.52,6.31,2.25,2.64,2.51,1.94],
		[4.98,2.11,7.37,-1.18,2.73,3.05,1.9],[6.07,-.62,9.04,.21,2.8,2.48,2.35]],
	5:[[4.4,-2.42,5.94,1.1,2.78,2.61,1.69],[4.91,1.51,5.43,1.61,2.59,2.67,1.91],
		[5.14,-.37,6.69,-2.27,3.74,2.45,2.23],[5.93,.93,8.32,.47,3.33,2.81,2.25]]
}

func forked(id:int):
	var hue=Color(["567732","94ad56","bd863b"][id-3])
	var wood=bark if id!=4 else Color("b4a682")
	var shelves=[]
	for j in 4:
		var spec=LEADERS[id][j]
		var base=Vector3(0,spec[0],0)
		var center=Vector3(spec[1],spec[2],spec[3])
		var size=Vector3(spec[4],spec[6],spec[5])
		# Broad lower skirts; offset the spreading leaders independently.
		if id==5:
			center.x*=.94
			center.z*=.93
			center.y+=[-.45,.47,.28,-.04][j]
		elif id==4:
			center.z*=.93
			center.y+=[.06,-.3,-.31,-.19][j]
		size*=Vector3(1.07,1.04,1.05) if id!=3 else Vector3(1.11,.91,1.12)
		splinter(base,center,.43 if j<3 else .49,.224,wood.darkened(.12 if j<2 else 0.))
		var col=hue.darkened(.37-.065*j)
		var lift=Vector3(-.26*center.x,size.y*.69,-.18*center.z)
		lift.y*=1.06 if j%2==0 else .94
		if id==5 and j==0:
			center+=Vector3(.16,.37,.08)
			lift.y+=.29
		if j==3:lift.x-=.43
		var peak=center+lift
		g.timber(center.x,center.y,center.z,size.x,size.y,size.z,col,true)
		g.timber(peak.x,peak.y,peak.z,size.x*.81,size.y*.71,size.z*.88,hue.darkened(.235-.081*j),true)
		shelves.append([center,size,peak])
	core=13
	# Stagger hanging fringes instead of wrapping the whole trunk.
	for j in 4:
		var center:Vector3=shelves[j][0]
		var size:Vector3=shelves[j][1]
		var heading=atan2(center.z,center.x)
		var peak:Vector3=shelves[j][2]
		var offset_dir=Vector3(cos(heading+.74),0.,sin(heading+.74))
		var shoulder=peak+offset_dir*size*.39
		shoulder.y+=.27 if j in [1,3] else -.23
		g.timber(shoulder.x,shoulder.y,shoulder.z,1.44,1.17,1.38,hue.darkened(.19-.056*j),true)
		for k in 3:
			var a=heading+[-1.28,.12,1.39][k]
			var side=Vector3(cos(a),0.,sin(a))
			var offset=side*size*.446
			var bud=center+offset
			bud.y+=size.y*[.23,-.366,.363][(j+k)%3]
			var w=1.16+float((2*k+j)%4)*.14
			bud.y+=.28 if k==0 else -.12
			var color=hue.darkened(.33-.064*j+.084*(center.y-bud.y))
			if id==5 and k==0:color=color.lerp(Color("d99b38"),.33)
			if id==4 and k==2:color=color.lerp(Color("c4cc63"),.19)
			w*=.89
			if k==1:
				bud.y=center.y+.095
				bud+=offset*.14
			elif k==2:bud.y-=.39
			else:bud-=offset*.115
			g.timber(bud.x,bud.y,bud.z,w,1.26 if id!=4 else 1.08,w*.88,color,true)
			for sign_side in [-1.,1.]:
				if k==2 and sign_side>0.:continue
				var direction=a+sign_side*.78-PI*.5
				var reach=1.32+.14*((j+k)%3)
				reach*=.76+.12*k
				Ecology.frond(g.batch,bud+Vector3.UP*.162,direction,1.77,reach,color)
	# Short limbs fork inside the visible skirt, away from walkways.
	for j in 3:
		var center:Vector3=shelves[j][0]
		var base=center.lerp(Vector3(0,LEADERS[id][j][0],0),.52)
		splinter(base,center+Vector3(-.42*center.z,-.41,.42*center.x),.228,.16,wood.darkened(.1))

func hardwood(id:int):
	var col=Color(["739537","55742a","90a952","be893a"][id-2])
	var width=[1.,1.11,.87,.95][id-2]
	var tall=[1.,.91,1.08,.93][id-2]
	g.timber(0,6.83*tall,0,4.25*width,4.21*tall,4.08*width,col.darkened(.26))
	for j in 11:
		var a=2.4*j+id*.68
		var r=(2.76-j*.171)*width
		var side=(2.37+sin(a*2.)*.42)*width
		var v=Vector3(r*cos(a),(5.12+j*.465)*tall,r*sin(a))
		g.timber(v.x,v.y,v.z,side,(2.36+.49*cos(a))*tall,side*.93,col.darkened(.394-j*.036))
	core=13
	for j in 5:
		var a=2.4*j+id*.68
		var r=(2.76-j*.171)*width
		var v=Vector3(r*cos(a),(5.12+j*.465)*tall,r*sin(a))
		var y=(3.78+j*.411)*tall
		g.timber(v.x*.32,y,0,absf(v.x)*.64+.36,.39,.37,bark.darkened(.16))
		g.timber(v.x*.64,y+.36,v.z*.34,.382,1.12,absf(v.z)*.68+.38,bark)
	for j in 11:
		var a=2.4*j+id*.68
		var r=(2.76-j*.171)*width
		var v=Vector3((r+.86)*cos(a),(4.54+j*.445)*tall,(r+.86)*sin(a))
		var hue=col.darkened(.28-j*.029)
		g.timber(v.x,v.y,v.z,1.28,1.17,1.38,hue)
		for s in [-1,1]:
			Ecology.frond(g.batch,v+Vector3.UP*.09,a-PI*.5+s*.69,2.14,1.62,hue)

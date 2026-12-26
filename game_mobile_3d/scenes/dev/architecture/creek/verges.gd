extends RefCounted
var v
var p
var w
var r
func y(x,z):return v.elevation(x,z)
func post(x,z,h=1.36):
	var h0=y(x,z)
	p.box(x,h0+h*.5-.224,z,.187,h+.46,.191,"755132")
	p.box(x,h0+h-.034,z,.195,.124,.199,"af8855")

func line(a,b,wide=.132):
	var delta=b-a
	var side=delta.cross(Vector3.UP).normalized()
	p.batch(Transform3D(Basis(side,side.cross(delta.normalized()),-delta.normalized()).scaled_local(Vector3(wide,.161,delta.length()+.072)),(a+b)*.5),Color("a7804a"))
func fence(a,b,n,gap=-1):
	var prev
	for j in n+1:
		var loc=a.lerp(b,float(j)/n)
		var t=Vector3(loc.x,y(loc.x,loc.y),loc.y)
		post(loc.x,loc.y,1.5 if j in [gap,gap+1] else 1.236)
		if j and j!=gap+1:
			for y0 in [.56,1.071]:line(prev+Vector3.UP*y0,t+Vector3.UP*y0)
			var mid=prev.lerp(t,.5)
			p.wall(mid.x,mid.y+.34,mid.z,absf(prev.x-t.x)+.219,1.73,absf(prev.z-t.z)+.21)
		prev=t

func shrub(x,z,s):
	for j in 4:
		var a=x+r.randf_range(-s,s)
		var b=z+r.randf_range(-s,s)
		var h=s*r.randf_range(.46,1.11)
		p.box(a,y(a,b)+h*.31,b,s*.95,h,s*.944,["697b31","486329","869438","748a38"][j])

func fill(site,sector,damage):
	v=site
	p=sector
	w=damage
	r=p.rng
	# The deck sits on a flat bench across the two floodplain approaches.
	for side in [-1.,1.]:
		p.box(56+side*1.262,.072,66,.216,.231,20.66,"714a29")
		p.wall(56+side*1.344,.653,66,.176,1.64,20.46)
		for j in 6:post(56+side*1.344,56+j*4,1.34)
		for h in [.679,1.198]:p.box(56+side*1.344,h,66,.147,.164,20.323,"aa7541")
	for j in 51:p.box(56,.006,56+j*.4,2.612,.176,.384,["a37742","93663b","ab7c41"][j%3])
	p.wall(56,-.102,66,2.71,.388,20.48)
	for x in range(-97,202,4):
		if abs(x-56)>3:
			p.wall(x,1.1,v.stream(x),4.01,3.1,7.)
		if abs(x-56)<4:continue
		var z=v.stream(x)
		for j in 4:
			var a=x+r.randf_range(-2.,2.)
			var b=z+r.randf_range(3.7,7.5)*(-1 if j%2 else 1)
			var size=r.randf_range(.287,1.277)
			p.box(a,y(a,b),b,size,.728*size,.793*size,["8b8b77","676762","968c76","aca38a"][j],r.randf()*.43)
		if x%3==0:shrub(x,z+7.6,1.1)
		if x%5==0:p.tree(x,z-8.,r.randf_range(6.,12.),y(x,z-8.),false)
	for a in [Vector2(45,63),Vector2(76,70),Vector2(-18,61)]:
		p.box(a.x,y(a.x,a.y)+.36,a.y,5.16,.637,.66,"5d4127",.73)
		p.box(a.x+.51,y(a.x,a.y)+.61,a.y-1.147,.188,.217,2.23,"67442b",-.33)
	for side in [-1,1]:
		for i in 6:
			var x=30.+i*.436
			p.box(x,-.034,64.45+side*.94,.41,.234,1.924,"b18550")
		p.box(31,-.075,64.45+side*1.3,3.,.215,.279,"69492d")
	p.wall(31,-.12,64.45,2.69,.4,3.84)
	fence(Vector2(7,16),Vector2(56,16),14,0)
	fence(Vector2(131,10),Vector2(131,-49),17,7)
	fence(Vector2(87,-8),Vector2(87,19),8)
	fence(Vector2(148,82),Vector2(183,82),10,3)
	fence(Vector2(-79,-67),Vector2(-45,-67),10)
	fence(Vector2(-17,-69),Vector2(14,-69),10)
	for q in [Vector2(71,14),Vector2(79,-43),Vector2(9,-46),Vector2(111,14),Vector2(135,-79),Vector2(-87,-88),Vector2(-8,-119),Vector2(31,77),Vector2(93,84),Vector2(117,107),Vector2(144,93),Vector2(6,34)]:
		p.tree(q.x,q.y,r.randf_range(8.,13.7),y(q.x,q.y),false)
		p.wall(q.x,y(q.x,q.y)+1.,q.y,.471,4.,.497)
		shrub(q.x,q.y,1.16)
	for i in 186:
		var x=r.randf_range(-89.,190.)
		var z=r.randf_range(-122.,121.)
		if v.old(x,z) or v.code(x,z)!=0 or Vector2(x,z).distance_to(v.MERCER)<13.:continue
		if i%3:shrub(x,z,r.randf_range(.58,1.61))
		else:
			for j in 4:
				var a=x+r.randf_range(-2.,2.)
				var b=z+r.randf_range(-1.,1.)
				p.box(a,y(a,b),b,1.57-j*.241,2.1-j*.446,1.22-j*.16,["76736a","a29d87","99917f","aca78d"][j],.125*j)
	# End each route under a scalloped tree line. Rows of ridges continue past the walkable parcel.
	for i in 1440:
		var x=r.randf_range(-117.,205.)
		var z=r.randf_range(-146.,133.)
		var d=maxf(absf(z+8.)-119.,x-185.)+9.*sin(.092*z+.082*x)
		if d<0. or v.code(x,z)!=0:continue
		p.tree(x,z,r.randf_range(8.,18.),y(x,z),false)
	for k in 3:
		for j in 28:
			for side in [-1,0,1]:
				var x=-110.+j*12. if side else 212.+k*12
				var z=side*(143.+k*12)-6. if side else (j-14)*12.
				var h=roundf(15.+k*6.3+5.*sin(j*.53+k)+r.randf()*3.)
				p.box(x,h*.5-2.,z,12,h+4.,12,"58653c")
				for i in 2:p.tree(x+r.randf_range(-5.,5.),z+r.randf_range(-5.,5.),r.randf_range(9.,18.),h,false)
	for j in 164:
		var x=r.randf_range(3.,177.)
		var z=v.main_z(x)+r.randf_range(-2.94,2.94)
		var h=r.randf_range(.172,.688)
		w.box(x,y(x,z)+h*.29,z,.538,h,.46,"788634")
	for j in 8:
		var x=89+j*2.6
		w.box(x,y(x,17.)+.451,17.,.189,1.623,.19,"7f6043")
		w.box(x+1.,y(x+1.,17.)+.256,17.34,2.34,.187,.17,"755336",.39)
	for a in [Vector2(54,36),Vector2(147,18),Vector2(77,-52)]:
		post(a.x,a.y,2.164)
		p.box(a.x,y(a.x,a.y)+1.9,a.y+.151,1.286,.463,.15,"88623c")
		for j in 5:p.box(a.x+j*.156-.35,y(a.x,a.y)+1.906,a.y+.24,.158,.077,.04,"efdda7")
		for j in [-1,1]:p.box(a.x+.181,y(a.x,a.y)+1.906+.101*j,a.y+.24,.16,.116,.04,"efdda7")

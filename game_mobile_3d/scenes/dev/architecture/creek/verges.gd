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
	# Gate stiles are vertical. A cross with UP collapsed both section axes.
	var side=delta.cross(Vector3.RIGHT if delta.x==0. and delta.z==0. else Vector3.UP).normalized()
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
		p.box(56+side*1.262,-.077,66,.216,.231,20.66,"714a29")
		p.wall(56+side*1.344,.653,66,.176,1.64,20.46)
		for j in 6:post(56+side*1.344,56+j*4,1.34)
		for h in [.679,1.198]:p.box(56+side*1.344,h,66,.147,.164,20.323,"aa7541")
	for j in 51:p.box(56,-.069,56+j*.4,2.612,.176,.384,["a37742","93663b","ab7c41"][j%3])
	# Bridge and dock use the continuous, level survey collider beneath the planks.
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
		if x%5==0 and absf(x-31.)>4.:oak(x,z-8.,r.randf_range(6.,12.))
	for a in [Vector2(45,63),Vector2(76,70),Vector2(-18,61)]:
		p.box(a.x,y(a.x,a.y)+.36,a.y,5.16,.637,.66,"5d4127",.73)
		p.box(a.x+.51,y(a.x,a.y)+.61,a.y-1.147,.188,.217,2.23,"67442b",-.33)
	for side in [-1,1]:
		for i in 6:
			var x=30.+i*.436
			p.box(x,-.089,64.45+side*.94,.41,.234,1.924,"b18550")
		p.box(31,-.075,58.5+side*1.3,3.,.215,.279,"69492d")
	fence(Vector2(7,16),Vector2(56,16),14,0)
	fence(Vector2(131,10),Vector2(131,-49),17,7)
	fence(Vector2(87,-8),Vector2(87,19),8)
	fence(Vector2(148,82),Vector2(183,82),10,3)
	fence(Vector2(-79,-67),Vector2(-45,-67),10)
	fence(Vector2(-17,-69),Vector2(14,-69),10)
	for q in [Vector2(71,14),Vector2(79,-43),Vector2(9,-46),Vector2(111,14),Vector2(135,-79),Vector2(-87,-88),Vector2(-8,-119),Vector2(31,77),Vector2(93,84),Vector2(117,107),Vector2(144,93),Vector2(6,34)]:
		oak(q.x,q.y,r.randf_range(8.,13.7))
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
	for i in 1880:
		var x=r.randf_range(-117.,205.)
		var z=r.randf_range(-146.,133.)
		var d=maxf(absf(z+8.)-119.,x-185.)+9.*sin(.092*z+.082*x)
		if d<0. or v.code(x,z)!=0:continue
		if i%3==1:fir(x,z,r.randf_range(10.,19.))
		else:p.tree(x,z,r.randf_range(8.,18.),y(x,z),false)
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
		# Low, narrow plantain leaves in cracks, grouped in the existing wear batch.
		for k in [-1,0,1]:
			var a=x+k*.126
			var t=h*(.52 if k else .747)
			var stalk=Transform3D(Basis(Vector3.BACK,-k*.517),Vector3(a,y(a,z)-.043,z))
			w.batch(stalk.translated_local(Vector3(0,t*.5,0)).scaled_local(Vector3(.093,t,.129)),Color(["738639","849046","596e2e"][k+1]))
	for j in 8:
		var x=89+j*2.6
		w.box(x,y(x,17.)+.451,17.,.189,1.623,.19,"7f6043")
		w.box(x+1.,y(x+1.,17.)+.256,17.34,2.34,.187,.17,"755336",.39)
	for a in [Vector2(54,36),Vector2(147,18),Vector2(77,-52)]:
		post(a.x,a.y,2.164)
		p.box(a.x,y(a.x,a.y)+1.9,a.y+.151,1.286,.463,.15,"88623c")
		for j in 5:p.box(a.x+j*.156-.35,y(a.x,a.y)+1.906,a.y+.24,.158,.077,.04,"efdda7")
		for j in [-1,1]:p.box(a.x+.181,y(a.x,a.y)+1.906+.101*j,a.y+.24,.16,.116,.04,"efdda7")
	# Fruit trees following pasture edges and a distant line of darker hemlock.
	for q in [Vector2(6,-61),Vector2(-6,-64),Vector2(-64,-61),Vector2(-25,-62),Vector2(-25,-121),Vector2(-38,-117),Vector2(66,-59),Vector2(93,-65),Vector2(158,-86),Vector2(134,-104),Vector2(127,-99),Vector2(122,87),Vector2(149,82),Vector2(47,108),Vector2(9,38),Vector2(95,9)]:
		oak(q.x,q.y,r.randf_range(8.,14.4))
	for i in 31:
		var a=TAU*i/31.
		var x=146.+cos(a)*(26.+r.randf()*5.)
		var z=-94.+sin(a)*(21.+r.randf()*6.)
		if absf(x-147.)>10. and v.code(x,z)==0:fir(x,z,r.randf_range(9.,18.))
	for i in 55:
		var x=67.+r.randf_range(-25.,26.) if i%2 else -43.+r.randf_range(-38.,38.)
		var z=-97.+r.randf_range(-17.,18.)
		if v.code(x,z) not in [3,10] or absf(x+31)<3. or Vector2(x+47,z+86).length()<7.:continue
		var free=true
		for a in hay:
			if a.distance_to(Vector2(x,z))<3.7:free=false
		if not free:continue
		hay.append(Vector2(x,z))
		bale(x,z,i%4!=1)
	for i in 6:
		var x=-43.1+(i%2)*1.42
		var z=-86.11+floor(i/2.)*.91
		bale(x,z,false)
	for q in [Vector2(55,51),Vector2(-31,-64),Vector2(68,19),Vector2(147,-76),Vector2(9,16)]:
		for t in [-1,1]:post(q.x+2.13*t,q.y,1.64)
		var anchor=Vector3(q.x+2.13,y(q.x+2.13,q.y),q.y)
		var end=anchor+Vector3(.75,.08,-3.8)
		for h in [.37,.812,1.274]:line(anchor+Vector3.UP*h,end+Vector3.UP*h,.093)
		line(anchor+Vector3.UP*.38,end+Vector3.UP*1.26,.081)
		line(end+Vector3.UP*.32,end+Vector3.UP*1.372,.174)
	for k in 64:
		var a=k*.1
		var x=146.+cos(a)*(7.+2.*sin(7*a))
		var z=-98.+sin(a)*(10.+2.*cos(11*a))
		if absf(x-146.)>4.5 and (absf(x-146.)>6. or absf(z+98.)>8.):shrub(x,z,.713)

var hay=[]
func bale(x,z,roll):
	var center=Vector3(x,y(x,z),z)
	var normal=Vector3(y(x-.75,z)-y(x+.75,z),1.5,y(x,z-.75)-y(x,z+.75)).normalized()
	var root=Transform3D(Basis(Quaternion(Vector3.UP,normal)).rotated(normal,r.randf_range(-.53,.53) if roll else -.07),center)
	p.frame=root
	if roll:
		# Three interlocking prisms form twelve facets. Bindings follow the same contour.
		p.wall(0,.64,0,1.41,1.28,1.31)
		for i in 3:
			p.frame=root.translated_local(Vector3(0,.694,0)).rotated_local(Vector3.BACK,PI*i/3.)
			for j in range(-1,2):
				var c=["b87c2b","c98f39","ce9841"][i]
				p.box(0,0,j*.46,.405 if j else .39,1.489 if j else 1.462,.093 if j else 1.36,"86632b" if j else c)
				p.box(0,0,j*.46,1.462 if not j else 1.489,.391,.094 if j else 1.36,"8b6730" if j else c)
			p.box(0,0,0,.937,1.17,1.342,"d8ab57")
			p.box(0,0,0,.331,.416,1.391,"ad7228")
	else:
		p.wall(0,.282,0,1.27,.637,.764)
		p.box(0,.282,0,1.262,.661,.754,"cc953e")
		for j in [-1,1]:p.box(.42*j,.283,0,.054,.682,.775,"976934")
		for j in 4:p.box(0,.119+j*.129,0,1.272,.043,.764,"dbad54")
	p.frame=Transform3D.IDENTITY

func oak(x,z,h):
	var base=y(x,z)
	p.crown=true
	var hue=Color(["60793b","4b6935","617932","426838","768537","698639"][r.randi()%6])
	p.box(x,base+h*.265-.18,z,.637,h*.53+.41,.601,"573f28")
	for i in 8:
		var a=i*2.4+x
		var span=h*(.231 if i<6 else .066)
		var center=Vector3(x+cos(a)*span,base+h*(.576+.037*i),z+sin(a)*span)
		var scale=h*r.randf_range(.26,.39)
		var color=hue.darkened(.16-.035*i)
		p.box(center.x,center.y,center.z,scale,scale*.788,scale*.95,color)
		if i<4:line(Vector3(x,base+h*.294,z),center,.34)
		for j in 4:
			var q=center+Vector3(cos(a+j*1.77),sin(i*5+j)*.74,sin(a+j*1.77))*scale*.446
			p.box(q.x,q.y,q.z,.46*scale,.463*scale,.54*scale,color.lightened(.021*j))
	p.crown=false

func fir(x,z,h):
	var base=y(x,z)
	p.crown=true
	p.box(x,base+h*.326-.25,z,.474,h*.67+.5,.469,"4e382c")
	for i in 5:
		var radius=h*(.368-.057*i)
		for j in 2:
			p.box(x,base+h*(.36+i*.132),z,radius*(.45 if j else 1.),h*.18,radius*(1. if j else .45),["213e30","294834","325330","3d5c38","49653a"][i])
	p.crown=false

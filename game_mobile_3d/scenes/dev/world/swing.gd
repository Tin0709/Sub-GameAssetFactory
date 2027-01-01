extends RefCounted
## Redbud footbridge. Local +X runs from the meadow toward Camp Hemlock.
const CENTER=Vector3(770.,10.68,540.)
const HALF=25.455844
const END=28.8
const ROOT=.70710678118
const OAK=["946347","9e704f","865c41","956a4c","966548","8a6145"]
const PATH=[[738.,565.],[742.5,565.5],[745.5,564.5],[752.,558.],[788.,522.],[793.5,516.5],[797.5,514.5],[800.5,511.5],[802.5,506.5],[805.5,505.5]]

const WALK=2.5
static func floor_at(x,z,ground):
	var along=(x-z-230.)*ROOT
	if absf(x+z-1310.)*ROOT>1.18 or absf(along)>END+WALK:return ground
	return maxf(ground,CENTER.y-maxf(0.,absf(along)-END)*(.70 if along>0 else .20)/WALK)

static func tread(v):
	for i in range(1,PATH.size()):
		var a=Vector2(PATH[i-1][0],PATH[i-1][1])
		var b=Vector2(PATH[i][0],PATH[i][1])
		if i==4:continue # Leave the gorge floor intact between the towers.
		for z in range(int(b.y)-2,int(a.y)+3):
			for x in range(int(a.x)-2,int(b.x)+3):
				var at=Vector2(x+.5,z+.5)
				if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,a,b))>2.84:continue
				var idx=v.index(x,z)*3
				if v.land[idx]>2:continue
				v.land[idx]=9
				v.land[idx+1]=0
				v.land[idx+2]=0
	# Strip the dry ledges beneath each portal without touching the creek.
	for side in [-1,1]:
		for x in range(763+18*side,777+18*side):
			for z in range(533-18*side,547-18*side):
				if absf(x+z+1-1310.)*ROOT>2.1:continue
				var idx=v.index(x,z)*3
				if v.land[idx]<=2 and v.top[idx/3]>=9.:
					v.land[idx]=9
					v.land[idx+1]=0
					v.land[idx+2]=0

static func wire(p,base,a,b,z,width,tint):
	var d=b-a
	var c=(a+b)*.5
	p.frame=base*Transform3D(Basis(Vector3.BACK,d.angle()),Vector3(c.x,c.y,z))
	p.box(0,0,0,d.length()+.022,width,width,tint)
	p.frame=base

static func build(p):
	var old=p.frame
	var base=Transform3D(Basis(Vector3.UP,PI*.25),CENTER)
	p.frame=base
	# One continuous floor and two guards. The narrow visual joins have no seams in physics.
	p.wall(0,-.102,0,END*2.,.204,2.36)
	for j in 180:
		p.box((j-89.5)*.32,-.063,0,.311,.126,2.36,("bc905f" if j in [21,22,112] else OAK[(j*7+j/5)%6]))
	for j in 32:
		var x=lerpf(-HALF,HALF,j/31.)
		p.box(x,-.328,0,.194,.222,2.91,"4b4036")
	# Split the reflection mask along the diagonal instead of a square over the valley.
	for i in 29:
		var at=base*Vector3((i-14.)*1.97,0,0)
		p.terrain.spans.append(AABB(at-Vector3(1.24,.33,1.24),Vector3(2.48,.33,2.48)))
	for side in [-1,1]:
		var z=side*1.23
		p.wall(0,.535,side*1.09,END*2.,1.07,.123)
		p.box(0,-.226,side*.858,END*2.,.233,.219,"554339")
		p.box(0,.083,side*1.09,END*2.,.166,.152,"624632")
		p.box(0,1.064,side*1.09,END*2.,.121,.157,"976745")
		for y in [.446,.74]:p.box(0,y,side*1.09,END*2.,.045,.044,"474843")
		var last=Vector2(-HALF,4.4)
		for j in range(1,32):
			var u=2.*j/31.-1.
			var point=Vector2(u*HALF,1.32+3.08*u*u)
			wire(p,base,last,point,z,.095,"474748")
			last=point
			if j==31:continue
			p.box(point.x,.536,side*1.09,.083,1.02,.09,"624835")
			p.box(point.x,(point.y-.31)*.5,z,.045,point.y+.31,.046,"5e5850")
			p.box(point.x,point.y,z,.108,.16,.119,"98734c")
		for end in [-1,1]:
			# Carry the two return rails all the way to the start of the ramp.
			for u in [27.07,END-.088]:
				p.box(u*end,.538,side*1.09,.151,1.126,.149,"754b33")
				p.box(u*end,.209,side*1.09,.163,.093,.163,"51483b")
				p.box(u*end,1.141,side*1.09,.192,.064,.191,"ad8153")
			var low=-.68 if end==1 else -.18
			wire(p,base,Vector2(end*HALF,4.4),Vector2(end*31.6,low+.48),z,.103,"444140")
			p.box(end*31.6,low+.077,z,1.155,1.02,.67,"887862")
			p.box(end*31.6,low+.554,z,.56,.184,.286,"4d463d")
			# Steel cable eye and paired anchor bolts on the masonry block.
			for dz in [-.086,.086]:
				p.box(end*31.51,low+.657,z+dz,.225,.151,.042,"494540")
			p.box(end*31.51,low+.679,z,.071,.072,.27,"a18a60")
			for dx in [-.219,.219]:
				p.box(end*31.6+dx,low+.657,z,.061,.033,.061,"a38759")
			p.wall(end*31.6,low+.26,z,1.155,.68,.67)
			p.box(end*HALF,-.931,z,.99,1.65,.795,"756859")
	# Timber aprons. The last two centimetres sink into turf.
	for side in [-1,1]:
		var drop=.70 if side==1 else .20
		var length=Vector2(WALK,drop).length()
		p.frame=base*Transform3D(Basis(Vector3.BACK,-side*atan2(drop,WALK)),Vector3(side*(END+WALK*.5),-drop*.5,0.))
		p.wall(0,-.095,0,length,.19,2.36)
		for j in 8:p.box((j-3.5)*length/8.,-.064,0,length/8.-.007,.128,2.36,OAK[j%6])
		for s in [-1,1]:
			p.box(0,-.209,s*.858,length,.188,.202,"59412f")
			p.box(0,.05,s*1.09,length,.1,.115,"735138")
	p.frame=base
	preload("swing_tower.gd").build(p)
	# Echo the camp gate's pine and sun. The return face names the crossing.
	for side in [-1,1]:
		p.frame=base*Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3(side*(HALF+.32),3.82,0))
		p.box(0,0,0,2.33,.526,.107,"b17843")
		p.box(0,0,.063,2.209,.439,.041,"285349")
		p.box(-.873,.064,.098,.173,.173,.023,"efc367")
		for j in 3:p.box(-.92,-.109+j*.099,.119,.247-j*.084,.1,.018,"87a47e")
		preload("slate_gate.gd").letter(p,"CAMP HEMLOCK" if side<0 else "REDBUD",Vector3(.163,0,.098),.0059,"ffe3a6")
	p.frame=old

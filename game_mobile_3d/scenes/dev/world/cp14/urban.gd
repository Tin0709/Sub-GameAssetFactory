extends RefCounted
## The 1996 street network. All coordinates inside a parcel are relative
## to its front (+Z). Paths use the existing street print, daylight and
## 32 m batches. No per-slab physics or duplicated road terrain.
const Paving=preload("../main_paving.gd")
const Autos=preload("../mill_cars.gd")
const Pickup=preload("../mill_pickup.gd")
const TAR="696867"
const STONE="b9af9d"
const WHITE="e8dfbe"
const GOLD="dfb150"
var p
var buildings
var lay=Paving.new()
var openings=[]
var town_walk=false

func build(plan,layout:Dictionary,sites:Dictionary):
	p=plan
	buildings=sites
	lay.p=p
	var saved=p.frame
	var args=OS.get_cmdline_user_args()
	town_walk="--original-town-walk" not in args and "--original-main-street" not in args
	var garden=preload("garden.gd").new()
	_market()
	_finch()
	_main_row()
	_civic()
	_works()
	for r in layout.buildings:
		if r.num>=22 and r.num<=58:_homes(r,layout.roads.asphalt)
		elif r.id.begins_with("Ridge-") and p.settlement.garden_enabled(r.id):
			_site(r.id)
			_plot(r.id,r.frontReach)
	if town_walk:preload("town_walk.gd").new().dress(self,garden)
	_sidewalks(layout.roads.asphalt)
	_details()
	if "--original-main-street" not in OS.get_cmdline_user_args():
		preload("oak_fronts.gd").new().build(p,buildings,garden)
		preload("shop_life.gd").new().build(p,garden)
		preload("mill_corner.gd").new().build(self,garden)
		if "--original-yards" not in OS.get_cmdline_user_args():
			preload("yards.gd").new().build(self,layout,garden)
		garden.finish(p)
	p.frame=saved

func _site(id):
	var b=buildings[id]
	p.frame=b.transform
	p.frame.origin.y=p.terrain.ground(b.position.x,b.position.z)

func _slab(l,r,a,b,tint=TAR,h=.012):
	if r>l and b>a:lay.slab(l,r,a,b,tint,h)

func _walk(l,r,a,b,along=false,h=.034):
	if r<=l or b<=a:return
	lay.mortar=h-.012
	lay.wearing=h
	lay.walk(l,r,a,b,along)

func _cut(x,z,w):
	var g=p.frame*Vector3(x,0,z)
	openings.append(Vector3(g.x+600.,g.z+450.,w*.5+.24))

func _drive(x,w,z1,z2,color=TAR):
	_slab(x-w*.5,x+w*.5,z1,z2,color,.018)
	_cut(x,z2,w)

func _car(x,z,y,heading,tone,kind=0):
	var site=p.frame
	p.frame=site.translated_local(Vector3(x,y,z)).rotated_local(Vector3.UP,deg_to_rad(heading))
	p.box(0,.005,0,1.652,.01,3.85,"554f47")
	if kind==2:Pickup.pickup(p,tone)
	else:Autos.wagon(p,tone,kind==1)
	p.frame=site

func _bays(x,z,n,color=WHITE,stop_side=-1.):
	for i in n+1:
		var edge=x+i*2.78
		p.box(edge,.019,z,.102,.008,5.28,color)
		if i==n:continue
		p.box(edge+1.39,.071,z+stop_side*2.05,1.78,.134,.207,"c9bea9")
		for side in [-1,1]:p.box(edge+1.39+side*.59,.142,z+stop_side*2.05,.18,.011,.123,GOLD)

func _market():
	_site("SF-14")
	# Preserve the source receiving bay on the north wall and leave the
	# yellow-striped approach and trolley crossing unobstructed.
	for v in Autos.CUSTOMERS:
		_car(v[0]*2.86+2.58,21.41,.035,179. if v[0]==1 else 0.,v[2],v[1])
	_slab(-24.5,24.5,24.96,38.62)
	_slab(-26.8,-20.89,-17.87,24.96,"78746b",.015)
	_slab(-21.,-18.,-17.87,-11.1,TAR,.012)
	_slab(20.89,25.,8.,24.96,"78746b",.015)
	for x in [-21.,21.]:_drive(x,6.9,36.4,43.)
	for left in [-16.83,2.21]:
		_bays(left,35.02,5,GOLD,1.)
		_slab(left-.32,left+14.25,37.82,38.28,"c4b695",.092)
	_walk(-1.76,1.76,32.36,41.49,true)
	_car(-15.44,35.,.012,2.1,"86463c",2)
	_car(9.16,35.,.012,179.,"536449",1)
	# Offset drainage inlets beside the two curb returns.
	for x in [-18.13,18.13]:
		p.box(x,.028,37.72,.84,.017,.52,"383937")
		for j in 7:p.box(x-.33+.11*j,.043,37.72,.049,.016,.47,"6e706b")

func _finch():
	_site("SF-15")
	# Separate through lane for fuel delivery and a rear alley exit.
	_slab(-21.5,-11.41,-2.,22.77)
	_slab(11.41,20.7,-1.,23.05)
	_slab(-19.75,19.63,-8.96,-2.1,"807d76",.011)
	_drive(-18.99,5.68,-3.,25.)
	_drive(17.85,5.7,-3.,25.)
	_cut(0,25.,12.6)
	_car(-5.73,9.,.042,179.,"457675")
	_car(3.21,17.1,.074,-1.2,"9d5734",2)

func _main_row():
	# Main Street has one continuous alley serving the merchants. Use the
	# NW survey datum for the shared sidewalks between unrelated parcels.
	p.frame=Transform3D(Basis(),Vector3(-600.,0.,-450.))
	_slab(431.,519.3,421.98,427.08,"7d796e",.014)
	_slab(431.,443.,427.08,432.86,STONE,.016)
	_slab(443.,475.,427.08,429.05,"aea597",.017)
	_slab(475.,494.,427.08,430.02,STONE,.018)
	_slab(494.,520.7,427.08,432.98,"8b8171",.017)
	_slab(520.,532.55,422.,444.46)
	_drive(523.4,5.65,441.,446.)
	_slab(528.16,533.,435.,443.35,"b4ab95",.026)
	_bays(521.36,425.35,4)
	_car(530.95,425.43,.012,179.,"315253",1)
	_walk(430.38,520.,443.,444.58)
	for x in [453.5,464.5]:
		# Bridge the one-metre joints between the three 10 m shop walks.
		_slab(x-.5,x+.5,443.166,446.04,"c9beaa",.056)
		_slab(x-.5,x+.5,446.04,446.18,"ede0b5",.055)
	for x in [442.5,453.5,464.5,475.5]:
		_slab(x-.5,x+.5,428.6,443.01,"817767",.015)
	_slab(491.,502.9,432.9,443.,"938878",.014)
	for x in [495.,499.]:
		p.box(x,.085,442.46,1.667,.17,.227,"cbbda4")
	# Delivery stripes, sidewalk joints and a painted unloading end.
	for j in 7:p.box(479.55+j*.65,.024,425.25,.127,.012,2.7,GOLD,-.4)
	_slab(425.,431.,422.,444.04,TAR,.014)
	_car(428.,433.96,.014,1.4,"926750",2)

func _civic():
	_site("SF-05")
	_drive(-4.43,13.18,21.27,29.,"c5b9a6")
	_drive(14.087,6.536,21.2,29.)
	_walk(2.17,5.,21.27,27.7,true)
	for z in [22.9,26.7]:p.box(-4.43,.023,z,13.1,.006,.032,"86796b")
	_car(12.14,-.47,.047,0.,"894138")
	_site("SF-04")
	_drive(-5.1,6.8,23.54,37.)
	_drive(17.55,4.18,-6.27,37.,"827e76")
	_slab(9.8,15.48,14.8,18.21)
	_slab(-16.37,-8.63,12.8,17.65)
	_walk(10.918,15.37,10.12,12.)
	for bay in [[0,"355762"],[3,"a9703d"],[6,"719490"]]:
		_car(-12.57+3.06*bay[0],9.965,.05,178.5,bay[1],int(bay[0]==3))
	_site("Mill-M")
	_slab(-26.,27.25,17.,36.5)
	_slab(-27.9,-21.6,-18.7,17.07,"877f72",.013)
	_slab(21.6,27.25,-18.7,17.07,"938e82",.013)
	_slab(-21.6,21.6,-19.7,-15.45,"93897b",.014)
	_walk(-21.35,21.35,15.48,20.72)
	_walk(-1.6,1.6,30.41,41.72,true)
	for x in [-23.,23.]:_drive(x,6.36,35.37,43.)
	for left in [-18.83,2.14]:_bays(left,33.27,6)
	_car(-17.44,33.24,.012,180.,"5d7770",1)
	_car(9.09,33.21,.012,178.6,"a6876a")
	for i in 10:p.box(0,.017,21.5+.925*i,2.96,.01,.39,WHITE)
	_site("Park-S")
	_slab(-27.,26.,8.12,30.)
	_walk(-18.,18.,8.51,12.23)
	_walk(-1.8,1.8,19.,38.7,true)
	for side in [-1,1]:_drive(side*23.,6.4,29.,40.)
	for i in 7:p.box(0,.018,12.7+.93*i,2.85,.009,.4,GOLD)
	_bays(-18.,22.3,5)
	_bays(4.,22.3,5)
	_car(-13.83,22.3,.012,.7,"795347",1)
	_site("SF-09")
	_walk(-1.72,1.72,11.92,21.75,true)
	_slab(-19.5,-2.7,11.878,21.99,"8d836d",.014)
	_bays(-18.,14.8,5)
	_car(-13.83,14.8,.014,1.3,"6e5142")
	_site("Mill-G")
	_slab(-17.,17.,6.72,16.07,"8c877d",.016)
	_walk(-10.,-4.6,6.68,9.23)
	_car(12.,10.02,.016,-4.,"956745",2)
	_site("Mill-B")
	_drive(7.36,5.,1.,15.)
	_walk(-3.,3.,3.8,5.9)
	_walk(-.86,.86,5.9,15.,true)
	_site("Mill-L")
	_slab(-7.43,7.5,6.19,13.)
	_walk(-3.,4.,6.2,9.)
	_cut(-4.,13.,5.)
	# Civic square: a common forecourt, short stays and a walk between
	# the post office, town hall and library, not a parking slab per plot.
	p.frame=Transform3D(Basis(),Vector3(-600.,0.,-450.))
	_slab(432.,457.7,365.19,373.2)
	_slab(454.,491.9,358.31,365.19,"998f7c")
	_walk(435.27,452.5,365.,367.4)
	_walk(466.52,481.45,358.36,361.65)
	_walk(457.7,493.6,364.77,366.73)
	_walk(472.85,475.15,366.72,373.17 if town_walk else 373.6,true,.036)
	_walk(493.6,519.8,362.56,365.17)
	_walk(509.7,511.83,365.17,373.17 if town_walk else 373.87,true)
	_slab(519.78,534.,355.8,373.4)
	_bays(520.17,358.87,4)
	_car(527.12,358.87,.012,0.,"474753")
	_drive(530.53,5.45,372.,375.)
	_drive(433.17,4.34,372.,375.)
	_drive(455.14,4.36,372.,375.)

func _works():
	_site("SV-T")
	_slab(-30.,30.,16.,32.75,"837d70")
	_slab(-30.,-26.,-23.,16.,"837d70")
	_slab(-28.,27.,-24.5,-17.2,"867e71",.014)
	_bays(-24.,20.3,6)
	_car(-22.61,20.3,.012,.5,"65584d",2)
	# The boiler-house side door (Bay B) has a pair of yellow bollards.
	# Link it to the gravel freight loop and the turbine hall yard.
	_site("SV-B")
	_slab(24.,28.,-17.5,19.5,"867e71",.014)
	_slab(22.,24.,-2.84,2.84,"9f9482",.016)
	_slab(23.,24.,-16.,-2.84,"867e71",.014)
	_slab(23.,24.,2.84,19.5,"867e71",.014)
	_site("SV-W")
	_slab(-25.,16.,9.,28.,"888073")
	_slab(-21.,-14.3,-9.,9.,"888073")
	_site("SV-A")
	_slab(-15.,15.,10.,26.6,"7e796d")
	_walk(-7.,7.,10.,12.)
	_bays(-13.,14.8,4)
	_site("Mill-Y")
	_slab(-22.,20.,6.48,32.88,"908470")
	_slab(-26.,-11.,-15.,6.48,"938772")
	_walk(-9.,-6.,6.38,12.22,true)
	_car(-15.,17.26,.012,90.,"6c8874",2)
	# Banded hardwood packs near the south edge leave the west loading
	# aisle, the office walk and both truck entrances unobstructed.
	for pack in [[10.,12.,3],[14.,12.,4],[14.,19.,2]]:
		var u=pack[0]
		var v=pack[1]
		var h=.12+.28*pack[2]
		p.shade(u,v,2.,5.36,.65,.64)
		for d in [-1.75,0.,1.75]:
			p.box(u,.072,v+d,1.78,.12,.18,"684633")
		for row in pack[2]:
			var y=.262+row*.28
			p.box(u,y,v,1.62,.264,5.08,"bc8551" if row%2 else "a57142")
			for end in [-1.,1.]:
				p.box(u,y,v+end*2.55,1.62,.259,.024,"dfb875")
		for band in [-1.75,1.75]:
			p.box(u,.012+h*.5,v+band,1.656,h,.068,"3c443e")
		p.wall(u,.012+h*.5,v,1.65,h,5.12)
	_site("Six-P")
	_walk(-.94,.94,3.15,12.08,true)
	_site("Six-W")
	_slab(-6.,6.9,3.15,20.96,"8a8070")
	_site("SF-12")
	_slab(-8.,8.,4.12,13.18,"ab946f",.016)
	_slab(-3.8,3.8,13.18,23.9,"ad956e",.013)
	_site("SF-11")
	_slab(-6.2,6.3,10.32,18.9,"a08c6a")
	_slab(-2.6,2.62,18.9,27.92,"ae956e")
	_site("SF-10")
	if p.settlement.garden_enabled("SF-10"):
		_plot("SF-10",24.)
	else:
		_walk(-.88,.92,8.64,15.05,true)
		_drive(7.8,3.96,5.5,17.4,"a49a86")
	_site("Farm-F")
	_slab(-10.2,8.7,4.627,12.144,"a48e6b",.013)
	# Two gravel wheel paths on a single loading apron, taper to the farm lane.
	_slab(-10.2,2.55,12.144,15.2,"a48e6b",.013)
	_slab(-7.9,2.55,15.2,17.45,"ab926e",.013)
	_slab(-3.92,2.55,17.45,19.08,"ad9069",.013)
	for x in [-2.68,-.84]:
		_slab(x,x+.36,7.9,18.74,"977d5e",.021)
	_car(-6.2,9.08,.014,-5.,"526d61",2)
	for spot in [Vector2(5.,6.3),Vector2(6.65,6.25),Vector2(5.2,8.)]:
		for j in 3:p.box(spot.x+j*.48-.48,.139,spot.y,.096,.223,1.05,"805b39")
		for j in 5:p.box(spot.x,.276,spot.y-.446+.223*j,1.25,.082,.173,"bd935b")
		for j in (3 if spot.x>6. else 2):
			p.box(spot.x,.528+j*.433,spot.y,1.117,.407,.844,"976436")
			for h in [-1,1]:
				p.box(spot.x,.576+j*.433,spot.y+h*.424,1.096,.121,.027,"cfaa74")
				p.box(spot.x+h*.471,.53+j*.433,spot.y,.069,.427,.91,"ca955d")
		p.wall(spot.x,.617,spot.y,1.18,1.21,.976)

	# Footpath from the Finley woodshed to the cottage stoop.
	if p.settlement.garden_enabled("Ridge-1"):return
	_site("Ridge-1")
	_slab(6.53,8.56,-.85,1.82,"968263")
	for j in 6:_slab(7.1,8.21,1.97+j*.92,2.694+j*.92,"aa9472")
	for j in 6:_slab(1.18+j*.98,1.99+j*.98,6.52,7.39,"aa9472")

func _plot(id,distance):
	var site=preload("yard_frame.gd").new()
	site.install(p,id)
	var trees=[]
	var drive=preload("garden_sites.gd").furnish(site,trees,buildings[id],distance,true,id)
	site.close(trees)
	return drive

func _homes(r,roads):
	var b=buildings[r.id]
	_site(r.id)
	var i=int(r.num)
	var normal=0 if r.front in ["E","W"] else 1
	var direction=1 if r.front in ["S","E"] else -1
	var anchor=Vector2(r.x,r.z)
	var road_edge=INF
	# Meet the actual raster road even where the marked plot falls short.
	for road in roads:
		for j in range(1,road.points.size()):
			var u=road.points[j-1]
			var v=road.points[j]
			if u[normal]!=v[normal]:continue
			var k=1-normal
			if anchor[k]<minf(u[k],v[k]) or anchor[k]>maxf(u[k],v[k]):continue
			var distance=direction*(u[normal]-anchor[normal])-roundf(road.width*.5)
			if distance>0.:road_edge=minf(distance,road_edge)
	if road_edge>r.frontReach+4.:road_edge=r.frontReach
	if p.settlement.garden_enabled(r.id):
		var drive=_plot(r.id,road_edge)
		if r.id!="Oak-1":
			if drive.y>0.:_cut(drive.x,road_edge,drive.y)
			return
		# Public pavement is further from the door than in the study.
		_walk(.22-.85,.22+.85,13.72,road_edge-1.82,true,.028)
		_drive(8.01,3.92,road_edge-3.,road_edge,"a69a84")
		return
	var start=b.depth+.58
	var entry=b.entrance
	var verge=road_edge if i<27 else road_edge-1.45
	_walk(entry-.826,entry+.826,start,verge,true,.028)
	var carport=i==56 or (i<56 and b.spec[7]=="car")
	var dx=7.86 if i==56 else b.width+1.79 if carport else minf(7.6,b.width+.82)
	var width=3.78 if carport else (3.11 if i%2 else 3.41)
	var begin=10.89 if carport else b.depth+2.99
	if road_edge-begin>2.75 or carport:
		_drive(dx,width,begin,road_edge,[TAR,"9c9080","b6afa2","a59a84"][i%4])
		if i in [22,25,28,31,33,35,47,50,54] and verge-begin>5.35:
			_car(dx,begin+2.8,.018,180. if i%2 else 1.2,["536566","b1a580","963e38","41626a"][i%4],i%3)
	# The three original houses already have a mailbox on the front walk.
	if verge-start>3.21 and (i<56 or "--original-yards" in OS.get_cmdline_user_args()):
		var x=dx-width*.5-.72
		var z=verge-1.01
		p.box(x,.516,z,.109,1.032,.136,"765332")
		p.box(x-.12,.948,z,.364,.094,.134,"865d38")
		p.box(x-.153,1.125,z,.283,.269,.486,["3d5259","414a42","7b3938"][i%3])
		p.box(x-.153,1.12,z+.251,.237,.22,.026,"89867b")
		p.box(x-.153,1.14,z+.271,.114,.029,.018,"393b3a")
		p.box(x+.017,1.23,z,.035,.214,.042,"993929")

func _sidewalks(roads):
	# Form walks only on the town circuits. Trim at every intersecting
	# road (including unpainted alleys) and cut the curb at driveways.
	for i in [0,1,2,3,4,5,6,7,8,9,21]:
		var line=roads[i].points
		var axis=0 if line[0][1]==line[1][1] else 1
		var normal=1-axis
		var centre=line[0][normal]
		var lo=maxf(line[0][axis],230. if axis==0 else 310.)
		var hi=minf(line[1][axis],672. if axis==0 else 590.)
		# At a T junction only cut the bank the side road enters from.
		var crossing={-1:[],1:[]}
		for other in roads:
			for j in range(1,other.points.size()):
				var a=other.points[j-1]
				var b=other.points[j]
				if a[axis]!=b[axis]:continue
				if minf(a[normal],b[normal])>centre or maxf(a[normal],b[normal])<centre:continue
				# On the six-metre streets the transverse walk owns the
				# corner. The longitudinal run is already cut back 1.84 m.
				var returns=town_walk and axis==0 and roads[i].width==6. and other.width==6.
				var half=roundf(other.width*.5)+(1.84 if axis else (0. if returns else 1.))
				var span=Vector2(a[axis]-half,a[axis]+half)
				for bank in [-1,1]:
					# At the farm edge of Laurel there is no west leg.
					if town_walk and i==2 and bank<0 and minf(a[normal],b[normal])>=centre:continue
					if town_walk and span.x>=(310 if axis else 300) and span.y<=(590 if axis else 672):
						var outer=centre+bank*(roundf(roads[i].width*.5)+1.83)
						if outer>=(300 if axis else 310) and outer<=(672 if axis else 590):
							if (a[normal]-centre)*bank<=0 and (b[normal]-centre)*bank<=0:continue
					crossing[bank].append(span)
		for side in [-1,1]:
			if (i==5 and side<0) or (i==9 and side>0):continue
			var offset=roundf(roads[i].width*.5)
			var edge=centre+side*offset
			var gaps=crossing[side].duplicate()
			# Existing cast island and price sign furnish their own sill.
			if i==0 and side<0:gaps.append(Vector2(580.4,603.6))
			if i==0 and side<0:gaps.append(Vector2(442.95,475.05))
			var cuts=gaps.duplicate()
			for op in openings:
				if absf(op[normal]-edge)<1.24:
					cuts.append(Vector2(op[axis]-op.z,op[axis]+op.z))
			var origin=Vector3(-600.,0.,edge-450.) if axis==0 else Vector3(edge-600.,0.,-450.)
			p.frame=Transform3D(Basis(Vector3.UP,-PI*.5*axis),origin)
			var sign_z=side if axis==0 else -side
			for interval in _runs(lo,hi,gaps):
				_slab(interval.x,interval.y,minf(0.,.19*sign_z),maxf(0.,.19*sign_z),"877d72",.011)
				_walk(interval.x,interval.y,minf(.18*sign_z,1.83*sign_z),maxf(.18*sign_z,1.83*sign_z),false,.038)
			for interval in _runs(lo,hi,cuts):
				p.box((interval.x+interval.y)*.5,.024,sign_z*.083,interval.y-interval.x,.057,.187,"d2c6ae")

static func _runs(lo,hi,cuts):
	cuts.sort_custom(func(a,b):return a.x<b.x)
	var ranges=[]
	for span in cuts:
		if span.x>=hi:break
		if span.x-lo>.09:ranges.append(Vector2(lo,span.x))
		lo=maxf(lo,span.y)
	if hi-lo>.09:ranges.append(Vector2(lo,hi))
	return ranges

func _fixture(x,z,y,heading=0.):
	p.frame=Transform3D(Basis(Vector3.UP,deg_to_rad(heading)),Vector3(x-600.,y,z-450.))

func _details():
	const Sidewalk=preload("../mill_sidewalk.gd")
	const Supply=preload("../main_delivery.gd")
	# Hardware store unloading on the south side of the service alley.
	# Retain Miller's post-outbreak broken windshield and scattered freight.
	_fixture(459.24,424.47,.014,90.)
	Supply.chassis(p)
	Supply.cab(p)
	Supply.freight_box(p)
	Supply.interruption(p)
	_fixture(454.11,423.37,.014,-4.)
	Supply.pallet(p)
	_fixture(454.63,425.96,.014,118.)
	Supply.hand_truck(p)
	_fixture(496.3,424.35,.014,2.)
	Supply.pallet(p)
	_fixture(631.54,401.43,.016,29.)
	preload("../pike_rack.gd").build(p)
	for item in [[456.91,445.72,.0575,180.],[371.,445.47,.038,180.],[343.,445.58,.038,180.],[390.,454.51,.038,0.],[462.,374.53,.038,180.],[574.58,454.52,.038,0.]]:
		_fixture(item[0],item[1],item[2],item[3])
		Sidewalk.hydrant(p)
	for item in [[442.01,443.64,.034,true],[441.19,443.64,.034,false],[506.28,443.6,.034,true],[362.21,423.38,.035,false]]:
		_fixture(item[0],item[1],item[2])
		Sidewalk.newsrack(p,item[3])
	for item in [[494.81,443.48,.034,0.],[516.97,364.04,.034,0.],[363.11,482.9,.034,180.],[276.18,421.52,.034,0.]]:
		_fixture(item[0],item[1],item[2],item[3])
		Sidewalk.bench(p)

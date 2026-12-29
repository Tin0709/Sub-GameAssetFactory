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

func build(plan,layout:Dictionary,sites:Dictionary):
	p=plan
	buildings=sites
	lay.p=p
	var saved=p.frame
	_market()
	_finch()
	_main_row()
	_civic()
	_works()
	for r in layout.buildings:
		if r.num>=22 and r.num<=58:_homes(r)
	_sidewalks(layout.roads.asphalt)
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
	for x in [442.5,453.5,464.5,475.5]:
		_slab(x-.5,x+.5,428.6,443.01,"817767",.016)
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
	_walk(472.85,475.15,366.72,373.6,true,.036)
	_walk(493.6,519.8,362.56,365.17)
	_walk(509.7,511.83,365.14,373.87,true)
	_slab(519.78,534.,355.8,373.4)
	_bays(520.17,358.87,4)
	_car(527.12,358.87,.012,0.,"474753")
	_drive(530.53,5.45,372.,375.)
	_drive(433.17,4.34,372.,375.)
	_drive(455.14,4.36,372.,375.)

extends RefCounted
## June Diner. The kitchen door at (-57.09,-1) faces the rear lot.
## Leave County 6 open in the east and the staff lane open in the west.
const Cars=preload("mill_cars.gd")
const Dairy=preload("june_dairy.gd")
const Beds=preload("mill_beds.gd")
const APRON=-.024
const LOT=-.045
const EGGSHELL="e7dabc"
const YELLOW="ddb65b"
const POST="58524d"
var p
var path=preload("main_paving.gd").new()

func build(plan):
	p=plan
	path.p=p
	var home=p.frame
	p.frame=Transform3D.IDENTITY
	service_bay()
	sidewalk()
	staff()
	waste()
	preload("street_stock.gd").season(p,"June last delivery",39.,func():abandoned(),true)
	p.frame=home

func service_bay():
	# Wide pour under the vehicle and a narrower connecting landing
	# for the dolly. The passenger side can be reached from the stoop.
	path.slab(-66.56,-58.82,-7.14,-4.08,"a39b8d",APRON)
	path.slab(-58.82,-55.61,-7.14,-3.6,"b6ad99",APRON)
	path.slab(-60.67,-58.82,-4.08,-2.72,"b6ad99",APRON)
	for z in [-7.03,-4.2]:
		p.box(-62.65,-.017,z,7.5,.014,.094,YELLOW)
	for x in [-65.36,-59.37]:
		p.box(x,-.017,-5.615,.088,.014,2.734,YELLOW)
	for z in [-6.65,-5.99,-5.33,-4.67]:
		p.box(-65.94,-.014,z,1.03,.015,.096,YELLOW,-.53)
	for x in [-62.43,-58.82]:
		p.box(x,-.017,-5.62,.026,.014,2.707,"706863")
	p.place(-62.365,-5.62,-90.)
	p.frame.origin.y=APRON
	var original=p.sectors
	p.sectors={}
	preload("dairy_van.gd").build(p)
	Cars.finish_row(p,original,Vector3i(-2,9,-1))
	p.sectors=original
	p.place(-58.92,-5.44,139)
	p.frame.origin.y=APRON
	Dairy.trolley(p)
	p.place(-58.18,-1.64,166.)
	p.frame.origin.y=.009
	Dairy.returns(p)
	p.frame=Transform3D.IDENTITY

func sidewalk():
	# Short concrete fillet at the return of the public sidewalk.
	path.slab(-50.5,-50.17,-6.42,17.8,"aca79b",-.017)
	# County 6 drops 62 mm from either sidewalk to a flush crossing.
	for end in [[-13.2,-.062],[-6.9,.057]]:
		var axes=Basis(Vector3(1.55,0,0),Vector3(0,.12,0),Vector3(0,end[1],.8))
		var top=.016 if end[1]<0. else .0135
		p.batch(Transform3D(axes,Vector3(-50.63,top-.06,end[0])),Color("b8aa96"))
	path.slab(-51.405,-49.5,-12.8,-7.3,"696867",-.015)
	for z in [-12.62,-7.48]:
		p.box(-50.46,-.008,z,1.87,.014,.125,EGGSHELL)
	for j in 6:p.patch(-50.63,-12.08+j*.81,1.44,.327,"e0d9bd",-.002)
	for z in [-13.17,-6.99]:
		p.patch(-49.677,z,.349,.681,"484849",-.018)
		for j in 5:p.box(-49.677,-.008,z-.23+j*.115,.314,.02,.039,"73716b")

func staff():
	# The western end leaves room for the van's swept tail. No kerb across
	# the through lane. The tree screen faces the house on Six-1.
	path.slab(-65.51,-59.44,-17.,-11.84,"766f67",LOT)
	for x in [-65.34,-62.48,-59.62]:
		p.box(x,-.035,-14.398,.09,.02,4.943,EGGSHELL)
	for x in [-63.91,-61.05]:
		p.box(x,.031,-16.316,1.662,.152,.192,"c6bda7")
		p.wall(x,.031,-16.316,1.662,.152,.192)
	p.place(-61.05,-14.34,181.)
	p.frame.origin.y=LOT
	var original=p.sectors
	p.sectors={}
	Cars.wagon(p,"8d4a32",true)
	Cars.finish_row(p,original,Vector3i(-2,9,-2))
	p.sectors=original
	p.frame=Transform3D.IDENTITY
	# A short cedar screen keeps headlamps off the Cobb bedroom wall.
	# The house approach and the east sight triangle remain open.
	const Z=-17.26
	for i in 5:
		var u=-67.42+i*2.54
		p.box(u,.52,Z,.153,1.43,.153,"725038")
		p.box(u,1.262,Z,.185,.064,.185,"957456")
		if i==4:continue
		for y in [.29,.84]:p.box(u+1.27,y,Z,2.397,.098,.096,"765137")
		for k in 6:
			var x=u+.303+k*.388
			var h=1.047+.018*sin(x*3.)
			p.box(x,h*.5+.014,Z+.082,.358,h,.057,["987053","936848","a47a56"][(k+i)%3])
	p.wall(-62.34,.52,Z,10.31,1.32,.19)
	if "open_gardens" in OS.get_cmdline_user_args():return
	Beds.tree(p,-67.51,-16.21,6.87,.88,4)
	for site in [[-67.32,3.27],[-57.04,4.72]]:
		var x=site[0]
		Beds.mulch(p,x,-16.19,site[1],1.56)
		for s in [-1.,1.]:
			p.box(x,.024,-16.19+.804*s,site[1]+.125,.155,.062,"928673")
			p.box(x+(site[1]*.5+.032)*s,.024,-16.19,.063,.155,1.55,"b4a893")
		for i in floori(site[1]/.74):
			var u=x-site[1]*.5+.53+i*.747
			if absf(u+67.51)>.42: Beds.plant(p,u,-16.31+.19*sin(u),-2,1.19+.35*sin(u*1.6),u*.63)
			if i%2==0:Beds.tuft(p,u+.14,-15.77,u,0)

func waste():
	path.slab(-54.85,-51.48,-5.41,-1.93,"9e9381",-.023)
	p.place(-53.26,-3.34,180.)
	p.frame.origin.y=-.023
	p.wall(0,.672,0,2.128,1.338,1.205)
	p.shade(0,0,2.04,1.15,.54,.92)
	for s in [-1.,1.]:
		p.box(s*.796,.088,0,.169,.176,1.14,POST)
	p.box(0,.632,0,1.988,1.004,1.121,"395852")
	p.box(0,1.157,0,2.05,.101,1.206,"537066")
	for s in [-1.,1.]:
		p.box(s*.531,1.254,0,1.011,.11,1.247,"2c3438")
		for i in 4:p.box(s*(.15+i*.238),1.32,-.046,.058,.039,1.07,"384244")
		p.box(s*.998,.743,0,.183,.214,1.254,"283c39")
		p.box(s*.998,.743,.631,.126,.125,.03,"1d2525")
		p.box(s*.793,.912,.571,.146,.091,.035,"dda256")
		p.box(s*.641,.643,.579,.075,1.025,.053,"486659")
	p.box(0,.67,.575,.759,.312,.035,EGGSHELL)
	p.box(0,.7,.603,.624,.077,.026,"3a5355")
	p.box(0,.601,.603,.424,.041,.026,"a45134")
	p.frame=Transform3D.IDENTITY

func abandoned():
	# A second crate left outside, interrupted paperwork on the way to the cart.
	p.place(-58.86,-2.04,111.)
	p.frame.origin.y=-.065
	Dairy.crate(p,0,0,0)
	p.frame=Transform3D.IDENTITY
	for sheet in [[-57.76,-3.14,.009,.34],[-57.89,-3.91,APRON,-.58],[-58.21,-4.6,APRON,1.11]]:
		p.place(sheet[0],sheet[1],rad_to_deg(sheet[3]))
		p.frame.origin.y=sheet[2]
		p.box(0,.005,0,.216,.01,.28,EGGSHELL)
		p.box(.007,.012,-.104,.179,.006,.032,"a34531")
		for j in 3:p.box(-.02,.012,-.024+j*.038,.128,.006,.014,"766d5b")

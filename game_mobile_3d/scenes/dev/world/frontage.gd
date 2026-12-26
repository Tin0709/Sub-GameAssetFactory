extends RefCounted
## Permanent parcel choices. Projected rooms replace their original wall opening.
const BAY={
	"Mill-0":[-1,.89,2.75],"Ridge-2":[-1,1.81,3.72],
	"Oak-1":[-1,1.39,3.12],"Six-3":[-1,.94,2.94],
	"Elm-1":[-1,1.04,3.35],"Elm-8":[1,1.31,3.24],
	"Elm-7":[1,1.72,3.61],"Park-4":[-1,2.12,3.7],
	"Ridge-5":[-1,1.24,3.04],"Laurel-3":[-1,1.05,2.94],
	"Six-2":[1,1.36,3.35],"Mill-4":[-1,1.5,3.49]
}
const DORMERS={
	"Oak-4":[[-2.75,1.12,.84],[.0,1.13,.91],[2.75,1.12,.84]],
	"Park-1":[[2.85,1.98,1.08]],"Six-4":[[0.,2.4,1.18]],
	"Elm-0":[[0.,1.27,.89]],"Elm-3":[[2.83,1.16,1.12]],
	"Elm-9":[[-3.32,1.13,1.23],[3.32,1.13,1.23]],
	"Park-3":[[-2.28,1.67,1.04]],"Oak-6":[[3.46,1.13,1.24]],
	"Laurel-0":[[2.48,1.82,1.21]],"Ridge-7":[[-2.05,1.91,1.18]]
}
const TRUSS={"Elm-2":5,"Elm-6":3,"Oak-3":5,"Mill-1":3,"Laurel-2":4,"Ridge-0":6,"Park-2":3,"Ridge-5":4}

static func projection(k)->Rect2:
	var bay=BAY[k.address]
	var cx=-(k.width+1.96)*.5 if bay[0]<0 else k.width*.61
	return Rect2(cx-bay[2]*.5,k.depth,bay[2],bay[1])

static func front(k,holes):
	var extent=projection(k)
	var cx=extent.get_center().x
	var half=extent.size.x*.5
	var run=extent.size.y
	var first=extent.position.x
	var last=extent.end.x
	# Facade expects local coordinates and reserves a corner post at each end.
	for sign in [-1,1]:
		var lo=-k.width if sign<0 else last-.188
		var hi=first+.188 if sign<0 else k.width
		var middle=(lo+hi)*.5
		var slots=[]
		for h in holes:
			if h[0]<=lo or h[0]>=hi:continue
			var slot=h.duplicate()
			slot[0]-=middle
			slots.append(slot)
		k.flat_front(middle,(hi-lo)*.5,slots)
	# A deep glazed window seat. Solid apron and side returns contain
	# the collision, leaving clear daylight between the original jambs.
	k.at(cx,0,k.depth)
	k.base(0,.399,run*.5,2.*half,.798,run,k.paint,k.BRICK if k.style==0 else k.WOOD)
	k.box(0,.831,run*.5,2.*half+.144,.098,run+.24,k.trim,k.WOOD,.012)
	k.box(0,2.654,run*.5,2.*half,.708,run,k.paint,k.WOOD)
	k.hit(0,1.58,run-.06,2.*half,1.5,.15)
	for s in [-1,1]:
		var x=s*(half-.107)
		for z in [.032,run-.084]:k.box(x,1.592,z,.214,1.432,.227,k.trim,k.WOOD,.015)
		k.at(cx+x,0,k.depth+run*.5,90.*s)
		k.pane(0,1.59,0,run-.202,1.44)
		k.hit(0,1.58,0,run,1.5,.17)
		k.box(0,1.867,0,run-.166,.065,.088,k.trim,k.WOOD)
		k.at(cx,0,k.depth)
		k.box(s*half*.498,1.59,run-.054,.112,1.44,.145,k.trim,k.WOOD,.011)
	k.pane(0,1.59,run-.064,2.*half-.28,1.44)
	k.box(0,1.86,run-.079,2.*half,.085,.119,k.trim,k.WOOD,.006)
	k.box(0,2.348,run,2.*half+.16,.155,.274,k.trim,k.WOOD,.011)
	k.layer="roof"
	k.box(0,3.013,run*.5,2.*half+.36,.129,run+.4,k.trim,k.WOOD,.015)
	if run>1.45:
		k.gable(cx,k.depth+run*.5,run*.5+.33,half+.264,3.215,1.33,k.spec[12],7,0.,90.)
	else:
		for j in 4:
			var step=(run+.22)/4.
			k.box(0,3.287-j*.072,(j+.5)*step,2.*half+.48,.121,step,k.spec[12],k.RIB,.012)

static func roof_details(k):
	k.layer="roof"
	for entry in DORMERS.get(k.address,[]):
		var x=entry[0]
		var half=entry[1]
		var rise=entry[2]
		var z=k.depth*.59
		# Follow the actual stepped course, keeping the sill clear of the
		# shingle at its base rather than burying it halfway into the pitch.
		var course_count=ceili((k.depth+.49)/.47)
		var rise_step=k.spec[5]/course_count
		var step=ceil((1.-z/(k.depth+.49))*course_count)
		if k.spec[4]=="barn":step=minf(step*1.57,.27*course_count+step*.73)
		var height=k.floor_y+3.063+step*rise_step
		k.at(x,height,z)
		var back=1.46
		k.box(0,.327,-back*.5,2.*half-.3,1.632,back,k.paint,k.WOOD)
		k.box(0,.594,.053,1.14,.966,.169,k.trim,k.WOOD,.012)
		k.box(0,.596,.151,.891,.769,.058,"30494e",k.GLAZE,.005)
		k.box(0,.606,.193,.063,.79,.039,k.trim,k.WOOD)
		k.box(0,.606,.191,.913,.063,.034,k.trim,k.WOOD)
		k.box(0,.146,.153,1.241,.113,.202,k.trim,k.WOOD,.011)
		k.gable(x,z-.7,1.041,half+.099,height+1.286,rise*.73,k.spec[12],6,0.,90.)
	if k.address in TRUSS:
		var n=2 if TRUSS[k.address]>=4 else 1
		k.at(0,0,k.depth+.546)
		var courses=ceili((k.width+.49)/.47)
		var radius=k.width*(.46+.039*TRUSS[k.address])
		k.box(0,3.479,0,2.*radius+.33,.209,.193,k.accent,k.WOOD,.015)
		for j in range(1-n,n):
			var q=float(j)/n
			var end=3.063+k.spec[5]*(1.-floor((absf(radius*q)+.1)/(k.width+.49)*courses)/courses)
			var h=end-3.57
			k.box(radius*q,3.57+h*.5,0,.177,h,.185,k.accent,k.WOOD,.012)
		k.box(0,4.196,.113,1.267,.901,.164,k.trim,k.WOOD,.014)
		for i in 5:k.box(0,3.917+.142*i,.199,1.05,.086,.047,k.accent,k.WOOD,.005)

const SCREEN={"Mill-3":-1,"Ridge-6":1,"Elm-5":-1,"Ridge-4":1,"Park-3":-1,"Oak-5":1}
static func porch(k):
	if not k.address in SCREEN:return
	var s=SCREEN[k.address]
	var p=k.spec[6]
	var end=p[1] if s>0 else -p[0]
	var start=k.entrance+s*1.36
	var z=k.depth+p[2]-.185
	var span=absf(end-start)-.238
	var cx=(end+start)*.5
	k.layer="outside"
	k.at(cx,0,z)
	# Glazed return at the weather end. Keep the original guard below.
	for i in 3:
		k.pane((i-1)*span/3.,1.636,0,span/3.-.045,1.394)
	for j in [-1,1]:k.box(j*span/6.,1.637,0,.123,1.484,.144,k.trim,k.WOOD,.011)
	k.box(0,1.958,0,span,.079,.127,k.trim,k.WOOD,.007)
	k.box(0,.928,0,span,.118,.165,k.trim,k.WOOD,.008)
	k.hit(0,1.667,0,span,1.457,.134)
	var run=p[2]-.525
	k.at(end,0,z-.166-run*.5,90.*s)
	k.pane(0,1.647,0,run,1.49)
	k.box(0,.457,0,run,.902,.168,k.paint,k.WOOD,.011)
	for y in [.926,1.958,2.48]:k.box(0,y,0,run,.123,.179,k.trim,k.WOOD,.009)
	k.hit(0,1.164,0,run,2.328,.176)

const ENCLOSED=["Laurel-4","Elm-4","Oak-2","Laurel-1","Mill-2"]
static func motor_house(k,run,extent):
	if not k.address in ENCLOSED:return
	# Side wall at the outboard line, leaving the full driveway open.
	k.layer="outside"
	k.box(extent-.14,1.226,0,.212,2.452,run-.536,k.paint,k.BRICK)
	k.hit(extent-.14,1.226,0,.212,2.452,run-.536)
	k.box(extent-.14,.305,0,.254,.541,run-.528,k.trim,k.BLOCK,.009)
	k.box(extent*.5,2.447,run*.5-.14,extent,.194,.233,k.trim,k.WOOD,.013)
	k.layer="roof"
	for j in 5:
		k.box(extent*.5,2.379,run*.5-.491-j*.471,extent-.504,.101,.457,k.trim,k.RIB,.009)
	k.box(extent*.5,2.391,-run*.5,extent,.21,.167,k.trim,k.WOOD,.011)

# Corner porch returns face the side yard. The open path stays on the
# left of the building; no side slab or rail crosses a right-hand drive.
const RETURN={"Ridge-1":[1.79,3.88],"Ridge-3":[2.19,5.62],"Six-1":[1.65,4.36]}
static func wrap(k):
	if not k.address in RETURN:return
	var p=RETURN[k.address]
	var reach=p[0]
	var length=p[1]
	var left=-k.width-reach
	var face=k.depth+k.spec[6][2]
	var back=k.depth-length
	var span=face-back
	var cx=left+reach*.5
	var cz=(face+back)*.5
	k.layer="outside"
	# The front porch slab already extends .205 m past its post.
	k.at(0,0,0)
	k.box(cx,-.044,k.depth-length*.5,reach,.12,length,k.HONEY,k.WOOD,.009)
	k.box(cx-.105,-.044,(face+k.depth)*.5,reach-.21,.12,face-k.depth,k.HONEY,k.WOOD,.009)
	k.box(left+.16,2.49,cz,.232,.219,span,k.accent,k.WOOD,.011)
	k.box(cx,2.489,face-.185,reach,.222,.227,k.accent,k.WOOD,.011)
	for j in 4:
		var z=back+.175+(span-.36)*j/3.
		k.base(left+.16,1.201,z,.241,2.402,.241,k.trim,k.WOOD)
		k.box(left+.16,.255,z,.357,.528,.357,k.paint,k.BRICK,.014)
		if j==3:continue
		var step=(span-.36)/3.
		for y in [.28,.836]:k.box(left+.16,y,z+step*.5,.126,.113,step-.22,k.trim,k.WOOD,.008)
		k.hit(left+.16,.44,z+step*.5,.124,.881,step-.216)
	k.layer="roof"
	# Project the roof right up to the adjoining lean-to and cap the seam.
	for j in 4:
		var step=(reach+.19)/4.
		var x=-k.width-(j+.5)*step
		k.box(x,2.949-j*.087,cz,step,.186,span+.49,k.spec[12],k.RIB,.012)
	k.box(-k.width-.22,3.06,(face+k.depth)*.5,.331,.151,face-k.depth+.38,k.trim,k.METAL,.013)

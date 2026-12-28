extends RefCounted
## Permanent parcel choices. Projected rooms replace their original wall opening.
const BAY={
	"Oak-3":[-1,2.497,3.496],
	"Mill-0":[-1,.89,2.75],"Ridge-2":[-1,1.81,3.72],
	"Oak-1":[-1,1.39,3.12],"Six-3":[-1,.94,2.94],
	"Elm-1":[-1,1.04,3.35],"Elm-8":[1,1.31,3.24],
	"Elm-7":[1,1.72,3.61],"Park-4":[-1,2.12,3.7],
	"Ridge-5":[-1,1.24,3.04],"Laurel-3":[-1,1.05,2.94],
	"Six-2":[1,1.36,3.35],"Mill-4":[-1,1.5,3.49]
}
const DORMERS={
	"Oak-5":[[-3.21,1.71,1.26]],
	"Oak-4":[[-2.75,1.12,.84],[.0,1.13,.91],[2.75,1.12,.84]],
	"Park-1":[[2.85,1.98,1.08]],"Six-4":[[0.,2.4,1.18]],
	"Elm-0":[[0.,1.27,.89]],
	"Oak-6":[[3.46,1.13,1.24]],
	"Laurel-0":[[2.48,1.82,1.21]],"Ridge-7":[[-2.05,1.91,1.18]]
}
const Joinery=preload("joinery.gd")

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
	if k.address=="Oak-3":
		Joinery.parrish(k,cx,half,run)
	elif run>1.45:
		k.gable(cx,k.depth+run*.5,run*.5+.33,half+.264,3.215,1.33,k.spec[12],7,0.,90.)
	else:
		for j in 4:
			var step=(run+.22)/4.
			k.box(0,3.287-j*.072,(j+.5)*step,2.*half+.48,.121,step,k.spec[12],k.RIB,.012)

static func roof_details(k):
	k.layer="roof"
	if k.address=="Elm-9":kerr_shed(k)
	if k.address=="Elm-3":sloan_lights(k)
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
	if k.spec[4]=="front":Joinery.gable_end(k)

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
	if k.address=="Ridge-3":
		tate_return(k,reach,length)
		return
	# Project the roof right up to the adjoining lean-to and cap the seam.
	for j in 4:
		var step=(reach+.19)/4.
		var x=-k.width-(j+.5)*step
		k.box(x,2.949-j*.087,cz,step,.186,span+.49,k.spec[12],k.RIB,.012)
	k.box(-k.width-.22,3.06,(face+k.depth)*.5,.331,.151,face-k.depth+.38,k.trim,k.METAL,.013)

# Kerr's loft conversion. The low shed sits between shingle courses and
# dies into the main pitch before the ridge. Four paired sash lights.
static func kerr_shed(k):
	var span=k.depth+.49
	var steps=ceili(span/.47)
	var face=span*(1.-5.59/steps)
	var sill=3.063+k.spec[5]*6./steps
	var hw=2.91
	k.at(1.23,sill,face)
	k.box(0,.348,-1.398,hw*2.,1.75,2.796,k.paint,k.WOOD)
	for side in [-1,1]:
		k.box(side*(hw-.073),.517,.032,.154,1.422,.119,k.trim,k.WOOD,.012)
	# Deliberate centre joint separates the two pairs.
	for x in [-1.963,-.773,.773,1.963]:
		k.box(x,.646,.042,1.174,1.033,.134,k.trim,k.WOOD,.011)
		k.box(x,.639,.128,.956,.824,.061,"35515a",k.GLAZE,.005)
		k.box(x,.591,.182,1.017,.084,.073,k.trim,k.WOOD,.006)
		k.box(x,.838,.17,.053,.438,.049,k.trim,k.WOOD)
	for side in [-1,1]:
		k.box(1.36*side,.123,.112,2.552,.111,.307,k.trim,k.WOOD,.009)
	var run=(face+.162)/7.
	for j in 7:
		var y=1.315+j*.077
		var z=.237-(j+.5)*run
		k.box(0,y,z,hw*2.+.449,.179,run,k.spec[12],k.TAR,.011)
		if j==0:continue
		for side in [-1,1]:
			k.box(side*(hw-.039),(y+1.12)*.5,z,.079,y-1.167,run,k.paint,k.WOOD)
			k.box(side*(hw+.09),y-.13,z,.166,.111,run,k.trim,k.WOOD,.008)
	k.box(0,1.191,.171,hw*2.+.363,.137,.142,k.trim,k.WOOD,.011)

# Five folded courses meet along a stepped diagonal. Each piece stops at
# the next one, keeping two ribbed surfaces off the same depth plane.
static func tate_return(k,reach,length):
	var face=k.spec[6][2]+.28
	var left=reach+.28
	var right=k.width+.28
	var back=-length-.24
	var enamel="385f5d"
	k.at(0.,0.,k.depth)
	for i in 5:
		var y=3.056-i*.096
		var x=-k.width-left*i/5.
		var z=face*i/5.
		var span=right-x
		var step=face/5.
		var rise=left/5.
		k.box(x+span*.5,y,z+step*.5,span,.173,step,enamel,k.RIB,.009)
		var run=z+step-back
		k.box(x-rise*.5,y,back+run*.5,rise,.173,run,enamel,k.RIB,.009)
		if i==4:
			k.box((right+x-rise)*.5,y-.067,face+.021,span+rise,.187,.126,k.trim,k.WOOD,.009)
			k.box(x-rise-.014,y-.067,back+run*.5,.122,.187,run,k.trim,k.WOOD,.009)
			k.box(x-rise-.039,y-.143,face+.047,.175,.108,.171,k.IRON,k.METAL,.012)
	# Complete the guard around the previously open outer corner.
	var gap=reach-.389
	var mid=-k.width-.123-gap*.5
	var rim=face-.465
	k.layer="outside"
	for y in [.28,.836]:k.box(mid,y,rim,gap,.113,.126,k.trim,k.WOOD,.008)
	k.hit(mid,.44,rim,gap,.881,.124)
	# Perforated loft grille on the sunward gable, clear of the folded seam.
	k.layer="roof"
	k.at(-k.width-.54,4.15,0.,-90.)
	k.box(0,0,0,1.31,.86,.107,k.trim,k.WOOD,.013)
	k.box(0,0,.063,1.126,.696,.042,"2b3533",k.METAL)
	for i in 5:k.box(0,.133*(i-2),.097,1.074,.092,.081,enamel,k.WOOD,.008)
	k.box(0,-.442,.04,1.423,.089,.227,k.trim,k.WOOD,.012)

# A short pair of sash windows under one shallow standing-seam roof.
# Sit on the sixth course, with the last pan tucked below the ridge.
static func sloan_lights(k):
	var span=k.depth+.49
	var steps=ceili(span/.47)
	var face=span*(1.-5.55/steps)
	var sill=k.floor_y+3.063+6.*k.spec[5]/steps
	k.at(2.91,sill,face)
	k.box(0,.497,-1.164,3.67,1.541,2.328,k.paint,k.WOOD)
	for side in [-1.,1.]:
		k.box(side*1.766,.609,.049,.144,1.307,.124,k.trim,k.WOOD,.012)
		var x=side*.773
		k.box(x,.644,.053,1.32,1.042,.149,k.trim,k.WOOD,.015)
		k.box(x,.644,.15,1.119,.851,.058,"354c52",k.GLAZE,.005)
		k.box(x,.627,.202,1.166,.092,.067,k.trim,k.WOOD,.006)
		k.box(x,.655,.187,.062,.88,.043,k.trim,k.WOOD)
	k.box(0,.105,.132,3.117,.113,.273,k.trim,k.WOOD,.012)
	k.box(0,1.21,.175,3.999,.157,.235,k.trim,k.WOOD,.012)
	var step=(face-.066)/7.
	for i in 7:
		var z=.315-(i+.5)*step
		var y=1.308+i*.077
		k.box(0,y,z,4.097,.144,step,k.spec[12],k.TAR,.009)
		if i>0:k.box(0,1.208+i*.0385,z,3.658,.136+i*.077,step,k.paint,k.WOOD)

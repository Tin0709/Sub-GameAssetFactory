extends RefCounted
## The front gables are solid, cold attics above the roof cut. All trim
## follows the same roof layer so it cannot hover over the floor plan.
const WINDOWS={"Elm-5":[3,.81,1.19],"Elm-2":[3,.69,1.18],"Mill-1":[2,.87,.914],"Oak-3":[1,1.281,1.18],"Ridge-5":[3,.553,.832]}
const TRUSSES={"Ridge-0":[3.9,2.1],"Six-1":[3.35,1.88],"Elm-6":[3.83,2.06],"Laurel-2":[4.53,2.56]}
const BRICK=["Oak-3","Laurel-2","Elm-2","Park-2","Mill-1","Elm-0"]
const TIMBER=["Ridge-0","Ridge-5","Six-1","Mill-3","Ridge-6"]
const LOG="73472e"

static func beam(k,x,y,u,v,z,w,c):
	var before=k.frame
	k.frame=before*Transform3D(Basis(Vector3.BACK,atan2(v-y,u-x)),Vector3((x+u)*.5,(y+v)*.5,z))
	k.box(0,0,0,Vector2(u-x,v-y).length()+.026,w,w,c,k.WOOD,.011)
	k.frame=before

static func gable_end(k):
	var name=k.address
	var rise=k.spec[5]
	k.at(0,3.063,k.depth+(.543 if name!="Elm-2" else k.spec[6][2]+.468))
	if WINDOWS.has(name):
		var data=WINDOWS[name]
		var n=data[0]
		var w=data[1]
		var h=data[2]
		var center=.508+h*.5
		var width=n*w+.198
		k.box(0,center,.055,width,h+.152,.156,k.trim,k.WOOD,.014)
		for i in n:
			var x=w*(i-(n-1)*.5)
			var height=h-.28 if i!=1 and n==3 and name=="Elm-2" else h
			k.box(x,center,.149,w-.1,height,.049,"334b54",k.GLAZE)
			k.box(x,center+.073,.18,w-.075,.062,.041,k.trim,k.WOOD)
			if w>.68:k.box(x,center,.183,.061,height,.044,k.trim,k.WOOD)
		k.box(0,.42,.12,width+.239,.132,.325,k.trim,k.WOOD,.009)
		k.box(0,center+.5*h+.12,.112,width+.245,.162,.233,k.accent,k.WOOD,.013)
		if name=="Oak-3":
			for s in [-1,1]:
				for j in 5:k.box(s*(width*.5+.343),center+.207*(j-2),.074,.493,.184,.119,k.accent,k.WOOD,.008)
		if name=="Mill-1":
			for j in [-2,-1,1,2]:
				var x=j*1.886
				var y=(1.-absf(x)/(k.width+.49))*rise-.424
				k.box(x,y,.197,.169,.204,.421,LOG,k.WOOD,.01)
				k.box(x,y-.226,.043,.115,.282,.135,LOG,k.WOOD,.009)
	elif TRUSSES.has(name):
		var r=TRUSSES[name][0]
		var h=TRUSSES[name][1]
		var c="543220" if name in TIMBER else k.accent
		k.box(0,.382,.061,r*2.+.49,.216,.208,c,k.WOOD,.012)
		k.box(0,(h+.32)*.5,.073,.237,h-.18,.184,c,k.WOOD,.014)
		for s in [-1,1]:
			beam(k,.0,h,s*r,.382,.071,.172,c)
			if name in ["Six-1","Ridge-0"]:
				beam(k,.0,.382,s*r*.5,(h+.382)*.5,.067,.136,c)
			elif name=="Laurel-2":
				for j in range(1,4):
					var y=(1.-j*.21)*(h-.382)
					k.box(r*s*j*.21,.382+y*.5,.065,.119,y,.129,c,k.WOOD)
			else:beam(k,s*r*.4,.382,0,h,.061,.119,c)
			k.box(r*s,.374,.134,.253,.262,.231,LOG,k.WOOD,.011)
	else:
		var count=2 if name=="Laurel-4" else 1
		for i in count:
			var x=(i-(count-1)*.5)*1.67
			k.box(x,1.04,.044,1.241,.92,.144,k.trim,k.WOOD,.014)
			for j in 5:k.box(x,.765+.142*j,.129,1.05,.089,.057,k.accent,k.WOOD,.005)
		k.box(0,.241,.021,1.46*k.width,.152,.131,k.trim,k.WOOD,.012)

static func pier(k,x,side,half,length):
	if k.address in BRICK:
		var c="925441" if k.address!="Elm-0" else "7a7262"
		k.base(x,.444,0,.598,.888,.576,c,k.BRICK)
		k.box(x,.906,0,.684,.146,.676,"c6b7a2",k.STONE,.014)
		k.hit(x,1.69,0,.402,1.458,.402)
		if k.address in ["Oak-3","Mill-1"]:
			for s in [-1,1]:k.box(x+.179*s,1.672,0,.16,1.47,.266,k.trim,k.WOOD,.013)
		else:
			for j in 4:
				var d=.454-.054*j
				k.box(x,1.143+.365*j,0,d,.366,d,k.trim,k.WOOD,.009)
		k.box(x,2.341,0,.554,.163,.422,k.trim,k.WOOD,.016)
	elif k.address in TIMBER:
		k.base(x,.225,0,.508,.45,.489,"827564",k.STONE)
		k.base(x,1.436,0,.298,2.012,.296,LOG,k.WOOD)
		k.box(x,.489,0,.331,.132,.324,"46403d",k.METAL)
		beam(k,x,1.787,x-side*.836,2.487,0,.176,LOG)
	else:return false
	if half<2.:k.box(x,2.622,-length*.5,.204,.2,length+.175,k.trim,k.WOOD,.012)
	return true

# Parrish. The projecting sewing bay carries a little shingled attic.
# Treat the entire upper box as roof, leaving the glazed seat in cutaway.
static func parrish(k,cx,r,run):
	var z=k.depth+run
	k.at(cx,0.,z)
	var pine="386054"
	var board="967649"
	k.box(0.,4.43,-r,2.*r,2.728,2.*r,k.paint,k.WOOD)
	for y in [3.195,5.694]:
		k.box(0.,y,-r,2.*r+.185,.212,2.*r+.185,k.trim,k.WOOD,.014)
		k.box(0.,y+.098,-r,2.*r+.198,.057,2.*r+.198,board,k.WOOD,.008)
	for turn in [0.,-90.,90.]:
		k.at(cx,0.,z-r,turn)
		for s in [-1,1]:
			k.box(s*(r-.096),4.465,r+.041,.191,2.324,.104,k.trim,k.WOOD,.011)
		var count=3 if turn==0. else 1
		var mid=0. if count==3 else (.983 if turn==-90. else -.983)
		for i in count:
			var x=mid+.816*(i-(count-1)*.5)
			k.box(x,4.497,r+.06,.768,1.511,.143,k.trim,k.WOOD,.012)
			k.box(x,4.523,r+.15,.587,1.313,.048,"354e58",k.GLAZE)
			for t in [-1,1]:
				k.box(x,4.718+t*.177,r+.186,.619,.053,.048,k.trim,k.WOOD)
			k.box(x,4.697,r+.188,.057,1.017,.052,k.trim,k.WOOD)
		for y in [3.753,5.267]:k.box(mid,y,r+.099,.824*count+.264,.141,.272,pine,k.WOOD,.009)
	k.at(cx,0.,z-r)
	k.box(0.,5.868,0.,r*2.+.668,.162,r*2.+.668,pine,k.WOOD,.013)
	for i in 9:
		var span=4.342-i*.454
		var y=6.076+.258*i
		k.box(0.,y,0.,span,.258,span,k.spec[12],k.TAR,.009)
		if i==0 or i==7:k.box(0.,y-.094,0.,span+.096,.062,span+.096,pine,k.TAR,.008)
	k.box(0.,8.329,0.,.292,.473,.292,pine,k.METAL,.015)
	k.box(0.,8.62,0.,.236,.217,.236,"bc8640",k.METAL,.029)

# Pearce. The entire street-facing roof extends to the porch piers.
# Both long sides slope to a continuous fascia. Five clipped courses
# return toward the ridge above the upper sash.
static func pearce_roof(k):
	k.layer="roof"
	k.at(0,0,0)
	var pitch=k.spec[5]/14.
	var stride=(k.width+.596)/14.
	var end=k.depth+k.spec[6][2]+.418
	var back=-(k.depth+.469)
	var clay=k.spec[12]
	for i in 14:
		var side=(14-i)*stride
		var north=end-.465*maxi(0,i-8)
		var y=3.063+pitch*i
		var run=north-back
		k.box(0.,y+pitch*.5,(north+back)*.5,2.*side,pitch,run,clay,k.TAR,.011)
		for s in [-1,1]:
			k.box(s*(side+.019),y+.046,(north+back)*.5,.052,.092,run+.036,"775647",k.TAR,.006)
		if i>0:
			k.box(0.,y+pitch*.5,back-.018,side*2.-.201,pitch,.049,k.paint,k.WOOD)
			if i<=8:k.box(0.,y+pitch*.5,north+.019,side*2.-.19,pitch,.057,k.paint,k.WOOD)
		if i==8:k.box(0.,y+pitch-.052,north+.077,side*2.+.187,.122,.31,"794c39",k.WOOD,.012)
	k.box(0.,3.124+k.spec[5],(end+back-2.35)*.5,.289,.133,end-back-2.218,clay,k.TAR,.009)
	gable_end(k)
	k.at(0.,0.,end+.066)
	k.box(0.,3.232,.021,12.67,.194,.156,"874a34",k.WOOD,.014)
	for side in [-1,1]:
		beam(k,side*4.11,3.286,side*1.551,4.691,.066,.143,LOG)
		for j in 3:
			var x=side*(1.636+j*1.482)
			var y=4.677-.63*j
			k.box(x,y,.118,.172,.174,.629,LOG,k.WOOD,.011)
		for j in 4:k.box(side*(1.622+.47*j),3.446,.044,.114,.277,.169,k.trim,k.WOOD,.011)

static func pearce_porch(k):
	var length=k.spec[6][2]
	var edge=k.depth+length
	k.at(0.,0.,edge-.185)
	k.box(0.,2.873,-length*.5,12.124,.413,length+.079,k.trim,k.WOOD,.012)
	k.box(0.,2.827,.063,12.226,.236,.211,LOG,k.WOOD,.013)
	for j in 13:k.box(.972*(j-6),2.884,.319,.165,.262,.673,LOG,k.WOOD,.011)
	for side in [-1,1]:
		beam(k,5.808*side,1.822,4.706*side,2.677,.114,.171,LOG)
		k.box(5.8*side,2.732,-length*.5,.233,.305,length+.388,LOG,k.WOOD,.011)

# Price. The long west pitch runs down over the workroom. The shorter,
# steeper east side sheds away from the kitchen to a reclaimed brick flue.
static func price_roof(k):
	var clay=k.spec[12]
	var peak=1.756
	var run=k.depth+.515
	var pitch=k.spec[5]/15.
	var trim="bca47a"
	k.at(0,0,0)
	k.layer="roof"
	for i in 15:
		var west=lerpf(-6.779,peak,i/15.)
		var east=lerpf(6.779,peak,i/15.)
		var y=3.063+i*pitch
		var mid=(west+east)*.5
		k.box(mid,y+pitch*.5,0.,east-west,pitch,run*2.,clay,k.TAR,.009)
		for side in [-1,1]:
			k.box(west-.014 if side<0 else east+.014,y+.044,0.,.046,.084,run*2.+.025,"8a5842",k.RIB,.005)
			if i>0:
				k.box(mid,y+pitch*.5,side*(run+.011),east-west-.228,pitch,.079,k.paint,k.WOOD)
				k.box(west+.14,y+pitch*.5,side*(run+.069),.274,pitch,.101,trim,k.WOOD)
				k.box(east-.12,y+pitch*.5,side*(run+.069),.234,pitch,.101,trim,k.WOOD)
	k.box(peak,7.008,0.,.366,.155,run*2.+.157,"552e26",k.RIB,.012)
	k.at(peak,0,run+.087)
	k.box(0.,4.795,0.,2.237,1.85,.149,trim,k.WOOD,.009)
	for s in [-1,1]:
		var x=.534*s
		k.box(x,4.789,.091,.91,1.57,.043,"354758",k.GLAZE)
		k.box(x,4.789,.126,.063,1.591,.046,k.trim,k.WOOD)
		k.box(x,4.815,.125,.932,.095,.065,k.trim,k.WOOD,.006)
		k.box(x,5.229,.128,.933,.039,.047,k.trim,k.WOOD)
		for i in 7:k.box(s*1.414,4.172+.211*i,.033,.469,.179,.134,"46635a",k.WOOD,.006)
	k.box(0.,3.919,.047,2.51,.165,.38,"694932",k.WOOD,.013)
	k.box(0.,5.696,.037,2.521,.181,.314,LOG,k.WOOD,.009)
	# Blank siding over the lower left bay carries a barn star.
	k.at(-2.912,4.165,run+.146)
	var fixed=k.frame
	for i in 8:
		k.frame=fixed.rotated_local(Vector3.BACK,i*TAU/8.)
		for j in 3:k.box(0.,.186+j*.148,.011,.232-.071*j,.153,.097,"9e4631" if i%2 else "713b2e",k.WOOD,.007)
	k.frame=fixed
	k.box(0.,0.,.053,.253,.253,.121,trim,k.WOOD,.01)
	k.at(k.width+.245,0,0)
	k.layer="walls"
	k.base(0.,2.435,0.,.742,4.87,1.127,"955543",k.BRICK)
	k.box(0.,4.886,0.,.889,.197,1.284,"c9bda7",k.STONE,.011)
	for s in [-1,1]:k.box(0.,5.077,.263*s,.426,.19,.401,"703533",k.BRICK,.011)

# Ellison. The hipped attic has a continuous run of high fixed lights.
# The chimney stays outside the new upper cap, over the original hearth.
static func ellison_roof(k):
	k.layer="roof"
	k.at(0.,0.,0.)
	var tile=k.spec[12]
	var cedar="82583a"
	k.box(0.,3.099,0.,13.94,.086,11.839,k.trim,k.WOOD,.009)
	for i in 7:
		k.box(0.,3.205+i*.161,0.,14.02-.942*i,.161,11.936-1.124*i,tile,k.TAR,.007)
	k.box(0.,3.182,0.,14.113,.09,12.014,cedar,k.WOOD,.007)
	k.box(0.,4.666,0.,7.764,.855,4.687,cedar,k.WOOD)
	for s in [-1,1]:
		for face in [0,1]:
			var span=7.764 if face==0 else 4.687
			var n=10 if face==0 else 6
			var w=(span-.394)/n
			k.at(0. if face==0 else s*3.881,4.645,s*2.342 if face==0 else 0.,(180. if s<0 else 0.) if face==0 else s*90.)
			for j in n:
				var x=w*(j-(n-1)*.5)
				k.box(x,0.,.009,w-.1,.677,.067,"355665",k.GLAZE)
				k.box(x,.148,.054,w-.062,.065,.062,k.trim,k.WOOD)
				k.box(x+w*.5,.0,.067,.083,.723,.116,k.trim,k.WOOD,.005)
			k.box(-w*n*.5,.0,.067,.083,.723,.116,k.trim,k.WOOD,.005)
	k.at(0.,0.,0.)
	k.box(0.,4.256,0.,7.99,.101,4.936,k.trim,k.WOOD,.006)
	k.box(0.,5.068,0.,8.99,.188,5.914,cedar,k.WOOD,.013)
	for i in 6:k.box(0.,5.211+i*.122,0.,9.17-i*.967,.122,6.113-i*.967,tile,k.TAR,.006)
	k.box(0.,5.942,0.,3.314,.142,.307,tile,k.RIB,.009)
	k.at(-k.width-.192,0.,0.)
	k.layer="walls"
	k.base(0.,2.425,0.,.836,4.85,1.64,"954f3c",k.BRICK)
	k.box(0.,4.754,0.,.934,.225,1.73,cedar,k.BRICK)
	k.box(0.,4.947,0.,1.005,.168,1.845,k.trim,k.STONE,.014)
	for j in [-1,0,1]:k.box(0.,5.138,.524*j,.438,.241,.413,"603529",k.BRICK)

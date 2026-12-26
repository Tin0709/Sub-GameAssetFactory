extends RefCounted
## Three specific remodels off Mill Road. Dimensions are local to the lot.
## The attic, cap and skylights follow the existing roof cutaway.
const Join=preload("joinery.gd")
const WALNUT="53382c"
const PINE="355352"
const LIMESTONE="b7a28b"

static func roof(k)->bool:
	k.layer="roof"
	k.at(0,0,0)
	match k.address:
		"Mill-0":baker(k)
		"Elm-8":reeves(k)
		_:return false
	return true

# The Baker family added a tall shed over the living-room side of the
# original ranch. A strip of borrowed light faces back across the low wing.
static func baker(k):
	var cut=-1.96
	var ends=k.depth+.72
	var top=0.
	var low=0.
	for sign in [-1,1]:
		var courses=12 if sign<0 else 21
		var length=k.width+.61-cut*sign
		var step=length/courses
		var change=(1.04 if sign<0 else 2.42)/courses
		for i in courses:
			var x=cut+sign*(length-step*(i+.5))
			var y=3.079+i*change
			k.box(x,y+.053,0,step,.168,2.*ends,k.spec[12],k.TAR,.009)
			k.box(x+sign*(step*.5+.012),y+.032,0,.053,.108,2.*ends+.035,"705148",k.TAR,.007)
			var h=y-3.061
			if i==0:continue
			for f in [-1,1]:
				k.box(x,3.054+h*.5,f*k.depth,step,h,.168,"925645" if sign<0 else "ad764b",k.WOOD)
				k.box(x,y,f*(ends-.016),step,.21,.147,WALNUT,k.WOOD,.009)
		var height=3.079+change*(courses-1)
		if sign<0:low=height
		else:top=height
		k.box(sign*(k.width+.552),3.047,0,.164,.214,ends*2.,PINE,k.WOOD,.01)
		k.box(cut+sign*step*.5,height,0,step,.206,ends*2.+.123,WALNUT,k.WOOD,.011)
	# Glazed attic lights and mullions along the raised seam.
	var span=top-low-.123
	var y=(top+low)*.5
	k.box(cut,y,0,.245,span,k.depth*2.+.31,PINE,k.WOOD)
	for i in 8:
		var z=k.depth*.25*(i-3.5)
		k.box(cut-.142,y,z,.044,span-.154,k.depth*.25-.12,"536f76",k.GLAZE)
		k.box(cut-.193,y+.09,z,.07,.061,k.depth*.25-.116,k.trim,k.WOOD)
	for f in [-1,1]:
		k.box(cut+.031,y,f*(k.depth+.103),.221,span+.112,.253,WALNUT,k.WOOD,.011)
		k.box(cut+1.85,4.018,f*(k.depth+.122),3.41,.882,.131,WALNUT,k.WOOD,.012)
		for j in 4:
			k.box(cut+.646+j*.804,4.018,f*(k.depth+.197),.708,.746,.049,"526970",k.GLAZE)
		k.box(cut+1.85,3.566,f*(k.depth+.205),3.72,.122,.307,k.trim,k.WOOD,.012)
	k.box(cut+.04,top+.132,0,.421,.132,2.*ends+.176,"4c4843",k.RIB,.016)
	# Brick end chimney with a wide, low shoulder.
	k.layer="walls"
	k.base(-k.width-.24,2.216,0,.813,4.432,1.517,"874634",k.BRICK)
	k.box(-k.width-.241,4.496,0,.971,.149,1.682,LIMESTONE,k.STONE,.016)
	for i in [-1,1]:k.box(-k.width-.241,4.688,i*.396,.585,.254,.581,"663529",k.BRICK,.012)

# Reeves cottage. The roof clips the gable ends above the collar beam.
# Narrower upper courses continue into the rear hip, leaving a broad end
# for the two attic vents. Chimney stands between the two side openings.
static func reeves(k):
	var w=k.width+.48
	var depth=k.depth+.51
	var count=16
	var step=w/count
	var rise=k.spec[5]/count
	for i in count:
		var end=depth-maxi(0,i-10)*.475
		var half=w-step*i
		var y=3.063+i*rise
		k.box(0,y+.5*rise,0,2.*half,rise,2.*end,k.spec[12],k.TAR,.01)
		for s in [-1,1]:
			k.box(s*(half+.031),y+.048,0,.065,.096,end*2.+.025,"985d49",k.TAR,.007)
			if i<=10:
				k.box(0,y+.5*rise,s*(depth+.009),half*2.-.245,rise,.081,"e3d1ac",k.WOOD)
			else:
				k.box(0,y+.061,s*(end+.014),half*2.,.131,.114,"89513f",k.TAR,.008)
	k.box(0,3.102+k.spec[5],0,.391,.166,2.*(depth-2.36),"512f2e",k.TAR,.016)
	for sign in [-1,1]:
		k.at(0,3.063,sign*(depth+.098),0. if sign>0 else 180.)
		k.box(0,.118,0,w*2.-.19,.232,.172,WALNUT,k.WOOD,.016)
		k.box(0,2.848,0,5.1,.179,.135,WALNUT,k.WOOD,.012)
		for s in [-1,1]:
			Join.beam(k,s*6.24,.042,s*2.19,2.764,.052,.174,WALNUT)
			k.box(s*1.45,1.469,0,.162,2.728,.151,WALNUT,k.WOOD,.009)
			Join.beam(k,s*4.987,.194,s*1.468,2.735,.02,.161,WALNUT)
			Join.beam(k,s*3.39,.173,s*1.499,1.558,.014,.141,WALNUT)
			k.box(s*.522,1.56,.014,.965,1.58,.181,WALNUT,k.WOOD,.014)
			k.box(s*.522,1.56,.117,.755,1.345,.066,"485251",k.GLAZE)
			for j in [-1,1]:k.box(s*.522,1.56+j*.217,.168,.755,.067,.055,k.trim,k.WOOD)
			k.box(s*.522,1.56,.165,.062,1.345,.063,k.trim,k.WOOD)
		k.box(0,.736,.102,2.404,.145,.417,LIMESTONE,k.STONE,.016)
	k.at(-k.width-.19,0,0)
	k.layer="walls"
	k.base(0,1.745,0,1.137,3.49,1.716,"8e7968",k.STONE)
	k.box(0,3.639,0,1.192,.311,1.739,LIMESTONE,k.STONE,.014)
	k.box(0,3.891,0,.974,.216,1.374,"978374",k.STONE,.012)
	k.box(0,4.865,0,.719,1.833,1.083,"95513c",k.BRICK,.016)
	k.box(0,5.785,0,.919,.193,1.29,"b99f86",k.STONE,.013)
	for s in [-1,1]:k.box(0,5.987,.265*s,.432,.31,.417,"623e30",k.BRICK,.01)

# A sheltered walk between the Norton front door and the garage. An
# openwork concrete screen shades the sitting end, keeping the drive clear.
static func norton(k):
	var p=k.spec[6]
	var end=p[1]
	var width=end+p[0]
	var face=k.depth+p[2]
	var center=end-width*.5
	k.layer="roof"
	k.at(center,0,k.depth)
	k.box(0,2.853,1.11,width+.55,.185,2.38,"d3c5a2",k.WOOD,.013)
	k.box(0,2.987,1.125,width+.73,.165,2.403,k.spec[12],k.RIB,.012)
	k.box(0,2.836,2.27,width+.678,.337,.173,k.accent,k.METAL,.012)
	k.box(0,2.999,2.352,width+.724,.082,.084,"d6cfb8",k.METAL,.008)
	for s in [-1,1]:
		k.box(s*(width*.5+.256),2.836,1.07,.152,.34,2.213,k.accent,k.METAL,.011)
	k.layer="outside"
	k.at(0,0,0)
	k.box(center,-.065,k.depth+p[2]*.5,width+.428,.153,p[2],"ab9d88",k.STONE,.01)
	k.approach(face)
	k.at(0,0,face-.21)
	k.box(center,2.626,0,width+.313,.285,.253,"674731",k.WOOD,.013)
	for x in [-p[0],end-.097]:
		k.base(x,1.244,0,.294,2.5,.281,k.paint,k.BRICK)
		k.box(x,.164,0,.385,.302,.367,"aa967b",k.STONE,.015)
		k.box(x,2.405,0,.384,.186,.355,k.trim,k.STONE,.012)
	# A cantilever from the solid wall pier sits above the path between
	# the glider and front door. The former mid post split this path.
	k.at(1.617,0,k.depth,90.)
	k.box(-.977,2.514,0,1.692,.204,.194,WALNUT,k.WOOD,.013)
	k.box(-.214,2.178,0,.202,.762,.209,WALNUT,k.WOOD,.012)
	Join.beam(k,-.294,1.849,-1.41,2.466,.0,.147,WALNUT)
	k.at(end-.097,0,k.depth+.899,90.)
	k.hit(0,1.24,0,1.48,2.48,.169)
	k.box(0,.22,0,1.487,.418,.226,k.paint,k.BRICK,.01)
	for row in 5:
		var y=.614+row*.394
		k.box(0,y-.198,0,1.48,.053,.211,"d4c6a7",k.STONE)
		for i in 5:k.box((i-2)*.353,y,0,.064,.344,.207,"dacdab",k.STONE)
		for i in 4:
			k.box((i-1.5)*.353,y,0,.292,.085,.145,"b0a187",k.STONE)
	k.box(0,2.452,0,1.48,.151,.238,k.trim,k.STONE,.009)
	k.box(0,2.635,0,1.48,.224,.198,WALNUT,k.WOOD,.009)

# Pressed enamel glider on a fixed runner frame, modelled parked.
static func glider(k):
	k.at(4.41,.012,k.depth+.811)
	k.tag_item("yard_glider","Ghế đu thép tráng men","living","breezeway","bluegrass","../../world/valley_roofs.gd::glider","Hiên")
	k.hit(0,.498,0,2.096,.998,.812)
	var enamel="397871"
	var cream="efdab4"
	var frame=k.frame
	for s in [-1,1]:
		var x=s*.971
		k.box(x,.052,0,.102,.104,.85,enamel,k.METAL,.013)
		k.box(x,.644,.0,.153,.101,.794,cream,k.METAL,.019)
		for z in [-.281,.287]:
			k.box(x,.348,z,.074,.55,.088,enamel,k.METAL,.009)
			k.box(x-s*.084,.449,z,.055,.292,.072,k.IRON,k.METAL)
			k.box(x+.053*s,.552,z,.047,.08,.08,cream,k.METAL,.009)
		k.box(0,.337,.247*s,1.827,.096,.122,enamel,k.METAL,.009)
	for i in 3:
		var x=(i-1)*.593
		k.box(x,.422,.033,.579,.112,.646,enamel,k.METAL,.032)
		k.box(x,.411,.358,.572,.053,.045,cream,k.METAL,.007)
		k.frame=frame.translated_local(Vector3(x,.704,-.266)).rotated_local(Vector3.RIGHT,-.129)
		k.box(0,0,0,.571,.639,.095,enamel,k.METAL,.038)
		k.box(0,.293,.01,.585,.088,.115,cream,k.METAL,.014)
		for slot in 4:k.box((slot-1.5)*.102,.031,.052,.046,.347,.019,"245951",k.METAL)
		k.frame=frame
	k.end_item()

static func cottage_frame(k,half,length):
	k.layer="roof"
	k.at(0.,0.,k.depth+length+.207)
	k.box(0,2.734,0,half*2.+.409,.162,.208,WALNUT,k.WOOD,.012)
	for s in [-1,1]:
		Join.beam(k,0.,3.76,s*(half+.24),2.79,.032,.149,WALNUT)
	k.box(0.,3.217,0,.143,1.076,.137,WALNUT,k.WOOD,.01)
	k.layer="outside"
	k.at(0.,0.,k.depth+length-.185)
	for s in [-1,1]:
		Join.beam(k,s*half,1.91,s*(half-.56),2.478,.016,.143,WALNUT)

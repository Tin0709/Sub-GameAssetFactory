extends RefCounted
## Hemlock camp. An open fan of split-oak seats faces the northwest trail.
## x, z, yaw (degrees), hewn length. The trail enters between the two ends.
const SEATS=[
	[-2.77,2.13,-52.44,2.24],
	[.328,3.49,5.37,2.425],
	[3.088,1.767,60.22,2.108],
	[3.157,-1.581,116.6,2.338]]
const STONE=["78746a","968775","766e60","8e8373","827c71","8a7b6c"]
const BARK=["584032","553e2c","624936","4b392c"]
const WOOD=["aa7848","a7734b","99673f","ac8159"]
const CHAR="342e2a"

static func build(p):
	var base=p.frame
	ring(p,base)
	for i in SEATS.size():
		var row=SEATS[i]
		p.frame=base*Transform3D(Basis(Vector3.UP,deg_to_rad(row[2])),Vector3(row[0],0,row[1]))
		bench(p,i,row[3])
	p.frame=base

static func ring(p,base):
	# The inner sides are blackened. Individual sandstone courses step
	# down at the two ash rakes where the cook used to pull out coals.
	for i in 12:
		var spoke=base.rotated_local(Vector3.UP,i*PI/6.)
		var h=[.286,.302,.258,.199,.281,.317,.311,.241,.207,.293,.315,.277][i]
		var r=.945+.024*cos(i*2.17)
		p.frame=spoke.translated_local(Vector3(0,0,r))
		p.box(0,h*.5-.044,0,.512,h+.072,.383,STONE[i%6],.03*sin(i))
		p.box(.012,h+.018,0,.443,.075,.321,STONE[(i+3)%6],-.052*cos(i))
		p.box(0,h*.44,-.195,.376,h*.941,.032,"574e43")
		if i%3==1:
			p.box(.155,.051,.224,.197,.163,.157,"786d60",.214)
	p.frame=base
	# Three nested slices keep the clear path around the ring circular.
	p.wall(0,.169,0,2.212,.338,1.09)
	for s in [-1,1]:p.wall(0,.169,.831*s,1.514,.338,.572)
	p.box(0,.011,0,1.312,.041,.916,"4c4237")
	for s in [-1,1]:
		p.box(0,.012,.556*s,.926,.046,.239,"534739")
	for j in 9:
		p.box(.465*cos(j*1.81),.044,.492*sin(j*1.81),.224,.032,.158,["776e61","645c53","383431"][j%3],j*.848)
	# The third log bridges the two parallel half-burnt billets.
	for j in 3:
		var crosspiece=j==2
		var center=Vector3(.016,.238,0) if crosspiece else Vector3(0,.105,-.23 if j==0 else .23)
		p.frame=base*Transform3D(Basis(Vector3.UP,1.398 if crosspiece else -.098),center)
		var length=[1.072,.884,1.011][j]
		p.box(0,0,0,length,.142,.159,CHAR)
		p.box(-.086,.073,.003,length*.61,.021,.118,"655d54")
		p.box(.087,.085,-.018,length*.19,.01,.068,"a79d89")
		p.box(length*.5,.003,0,.019,.127,.129,"84613f")
	p.frame=base

static func bench(p,i,length):
	var timber=WOOD[i]
	var bark=BARK[i]
	var offset=length*.5-.334
	# Squared sleepers and bark wane under the adzed face. Preserve the
	# broad sawn ends even on the two shorter seats.
	for s in [-1,1]:
		var x=s*offset
		p.box(x,.098,0,.266,.346,.553,bark)
		p.box(x,.243,0,.303,.092,.509,"765333")
		p.box(x,.477,-.123,.038,.012,.037,"47382b")
		p.box(x,.477,.123,.038,.012,.037,"47382b")
		p.box(length*.5*s,.371,0,.022,.166,.354,"c29563")
		p.box((length*.5+.013)*s,.369,.023,.008,.093,.186,"93663e")
	p.box(0,.339,0,length,.129,.461,bark)
	p.box(0,.423,0,length+.018,.099,.416,timber)
	p.box(.026,.473,.132,length*.622,.007,.032,"88603f")
	p.box(-length*.393,.474,-.047,.314,.006,.023,"68452d")
	p.wall(0,.24,0,length+.026,.48,.546)

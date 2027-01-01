extends RefCounted
## Slate Run aggregate feeder, retired with the truck scale. The loaded
## strand climbed east, away from the haul road. All heights above pad.
const RUST="885039"
const WEB="643d30"
const IRON="454743"
const PAINT="486464"
const OCHRE="c39243"
const SLAB="988d79"
const SLOPE=.295
const TAIL=.825

static func build(p):
	var saved=p.frame
	var pad=Transform3D(Basis.IDENTITY,Vector3(706.35,2.,-193.15))
	p.frame=pad
	# Twin skirt plates run across the throat, just clearing the belt.
	for s in [-1,1]:
		p.box(0,1.289,.588*s,1.58,.483,.082,WEB)
		for x in [-1.12,1.12]:
			p.box(x,.071,s*1.153,.606,.202,.63,SLAB)
			p.box(x,.195,s*1.153,.367,.048,.352,IRON)
			p.box(x,1.348,s*1.153,.167,2.269,.167,WEB)
			p.wall(x,1.23,s*1.153,.42,2.53,.42)
		p.box(0,2.197,s*1.153,2.639,.192,.179,RUST)
	# Hollow flared mouth with a dark throat and worn rim.
	p.box(0,1.51,0,1.83,.108,1.511,"302923")
	for i in 4:
		var width=1.002+.209*i
		var depth=.81+.203*i
		var y=1.663+i*.234
		for s in [-1,1]:
			p.box(0,y,s*(depth-.122),width*2,.234,.244,[WEB,RUST,"935d42",PAINT][i])
			p.box(s*(width-.122),y,0,.244,.234,depth*2-.488,[WEB,"774230",RUST,PAINT][i])
	for s in [-1,1]:
		p.box(0,2.542,s*1.389,3.418,.122,.214,"78614d")
		p.box(s*1.595,2.542,0,.211,.122,2.562,"856448")
		for x in [-1.19,0.,1.19]:
			p.box(x,2.377,s*1.432,.149,.189,.071,"a97644")
	p.wall(0,1.956,0,3.09,1.219,2.74)
	# Three trestles. Offset the diagonal to the back edge of each leg.
	for x in [2.28,6.57,10.78]:
		var top=TAIL+x*SLOPE-.313
		p.frame=pad
		p.box(x,top,0,.247,.212,2.188,WEB)
		for side in [-1,1]:
			p.box(x,.099,side*.899,.643,.254,.61,SLAB)
			p.box(x,.255,side*.899,.353,.062,.334,IRON)
			p.box(x,(top+.24)*.5,side*.899,.161,top-.24,.154,RUST)
			p.wall(x,top*.5,side*.899,.356,top,.371)
		var rise=top-.37
		p.frame=pad*Transform3D(Basis(Vector3.RIGHT,-atan2(rise,1.798)),Vector3(x+.101,.32+.5*rise,0))
		p.box(0,0,0,.073,.106,Vector2(rise,1.798).length(),WEB)
		p.wall(0,0,0,.096,.113,Vector2(rise,1.798).length())
	# A full trough hull stops the camera and Jade from cutting through
	# the low span. Leave the working end high enough to stand beneath.
	var run=Vector2(13.04,13.04*SLOPE).length()
	var belt=pad*Transform3D(Basis(Vector3.BACK,atan(SLOPE)),Vector3(0,TAIL,0))
	p.frame=belt
	p.box(.5*run-.919,0,0,run,.095,1.099,"363633")
	p.box(.5*run-.919,-.269,0,run,.066,1.024,"453e37")
	p.wall(.5*run-.919,-.105,0,run,.465,1.405)
	for s in [-1,1]:
		p.box(.5*run-.919,-.115,s*.637,run,.267,.159,WEB)
		p.box(.5*run-.919,.046,s*.637,run,.061,.183,RUST)
		for i in 6:
			var x=1.769+i*1.895
			p.box(x,.164,s*.637,1.852,.197,.089,[PAINT,"506560",RUST,PAINT,"526b66",OCHRE][i])
			p.box(x-.855,.038,s*.705,.099,.45,.067,IRON)
			p.box(x-.855,.153,s*.753,.048,.052,.041,"aa8b64")
	for i in 10:
		p.box(.65+i*1.272,-.134,0,.117,.151,1.233,IRON)
	for x in [-.808,run-1.033]:
		p.box(x,-.122,0,.274,.292,1.235,IRON)
		p.box(x,-.122,0,.123,.126,1.569,"aa7550")
	# Recessed slats on the old ochre drive cover at the discharge end.
	p.box(run-1.323,-.094,.942,.993,.641,.537,OCHRE)
	for i in 4:
		p.box(run-1.603+i*.171,-.084,1.218,.069,.314,.022,WEB)
	p.box(run-1.323,-.421,.937,1.16,.083,.745,IRON)
	p.frame=saved

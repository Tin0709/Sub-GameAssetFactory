extends RefCounted
## North yard • an older two-cell timber bank and a later three-cell addition.
## Grouped by the county's 32 m sectors. Fan crowns, pumps and overhead lines
## are scenery; only the basins, plant plinths and access posts are solid.
const YARD=1.5
const CEDAR="93674b"
const OAK="775139"
const BLONDE="ad8259"
const COAL="333633"
const DEEP="202929"
const IRON="384548"
const STEEL="5c6967"
const GALV="a3a398"
const CLAY="974e39"
const CREAM="dbca9d"
const JADE="426b67"
const AMBER="e2a336"
const WATER="436562"
const FOOT="736e60"
const CAST="aca591"

static func build(p):
	var base=Transform3D.IDENTITY.translated_local(Vector3(0,YARD,0))
	p.frame=base.translated_local(Vector3(-744.5,0,-202.7))
	_bank(p,2,10.978,true)
	p.frame=base.translated_local(Vector3(-700.,0,-202.7))
	_bank(p,3,9.244,false)
	p.frame=base.translated_local(Vector3(-725.45,0,-202.7))
	_crossing(p)
	p.frame=base.translated_local(Vector3(-700.,0,-190.87))
	_basin(p)
	p.frame=base.translated_local(Vector3(-744.5,0,-190.76))
	_shelter(p)
	p.frame=Transform3D.IDENTITY

# Directions in absolute XZ. The pedestrian loops can be sampled in either
# direction and include the working aisle in front of the motor starters.
static func walk_routes()->Array:
	return [
		[Vector2(-725.,-178.),Vector2(-725.,-190.),Vector2(-725.,-212.6)],
		[Vector2(-725.,-182.8),Vector2(-759.96,-182.8),Vector2(-759.96,-212.6),Vector2(-725.,-212.6)],
		[Vector2(-725.,-212.6),Vector2(-677.,-212.6),Vector2(-677.,-182.8),Vector2(-725.,-182.8)],
		[Vector2(-725.,-188.72),Vector2(-737.,-188.72),Vector2(-744.5,-188.72),Vector2(-744.5,-182.8)]]

static func _bank(p,n,h,older):
	var home=p.frame
	var w=12.58*n
	# Offsets stand clear of concrete, with a dark water line below the braces.
	p.wall(0,h*.5,0,w+.737,h,14.426)
	p.box(0,.035,0,w+1.366,.093,14.917,FOOT)
	p.box(0,.492,0,w+.74,.914,14.483,"968c76")
	p.box(0,.947,0,w+.821,.207,14.497,CAST)
	p.box(0,1.073,0,w+.318,.078,13.954,WATER)
	p.box(0,1.263,0,w-.275,.336,13.201,"243638")
	p.box(0,(1.388+h)*.5,0,w-.539,h-1.388,12.365,"534338" if older else "3d403a")
	for s in [-1.,1.]:
		# Continuous horizontal slats on each long elevation. Uneven tone
		# suggests replacement staves without one mesh per board per bay.
		p.frame=home.rotated_local(Vector3.UP,PI if s<0. else 0.)
		_louvers(p,w,6.438,h,older)
		for i in n*2+1:
			var x=-w*.5+6.29*i
			p.box(x,(h+1.062)*.5,6.711,.282,h-.986,.337,OAK if older else STEEL)
			p.box(x,1.328,6.694,.417,.559,.464,IRON)
			if i<n*2:
				var left=i%2==0
				_diagonal(p,x+.035,1.421 if left else 4.098,x+6.242,4.098 if left else 1.421,6.916,.183+.013*(i%2),STEEL)
		p.frame=home.rotated_local(Vector3.UP,s*PI*.5)
		_louvers(p,13.206,w*.5-.063,h,older)
		for i in [-1,0,1]:
			p.box(i*6.411,(h+1.044)*.5,w*.5+.146,.292,h-.993,.281,OAK if older else STEEL)
		for i in [-1,1]:
			_diagonal(p,.011*i,h-.523,6.421*i,1.291,w*.5+.339+i*.01,.216,IRON)
	p.frame=home
	p.box(0,h+.097,0,w+1.621,.312,14.811,IRON)
	p.box(0,h+.281,0,w+1.334,.172,14.432,BLONDE if older else "939389")
	for i in n:
		var x=(i-(n-1)*.5)*12.58
		p.frame=home.translated_local(Vector3(x,h+.341,0))
		_fan(p,2.653 if older else 2.149,older,i)
		# Enamel plates are part of the tower. Roman bars read across the yard.
		p.frame=home.translated_local(Vector3(x,h-1.,6.943))
		p.box(0,0,0,1.576,1.224,.181,CREAM)
		p.box(0,0,.1,1.405,1.092,.057,CLAY if older else JADE)
		for j in i+1:p.box((j-i*.5)*.327,.013,.14,.153,.658,.047,CREAM)
	p.frame=home
	for s in [-1.,1.]:
		for i in 2:p.box(0,h+.827+i*.514,s*7.167,w+1.19,.079,.071,AMBER)
		for i in n*4+1:
			p.box((i/(n*4.)-.5)*(w+1.11),h+.829,7.167*s,.087,1.066,.085,STEEL)
		for i in 2:p.box(s*(w*.5+.55),h+.826+i*.512,0,.071,.082,14.312,AMBER)
		for i in [-1.,0.,1.]:p.box(s*(w*.5+.55),h+.817,i*3.561,.081,1.059,.078,STEEL)
	# A ladder on the north face is visible from the end of the service walk.
	var end=-w*.5+2.628 if older else w*.5-2.348
	for k in [-1.,1.]:
		p.box(end+.375*k,h*.5+1.177,-7.315,.091,h+.529,.151,AMBER)
		for y in [1.876,h*.505,h-.42]:p.box(end+.375*k,y,-6.894,.13,.119,1.039,IRON)
	for i in floori(h/.365):p.box(end,1.461+i*.365,-7.279,.704,.071,.08,"c28b34")

static func _louvers(p,w,z,h,old):
	var count=12 if old else 10
	var step=(h-1.686)/count
	var colors=[CEDAR,"9c7351","896047",CEDAR,"8e664d"] if old else ["837463","8f8169","95876e","7f7561","937f6a"]
	var home=p.frame
	for i in count:
		p.frame=home.translated_local(Vector3(0,1.613+(i+.5)*step,z)).rotated_local(Vector3.RIGHT,-.584)
		p.box(0,0,0,w,step*.842,.255,colors[i%5])
	p.frame=home
	for y in [1.471,4.042,h-.189]:p.box(0,y,z+.273,w+.123,.295,.427,IRON)
	p.box(0,h-.372,z+.49,w+.107,.111,.083,BLONDE if old else CREAM)

static func _diagonal(p,x0,y0,x1,y1,z,b,c):
	var home=p.frame
	var dx=x1-x0
	var dy=y1-y0
	p.frame=home.translated_local(Vector3((x0+x1)*.5,(y0+y1)*.5,z)).rotated_local(Vector3.BACK,atan2(dy,dx))
	p.box(0,0,0,sqrt(dx*dx+dy*dy)+.042,b,b,c)
	p.frame=home

static func _fan(p,h,older,bay):
	# Octagonal ventilator shrouds are hollow. An inset hub and pitched
	# blades beneath the coping retain an open eye from an aerial camera.
	var home=p.frame
	p.box(0,.074,0,7.916,.158,3.139,DEEP)
	p.box(0,.077,0,3.138,.158,7.917,DEEP)
	p.box(0,.071,0,5.567,.158,5.567,DEEP)
	var metal="82796e" if older else "a3a69b"
	for j in 8:
		p.frame=home.rotated_local(Vector3.UP,j*PI*.25)
		p.box(0,.262,4.062,3.548,.55+.019*(j%2),.563,IRON)
		p.box(0,h*.5,3.927,3.401,h+.021*(j%2),.403,metal)
		p.box(0,h+.076,3.95,3.478,.223+.023*(j%2),.55,"c4b897" if older else GALV)
	for j in 6:
		p.frame=home.rotated_local(Vector3.UP,j*PI/3.+bay*.418).translated_local(Vector3(0,h-.691,1.936)).rotated_local(Vector3.BACK,.226)
		p.box(0,0,0,.822,.151,3.163,STEEL if older else IRON)
	p.frame=home
	p.box(0,(h-.511)*.5,0,1.243,h-.511,1.252,IRON)
	p.box(0,h-.492,0,1.385,.188,1.376,"b48048")
	p.box(0,h-.38,0,.806,.12,.814,STEEL)

static func _crossing(p):
	# Light bridge above an unobstructed service aisle. Both end frames
	# butt into the banks and leave the centre of the road free for Jade.
	for side in [-1.,1.]:
		for s in [-1.,1.]:
			p.box(side*5.571,.381,s*1.662,.846,.783,.874,CAST)
			p.box(side*5.571,2.617,s*1.662,.329,4.518,.341,STEEL)
			p.box(side*5.571,1.12,s*1.662,.338,.732,.35,AMBER)
			p.wall(side*5.571,2.427,s*1.662,.811,4.854,.843)
		p.box(side*5.571,4.934,0,.405,.258,3.752,IRON)
		p.box(0,5.179,side*1.662,13.464,.302,.274,STEEL)
		p.box(0,6.858,side*1.662,13.581,.223,.244,IRON)
		for i in 6:
			_diagonal(p,-5.643+i*1.881,5.268 if i%2 else 6.827,-3.762+i*1.881,
				6.827 if i%2 else 5.268,side*1.679,.152+.011*(i%2),STEEL)
		p.box(0,5.908,side*.714,14.014,1.007,1.022,JADE if side<0. else GALV)
		for i in [-1,0,1]:
			p.box(i*4.987,5.908,side*.714,.269,1.172,1.191,IRON)
		p.box(side*3.641,5.908,side*.714,.328,1.038,1.067,AMBER)
	for i in range(-2,3):p.box(i*2.357,5.31,0,.232,.233,3.498,IRON)

static func _basin(p):
	# The open forebay extends below the shaded tower skirt. The sloped
	# return lines break the reflection into wet and still stretches.
	var home=p.frame
	p.wall(0,.874,0,38.438,1.748,9.079)
	p.box(0,.017,0,38.988,.098,9.292,FOOT)
	p.box(0,.324,0,38.1,.617,8.981,"686e67")
	p.box(0,.623,0,37.912,.061,8.759,WATER)
	for s in [-1.,1.]:
		p.frame=home.rotated_local(Vector3.UP,PI*.5*s)
		p.box(0,.439,19.006,9.044,.882,.433,"8c897a")
		p.box(0,.911,19.006,9.229,.147,.541,CAST)
		for j in [-1.,0.,1.]:p.box(j*3.914,1.485,19.006,.089,1.011,.093,IRON)
		for j in [1.361,1.998]:p.box(0,j,19.006,8.088,.096,.09,AMBER)
	p.frame=home
	p.box(0,.429,4.275,37.784,.877,.489,"8f8c80")
	for j in 9:
		var x=(j-4)*4.176
		p.box(x,.913,4.275,4.154,.156,.545,CAST if j%3 else "a79c87")
		if j%2:
			p.box(x,.76,4.536,.349,.365,.091,IRON)
			p.box(x,.764,4.588,.158,.176,.038,DEEP)
	for i in 15:
		var x=-18.929+i*2.704
		p.box(x,1.454,4.315,.083,1.12,.088,STEEL)
	for y in [1.363,1.974]:p.box(0,y,4.315,38.171,.085,.086,AMBER)
	for j in [-1.,0.,1.]:
		var x=j*12.58
		p.box(x,.843,0,.387,.579,8.11,"968f7d")
		for s in [-1.,1.]:
			var cx=x+s*3.055
			# Cast elbows and painted bands at the waterline.
			p.box(cx,1.827,-3.274,1.033,1.054,4.541,JADE)
			p.box(cx,1.309,-1.204,1.026,1.999,1.042,"4e7770")
			p.box(cx,1.823,-3.514,1.246,1.249,.254,IRON)
			p.box(cx,1.002,-1.207,1.139,.217,1.163,STEEL)
			p.box(cx,1.825,-2.84,1.061,1.077,.292,AMBER)
			p.box(cx,.653,-1.28,1.524,.014,1.669,"6c9183")
			for k in 3:
				var stripe=sin(k*5.379+x)*1.57
				p.box(cx+stripe,.657,k+.414,1.047+.467*s,.014,.173,"58786f" if k%2 else "688677")
	# Trolley-side handoff boxes and enamel plaques face the service walk.
	for s in [-1.,1.]:
		p.box(s*12.164,1.579,4.412,1.197,.647,.186,IRON)
		p.box(s*12.164,1.595,4.518,1.106,.569,.073,CREAM)
		p.box(s*12.164,1.723,4.563,.96,.172,.031,CLAY)
		p.box(s*12.164,1.461,4.563,.616,.088,.031,IRON)

static func _shelter(p):
	var home=p.frame
	# The slab terminates before the apron. The open south side and a gap
	# between the pumps let the player look right through to the cedar bank.
	p.box(0,.024,0,21.244,.087,8.741,FOOT)
	p.box(0,.055,0,20.861,.066,8.469,"9f9786")
	for i in [-1.,1.]:
		p.box(i*4.779,.088,1.435,9.534,.012,.091,AMBER)
		for s in [-1.,1.]:
			p.box(i*9.652,.415,s*3.786,.768,.873,.804,CAST)
			p.wall(i*9.652,2.344,s*3.786,.756,4.688,.775)
			p.box(i*9.652,2.638,s*3.786,.297,4.182,.315,STEEL)
			_diagonal(p,i*9.652,3.516,i*8.141,4.655,s*3.786,.206,IRON)
		p.box(0,4.697,i*3.786,20.531,.425,.297,STEEL)
		p.box(0,4.96,i*3.786,20.851,.11,.375,IRON)
	for j in range(-2,3):
		p.box(j*4.83,5.067,0,.224,.211,8.449,STEEL)
	# Single slope with a projecting drip edge.
	p.frame=home.translated_local(Vector3(0,5.388,0)).rotated_local(Vector3.RIGHT,.084)
	p.box(0,0,0,21.927,.236,9.356,"6a716e")
	p.box(0,-.069,4.682,22.09,.303,.183,CLAY)
	for side in [-1.,1.]:
		p.box(9.776*side,-.261,0,.345,.402,9.132,IRON)
	for j in range(-6,7):p.box(j*1.719,.149,0,.097,.107,9.299,"888475")
	p.frame=home
	for s in [-1.,1.]:
		# Lamps use the shared amber night response in the street shader.
		p.box(5.147*s,4.502,3.828,1.021,.197,.529,IRON)
		p.box(5.147*s,4.361,3.828,.922,.096,.47,Color(1.,.91,.701,.79))
		p.frame=home.translated_local(Vector3(s*5.065,0,-1.167))
		_motor(p,JADE if s<0. else "796d56")
		p.frame=home
	# Three manual starter cabinets. North posts are the backstop.
	p.box(0,.216,-3.474,4.317,.327,1.334,CAST)
	p.wall(0,1.317,-3.474,4.412,2.578,1.342)
	for i in [-1,0,1]:
		p.box(i*1.302,1.427,-3.39,1.277,2.159,1.009,IRON)
		p.box(i*1.302,1.418,-2.868,1.206,2.08,.17,"87948a")
		p.box(i*1.302,1.981,-2.767,.779,.533,.086,STEEL)
		for j in [-1,1]:
			p.box(i*1.302+.194*j,2.064,-2.71,.266,.195,.046,CREAM)
			p.box(i*1.302+.194*j,1.862,-2.704,.113,.116,.063,CLAY if j<0 else AMBER)
		p.box(i*1.302-.36,1.197,-2.73,.116,.408,.116,IRON)
		p.box(i*1.302,2.556,-3.379,1.283,.126,1.199,STEEL)

static func _motor(p,paint):
	p.wall(0,1.02,0,5.128,2.104,2.307)
	p.box(0,.293,0,5.194,.463,2.362,CAST)
	p.box(0,.577,0,5.087,.177,2.083,IRON)
	for i in [-1,1]:
		p.box(i*1.266,.786,0,1.2,.357,1.831,STEEL)
	p.box(-.999,1.532,0,2.288,1.276,1.588,paint)
	for j in 6:p.box(-1.921+.312*j,1.532,0,.118,1.407,1.726,STEEL)
	p.box(0,1.49,0,4.751,.539,.552,IRON)
	p.box(1.446,1.553,0,1.372,1.496,1.526,JADE)
	p.box(1.461,1.552,.767,1.154,1.327,.265,STEEL)
	p.box(1.462,1.552,.926,.692,.801,.128,IRON)
	p.box(1.466,1.55,1.018,.341,.334,.135,AMBER)
	p.box(1.466,2.66,0,.854,1.058,.871,GALV)
	p.box(1.464,3.011,-2.008,.856,.881,4.879,GALV)
	p.box(1.461,3.011,-2.298,.969,1.026,.223,IRON)
	p.box(1.461,3.011,-3.353,.886,.914,.319,AMBER)
	p.box(-.736,2.273,0,.717,.379,.935,paint)
	p.box(-.732,2.386,.483,.412,.138,.094,CREAM)

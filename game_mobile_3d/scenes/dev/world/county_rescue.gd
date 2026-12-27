extends RefCounted
## County EMS, high-roof Type II. Set the local frame on the clinic
## paving, grille toward +Z and passenger doors on the -X side.
const WHITE="eeeadd"
const CAP="f7f1df"
const SHADE="a4a8a3"
const CHERRY="9f2630"
const GOLD="e5a844"
const BLUE="25587e"
const RUBBER="24252c"
const IRON="41494e"
const STEEL="747f80"
const CHROME="c5cbc5"
const GLASS="304959"
const SKY="597b8d"
const LENS="d43730"
const CLEAR="ffedc3"
const AMBER="ef9338"

static func build(p):
	var home=p.frame
	p.wall(0,1.286,-.01,2.058,2.572,5.574)
	chassis(p)
	compartment(p)
	cab(p)
	bonnet(p)
	doors(p)
	crown(p)
	p.frame=home

static func chassis(p):
	# Outside the town contact atlas. Keep the widest shade between the
	# wheels, stepping in at each axle and fading short of both bumpers.
	p.box(0,.003,.1,.758,.004,3.974,"80796e")
	p.box(0,.0045,.1,1.136,.005,3.627,"6e695f")
	p.box(0,.006,.1,1.416,.006,2.936,"65605a")
	p.box(0,.008,.1,1.012,.006,3.174,"494642")
	p.box(0,.521,0,1.348,.486,5.251,RUBBER)
	p.box(0,.578,-2.308,2.018,.434,.636,WHITE)
	p.box(0,.578,.1,2.018,.434,2.464,WHITE)
	p.box(0,.578,2.408,2.018,.434,.436,WHITE)
	for z in [-1.561,1.761]:
		p.box(0,.36,z,1.671,.203,.188,IRON)
		for s in [-1.,1.]:
			p.box(s*.852,.005,z,.285,.008,.312,"373534")
			var home=p.frame
			var axle=home.translated_local(Vector3(s*.852,.36,z))
			for i in 4:
				p.frame=axle.rotated_local(Vector3.RIGHT,i*PI*.25)
				p.box(0,0,0,.302-i*.005,.72,.298,RUBBER)
			p.frame=home
			p.box(s*1.004,.36,z,.042,.381,.381,CHROME)
			p.box(s*1.026,.36,z,.023,.283,.283,STEEL)
			p.box(s*1.046,.36,z,.036,.157,.157,CHROME)
			p.box(s*.855,.241,z-.417,.292,.311,.047,IRON)
			p.box(s*1.011,.79,z,.061,.077,.959,SHADE)
			for lip in [-.451,.451]:
				p.box(s*1.011,.575,z+lip,.053,.362,.062,SHADE)
	for s in [-1.,1.]:
		p.box(s*1.012,.437,.1,.035,.115,2.364,STEEL)
		p.box(s*.969,.351,.897,.211,.078,.676,IRON)
		p.box(s*1.044,.397,.897,.067,.021,.614,CHROME)

static func compartment(p):
	# Continuous belt under the cab glazing, high enough to clear the arches.
	p.box(0,1.025,0,2.038,.46,5.252,WHITE)
	p.box(0,1.65,-1.114,2.038,.79,3.024,WHITE)
	var home=p.frame
	for s in [-1.,1.]:
		p.box(s*1.022,1.013,0,.03,.247,5.242,CHERRY)
		for y in [.86,1.166]:
			p.box(s*1.022,y,0,.029,.038,5.239,GOLD)
		p.box(s*1.024,1.902,-2.366,.046,.137,.255,IRON)
		p.box(s*1.05,1.902,-2.366,.037,.095,.209,LENS)
		p.box(s*1.02,.632,-2.443,.035,.101,.152,AMBER)
		# Blue six-point rescue badge with a staff in the centre.
		var badge=home.translated_local(Vector3(s*1.026,1.64,-1.736))
		for i in 3:
			p.frame=badge.rotated_local(Vector3.RIGHT,i*PI/3.)
			p.box(0,0,0,.033+i*.006,.646,.179,BLUE)
		p.frame=home
		p.box(s*1.055,1.638,-1.736,.023,.423,.042,CAP)
		for i in 3:
			p.box(s*1.067,1.527+i*.111,-1.736+(i%2-.5)*.046,.018,.048,.115,GOLD)
		p.box(s*1.026,1.244,.39,.043,1.589,.031,SHADE)
	# Curbside double doors, tread and vertical grab rail.
	p.box(-.967,.302,-.356,.283,.116,1.269,STEEL)
	p.box(-1.052,.368,-.356,.102,.027,1.162,RUBBER)
	for z in [-.994,-.352,.29]:
		p.box(-1.032,1.223,z,.035,1.518,.026,IRON)
	for z in [-.673,-.031]:
		p.box(-1.025,1.595,z,.038,.637,.539,RUBBER)
		p.box(-1.049,1.595,z,.024,.55,.466,GLASS)
		p.box(-1.064,1.75,z,.016,.065,.448,SKY)
	p.box(-1.061,1.027,-.258,.061,.183,.066,CHROME)
	for y in [.672,1.501]:
		p.box(-1.057,y,-1.112,.096,.049,.052,STEEL)
	p.box(-1.112,1.088,-1.112,.039,.884,.047,CHROME)
	# Driver side equipment locker and exhaust louvres.
	p.box(1.022,1.593,-.402,.024,.653,1.304,SHADE)
	p.box(1.035,1.593,-.402,.019,.598,1.252,CAP)
	for y in [1.502,1.611,1.72]:
		p.box(1.048,y,-.651,.022,.044,.534,STEEL)
	p.box(1.054,1.43,.052,.038,.078,.146,IRON)

static func cab(p):
	p.box(0,1.634,.903,1.899,.758,1.01,GLASS)
	for s in [-1.,1.]:
		p.box(s*.956,1.637,.455,.119,.765,.132,WHITE)
		p.box(s*.951,1.618,1.156,.054,.731,.061,IRON)
		p.box(s*.957,1.883,.823,.024,.081,.599,SKY)
		p.box(s*.988,1.252,.927,.086,.064,1.049,CHROME)
		p.box(s*1.04,1.098,.593,.056,.079,.209,RUBBER)
		p.box(s*1.073,1.106,.593,.024,.036,.157,CHROME)
		p.box(s*1.031,1.342,1.356,.268,.067,.077,IRON)
		p.box(s*1.162,1.478,1.345,.126,.327,.164,RUBBER)
		p.box(s*1.162,1.489,1.257,.098,.242,.033,CHROME)
	# Seat the raked windscreen against a stepped core, with low wipers.
	for i in 6:
		var d=(5.5-i)*.448/6.
		p.box(0,1.255+(i+.5)*.76/6.,1.408+d*.5,1.873,.76/6.,d,GLASS)
	var home=p.frame
	p.frame=home.translated_local(Vector3(0,1.635,1.632)).rotated_local(Vector3.RIGHT,atan2(-.448,.76))
	p.box(0,0,0,1.884,.884,.09,"406073")
	p.box(0,.321,.047,1.78,.094,.022,SKY)
	for s in [-1.,1.]:
		p.box(s*.94,0,0,.119,.934,.131,WHITE)
		p.box(s*.445,-.35,.054,.753,.044,.045,RUBBER)
	p.frame=home

static func bonnet(p):
	p.box(0,1.29,2.222,1.963,.081,.832,CAP)
	p.box(0,1.006,2.637,2.021,.449,.069,IRON)
	p.box(0,1.008,2.679,1.037,.364,.053,RUBBER)
	for y in [.891,1.009,1.127]:
		p.box(0,y,2.715,.988,.038,.037,CHROME)
	for s in [-1.,1.]:
		p.box(s*.759,1.069,2.682,.375,.173,.062,CLEAR)
		p.box(s*.759,.893,2.682,.374,.099,.061,AMBER)
		p.box(s*.938,1.044,2.691,.071,.299,.07,CHROME)
		p.box(s*1.036,1.024,2.504,.031,.115,.143,AMBER)
		p.box(s*.301,1.013,2.741,.187,.107,.036,LENS)
	p.box(0,.673,2.661,2.099,.221,.223,CHROME)
	p.box(0,.663,2.77,2.031,.089,.048,RUBBER)
	p.box(0,.651,2.797,.398,.172,.045,"d9b669")
	p.box(0,.652,2.822,.227,.049,.012,IRON)

static func doors(p):
	# Both stretcher doors share a dark recessed reveal and a full-width step.
	p.box(0,1.326,-2.639,1.588,1.476,.056,IRON)
	for s in [-1.,1.]:
		p.box(s*.392,1.325,-2.671,.75,1.397,.049,WHITE)
		p.box(s*.392,1.584,-2.706,.606,.565,.047,RUBBER)
		p.box(s*.392,1.585,-2.732,.528,.484,.028,GLASS)
		p.box(s*.392,1.723,-2.749,.506,.086,.015,SKY)
		p.box(s*.392,1.013,-2.706,.744,.247,.035,CHERRY)
		for y in [.86,1.166]:
			p.box(s*.392,y,-2.706,.744,.038,.034,GOLD)
		for y in [.767,1.82]:
			p.box(s*.778,y,-2.702,.131,.086,.079,STEEL)
		p.box(s*.912,1.017,-2.652,.165,.687,.079,RUBBER)
		p.box(s*.912,1.193,-2.702,.119,.229,.058,LENS)
		p.box(s*.912,.963,-2.702,.119,.132,.058,AMBER)
		p.box(s*.912,.781,-2.702,.119,.114,.058,CLEAR)
	p.box(.119,1.057,-2.739,.171,.078,.058,CHROME)
	p.box(-.392,.731,-2.708,.346,.139,.038,"d9b669")
	p.box(0,.461,-2.677,2.092,.183,.297,CHROME)
	p.box(0,.558,-2.723,1.721,.034,.186,IRON)

static func crown(p):
	# Raised fibreglass cap, drip rail and a compact roof ventilator.
	p.box(0,2.039,-.609,2.094,.102,4.123,SHADE)
	p.box(0,2.266,-.61,1.979,.364,4.025,WHITE)
	p.box(0,2.485,-.61,1.818,.08,3.905,CAP)
	p.box(0,2.558,-1.238,1.057,.081,.814,STEEL)
	p.box(0,2.614,-1.238,1.101,.067,.869,WHITE)
	for z in [-1.463,-1.302,-1.141,-.98]:
		p.box(0,2.654,z,.767,.023,.068,STEEL)
	for s in [-1.,1.]:
		p.box(s*.992,2.262,.969,.046,.195,.43,IRON)
		p.box(s*1.018,2.262,.969,.035,.133,.355,LENS)
		p.box(s*.733,2.279,-2.636,.364,.22,.058,IRON)
		p.box(s*.733,2.279,-2.674,.304,.158,.051,LENS)
		p.box(s*.435,2.279,-2.638,.161,.142,.059,AMBER)
		lettering(p,s)
	# Parked, unlit warning lamps with pale lens ridges.
	p.box(0,2.261,1.437,1.842,.258,.143,IRON)
	p.box(0,2.261,1.515,.354,.176,.052,STEEL)
	for s in [-1.,1.]:
		p.box(s*.318,2.266,1.518,.211,.181,.079,CLEAR)
		p.box(s*.668,2.266,1.519,.419,.188,.081,LENS)
		p.box(s*.668,2.31,1.563,.379,.034,.018,"eb7961")

static func lettering(p,side):
	var home=p.frame
	p.frame=home.translated_local(Vector3(.991*side,2.268,-.786)).rotated_local(Vector3.UP,side*PI*.5)
	# EMS in five-pixel block capitals. Each strip is a single painted stroke.
	for a in [[0,0,1,5],[1,0,3,1],[1,2,2,1],[1,4,3,1],
			[5,0,1,5],[6,1,1,1],[7,2,1,1],[8,1,1,1],[9,0,1,5],
			[11,0,4,1],[11,1,1,1],[11,2,4,1],[14,3,1,1],[11,4,4,1]]:
		p.box((a[0]+a[2]*.5-7.5)*.064,(2.5-a[1]-a[3]*.5)*.053,0,a[2]*.064,a[3]*.053,.024,CHERRY)
	p.frame=home

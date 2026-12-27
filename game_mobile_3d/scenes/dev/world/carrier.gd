extends RefCounted
## Sycamore Fork rural carrier. The caller places the tyre contact plane
## and points local +Z toward the grille. All paint joins the street batch.
const CREAM="eadfbe"
const ENAMEL="f4e9cd"
const SILL="b5aa92"
const NAVY="25455f"
const RED="b44032"
const AMBER="e39436"
const RUBBER="242931"
const IRON="48545b"
const ALLOY="bfc3b9"
const GLASS="355164"

static func build(p):
	var saved=p.frame
	p.wall(0,1.24,-.35,1.8,2.48,3.66)
	p.wall(0,.63,1.83,1.76,1.26,.70)
	p.shade(0,0,1.7,4.02,.64,.94)
	running_gear(p)
	coachwork(p)
	cab(p)
	shutter(p)
	p.frame=saved

static func running_gear(p):
	p.box(0,.467,0,1.179,.526,4.017,RUBBER)
	# Skirts stop short of both axles. Keep the dark wheel wells open.
	p.box(0,.519,-1.812,1.748,.402,.456,CREAM)
	p.box(0,.519,.05,1.748,.402,1.732,CREAM)
	p.box(0,.519,1.862,1.748,.402,.356,CREAM)
	var axles=[-1.2,1.3]
	for z in axles:
		p.box(0,.316,z,1.42,.16,.16,IRON)
	var home=p.frame
	for s in [-1.,1.]:
		for z in axles:
			p.shade(s*.73,z,.306,.396,.366,1.)
			var axle=home.translated_local(Vector3(s*.727,.316,z))
			for i in 4:
				p.frame=axle.rotated_local(Vector3.RIGHT,i*PI*.25)
				p.box(0,0,0,.242-i*.005,.632,.261,RUBBER)
			p.frame=home
			p.box(s*.85,.316,z,.033,.345,.345,ALLOY)
			p.box(s*.868,.316,z,.022,.249,.249,IRON)
			p.box(s*.886,.316,z,.028,.138,.138,ENAMEL)
			p.box(s*.878,.722,z,.058,.079,.878,SILL)
			for lip in [-.41,.41]:
				p.box(s*.877,.502,z+lip,.053,.363,.067,SILL)
			p.box(s*.727,.242,z-.367,.262,.302,.04,RUBBER)
		p.box(s*.872,.372,-.338,.032,.099,.919,SILL)
		p.box(s*.84,.281,.501,.241,.106,.742,IRON)
		p.box(s*.9,.342,.501,.133,.024,.692,ALLOY)

static func coachwork(p):
	p.box(0,.966,0,1.76,.492,4.08,CREAM)
	p.box(0,1.802,-.88,1.76,1.18,2.32,CREAM)
	# Pressed roof with a continuous rain gutter above the sliding doors.
	p.box(0,2.392,-.32,1.848,.058,3.544,SILL)
	p.box(0,2.449,-.32,1.803,.084,3.497,ENAMEL)
	for x in [-.618,-.206,.206,.618]:
		p.box(x,2.503,-.407,.074,.031,2.966,CREAM)
	var home=p.frame
	for s in [-1.,1.]:
		p.box(s*.88,1.525,-1.989,.052,1.665,.081,SILL)
		p.box(s*.885,.918,-.013,.028,.112,3.971,NAVY)
		p.box(s*.886,.811,-.013,.027,.051,3.971,RED)
		for y in [1.973,2.064,2.155]:
			p.box(s*.886,y,-1.595,.025,.046,.421,IRON)
		p.frame=home.translated_local(Vector3(s*.891,1.589,-.775)).rotated_local(Vector3.UP,s*PI*.5)
		letter(p)
		p.frame=home

static func letter(p):
	# A flying letter in the route cart's two colours.
	p.box(0,0,0,.874,.602,.033,NAVY)
	p.box(0,0,.023,.692,.411,.021,ENAMEL)
	for s in [-1.,1.]:
		p.box(s*.253,.124,.04,.126,.061,.017,NAVY)
		p.box(s*.149,.052,.04,.116,.083,.017,NAVY)
	p.box(0,-.03,.04,.196,.081,.017,NAVY)
	p.box(-.63,.075,0,.324,.074,.032,RED)
	p.box(-.573,-.069,0,.21,.067,.032,RED)

static func cab(p):
	p.box(0,1.783,.864,1.627,1.142,1.168,GLASS)
	p.box(0,2.298,.87,1.718,.155,1.211,CREAM)
	p.box(0,1.244,1.732,1.713,.08,.646,ENAMEL)
	p.box(0,1.761,1.451,.074,.966,.054,IRON)
	p.box(0,2.115,1.451,1.558,.089,.02,"577888")
	for s in [-1.,1.]:
		p.box(s*.811,1.757,.319,.118,1.093,.123,CREAM)
		p.box(s*.806,1.754,1.416,.119,1.089,.116,CREAM)
		p.box(s*.817,1.729,1.131,.048,1.033,.053,IRON)
		p.box(s*.82,2.115,.734,.022,.088,.702,"577888")
		p.box(s*.395,1.329,1.469,.612,.045,.044,RUBBER)
		p.box(s*.886,.756,.228,.024,.877,.024,SILL)
		p.box(s*.893,1.091,.365,.057,.078,.18,IRON)
		p.box(s*.893,1.457,1.307,.175,.062,.075,IRON)
		p.box(s*.937,1.612,1.309,.099,.321,.118,RUBBER)
		p.box(s*.937,1.625,1.241,.081,.252,.026,ALLOY)
		p.box(s*.739,2.301,1.489,.164,.078,.042,AMBER)
		p.box(s*.632,.989,2.056,.421,.342,.068,RUBBER)
		p.box(s*.632,1.036,2.096,.307,.176,.044,"ffedbf")
		p.box(s*.632,.891,2.096,.311,.066,.045,AMBER)
		p.box(s*.886,1.089,1.892,.037,.088,.184,AMBER)
	p.box(0,.924,2.049,.805,.486,.077,IRON)
	for y in [.768,.878,.988,1.098]:
		p.box(0,y,2.092,.746,.053,.036,RUBBER)
	p.box(0,.548,2.089,1.808,.209,.176,IRON)
	p.box(0,.538,2.172,1.754,.093,.043,RUBBER)
	p.box(0,.524,2.198,.356,.165,.03,"d5bb76")

static func shutter(p):
	p.box(0,1.481,-2.053,1.368,1.726,.047,SILL)
	for i in 7:
		p.box(0,.766+i*.237,-2.084,1.289,.216,.044,ENAMEL)
	for s in [-1.,1.]:
		p.box(s*.675,1.478,-2.084,.064,1.751,.089,ALLOY)
		p.box(s*.791,.925,-2.071,.144,.526,.085,RUBBER)
		p.box(s*.791,1.063,-2.12,.101,.165,.037,RED)
		p.box(s*.791,.884,-2.12,.101,.119,.037,AMBER)
		p.box(s*.791,.75,-2.12,.101,.077,.037,ENAMEL)
		p.box(s*.779,2.285,-2.073,.127,.078,.08,RED)
	p.box(0,1.007,-2.118,.344,.069,.063,IRON)
	p.box(0,.633,-2.099,1.316,.067,.065,IRON)
	p.box(0,.482,-2.055,.373,.168,.05,"d5bb76")
	p.box(0,.293,-2.075,1.813,.148,.264,IRON)
	p.box(0,.377,-2.118,1.331,.038,.155,ALLOY)

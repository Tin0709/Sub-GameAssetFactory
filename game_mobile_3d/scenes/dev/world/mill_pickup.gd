extends RefCounted
## Regular cab, short box. Place the street kit at tyre level, nose toward +Z.
## Keep the two axles fixed so a change of livery never moves a wheel stop.
const RUBBER="24242b"
const GASKET="30343a"
const GLASS="374f60"
const BRIGHT="bfc2b6"
const STEEL="697579"
const AMBER="de8f3f"
const STOP="a3312b"

static func pickup(p,paint:String):
	var finish=Color(paint)
	var trim=finish.darkened(.24)
	var stripe="e6cc95" if finish.get_luminance()<.43 else "835539"
	# Slab heights follow the bed, cab and bonnet independently.
	p.wall(0,.546,-1.414,1.805,1.092,1.916)
	p.wall(0,.856,.384,1.789,1.712,1.68)
	p.wall(0,.531,1.788,1.793,1.062,1.128)
	p.shade(0,0,1.522,4.287,.62,.81)
	p.box(0,.446,0,1.334,.378,4.513,GASKET)
	p.box(0,.539,0,1.797,.392,1.954,paint)
	p.box(0,.54,2.035,1.799,.39,.452,paint)
	p.box(0,.54,-2.035,1.799,.39,.452,paint)
	for s in [-1.,1.]:
		for axle in [-1.39,1.39]:wheel(p,s,axle)
		p.box(s*.889,.416,0,.04,.138,1.947,trim)
		p.box(s*.884,.329,.258,.173,.073,1.258,STEEL)
		p.box(s*.941,.369,.258,.061,.019,1.171,GASKET)
		p.box(s*.901,.865,.908,.025,.061,2.626,stripe)
		p.box(s*.91,.865,-1.394,.023,.061,1.757,stripe)
		p.box(s*.901,.695,-.45,.032,.708,.035,trim)
		p.box(s*.898,.583,.201,.03,.069,1.238,GASKET)
		p.box(s*.898,.934,1.494,.035,.055,.235,BRIGHT)
	cab(p,paint)
	bed(p,paint,trim)
	nose(p,paint)

static func wheel(p,side,axle):
	p.shade(side*.765,axle,.275,.411,.29,1.)
	var saved=p.frame
	var hub=saved.translated_local(Vector3(side*.761,.356,axle))
	# Four rotated bars produce the street kit's octagonal tread.
	for i in 4:
		p.frame=hub.rotated_local(Vector3.RIGHT,i*PI*.25)
		p.box(0,0,0,.292-i*.005,.712,.294,RUBBER)
	p.frame=saved
	p.box(side*.91,.356,axle,.042,.389,.389,BRIGHT)
	p.box(side*.936,.356,axle,.021,.306,.306,STEEL)
	p.box(side*.956,.356,axle,.037,.167,.167,BRIGHT)
	p.box(side*.791,.293,axle-.414,.248,.313,.046,GASKET)

static func cab(p,paint):
	p.box(0,.902,.898,1.797,.334,2.704,paint)
	p.box(0,1.352,.226,1.631,.566,1.278,GLASS)
	p.box(0,1.661,.22,1.722,.095,1.393,paint)
	p.box(0,1.724,.21,1.569,.042,1.206,paint)
	p.box(0,1.642,-.488,.308,.078,.054,STOP)
	for s in [-1.,1.]:
		p.box(s*.805,1.352,-.352,.109,.574,.171,paint)
		p.box(s*.207,1.338,-.425,.037,.543,.033,GASKET)
		p.box(s*.827,1.556,.266,.029,.061,1.063,"587283")
		p.box(s*.833,1.087,.346,.056,.045,1.546,BRIGHT)
		p.box(s*.823,1.339,.789,.047,.521,.061,GASKET)
		p.box(s*.901,.982,-.217,.042,.059,.187,BRIGHT)
		p.box(s*.897,1.148,.863,.216,.055,.073,GASKET)
		p.box(s*.97,1.223,.862,.126,.185,.139,GASKET)
		p.box(s*.97,1.222,.788,.101,.134,.021,"78878b")
	# Fill below the rake in four courses, then seat the glass and A pillars.
	for j in 4:
		var depth=(3.04-j)*.09
		p.box(0,1.069+(j+.5)*.139,.865+depth*.5,1.61,.139,depth,GLASS)
	var saved=p.frame
	p.frame=saved.translated_local(Vector3(0,1.347,1.045)).rotated_local(Vector3.RIGHT,atan2(-.36,.556))
	p.box(0,0,0,1.609,.663,.078,"456477")
	p.box(0,.206,.044,1.53,.056,.018,"577586")
	for s in [-1.,1.]:
		p.box(s*.813,0,0,.09,.703,.114,paint)
		p.box(s*.378,-.274,.049,.606,.036,.027,GASKET)
	p.frame=saved

static func bed(p,paint,trim):
	# The liner is recessed below the rails with room between the wheel tubs.
	p.box(0,.64,-1.373,1.617,.087,1.716,GASKET)
	for i in range(-3,4):p.box(i*.144,.693,-1.381,.061,.022,1.563,"474c50")
	p.box(0,.882,-.539,1.731,.443,.098,trim)
	for s in [-1.,1.]:
		p.box(s*.82,.914,-1.393,.177,.362,1.778,paint)
		p.box(s*.739,.891,-1.394,.058,.425,1.599,trim)
		p.box(s*.823,1.112,-1.394,.19,.049,1.802,GASKET)
		p.box(s*.633,.769,-1.39,.215,.174,.83,"414448")
		p.box(s*.82,.831,-2.283,.161,.395,.076,STOP)
		p.box(s*.82,.789,-2.329,.139,.072,.026,"e8dfc7")
		p.box(s*.82,.972,-2.329,.139,.079,.026,"d45034")
	# Low cross-bed tool chest under the split sliding back window.
	p.box(0,.857,-.782,1.406,.346,.366,"767f7e")
	p.box(0,1.061,-.782,1.411,.073,.396,BRIGHT)
	p.box(0,.955,-.975,.193,.072,.036,GASKET)
	p.box(0,.855,-2.221,1.482,.471,.135,paint)
	p.box(0,.848,-2.295,1.339,.251,.03,trim)
	p.box(0,.945,-2.318,.292,.072,.046,GASKET)
	p.box(0,.938,-2.349,.196,.025,.023,BRIGHT)
	p.box(0,.483,-2.288,1.854,.178,.178,BRIGHT)
	for s in [-1.,1.]:p.box(s*.563,.583,-2.283,.717,.043,.192,GASKET)
	plate(p,-1.)

static func nose(p,paint):
	p.box(0,1.089,1.739,1.688,.058,.992,paint)
	p.box(0,.827,2.261,1.751,.346,.062,GASKET)
	for s in [-1.,1.]:
		p.box(s*.662,.886,2.298,.346,.157,.059,"f4e6c8")
		p.box(s*.662,.738,2.301,.346,.074,.061,AMBER)
		p.box(s*.871,.82,2.219,.081,.123,.146,AMBER)
		p.box(s*.456,.819,2.304,.043,.323,.048,BRIGHT)
	for y in [.689,.82,.951]:p.box(0,y,2.307,.88,.043,.055,BRIGHT)
	p.box(0,.82,2.344,.211,.098,.036,"2e4755")
	p.box(0,.493,2.288,1.854,.207,.178,BRIGHT)
	for s in [-1.,1.]:p.box(s*.553,.493,2.376,.68,.069,.034,GASKET)
	plate(p,1.)

static func plate(p,side):
	p.box(0,.495,side*2.378,.359,.157,.036,"e2c88e")
	p.box(0,.491,side*2.398,.232,.053,.016,"615c4a")

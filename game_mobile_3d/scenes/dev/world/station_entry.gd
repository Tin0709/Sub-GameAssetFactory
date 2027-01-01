extends RefCounted
## Sycamore Valley • the 1958 time gate, county coordinates in metres.
## +Z faces arriving traffic on the road up from Mill.
const Paint=preload("derby_board.gd")
const Stock=preload("street_stock.gd")
const FLOOR=1.5
const SAND="bc875b"
const SHALE="8b583e"
const NAVY="1d4148"
const TEAL="386866"
const CAST="44504f"
const STEEL="94a39e"
const CREAM="edddb5"
const TRIM="d8caa9"
const JOINT="715741"
const AMBER="e1aa3c"
const RED="9f4833"
const LAMP=Color(1.,.914,.694,.79)
# Reflective lettering catches the blue ambient key. Only the backlit arrow
# uses the lamp tag so the legend retains its two ink colours at dusk.
const REFLECT_GOLD=Color(1.31,1.131,.652)
const REFLECT_IVORY=Color(1.286,1.263,1.16)

static func build(p):
	var datum=Transform3D(Basis.IDENTITY,Vector3(0,FLOOR,0))
	p.frame=datum
	# The coal yard already owns the post at the far NW tie-in. Follow the
	# 1.5 m terrace beside the staff lane up to its first half-block bank.
	p.box(-871.4,2.27,-90.5,.168,.358,.156,STEEL)
	_rail(p,Vector2(-871.4,-90.5),Vector2(-871.4,-43.),false)
	_rail(p,Vector2(-871.4,-43.),Vector2(-786.05,-43.),false)
	_rail(p,Vector2(-760.8,-43.),Vector2(-746.,-43.),true)
	_rail(p,Vector2(-746.,-43.),Vector2(-746.,-50.8),false)
	_rail(p,Vector2(-746.,-50.8),Vector2(-645.1,-50.8),false)
	_approach(p)
	p.frame=datum.translated_local(Vector3(-768.,0,-43.))
	_island(p)
	for side in [-1,1]:
		p.frame=datum.translated_local(Vector3(-768.+7.2*side,0,-43.))
		_open_gate(p)
	p.frame=datum.translated_local(Vector3(-754.973,0,-41.612))
	_nameboard(p)
	p.frame=datum.translated_local(Vector3(-782.5,0,-44.5))
	p.reserve(0,0,9.,11.,.2)
	p.patch(0,0,9.,11.,"a9a293",.019)
	for x in [-2.876,.312,3.493]:p.box(x,.021,4.163,.031,.007,2.656,"736b5e")
	p.box(0,.021,4.514,8.981,.007,.033,"736b5e")
	_shell(p)
	_watch(p)
	if "map_roofs" in p:p.map_roofs.append([Vector2(-782.5,-44.5),Vector2(7.98,6.805),0.])
	if "outbreak" in p:
		Stock.fresh(p,"Gate • first coffee",42.,_morning.bind(p))
		Stock.season(p,"Gate • last entry",52.,_evac.bind(p),true)
	else:_morning(p)
	p.frame=Transform3D.IDENTITY

# Each leaf swings towards the yard. No header or bollard crosses the
# driving bands at x=−771.75 and −764.25, including at wing mirror height.
static func _open_gate(p):
	p.wall(0,1.72,0,.94,3.44,.94)
	p.box(0,.242,0,.989,.441,.979,"9e947d")
	p.box(0,1.752,0,.801,2.654,.802,SAND)
	for y in [.607,2.749]:p.box(0,y,0,.834,.144,.837,SHALE)
	p.box(0,3.118,0,1.041,.172,1.014,TRIM)
	p.box(0,3.287,0,.651,.191,.656,NAVY)
	p.box(0,3.59,0,.483,.432,.498,LAMP)
	p.box(0,3.855,0,.689,.123,.685,NAVY)
	p.box(0,1.781,.409,.436,.578,.072,NAVY)
	p.box(0,1.796,.457,.341,.346,.029,AMBER)
	for j in [-1,1]:p.box(0,1.759+j*.048,.477,.239,.035,.014,NAVY)
	p.wall(0,1.14,-3.857,.236,2.28,6.823)
	for y in [.291,1.861,2.239]:
		p.box(0,y,-3.849,.164,.144,6.868,CAST)
		p.box(0,y,-.594,.309,.249,.46,TEAL)
	for j in 17:p.box(0,1.245,-.676-j*.405,.082,2.139,.079,TEAL)
	for end in [-.683,-7.143]:p.box(0,1.181,end,.204,2.362,.195,CAST)
	_strut(p,Vector3(0,.364,-7.106),Vector3(0,2.179,-.662),.128,TEAL)
	for s in [-1,1]:
		p.box(.109*s,1.068,-3.913,.073,.227,6.462,CREAM)
		for j in 6:p.box(.153*s,1.068,-1.21-j*1.064,.035,.23,.536,RED)

static func _island(p):
	p.wall(0,.853,0,1.375,1.706,6.738)
	p.box(0,.116,0,1.492,.235,6.782,"978975")
	p.box(0,.242,0,1.483,.035,6.761,AMBER)
	p.box(0,.259,0,1.19,.051,6.452,"b7ac98")
	for s in [-1,1]:
		var home=p.frame
		if s<0:p.frame=home.rotated_local(Vector3.UP,PI)
		p.box(0,.894,2.875,.177,1.219,.179,AMBER)
		p.box(0,1.384,2.875,.194,.104,.196,CAST)
		p.box(0,.562,1.752,.529,.551,.528,NAVY)
		p.box(0,1.212,1.752,.157,.879,.171,STEEL)
		p.box(0,1.821,1.752,.533,.857,.264,NAVY)
		for i in 2:
			var y=1.642+i*.367
			p.box(0,y,1.907,.336,.306,.097,CAST)
			p.box(0,y,1.961,.235,.226,.045,"92bc81" if i==0 else "813d33")
			p.box(0,y+.151,1.976,.402,.053,.331,CAST)
		p.frame=home
	p.box(0,.919,0,.511,1.289,.571,CAST)
	p.box(0,3.753,0,.172,4.537,.16,TEAL)
	p.box(0,6.056,0,1.672,.166,.24,NAVY)
	for s in [-1,1]:
		p.box(.644*s,5.913,0,.411,.153,.879,STEEL)
		p.box(.644*s,5.798,0,.329,.086,.71,LAMP)
	# One shared pool for both heads. Bias it towards the incoming stop bar.
	if "--old-lamps" not in OS.get_cmdline_user_args():
		var lamp=SpotLight3D.new()
		lamp.name="Valley gate mast"
		lamp.visible=false
		lamp.light_color=Color("ffd59b")
		lamp.spot_range=12.65
		lamp.spot_angle=63.
		lamp.spot_attenuation=.67
		lamp.spot_angle_attenuation=.44
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=38.
		lamp.distance_fade_length=15.
		lamp.transform=p.frame.translated_local(Vector3(0,5.702,.24)).rotated_local(Vector3.RIGHT,-PI*.5-.22)
		p.add_child(lamp)

static func _strut(p,a:Vector3,b:Vector3,r,c):
	var t=Basis.looking_at(b-a).scaled_local(Vector3(r,r,(b-a).length()+.018))
	p.batch(p.frame*Transform3D(t,(a+b)*.5),Color(c))

static func _rail(p,a:Vector2,b:Vector2,first_post:bool):
	var home=p.frame
	var span=a.distance_to(b)
	var n=ceili(span/3.443)
	var pitch=span/n
	p.frame=home.translated_local(Vector3(a.x,0,a.y)).rotated_local(Vector3.UP,-(b-a).angle())
	p.wall(span*.5,1.153,0,span,2.313,.198)
	# Keep rail batches near their posts when crossing 32 m street sectors.
	# Terminate inside each post so adjacent rails have no coplanar overlap.
	for start in range(0,n,6):
		var length=mini(n-start,6)*pitch-.12
		for y in [.282,1.185,2.086,2.311]:
			var width=.069 if y==2.311 or y==1.185 else .119
			p.box(start*pitch+.06+length*.5,y,0,length,width,width,CAST)
	for i in n+1:
		var u=pitch*i
		if i>0 or first_post:p.box(u,1.204,0,.161,2.487,.16,STEEL)
		if i==n:break
		for j in [1,2,3]:p.box(u+.25*pitch*j,1.158,0,.045,1.768,.052,CAST)
		if i==0 or i==n-1:_strut(p,Vector3(u,.267,0),Vector3(u+pitch,2.092,0),.082,STEEL)
	p.frame=home

static func _approach(p):
	var home=p.frame
	# Right-hand traffic. The stop bars sit just before the island noses.
	# Rotate the shared 5x7 type onto the pavement, stretched down the lane.
	p.patch(-764.46,-38.95,5.162,.38,CREAM,.026)
	p.patch(-771.54,-47.05,5.162,.38,CREAM,.026)
	p.frame=home.translated_local(Vector3(-764.46,.017,-36.54)).rotated_local(Vector3.RIGHT,-PI*.5).scaled_local(Vector3(1.,1.72,1.))
	Paint.paint(p,"STOP",0,0,0,.169,CREAM)
	# Guide deliveries beyond the staff cut-through. The next left leads to
	# the scales. Keep both feet clear of the paved shoulder and truck sweep.
	p.frame=home.translated_local(Vector3(-759.52,0,-68.4))
	p.reserve(0,0,3.826,.73,.15)
	p.wall(0,1.559,.069,3.638,3.118,.549)
	for side in [-1,1]:
		p.box(side*1.476,.139,0,.402,.316,.413,"938c7d")
		p.box(side*1.476,1.6,0,.13,2.712,.132,CAST)
		p.box(side*1.476,.331,0,.203,.076,.204,STEEL)
	for h in [1.814,2.81]:
		p.box(0,h,.089,3.472,.111,.084,STEEL)
	p.box(0,2.31,.172,3.638,1.616,.119,TRIM)
	p.box(0,2.31,.237,3.513,1.497,.027,NAVY)
	Paint.paint(p,"TRUCK",.491,2.649,.257,.072,REFLECT_GOLD)
	Paint.paint(p,"SCALES",.491,1.975,.257,.066,REFLECT_IVORY)
	p.box(-.763,2.311,.257,.031,1.312,.021,TEAL)
	# A shallow light box behind the arrow, reusing the street circuit.
	p.box(-1.262,2.31,.285,.922,1.418,.083,NAVY)
	var arrow=Color(Color(AMBER),.79)
	p.box(-1.084,2.207,.333,.149,.928,.019,arrow)
	p.box(-1.265,2.596,.333,.213,.15,.019,arrow)
	for j in 4:p.box(-1.405-.066*j,2.596,.333,.066,.583-.145*j,.019,arrow)
	p.frame=home

static func _nameboard(p):
	p.patch(0,0,9.114,1.499,"968c77",.038)
	p.wall(0,1.507,0,8.949,3.015,.851)
	p.box(0,.136,0,8.943,.21,.936,"736353")
	p.box(0,.499,0,8.781,.552,.711,SAND)
	p.box(0,.836,0,8.89,.154,.76,TRIM)
	for s in [-1,1]:
		p.box(4.117*s,1.947,0,.529,2.118,.651,SAND)
		p.box(4.117*s,2.99,0,.628,.166,.698,TRIM)
	p.box(0,1.926,0,7.764,1.959,.441,NAVY)
	p.box(0,2.928,0,7.823,.111,.583,TEAL)
	p.box(0,1.027,.23,7.742,.114,.063,AMBER)
	p.box(0,1.896,.234,7.134,.037,.045,"77a48d")
	Paint.paint(p,"SYCAMORE VALLEY",0,2.373,.228,.076,CREAM)
	Paint.paint(p,"POWER STATION",0,1.518,.228,.059,AMBER)
	for s in [-1,1]:
		p.box(s*2.869,1.541,.238,.765,.073,.046,TRIM)
		p.box(s*2.642,3.087,.349,.105,.135,.924,CAST)
		p.box(s*2.642,3.052,.757,1.372,.188,.319,TEAL)
		p.box(s*2.642,2.927,.762,1.256,.072,.236,LAMP)

# South service door opens into the room against a solid pier. The long
# inspection wicket on the return faces the approaching cab across a walk.
static func _shell(p):
	var home=p.frame
	p.box(0,.033,0,7.224,.035,5.994,"786d60")
	p.box(0,.06,0,7.009,.029,5.802,"bcb499")
	p.wall(-3.325,1.562,0,.351,3.124,5.818)
	p.wall(0,1.562,-2.738,6.591,3.124,.33)
	p.wall(3.329,1.552,0,.354,3.104,5.811)
	p.wall(-3.171,1.558,2.742,.669,3.115,.341)
	p.wall(1.317,1.558,2.742,4.366,3.115,.341)
	p.box(-3.325,1.592,0,.35,3.093,5.806,SAND)
	p.box(-3.156,1.613,0,.09,2.999,5.499,TRIM)
	p.box(-3.191,1.594,2.742,.678,3.096,.341,SAND)
	p.box(-.471,1.594,2.742,.789,3.096,.341,SAND)
	p.box(-1.847,2.77,2.742,1.977,.729,.341,SAND)
	p.box(-1.85,2.477,2.789,2.309,.231,.446,TRIM)
	for s in [-1,1]:
		p.box(-1.85+s*.93,1.23,2.742,.148,2.426,.453,TEAL)
		p.box(3.31,1.553,s*2.59,.389,3.076,.641,SAND)
		p.box(3.309,.305,s*2.59,.476,.466,.71,SHALE)
		p.box(3.309,2.876,s*2.59,.464,.309,.717,TRIM)
	# Folded leaf. Two panels, a lattice above and one metal kick plate.
	p.wall(-2.859,1.159,1.843,.126,2.314,1.478)
	p.box(-2.859,.628,1.866,.133,1.128,1.519,TEAL)
	p.box(-2.796,.237,1.866,.021,.243,1.457,STEEL)
	for z in [1.157,2.58]:p.box(-2.859,1.761,z,.139,1.244,.096,NAVY)
	for h in [1.156,2.323]:p.box(-2.856,h,1.866,.157,.103,1.51,NAVY)
	p.box(-2.859,1.747,1.86,.067,1.081,1.314,"748b85")
	p.box(-2.742,1.045,1.276,.123,.094,.212,AMBER)
	p.frame=home.translated_local(Vector3(1.512,0,2.742))
	_window(p,3.213,1.041,3,false)
	p.frame=home.translated_local(Vector3(3.325,0,0)).rotated_local(Vector3.UP,PI*.5)
	_window(p,4.557,1.041,4,false)
	p.box(0,1.053,.281,3.627,.096,.818,JOINT)
	p.box(0,1.121,.299,3.694,.057,.849,TRIM)
	p.frame=home.translated_local(Vector3(0,0,-2.738)).rotated_local(Vector3.UP,PI)
	_window(p,6.355,1.586,5,true)
	p.frame=home
	# Flat warm deck in a deep petrol-coloured steel pan. All ceiling and
	# fascia pieces participate in the existing street roof switch.
	var old=p.roof
	p.roof=true
	p.box(.066,3.17,0,7.915,.189,6.819,TRIM)
	p.box(.093,3.363,0,7.991,.219,6.902,NAVY)
	p.box(.094,3.472,0,7.864,.07,6.792,TEAL)
	p.box(.059,3.512,0,7.533,.051,6.469,"5b6261")
	p.box(.092,3.244,3.435,7.966,.054,.081,AMBER)
	p.box(4.082,3.244,0,.071,.054,6.815,AMBER)
	p.box(-1.865,2.946,3.249,2.901,.606,.184,NAVY)
	Paint.paint(p,"GATE 1",-1.866,2.948,3.349,.062,CREAM)
	p.box(-1.794,3.659,-1.617,1.918,.262,1.371,CAST)
	p.box(-1.794,4.036,-1.617,1.717,.574,1.22,STEEL)
	p.box(-1.794,4.344,-1.617,1.829,.112,1.312,"b5baa9")
	for i in 4:p.box(-1.794,3.868+i*.119,-1.,1.492,.069,.064,CAST)
	for x in [-1.761,1.381]:
		p.box(x,3.014,.089,.509,.177,1.483,TEAL)
		p.box(x,2.9,.089,.418,.074,1.337,LAMP)
	p.roof=old

static func _window(p,w,sill,n,rear):
	p.box(0,(sill+.045)*.5,0,w,sill-.045,.337,SAND)
	p.box(0,.266,.017,w,.373,.361,SHALE)
	p.box(0,sill,.025,w,.129,.428,TRIM)
	p.box(0,2.866,0,w,.557,.334,SAND)
	p.box(0,2.611,0,w,.142,.421,TRIM)
	for i in n+1:
		p.box((float(i)/n-.5)*(w-.096),(sill+2.562)*.5,0,.097,2.562-sill,.137,NAVY)
	p.box(0,2.235,0,w,.089,.158,TEAL)
	p.box(0,2.409,0,w,.276,.059,"546b68")
	if rear:p.box(0,(2.197+sill)*.5,0,w,2.197-sill,.053,"59706f")

static func _watch(p):
	# Counter, desk phone and chair. The visitor log faces out through the
	# broad front opening. Rear racks carry in-and-out cards for three crews.
	p.wall(2.769,.586,0,.867,1.161,3.804)
	p.box(2.861,.539,0,.583,.939,3.616,TEAL)
	p.box(2.756,1.082,0,.884,.129,3.796,"a56f40")
	for z in [-1.524,1.524]:
		p.box(2.471,.566,z,.317,.965,.564,CAST)
		for j in 3:
			p.box(2.315,.309+j*.294,z,.073,.242,.492,STEEL)
			p.box(2.268,.32+j*.294,z,.052,.052,.193,NAVY)
	p.box(2.767,1.201,-1.342,.349,.111,.474,"d4caaa")
	p.box(2.888,1.307,-1.342,.089,.119,.503,NAVY)
	for z in [-1.546,-1.138]:p.box(2.874,1.307,z,.162,.137,.125,NAVY)
	p.box(2.711,1.169,1.079,.52,.056,.674,JOINT,.137)
	p.box(2.717,1.206,1.083,.46,.024,.613,CREAM,.137)
	for i in 5:p.box(2.584+i*.061,1.223,1.108-i*.009,.022,.009,.409-i*.027,"766d59",.137)
	p.wall(1.573,.614,-.313,.634,1.126,.689)
	p.box(1.556,.131,-.313,.717,.113,.126,CAST)
	p.box(1.556,.131,-.313,.133,.12,.717,CAST)
	p.box(1.556,.378,-.313,.145,.461,.14,STEEL)
	p.box(1.56,.607,-.313,.595,.149,.631,"814536")
	p.box(1.291,.869,-.313,.091,.594,.169,STEEL)
	p.box(1.304,1.013,-.313,.153,.361,.636,"884937")
	p.box(-1.757,.101,-2.38,2.251,.061,.413,CAST)
	p.box(-1.757,1.278,-2.38,2.33,2.33,.438,TEAL)
	p.wall(-1.757,1.278,-2.38,2.33,2.33,.438)
	for x in [-2.477,-1.756,-1.037]:
		for j in 4:
			var h=.504+.447*j
			p.box(x,h,-2.129,.648,.382,.098,NAVY)
			p.box(x,h+.039,-2.051,.567,.266,.069,CREAM if j%2 else "ceae73")
			p.box(x,h-.089,-2.004,.664,.161,.075,STEEL)
	p.box(-2.796,1.249,-.38,.547,2.349,1.173,CAST)
	p.wall(-2.796,1.249,-.38,.547,2.349,1.173)
	for j in 4:
		p.box(-2.494,.442+j*.536,-.38,.116,.503,1.086,TEAL)
		p.box(-2.417,.512+j*.536,-.38,.051,.133,.317,TRIM)

static func _morning(p):
	# Half-finished crossword, enamel cup and two-tone flask by the ledger.
	p.box(2.831,1.398,.052,.205,.504,.208,"5d7455")
	p.box(2.831,1.656,.052,.213,.111,.215,STEEL)
	p.box(2.831,1.718,.052,.216,.044,.214,TEAL)
	p.box(2.551,1.236,.379,.169,.18,.174,CREAM)
	p.box(2.551,1.328,.379,.138,.008,.137,JOINT)
	p.box(2.446,1.239,.379,.066,.103,.051,CREAM)
	p.box(2.714,1.158,-.627,.48,.026,.668,"e2dbc4")
	for i in 4:
		for j in 4:
			if (i+2*j)%3==0:p.box(2.637+.062*i,1.174,-.749+.068*j,.059,.009,.062,"495554")
	p.box(2.534,1.187,-.669,.019,.023,.39,AMBER,-.24)

static func _evac(p):
	p.box(1.493,1.193,2.683,2.088,.168,.123,JOINT)
	p.box(1.493,1.901,2.68,2.19,.188,.112,SHALE)
	p.box(1.454,1.541,2.798,1.779,.886,.143,"c9b18a")
	Paint.paint(p,"RELIEF",1.458,1.703,2.883,.037,RED)
	Paint.paint(p,"EXIT",1.456,1.395,2.883,.034,NAVY)
	p.box(2.654,1.188,-.212,.372,.084,.629,"9b593d",.077)
	p.box(2.661,1.247,-.242,.341,.037,.562,TRIM,.077)
	for i in 3:p.box(.211+.39*i,.089,1.96+.171*sin(i*4.),.317,.012,.421,CREAM,i-.47)

static func shots():
	return [
		["Cổng Sycamore Valley",-751.1,9.37,-24.7,-775.,3.37,-43.16],
		["Biển nhà máy",-762.637,3.26,-31.514,-755.12,3.54,-41.68],
		["Nhà trực",-774.94,3.15,-36.302,-782.1,3.17,-44.531],
		["Giao ca sớm",-783.329,3.112,-43.291,-779.497,2.878,-44.879]]

static func walk_routes():
	return [
		[Vector2(-771.75,-32.),Vector2(-771.75,-58.)],
		[Vector2(-764.25,-32.),Vector2(-764.25,-58.)],
		[Vector2(-777.2,-36.),Vector2(-777.2,-53.)],
		[Vector2(-777.2,-40.),Vector2(-784.35,-40.),Vector2(-784.35,-43.36),Vector2(-782.42,-43.36),Vector2(-782.42,-45.814)]]

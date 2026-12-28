extends RefCounted
## Sycamore Valley · two generations of painted castings on one mounting pitch.
## Local +X from turbine to exciter. Caller owns the visibility/cutaway layer.
const Steel=preload("station_steel.gd")
const SOURCE="../../world/turbine_kit.gd::"
const AXIS=3.57
const INK="243238"
const GRAPHITE="384c50"
const BRONZE="a06b42"
const STEEL="7d908f"
const OCHRE="d19935"
const LINEN="efe0b2"
const PARCHMENT="c9c4a6"

# One pour and two recessed bays per machine. Flat cast feet, a dark
# interface shim and a cap sunlit from the clerestory give depth underbody.
static func _plinth(k):
	var home=k.frame
	k.part_name="Bệ đỡ"
	k.box(0,.128,0,19.72,.256,5.97,"898478",k.BLOCK,.04)
	k.hit(0,2.28,0,19.72,4.56,5.97)
	for section in [[-7.412,4.194,4.41],[-2.626,5.12,5.556],[4.058,5.808,4.895],[8.452,2.45,3.32]]:
		var x=section[0]
		var w=section[1]
		var d=section[2]
		k.box(x,.919,0,w-.29,1.34,d-.833,"574e47",k.BLOCK)
		k.box(x,1.495,0,w-.071,.269,d-.105,"978f7c",k.BLOCK)
		k.box(x,1.668,0,w,.139,d,GRAPHITE,k.METAL)
		k.box(x,1.778,0,w-.117,.084,d-.073,"736d59",k.METAL)
		for i in [-1.,1.]:
			k.box(x+i*(w*.5-.471),.804,0,.762,1.111,d-.21,"b7ab91",k.BLOCK,.034)
			k.frame=home.translated_local(Vector3(x,0,0)).rotated_local(Vector3.UP,0. if i>0. else PI)
			for j in [-1.,1.]:
				k.box(j*(w*.5-.469),.339,d*.5-.065,.838,.168,.296,"706d62",k.BLOCK)
				k.box(j*(w*.5-.469),1.749,d*.5-.001,.531,.155,.133,STEEL,k.METAL)
			var bays=2 if w>3. else 1
			for j in bays:
				var pitch=(w-1.754)/bays
				k.box((j-(bays-1)*.5)*pitch,.85,d*.5-.413,pitch-.062,.924,.134,"6c756e",k.print_face(19,k.METAL,9))
			k.frame=home

static func _drum(k,x,width,d,c):
	Steel.pipe(k,Vector3(x-width*.5,AXIS,0),Vector3(x+width*.5,AXIS,0),d,c,false)

static func _turbines(k,unit:int):
	var casing="518287" if unit==1 else "678e81"
	var lip="34616a" if unit==1 else "3a615d"
	var home=k.frame
	k.part_name="Vỏ tuabin"
	_drum(k,-.118,18.808,.938,"928f7a")
	_drum(k,-9.43,.44,1.847,GRAPHITE)
	_drum(k,-9.672,.105,1.413,STEEL)
	_drum(k,-9.774,.119,.732,BRONZE)
	for row in [[-7.375,3.687,3.326],[-2.596,4.625,5.12]]:
		var x=row[0]
		var w=row[1]
		var d=row[2]
		var cap=d*.5
		_drum(k,x,w,d,casing)
		k.box(x,2.136,0,w-.206,.724,d*.816,lip,k.METAL,.062)
		# Steps from the octagonal barrel onto the bearing collars.
		for s in [-1.,1.]:
			var end=x+s*w*.5
			_drum(k,end,.199,d+.122,lip)
			_drum(k,end+s*.107,.097,d-.127,STEEL)
			_drum(k,end+s*.182,.121,d*.72,GRAPHITE)
			_drum(k,end+s*.269,.106,d*.482,lip)
			# Shallow horizontal split joint and mounting lugs.
			k.box(x,AXIS-.052,s*(cap+.056),w+.235,.133,.345,GRAPHITE,k.METAL)
			k.box(x,AXIS+.085,s*(cap+.063),w+.212,.145,.312,lip,k.METAL)
			for side in [-1.,1.]:
				k.box(x+side*(w*.5-.44),AXIS+.212,s*(cap+.072),.21,.113,.207,STEEL,k.METAL)
		if d<4.:
			for i in [-1,0,1]:_drum(k,x+i*.714,.113,d+.119,lip)
		else:
			_drum(k,x,.103,d+.066,lip)
			for s in [-1.,1.]:
				# A broad oval casting pad stands proud of the joint.
				var z=s*(cap+.138)
				k.frame=home.translated_local(Vector3(x,AXIS,z)).rotated_local(Vector3.UP,PI if s<0 else 0.)
				k.box(0,0,0,2.039,1.383,.339,lip,k.METAL,.108)
				k.box(0,0,.178,1.728,1.201,.094,GRAPHITE,k.print_face(15+unit,k.METAL,9))
				k.frame=home
	k.part_name="Cầu ống"
	# Later unit has one broad crown trunk instead of twin saddles.
	for z in ([-.809,.809] if unit==1 else [0.]):
		var d=.652 if unit==1 else .972
		var height=6.936 if unit==1 else 7.156
		var line=[Vector3(-7.433,4.933,z),Vector3(-7.433,height,z),Vector3(-3.332,height,z),Vector3(-3.332,6.112,z)]
		Steel.run(k,line,d,"b1b4a5" if unit==1 else "acada0")
		for x in [-6.164,-4.539]:
			Steel.pipe(k,Vector3(x-.075,height,z),Vector3(x+.075,height,z),d+.044,OCHRE,false)
	# Raised journals with darker split lines on either side of the shaft.
	for x in [-5.204,.657,7.211]:
		var w=.385 if x<0. else .566
		k.box(x,1.125,0,w+.126,1.75,2.164,"9a9688",k.BLOCK)
		k.box(x,2.762,0,w,1.773,1.587,GRAPHITE,k.METAL)
		_drum(k,x,w+.071,1.913,lip)
		k.box(x,AXIS,0,w+.126,.126,2.224,STEEL,k.METAL)
		k.box(x,4.549,0,w-.03,.192,.624,BRONZE,k.METAL,.053)

static func _generator(k,unit:int):
	k.part_name="Máy phát"
	var home=k.frame
	var enamel="3c656f" if unit==1 else "456c60"
	var rib="628686" if unit==1 else "708d7c"
	_drum(k,4.126,5.302,4.302,enamel)
	for x in [1.448,6.804]:
		var s=-1 if x<4. else 1
		_drum(k,x,.224,4.48,GRAPHITE)
		_drum(k,x-s*.133,.131,4.51,rib)
		_drum(k,x+s*.139,.093,3.722,rib)
		_drum(k,x+s*.229,.119,2.306,STEEL)
	for i in 7:
		_drum(k,2.128+.668*i,.144,4.458,rib)
	for s in [-1.,1.]:
		var q=PI if s<0. else 0.
		k.frame=home.translated_local(Vector3(4.126,0,0)).rotated_local(Vector3.UP,q)
		k.box(0,2.172,1.803,5.161,.827,.722,enamel,k.METAL,.066)
		k.box(0,1.876,1.936,5.312,.152,.836,GRAPHITE,k.METAL)
		for foot in [-1.,1.]:
			k.box(foot*1.946,2.591,1.997,.528,.791,.457,rib,k.METAL,.061)
		k.box(0,3.43,2.222,3.016,1.033,.267,GRAPHITE,k.METAL,.069)
		for j in [-1,0,1]:
			k.box(.958*j,3.456,2.371,.902,.795,.088,rib,k.print_face(22,k.METAL,9))
		k.frame=home
	# Paired rectangular cooler boxes counter the rounded pressure casing.
	k.box(4.126,5.727,0,3.73,.346,1.606,GRAPHITE,k.METAL)
	for s in [-1,1]:
		k.box(4.126+s*.879,6.14,0,1.725,.596,1.546,enamel,k.print_face(19,k.METAL,10),.071)
	k.part_name="Bộ kích từ"
	_drum(k,8.575,1.948,2.397,rib)
	for x in [7.69,8.114,9.084,9.511]:_drum(k,x,.13,2.525,enamel)
	_drum(k,9.61,.133,1.99,GRAPHITE)
	_drum(k,9.704,.138,1.76,STEEL)
	_drum(k,9.789,.082,.908,enamel)
	k.box(8.583,2.118,0,1.972,.687,1.814,GRAPHITE,k.METAL,.056)
	k.box(8.589,4.843,0,1.25,.382,.9,enamel,k.print_face(22,k.METAL,10),.053)

# Ground-level auxiliary lines and test gauges establish eye-height scale.
# Place the two counterweights on opposite aisles to keep the pair distinct.
static func _apron(k,unit:int):
	var home=k.frame
	k.part_name="Ống hồi"
	for s in [-1,1]:
		var z=3.247*s
		var x=-8.46 if s>0 else -6.213
		var radius=.5 if s>0 else .375
		Steel.run(k,[Vector3(x,.01,z),Vector3(x,3.065,z),Vector3(x,3.065,s*1.587)],radius,"8a9b94")
		k.hit(x,1.581,z,.675,3.144,.724)
		Steel.pipe(k,Vector3(x,1.016,z),Vector3(x,1.611,z),radius*1.31,GRAPHITE)
		Steel.valve(k,Vector3(x,1.318,z+.516*s),0. if s>0 else 180.,.459)
		Steel.pipe(k,Vector3(x,0.,z),Vector3(x,.181,z),.826,"6b6c63",false)
		# Narrow recirculation line bends down into the cast support.
		var trunk=Vector3(5.619,2.974,s*3.264)
		Steel.run(k,[Vector3(5.619,2.974,s*2.104),trunk,Vector3(5.619,.775,s*3.264),
			Vector3(8.698,.775,s*3.264),Vector3(8.698,.775,s*1.184)],.314,"998158" if s>0 else "80968f")
		k.hit(7.147,1.074,s*3.197,3.462,2.112,.54)
		for i in [6.371,8.219]:
			k.box(i,.361,s*3.264,.154,.722,.35,GRAPHITE,k.METAL)
			k.box(i,.067,s*3.264,.39,.134,.591,STEEL,k.METAL)
			k.box(i,.62,s*3.264,.253,.095,.418,"5d6664",k.METAL)
	k.part_name="Đồng hồ và tay van"
	var handed=1. if unit==1 else -1.
	k.frame=home.translated_local(Vector3(1.041,0,handed*3.321)).rotated_local(Vector3.UP,0. if handed>0 else PI)
	k.hit(0,.958,0,1.69,1.916,.719)
	k.box(0,.097,0,1.69,.194,.719,"777569",k.BLOCK,.034)
	for x in [-.506,.506]:
		k.box(x,.556,0,.121,.753,.153,GRAPHITE,k.METAL)
		k.box(x,.222,0,.311,.081,.361,STEEL,k.METAL)
	k.box(0,1.309,0,1.522,.966,.552,"47616a",k.METAL,.042)
	k.box(0,1.814,0,1.559,.076,.624,PARCHMENT,k.METAL)
	k.box(-.304,1.366,.29,.763,.611,.081,"909f95",k.print_face(21,k.METAL,9))
	k.box(.439,1.453,.306,.469,.434,.106,"6f7a72",k.print_face(18,k.METAL,9))
	k.box(.253,1.074,.332,.367,.066,.16,"2c3738",k.METAL)
	k.box(.58,1.074,.342,.126,.114,.16,"b7452e",k.METAL,.03)
	for x in [-.409,.417]:
		Steel.run(k,[Vector3(x,1.161,-.245),Vector3(x,1.161,-.583),Vector3(x,.183,-.583)],.113,STEEL)
	k.frame=home
	# Ballasted opposite side. Two amber handrails protect the bearing position.
	k.frame=home.translated_local(Vector3(1.041,0,-handed*3.174)).rotated_local(Vector3.UP,PI if handed>0 else 0.)
	Steel.rail(k,Vector3(-1.712,0,0),Vector3(1.712,0,0))
	for s in [-1,1]:
		k.box(1.712*s,.047,0,.311,.094,.311,STEEL,k.METAL)
	k.frame=home

static func train(k,cx,cz,unit:int):
	var home=k.frame
	k.frame=home.translated_local(Vector3(cx,0,cz))
	k.tag_item("valley_turbine","Tổ máy Sycamore Valley","utility","unit-"+str(unit),
		"nile" if unit==1 else "verdigris",SOURCE+"train","Gian máy")
	_plinth(k)
	_turbines(k,unit)
	_generator(k,unit)
	_apron(k,unit)
	k.end_item()
	k.frame=home

# Keep the crane entirely in the two box batches. The hall's distant shell
# collects these without requiring an always-resident custom profile.
static func _cable(k,a:Vector3,b:Vector3,thickness:float,c):
	var home=k.frame
	k.frame=home*Steel._span(a,b)
	k.box(0,0,0,a.distance_to(b)+thickness*.33,thickness,thickness,c,k.METAL)
	k.frame=home

static func _hoist(k):
	var home=k.frame
	k.part_name="Xe con"
	k.box(0,1.844,0,3.437,.293,3.399,GRAPHITE,k.METAL)
	k.box(0,2.376,0,2.761,.901,2.111,"b56c25",k.METAL,.115)
	k.box(0,2.866,0,2.776,.112,2.163,"d79738",k.METAL)
	for s in [-1,1]:
		for q in [-1,1]:
			k.box(1.171*s,1.766,1.255*q,.637,.296,.568,INK,k.METAL)
		k.frame=home.rotated_local(Vector3.UP,PI*.5*s)
		k.box(0,2.409,1.398,1.01,.664,.146,OCHRE,k.print_face(22,k.METAL,9))
		k.frame=home
	k.part_name="Cáp và móc cẩu"
	for s in [-1,1]:
		for q in [-1,1]:
			_cable(k,Vector3(s*.615,1.8,q*.742),Vector3(s*.309,-6.016,q*.381),.063,INK)
	k.box(0,-6.358,0,.794,.932,1.366,"b06c21",k.METAL,.11)
	for s in [-1,1]:
		k.frame=home.rotated_local(Vector3.UP,PI*.5*s)
		k.box(0,-6.372,.415,1.272,.74,.091,OCHRE,k.print_face(20,k.METAL,9))
		k.frame=home
	k.box(0,-6.877,0,.497,.243,.581,INK,k.METAL,.039)
	k.box(0,-7.119,0,.278,.338,.298,STEEL,k.METAL)
	var curve=[Vector3(0,-7.245,0),Vector3(0,-7.571,-.49),Vector3(0,-8.126,-.471),
		Vector3(0,-8.46,-.127),Vector3(0,-8.46,.331),Vector3(0,-8.182,.578),Vector3(0,-7.866,.542)]
	for j in range(1,curve.size()):
		_cable(k,curve[j-1],curve[j],.241 if j<5 else .165,GRAPHITE)
	_cable(k,Vector3(0,-7.439,-.14),Vector3(0,-7.889,.557),.058,"c48a3b")

static func _cab(k):
	var home=k.frame
	k.part_name="Cabin treo"
	k.box(0,-.033,0,2.451,.263,2.688,GRAPHITE,k.METAL)
	k.box(0,-1.053,0,2.186,2.106,2.366,"35505c",k.GLAZE)
	k.box(0,-1.673,0,2.349,.78,2.49,OCHRE,k.METAL,.051)
	k.box(0,-2.105,0,2.456,.161,2.616,GRAPHITE,k.METAL)
	for s in [-1,1]:
		k.box(1.144*s,.153,0,.23,.65,2.301,"a16b34",k.METAL)
		for dz in [-1.173,0.,1.173]:
			k.box(1.093*s,-.749,dz,.089,1.2,.104,"d5c796",k.METAL)
		k.box(0,-.731,1.19*s,.1,1.202,.095,"d5c796",k.METAL)
		k.frame=home.rotated_local(Vector3.UP,PI*.5*s)
		k.box(0,-1.682,1.19,1.036,.604,.06,OCHRE,k.print_face(20,k.METAL,9))
		k.frame=home

static func crane(k,cx:=4.,rail_z:=13.8,rail_y:=19.):
	var home=k.frame
	var frame=home.translated_local(Vector3(cx,rail_y,0))
	k.frame=frame
	var stamp=k.stamp
	k.stamp=false
	k.tag_item("valley_bridge_crane","Cầu trục gian máy","utility","crane","amber",SOURCE+"crane","Gian máy")
	k.part_name="Cầu thép"
	for side in [-1.,1.]:
		k.box(0,.341,side*rail_z,5.528,.323,.882,"96602f",k.METAL)
		for x in [-2.14,2.14]:
			k.box(x,.171,side*rail_z,.895,.342,.59,GRAPHITE,k.METAL)
			k.frame=frame.rotated_local(Vector3.UP,0. if side<0. else PI)
			k.box(x,.219,-rail_z+.322,.607,.239,.116,STEEL,k.METAL)
			k.frame=frame
		var beam_x=1.171*side
		Steel.beam(k,Vector3(beam_x,1.034,-rail_z-.42),Vector3(beam_x,1.034,rail_z+.42),1.239,.582,"d39638")
		for i in range(-7,8):
			k.box(beam_x+.121*side,1.034,i*(rail_z/7.),.229,1.037,.084,"c6842d",k.METAL)
		k.frame=frame.rotated_local(Vector3.UP,side*PI*.5)
		k.box(-side*4.983,1.033,1.433,1.688,1.123,.15,GRAPHITE,k.print_face(23,k.METAL,9))
		k.frame=frame
	k.part_name="Lối bảo trì"
	k.box(-1.971,.474,0,1.194,.174,rail_z*2.,GRAPHITE,k.RIB)
	Steel.rail(k,Vector3(-2.502,.557,-rail_z+.131),Vector3(-2.502,.557,rail_z-.131),false)
	for z in [-rail_z+.131,rail_z-.131]:
		Steel.rail(k,Vector3(-2.51,.557,z),Vector3(-1.445,.557,z),false)
	for i in range(-3,4):
		_cable(k,Vector3(-1.304,1.223,i*rail_z/3.),Vector3(-2.236,.509,i*rail_z/3.),.113,"aa793d")
	k.frame=frame.translated_local(Vector3(0,0,-1.113))
	_hoist(k)
	k.frame=frame.translated_local(Vector3(0,0,rail_z-2.826))
	_cab(k)
	k.end_item()
	k.frame=home
	k.stamp=stamp

extends "homestead.gd"
## Boiler house, 1957–1983. Three interlocking roof levels above one plinth.
## The west headhouse, tube banks and ductwork are fictional scenic pieces.
## Local x=0 is the turbine-hall crossing. The east door opens on the yard.
const SOURCE="../../world/station_boiler.gd::"
const Steel=preload("station_steel.gd")
const BURNISH="93533a"
const SHALE="3c4a4e"
const GRIT="676961"
const SIGNAL_YELLOW="e1a13c"
const SEAM="556267"
const CASING="95a098"
const ENAMEL="376364"
const ECRU="d9cfaf"
const TOWERS=[-8.71,6.928]

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Lối sang gian máy",0.,10.97],["Dãy lò phía tây",-8.71,6.86],
		["Ống góp",-16.22,-4.78],["Dàn thu phía bắc",.46,-9.7],
		["Sàn kiểm tra",6.93,6.41],["Tủ đồng hồ",15.05,-4.28],["Cửa xưởng",20.11,.07]]
	yaw_stops=[0.,0.,-58.,180.,0.,0.,90.]
	shots=[["Khối lò",-49.,28.,37.,0.,15.,0.],["Mặt đông",42.,19.,27.,0.,12.,-1.],
		["Đường ống",-32.,32.,-32.,-8.,18.,-9.],["Giếng sáng",18.72,1.61,5.3,8.7,12.29,-.1],
		["Gian lò",.29,1.62,9.21,-5.28,4.47,-1.07],["Cửa kiểm tra",-11.83,1.54,5.84,-8.68,1.59,3.99],
		["Ống góp",-16.05,1.68,-6.932,-19.,3.48,1.22],["Đồng hồ",12.79,1.57,-4.935,15.,1.59,-6.84],
		["Sàn treo",20.434,10.78,6.214,10.21,4.823,2.37],["Tầng gió",-20.62,17.43,6.158,-11.81,10.52,3.43]]

static func walk_routes()->Array:
	return [
		[Vector2(0,13.89),Vector2(0,7.),Vector2(0,0),Vector2(0,-9.7)],
		[Vector2(23.87,0),Vector2(18.6,0),Vector2(13.493,0),Vector2(13.493,6.86),Vector2(6.93,6.86),Vector2(0,6.86)],
		[Vector2(0,6.86),Vector2(-8.71,6.86),Vector2(-16.22,6.86),Vector2(-16.22,-4.78),Vector2(-16.22,-9.7),Vector2(0,-9.7)],
		[Vector2(0,-9.7),Vector2(6.93,-9.7),Vector2(12.417,-9.7),Vector2(12.417,-4.28),Vector2(15.05,-4.28),Vector2(15.05,0)],
		[Vector2(12.417,-4.28),Vector2(18.495,-4.28),Vector2(18.495,6.514),Vector2(13.493,6.514)]]

func build_plan():
	# At 6 px/m retain the same joint pitch as a cottage, in a 46 m collar.
	joint_span=46
	joint_origin=Vector3(23,1,23)
	layer="walls"
	at(0,0,0)
	box(0,-.109,0,44.33,.246,24.325,"948e7d",BLOCK)
	for s in [-1.,1.]:
		box(s*2.274,.021,0,.113,.013,23.86,"d59731",ROAD)
	for x in TOWERS:
		box(x,.022,5.425,8.68,.014,.099,"df9e38",ROAD)
		for t in [-1.,1.]:
			box(x+t*4.291,.021,4.541,.094,.013,1.664,"d39d3c",ROAD)
	_elevation(0,12,0.,22.,[[-16.57,5.112],[-7.484,4.957],[0.,4.442,4.029],[7.484,4.957],[16.57,5.112]])
	_elevation(0,-12,180.,22.,[[-16.66,5.127],[-8.17,5.127],[.32,5.127],[8.81,5.127],[16.848,4.864]])
	_elevation(22,0,90.,12.,[[-7.025,5.923],[0.,3.438,3.267],[7.025,5.923]])
	_elevation(-22,0,-90.,12.,[[-7.588,4.298],[.203,4.264],[7.981,4.368]])
	at(0,0,0)
	for x in [-22.,22.]:
		for z in [-12.,12.]:
			base(x,4.288,z,.617,8.576,.618,"884938",BRICK)
			box(x,.49,z,.719,.98,.723,"998e76",BLOCK,.029)
	# Two upright bases continue in the roof cutaway layer.
	for s in [-1.,1.]:
		for x in [-14.84,11.37]:
			box(x,.377,8.431*s,.897,.754,.899,"958b74",BLOCK,.063)
			hit(x,2.593,8.431*s,.86,5.186,.865)
			Steel.beam(self,Vector3(x,.701,8.431*s),Vector3(x,5.218,8.431*s),.576,.514)
			box(x,.909,8.431*s,.61,.31,.547,SIGNAL_YELLOW,METAL)
	rooms=[[Rect2(-22,-12,7.2,24),0,"Hành lang ống"],
		[Rect2(-14.8,-12,12.584,24),0,"Dãy lò phía tây"],
		[Rect2(2.216,-12,9.2,24),0,"Dãy lò phía đông"],
		[Rect2(11.416,-12,10.584,24),0,"Gian bảo trì"],
		[Rect2(-2.216,-12,4.432,24),0,"Lối sang gian máy"]]

func _elevation(x,z,yaw,half,holes):
	at(x,0,z,yaw)
	var cursor=-half+.292
	for r in holes:
		var mid=r[0]
		var w=r[1]
		var a=mid-w*.5
		_upright(cursor,a)
		cursor=mid+w*.5
		var entry=r.size()==3
		var top=r[2] if entry else 6.932
		box(mid,(8.439+top)*.5,0,w,8.439-top,.394,paint,BRICK)
		box(mid,top+.114,.02,w+.479,.251,.561,ECRU,BLOCK,.018)
		if entry:
			for s in [-1,1]:
				box(mid+s*w*.5,top*.5,.017,.158,top,.497,SHALE,METAL,.041)
				box(mid+s*(w*.5+.141),.793,.304,.234,1.586,.162,SIGNAL_YELLOW,print_face(20,METAL,9))
			box(mid,.019,.18,w,.039,.899,"928b77",STONE)
			box(mid,top-.073,.116,w,.148,.418,ENAMEL,METAL)
		else:
			base(mid,.788,0,w,1.576,.393,paint,BRICK)
			box(mid,.418,0,w,.836,.433,"948771",BLOCK)
			box(mid,1.558,.02,w+.198,.184,.543,"c9bc9c",BLOCK)
			hit(mid,4.254,0,w,5.409,.172)
			pane(mid,4.256,0,w,5.404)
			for j in 5:box(a+w*j*.25,4.259,0,.119,5.378,.16,SHALE,METAL)
			for j in range(1,5):box(mid,1.554+j*1.077,0,w,.095,.152,SHALE,METAL)
	_upright(cursor,half-.292)
	box(0,8.58,0,2.*half+.628,.309,.624,"c8baa2",BLOCK,.023)
	box(0,7.758,.218,2.*half-.458,.168,.107,"87513c",BRICK)

func _upright(a,b):
	var x=(a+b)*.5
	base(x,4.22,0,b-a,8.44,.409,paint,BRICK)
	box(x,.416,0,b-a,.832,.435,"948771",BLOCK)
	box(x,4.597,.222,.576,7.526,.281,"874231",BRICK)
	box(x,.468,.203,.673,.936,.421,"a1957c",BLOCK)

func build_entry():
	layer="outside"
	# Continuous low lintel under the passenger bridge between the two halls.
	at(0,0,12.)
	box(0,4.988,.368,6.76,1.144,.208,SHALE,METAL,.04)
	box(0,4.988,.489,6.542,.963,.082,ENAMEL,METAL)
	word("BOILER HOUSE",0,4.999,.543,.076,LINEN,0.)
	for s in [-1.,1.]:
		box(s*2.446,5.606,.56,.087,.077,.807,SHALE,METAL)
		box(s*2.446,5.571,.882,.637,.153,.316,SHALE,METAL)
		box(s*2.446,5.477,.848,.551,.074,.274,BULB,CHINA,.015,1.2)
		emitter(s*2.446,4.492,.976,5.88,1.02,3)
	at(22.,0,0.,90.)
	box(0,3.542,.794,4.192,.185,1.76,SHALE,RIB,.016)
	box(0,4.293,.281,3.71,.871,.195,ENAMEL,METAL)
	word("BAY  B",0,4.296,.399,.068,LINEN,0.)
	box(0,3.407,.892,1.23,.121,.184,BULB,GLAZE,0.,1.18)
	emitter(0,2.998,.926,4.47,1.11,3)
	for s in [-1,1]:
		base(s*2.434,.617,1.197,.224,1.234,.224,SIGNAL_YELLOW,METAL,.06)
		box(s*2.434,.861,1.197,.245,.166,.241,SHALE,METAL)

func build_wing():
	layer="outside"
	for side in [-1.,1.]:
		at(22.*side,0,0,side*90.)
		for x in [-11.491,11.491]:
			box(x,4.244,.47,.244,8.482,.237,CASING,METAL,.032)
			for y in [1.11,4.381,8.266]:box(x,y,.322,.297,.151,.396,SHALE,METAL)
			box(x,.116,.534,.349,.235,.497,SHALE,METAL)
	# Weathered north-side intakes, kept clear of the high-level stack duct.
	at(0,0,-12,180.)
	for x in [-12.39,-3.91,4.539,12.946]:
		box(x,1.947,.479,1.975,2.924,.519,SEAM,METAL,.056)
		for j in 2:box(x,1.283+j*1.334,.784,1.732,1.21,.124,CASING,print_face(22,METAL,9))
		box(x,.264,.416,2.146,.528,1.064,"a99c82",BLOCK,.021)


# Shell and catwalks remain in the standard roof batches. Only square
# sections here so the dormant shell can collapse to one distant draw.
func build_roofs():
	layer="roof"
	at(0,0,0)
	# Podium. Open through the centre to the furnace vault.
	box(0,8.841,9.602,44.787,.225,5.172,SEAM,TAR)
	box(0,8.841,-11.12,44.787,.225,2.2,SEAM,TAR)
	box(-18.684,8.841,-1.498,7.424,.225,17.011,SEAM,TAR)
	for z in [-9.,-3.,3.,9.]:
		for x in [-14.84,11.37]:
			if absf(z)>8.:
				Steel.beam(self,Vector3(x,5.2,signf(z)*8.431),Vector3(x,8.965,signf(z)*8.431),.576,.514)
		Steel.beam(self,Vector3(-21.941,8.258,z),Vector3(21.923,8.258,z),.657,.361)
	# The unequal west and east annexes have intentionally different
	# elevations. Fronting the service road, a lighter glazed shed.
	_shed(16.767,-1.5,5.325,8.5,15.167,"b3af92",true)
	_shed(-18.591,-1.5,3.529,8.5,25.258,"855c4b",false)
	at(-22.121,21.,-3.5,-90.)
	box(0,0,.102,5.11,4.602,.455,SHALE,RIB)
	box(0,0,.351,4.584,4.103,.165,"242d30",METAL)
	box(0,-2.344,.412,5.179,.281,.94,"746857",METAL)
	for s in [-1.,1.]:box(2.432*s,0,.361,.304,4.635,.477,"ad7f44",METAL)
	var ox=-1.752
	for s in [-1.,1.]:
		at(ox,0,-1.501+s*8.5,0. if s>0 else 180.)
		_tower_face(13.244,8.823,32.467,true)
		at(ox+s*13.244,0,-1.499,s*90.)
		_tower_face(8.492,25.279 if s<0. else 15.187,32.467,false)
	at(ox,0,-1.5)
	box(0,32.561,0,27.184,.34,17.718,"4c5353",TAR)
	# Raised relief monitor. A pair of ventilator stacks breaks the skyline.
	box(-1.83,34.277,-.666,17.216,3.213,8.69,"7b827e",RIB)
	box(-1.83,35.966,-.666,17.736,.241,9.134,SEAM,TAR,.023)
	for side in [-1,1]:
		for x in [-7.549,-1.828,3.891]:
			frame=Transform3D.IDENTITY.translated_local(Vector3(ox+x,34.349,-2.166+side*4.397)).rotated_local(Vector3.UP,PI if side<0 else 0.)
			box(0,0,0,4.738,1.931,.142,SEAM,METAL)
			for i in [-1,1]:box(1.199*i,0,.122,2.257,1.737,.128,"8e9590",print_face(22,METAL,9))
	at(ox,0,-1.5)
	for z in [-4.267,2.117]:
		box(9.338,32.966,z,3.066,.581,3.092,SHALE,METAL)
		box(9.338,34.886,z,1.942,3.407,1.996,"a8a998",RIB)
		box(9.338,36.469,z,2.118,.179,2.158,SEAM,METAL)
		box(9.338,36.781,z,2.397,.468,2.395,"b2a999",METAL)
	# Setback discharge hood terminates at x=-13 behind the north wall.
	at(-13.,19.8,-10.,180.)
	box(0,0,1.506,3.734,3.829,3.479,"8e9286",RIB)
	for z in [.358,1.753,3.152]:box(0,0,z,3.944,4.045,.178,SHALE,METAL)
	box(0,0,3.252,3.39,3.445,.082,GRIT,print_face(19,METAL,9))
	_furnace_gallery()
	for x in [-17.163,-6.671,4.064,15.769]:
		for z in [-9.,9.]:_hood(x,z)

func _tower_face(half,lo,hi,show_windows):
	var h=hi-lo
	var mid=(hi+lo)*.5
	box(0,mid,0,2.*half,h,.353,"838e8a",RIB)
	box(0,hi-.517,0,2.*half,.91,.575,SEAM,METAL)
	if show_windows:
		box(0,15.056,0,half*2.,.319,.523,"674a3b",METAL)
		box(0,21.79,0,half*2.,1.418,.394,"a7a895",RIB)
	var n=4 if show_windows else 3
	var step=2.*half/n
	for i in n+1:
		var x=-half+i*step
		box(x,mid,.22,.286,h,.284,"525d60",METAL)
		if i==n:continue
		var cx=x+.5*step
		# Recessed rows of wired glass, with independent narrow lites.
		box(cx,28.632,.204,step-.581,3.968,.161,SHALE,METAL)
		box(cx,28.631,.295,step-.962,3.52,.081,"718e91",GLAZE,0.,.191)
		box(cx,28.632,.34,step-.926,.109,.093,SHALE,METAL)
		for j in [-1.,0.,1.]:box(cx+j*(step-.973)*.25,28.631,.345,.097,3.54,.101,SHALE,METAL)
		if show_windows:
			box(cx,10.91,.236,step-1.229,2.661,.192,GRIT,print_face(22,METAL,9))
			box(cx,18.18,.196,step-1.179,4.878,.137,"8d9387",RIB)

func _shed(x,z,hw,hd,top,c,lantern):
	var mid=(8.766+top)*.5
	var h=top-8.766
	for s in [-1.,1.]:
		at(x,0,z+s*hd,0. if s>0. else 180.)
		box(0,mid,0,hw*2.,h,.323,c,RIB)
		for i in [-1,1]:
			box(i*hw,mid,.119,.301,h,.306,SEAM,METAL)
			box(i*hw*.49,top-2.782,.223,hw*.771,3.126,.187,SHALE,print_face(22,METAL,9))
	at(x+signf(x)*hw,0,z,90.*signf(x))
	if lantern:
		box(0,top-.628,0,hd*2.,1.256,.336,c,RIB)
		box(0,9.248,0,hd*2.,.966,.338,c,RIB)
		for i in 4:
			var step=hd*.5
			var cx=-hd+(i+.5)*step
			box(cx,11.823,0,step,4.21,.149,"889d99",GLAZE,0.,.32)
			for j in [-1.,0.,1.]:box(cx+j*step*.25,11.823,0,.087,4.24,.243,SEAM,METAL)
			box(cx,11.823,0,step,.121,.264,SHALE,METAL)
	else:
		box(0,mid,0,hd*2.,h,.357,c,RIB)
		box(0,14.41,0,hd*2.,.447,.482,"ac9875",METAL)
	for i in 5:box(-hd+i*hd*.5,mid,.046,.217,h,.449,SEAM,METAL)
	at(x,0,z)
	box(0,top+.063,0,hw*2.+.481,.236,hd*2.+.48,SHALE,TAR)
	for i in [-1,1]:
		box(.311,top+.411,i*5.815,2.501,.589,1.878,GRIT,print_face(19,METAL,10))
		box(.311,top+.236,i*5.815,2.744,.234,2.062,SEAM,METAL)

func _furnace_gallery():
	at(0,0,0)
	# Two stacked service balconies spanning the pair. Inaccessible apparatus
	# above the ground route is removed with the cutaway, including the ladder.
	# The short upper span leaves a clear ladder bay under the high west shed.
	var lower=7.058
	var high_deck=14.126
	var landing=-13.457
	for y in [lower,high_deck]:
		var west=landing if y==high_deck else -15.017
		var span=11.613-west
		var mid=west+span*.5
		box(mid,y-.113,5.38,span,.226,2.307,SEAM,RIB)
		for z in [6.412,4.252]:box(mid,y-.279,z,span+.157,.288,.249,SHALE,METAL)
		Steel.rail(self,Vector3(west+.062,y,6.451),Vector3(11.54,y,6.451),false)
		Steel.rail(self,Vector3(11.54,y,4.3915),Vector3(11.54,y,6.3655),false)
		if y==lower:Steel.rail(self,Vector3(west+.062,y,4.3915),Vector3(west+.062,y,6.3655),false)
		# Return the inner rails into the four projecting furnace posts.
		var start=west+.062
		for x in [-11.994,-5.426,3.644,10.212]:
			Steel.rail(self,Vector3(start,y,4.306),Vector3(x-.207,y,4.306),false)
			start=x+.207
			Steel.beam(self,Vector3(x,y-.33,6.333),Vector3(x,y-1.593,4.252),.166,.133)
		Steel.rail(self,Vector3(start,y,4.306),Vector3(11.54,y,4.306),false)
	# Ladder brackets bolt to two steel channels rather than the furnace.
	# A short swing gate at the head leaves the landing free of a toe board.
	for side in [-1.,1.]:
		box(landing+.069,(high_deck+lower-.226)*.5,5.38+side*.32,.138,high_deck-lower-.226,.119,SHALE,METAL)
		var corner=4.3915 if side<0. else 6.3655
		Steel.rail(self,Vector3(landing+.062,high_deck,5.38+side*.463),Vector3(landing+.062,high_deck,corner),false)
		box(landing+.062,high_deck+.81,5.38+side*.463,.119,.239,.122,SHALE,METAL)
	Steel.ladder(self,Vector3(landing,lower,5.38),high_deck-lower,-90.)
	for h in [.545,1.018]:box(landing+.062,high_deck+h,5.38,.069,.062,.867,SIGNAL_YELLOW,METAL)
	box(landing+.062,high_deck+.78,5.758,.076,.473,.064,SIGNAL_YELLOW,METAL)
	for x in TOWERS:
		box(x,14.837,-1.244,6.699,19.286,8.889,"5d7170",RIB)
		for s in [-1.,1.]:
			box(x+s*3.284,14.274,3.806,.368,18.55,1.311,SHALE,METAL)
			box(x+s*3.284,14.274,-5.701,.368,18.55,.391,SHALE,METAL)
		for i in 4:
			box(x,8.44+i*4.335,-1.296,7.033,.379,9.118,SHALE,METAL)
		for i in [-1.,0.,1.]:
			box(x+i*1.147,14.751,3.416,.752,19.171,.536,"9c9f8f",METAL)
		box(x,24.724,-1.235,6.901,.742,9.18,GRIT,METAL)
		box(x,23.696,-1.235,7.23,.337,9.44,SHALE,METAL)

func _hood(x,z):
	at(x,0,z)
	lamps_at[0].append(Vector2(x,z))
	box(0,7.097,0,.062,1.862,.062,SEAM,METAL)
	box(0,6.094,0,.836,.222,.613,SHALE,METAL,.048)
	box(0,5.934,0,.733,.166,.529,BULB,GLAZE,.057,1.47)
	emitter(0,5.521,0,7.96,1.22,1)

func illumination(x:float,z:float,level:int)->Color:
	var lit=super.illumination(x,z,level)
	if absf(x)<22. and absf(z)<12.:
		var east=smoothstep(10.,21.89,x)
		lit.r=maxf(lit.r,.277+.326*east+.16*smoothstep(5.682,11.87,absf(z)))
		lit.g=maxf(lit.g,.21+.117*east+.266*smoothstep(7.2,11.6,absf(z)))
		lit.b=maxf(lit.b,.62*smoothstep(7.,11.89,absf(z)))
	return lit


func fit():
	fitted=true
	layer="decor"
	for i in 2:
		at(TOWERS[i],0,-1.244)
		_hopper(i)
	at(-19.093,0,.082,90.)
	_header()
	at(15.342,0,-6.882)
	_panel_bank()
	at(14.798,0,8.536,180.)
	_pump()
	at(0,0,0)

func _hopper(unit):
	tag_item("valley_boiler","Buồng lò Sycamore","utility","boiler-"+str(unit+1),
		"oxide" if unit==0 else "slate",SOURCE+"_hopper")
	var c=BURNISH if unit==0 else "4b6c6c"
	part_name="Chân lò"
	box(0,.179,0,7.84,.358,10.731,"8f8775",BLOCK,.074)
	hit(0,2.621,0,7.84,5.242,10.731)
	for x in [-3.283,3.283]:
		for z in [-4.46,4.46]:
			box(x,.682,z,1.107,.728,1.131,"ada186",BLOCK,.056)
			Steel.beam(self,Vector3(x,.969,z),Vector3(x,5.471,z),.694,.66,SHALE)
			box(x,1.134,z,.895,.224,.902,GRIT,METAL)
			box(x,2.097,z,.757,.754,.722,SIGNAL_YELLOW,print_face(20,METAL,9))
	for z in [-4.466,0.,4.466]:
		Steel.beam(self,Vector3(-3.69,5.212,z),Vector3(3.69,5.212,z),.546,.636,SHALE)
	part_name="Phễu thu"
	box(0,1.091,0,4.453,1.494,7.663,SHALE,METAL,.081)
	for j in 5:
		box(0,2.091+j*.657,0,4.492+.522*j,.668,7.684+.341*j,c,RIB)
	# Lower gallery, contrasting firebrick casings and vented access doors.
	for s in [-1.,1.]:
		var home=frame
		frame=home.rotated_local(Vector3.UP,PI if s<0. else 0.)
		for x in [-1.362,1.362]:
			box(x,1.781,4.061,2.246,2.843,.849,SHALE,METAL,.053)
			box(x,1.844,4.495,1.913,2.406,.178,c,METAL,.062)
			box(x,1.782,4.577,1.541,1.914,.162,GRIT,print_face(19,METAL,9))
			box(x,1.693,4.693,1.15,.36,.116,SHALE,METAL)
			box(x,1.703,4.768,.922,.156,.048,"402b26",GLAZE)
			for t in [-1.,1.]:
				box(x-.806,1.822+t*.729,4.637,.411,.158,.206,"988a70",METAL,.031)
			Steel.valve(self,Vector3(x+.682,1.7,4.932),0.,.515)
		box(0,3.386,4.253,5.138,.438,.897,SHALE,METAL)
		box(0,3.411,4.738,1.731,.657,.142,ENAMEL,METAL,.033)
		word("0"+str(unit+1),0,3.402,4.82,.062,LINEN,0.)
		for x in [-1.858,1.858]:
			box(x,3.978,4.262,1.347,.847,.38,SEAM,print_face(22,METAL,9))
		frame=home
	part_name="Ống đứng"
	for s in [-1.,1.]:
		var x=s*3.527
		for i in [-1.,0.,1.]:
			var z=i*2.271
			Steel.run(self,[Vector3(1.929*s,1.396,z),Vector3(x,1.396,z),
				Vector3(x,4.684,z),Vector3(2.938*s,4.684,z)],.413,CASING)
			Steel.pipe(self,Vector3(x,2.384,z),Vector3(x,2.507,z),.456,SIGNAL_YELLOW,false)
	end_item()

func _header():
	tag_item("valley_header","Giá ống góp","utility","west","return",SOURCE+"_header")
	hit(0,2.134,0,12.639,4.268,2.446)
	part_name="Gối đỡ"
	for x in [-5.39,0.,5.39]:
		box(x,.202,0,.83,.404,2.448,"997f68",BLOCK,.041)
		for s in [-1.,1.]:
			Steel.beam(self,Vector3(x,.321,s*.991),Vector3(x,4.746,s*.991),.263,.284)
		for y in [.417,2.127,3.772]:
			box(x,y,0,.312,.156,2.399,SHALE,METAL)
	part_name="Ống bọc"
	for i in 3:
		var y=[.992,2.625,4.27][i]
		var c=[ENAMEL,"a79b83",CASING][i]
		var d=[.994,.84,.851][i]
		Steel.pipe(self,Vector3(-6.31,y,0),Vector3(6.31,y,0),d,c)
		for x in [-4.213,4.213]:
			Steel.pipe(self,Vector3(x-.103,y,0),Vector3(x+.103,y,0),d+.119,SHALE,false)
		for s in [-1.,1.]:
			Steel.pipe(self,Vector3(s*6.32,y,0),Vector3(s*6.32,y,-2.978),d,c)
	part_name="Van và đồng hồ"
	for x in [-2.476,2.476]:
		Steel.pipe(self,Vector3(x,.996,0),Vector3(x,.996,1.117),.429,SEAM)
		Steel.pipe(self,Vector3(x,1.073,.823),Vector3(x,1.887,.823),.117,CASING)
		Steel.valve(self,Vector3(x,.996,1.326),0.,.675)
		box(x,1.968,.822,.543,.489,.239,SEAM,print_face(18,METAL,9),.031)
	end_item()

func _panel_bank():
	tag_item("boiler_meters","Tủ đo kim","utility","east","row",SOURCE+"_panel_bank")
	hit(0,1.279,0,4.693,2.558,1.257)
	box(0,.092,0,4.725,.184,1.272,GRIT,BLOCK,.03)
	for i in 4:
		var x=(i-1.5)*1.114
		box(x,1.287,0,1.109,2.279,.893,SHALE,METAL)
		box(x,1.293,.488,1.019,2.177,.112,"79918a",METAL)
		box(x,1.786,.559,.906,.692,.081,CASING,print_face(21,METAL,9))
		box(x,.613,.559,.778,.524,.082,SEAM,print_face(22,METAL,9))
		box(x-.247,1.212,.585,.224,.154,.141,SHALE,METAL)
		box(x-.247,1.236,.679,.094,.223,.076,INK,METAL)
		for j in 2:
			box(x+.109+.17*j,1.203,.555,.104,.107,.074,
				"cb9554" if (i+j)%2 else "8ba064",GLAZE,0.,.26 if j==0 else .07)
	box(0,2.481,0,4.614,.148,1.027,SHALE,METAL)
	for i in [-1.,1.]:
		Steel.run(self,[Vector3(i*1.653,2.488,0),Vector3(i*1.653,3.011,0),
			Vector3(i*1.653,3.011,-3.467+i*.32),Vector3(-2.944+i*.142,3.011,-3.467+i*.32),
			Vector3(-2.944+i*.142,3.011,-5.069)],.196,GRIT)
	end_item()

func _pump():
	tag_item("aux_motor","Động cơ phụ","utility","east","painted",SOURCE+"_pump")
	hit(0,1.017,0,4.647,2.034,2.176)
	box(0,.172,0,4.679,.344,2.176,"a99d83",BLOCK,.047)
	box(0,.455,0,4.378,.234,1.694,SHALE,METAL)
	for x in [-1.582,-.362,.993,1.67]:
		box(x,.662,0,.325,.239,1.532,SEAM,METAL)
	Steel.pipe(self,Vector3(-1.98,1.36,0),Vector3(.163,1.36,0),1.294,ENAMEL)
	for j in 6:
		var x=-1.461+.216*j
		Steel.pipe(self,Vector3(x,1.36,0),Vector3(x+.102,1.36,0),1.423,"4e817c",false)
	Steel.pipe(self,Vector3(.116,1.36,0),Vector3(1.817,1.36,0),.416,GRIT)
	Steel.pipe(self,Vector3(.822,1.36,0),Vector3(1.828,1.36,0),1.326,BURNISH)
	Steel.run(self,[Vector3(1.331,1.713,0),Vector3(1.331,3.404,0),Vector3(1.331,3.404,-2.229),
		Vector3(2.16,3.404,-2.229),Vector3(2.16,3.404,-3.419)],.499,CASING)
	box(-.851,2.09,0,.801,.416,.821,SEAM,print_face(22,METAL,9),.041)
	end_item()

func age_lot():
	# One repair desk abandoned beneath the gallery. Coiled cable,
	# a register and a small battery lantern are all that remain in reach.
	layer="story"
	at(-8.679,0,4.697)
	for s in [-1,1]:
		box(.901*s,.412,0,.119,.824,.616,SEAM,METAL)
	box(0,.867,0,2.159,.131,.773,WALNUT,WOOD,.039)
	box(-.322,1.009,.033,.764,.153,.474,"8a5e49",print_face(22,CLOTH,Faces.STACK))
	box(.705,1.044,0,.236,.223,.227,SHALE,METAL)
	box(.705,1.264,0,.161,.241,.173,"e9b562",GLAZE,0.,.126)
	box(.705,1.409,0,.241,.092,.232,SHALE,METAL)
	for i in 4:box(-1.724+i*.133,.367,-.01,.097,.713,.688,"414545",RIB)
	hit(0,.452,0,2.17,.904,.812)
	storm_shapes.append(solid.get_child(-1))
	layer="wear"
	at(-22.,0,-7.588,-90.)
	for i in 4:box(0,2.14+.774*i,.249,5.211,.239,.168,WALNUT,WOOD,.016)
	layer="greenery"
	at(22.,0,-9.267,90.)
	for j in 8:
		var h=.436+.158*sin(j*2.317)
		box(j*.401-1.285,h*.5,.321,.394,h,.344,"63773b" if j%3 else "787644",CLOTH)

extends "homestead.gd"
## Machine shop and stores, 1957 with a later truck bay. North light over
## the lathes, west receiving passage and an uninterrupted six-metre apron.
const SOURCE="../../world/station_workshop.gd::"
const Steel=preload("station_steel.gd")
const FRAME="314444"
const SAGE="577d74"
const OCHRE="de9e35"
const OXIDE="a34131"
const CLAD="566369"
const PLASTER="d9cead"
const EAVE=6.54

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Phòng nhận việc",-9.,6.21],["Kho phụ tùng",-8.,-4.4],["Cửa nhập máy",4.,6.2],
		["Máy tiện",-1.822,1.51],["Quấn động cơ",8.,2.84],["Bàn nguội",.72,-4.5],["Máy nén",10.,-4.28]]
	yaw_stops=[64.,39.,0.,0.,-64.,38.,-44.]
	shots=[["Xưởng cơ khí",20,9.3,26,0,3.,0],["Mái lấy sáng",-25,14,-24,0,4.,0],
		["Phiếu sửa",-8.1,1.52,5.3,-11.8,1.18,4.83],["Kho bi",-7.74,1.62,-6.24,-12.4,1.5,-3.2],
		["Nhập máy",4.62,1.64,8.96,1.21,2.7,-2.21],["Máy tiện",1.34,1.48,1.32,-2.35,1.1,-1.24],
		["Động cơ",7.46,1.79,3.31,10.4,1.13,.71],["Bàn nguội",.38,1.61,-4.82,-2.,1.04,-7.68],
		["Dàn mái",11.41,2.16,5.21,-8.,5.34,-8.22]]

static func walk_routes()->Array:
	return [
		[Vector2(-9,10.85),Vector2(-9,5.55),Vector2(-9,1.2),Vector2(-9,-1.5),Vector2(-8,-4.5),Vector2(-8,-10.68)],
		[Vector2(-11.34,5.55),Vector2(-5,5.55),Vector2(4,5.55),Vector2(4,10.71)],
		[Vector2(-11,-4.5),Vector2(-5,-4.5),Vector2(4,-4.5),Vector2(7.577,-4.5),Vector2(7.577,5.55),Vector2(4,5.55)],
		[Vector2(4,10.71),Vector2(4,1.51),Vector2(-1.822,1.51),Vector2(4,1.51),Vector2(4,-4.5)],
		[Vector2(7.577,-4.5),Vector2(11.79,-4.5),Vector2(11.79,-1.8),Vector2(7.577,-1.8)],
		[Vector2(7.577,3.3),Vector2(11.334,3.3),Vector2(11.334,5.55),Vector2(7.577,5.55)]]

func under_roof(f:Vector3)->bool:
	var margin=.45 if cover.inside else 0.
	cover.inside=Rect2(-14.,-9.,28.,18.).grow(margin).has_point(Vector2(f.x,f.z)) or Rect2(-11.,9.,4.,1.46).grow(margin).has_point(Vector2(f.x,f.z))
	return cover.inside

func build_plan():
	joint_span=30
	joint_origin=Vector3(15,1,15)
	layer="walls"
	at(0,0,0)
	box(0,-.108,0,28.24,.24,18.24,"979283",BLOCK)
	# A worn ochre guide line runs from the roll-up straight to the hoist.
	for s in [-1.,1.]:
		box(4.+s*2.745,.019,2.646,.103,.012,12.27,OCHRE,ROAD)
		box(4.+s*2.222,.02,-3.435,1.106,.013,.109,OCHRE,ROAD)
	box(-9.53,.017,5.106,8.703,.01,7.311,"b78162",TILE)
	# All openings use their actual lower and upper edges. The clerestory and
	# walls beside the hoist stay solid at ground level.
	_front(0,9,0.,14.,[[-12.,2.25,1.26,4.76],[-9.,1.94,0.,2.68],[-5.71,2.84,1.26,4.76],
		[-1.95,2.74,1.26,4.76],[4.,6.04,0.,5.186],[10.63,4.346,1.26,4.76]])
	_front(0,-9,180.,14.,[[-10.5,4.35,2.29,5.02],[-4.5,4.35,2.29,5.02],[1.5,4.35,2.29,5.02],
		[8.,2.28,0.,2.72],[11.56,2.56,2.29,5.02]])
	for s in [-1.,1.]:
		_front(14.*s,0,s*90.,9.,[[-6.,4.28,1.34,4.89],[0.,4.28,1.34,4.89],[6.,4.28,1.34,4.89]])
		for t in [-1.,1.]:
			at(14.*s,0,9.*t)
			base(0,3.221,0,.474,6.442,.474,"8d4834",BRICK)
			box(0,.312,0,.555,.624,.555,"98917e",BLOCK,.039)
	_dividers()
	rooms=[[Rect2(-14,1.2,9,7.8),0,"Phòng nhận việc"],[Rect2(-14,-9,9,10.2),0,"Kho phụ tùng"],
		[Rect2(-5,-9,6.25,18),0,"Gia công"],[Rect2(7,-9,7,18),0,"Sửa động cơ"],
		[Rect2(1.25,-9,5.75,18),0,"Sàn nhận máy"]]

func _front(x,z,angle,half,holes):
	at(x,0,z,angle)
	var start=-half+.226
	for hole in holes:
		var mid=hole[0]
		var w=hole[1]
		var sill=hole[2]
		var head=hole[3]
		var left=mid-w*.5
		var end=mid+w*.5
		_pier(start,left)
		start=end
		box(mid,(6.344+head)*.5,0,w,6.344-head,.329,paint,BRICK)
		box(mid,head+.131,.008,w+.486,.251,.44,PLASTER,BLOCK,.014)
		if sill>0.:
			base(mid,sill*.5,0,w,sill,.33,paint,BRICK)
			box(mid,.284,0,w,.568,.371,"9b9180",BLOCK)
			box(mid,sill,.018,w+.274,.156,.516,PLASTER,BLOCK,.014)
			pane(mid,(sill+head)*.5,0,w,head-sill)
			hit(mid,(sill+head)*.5,0,w,head-sill,.17)
			var panes=ceili(w/1.11)
			for i in panes+1:
				box(left+i*w/panes,(sill+head)*.5,0,.111 if i==0 or i==panes else .067,head-sill,.17,FRAME,METAL)
			for i in 3:
				box(mid,head-i*(head-sill)/3.,0,w,.072,.139,FRAME,METAL)
		else:
			for s in [-1,1]:
				box(mid+s*(w*.5+.061),head*.5,.027,.206,head,.469,FRAME,METAL,.029)
				box(mid+s*(w*.5+.061),.609,.291,.218,.887,.094,OCHRE,print_face(20,METAL,9))
			box(mid,head-.026,.05,w+.316,.156,.466,FRAME,METAL)
			box(mid,-.004,.319,w,.06,.989,"827f70",STONE,.012)
	_pier(start,half-.226)
	box(0,6.436,0,2.*half+.464,.211,.505,"c5b99d",BLOCK,.018)
	box(0,5.904,.185,2.*half-.441,.136,.084,"d9c19d",BLOCK)

func _pier(a,b):
	if b-a<.01:return
	base((a+b)*.5,3.172,0,b-a,6.344,.34,paint,BRICK)
	box((a+b)*.5,.284,0,b-a,.568,.372,"9b9180",BLOCK)
	if b-a>.728:
		box((a+b)*.5,3.401,.212,.437,5.702,.139,"914533",BRICK)
		box((a+b)*.5,.314,.235,.506,.628,.162,"918875",BLOCK,.021)

func _dividers():
	# Tall inner steel sash separates the parts hatch from the machine bay.
	at(-5,0,0,-90.)
	for span in [[-8.85,-5.63],[-3.37,4.55],[6.55,8.85]]:
		var w=span[1]-span[0]
		var x=(span[1]+span[0])*.5
		base(x,.67,0,w,1.34,.224,SAGE,METAL)
		box(x,1.34,0,w,.108,.301,FRAME,METAL)
		pane(x,2.003,0,w,1.24)
		hit(x,1.961,0,w,1.233,.166)
		var n=ceili(w/1.4)
		for i in n+1:box(span[0]+i*w/n,2.,0,.104,1.294,.147,FRAME,METAL)
	box(0,2.756,0,17.835,.275,.283,FRAME,METAL)
	box(0,3.126,0,17.789,.466,.171,PLASTER,RIB)
	at(-9,0,1.2)
	for span in [[-4.86,-1.09],[1.09,3.966]]:
		base((span[0]+span[1])*.5,1.629,0,span[1]-span[0],3.258,.22,PLASTER,BLOCK)
	for s in [-1.,1.]:box(1.094*s,1.329,0,.123,2.658,.289,FRAME,METAL)
	box(0,2.9,0,2.229,.733,.228,SAGE,RIB)
	word("STOCK",0,2.899,.13,.061,LINEN,0.)

func build_roofs():
	layer="roof"
	at(0,0,0)
	# Three north-facing sawteeth. Rise 2.03 m in a six-metre run.
	# Lights share the roof layer so removal leaves no floating glass.
	for bay in 3:
		var start=-9.+6.*bay
		for step in 8:
			var rise=(7-step)*.253
			var z=start+.375+.75*step
			box(0,EAVE+.139+rise,z,28.803,.278,.75,CLAD,RIB)
			if step<7:
				for s in [-1.,1.]:
					box(14.*s,EAVE+rise*.5,z,.263,rise,.75,"927c67",RIB)
		box(0,EAVE+1.021,start,28.84,.121,.235,"414d55",METAL)
		box(0,EAVE+.912,start-.058,27.92,1.786,.101,"8da7a7",GLAZE,0.,.16)
		for i in 15:box(-14.+2.*i,EAVE+.899,start-.066,.105,1.83,.205,FRAME,METAL)
		box(0,EAVE+1.977,start-.063,28.87,.189,.299,"374c50",METAL)
		box(0,EAVE+.079,start-.091,28.668,.157,.299,FRAME,METAL)
		Steel.beam(self,Vector3(-14.,6.29,start),Vector3(14.,6.29,start),.427,.323)
		for x in [-10.,-5.,0.,5.,10.]:
			Steel.beam(self,Vector3(x,6.33,start),Vector3(x,8.346,start+.21),.19,.146)
			Steel.beam(self,Vector3(x,8.246,start+.21),Vector3(x,6.531,start+5.66),.184,.157)
	for s in [-1.,1.]:
		box(s*14.159,6.414,0,.322,.236,18.583,"425658",METAL)
		for z in [-3.,3.]:
			box(s*14.217,6.605,z,.314,.155,.506,"827771",METAL)
	# Lower enclosure over receiving and stores.
	box(-9.501,3.393,0,9.247,.206,17.856,"65716a",RIB)
	for x in [-10.,-6.74]:
		for z in [-5.58,3.31]:_strip(x,z,3.31)
	for x in [-1.8,10.1]:
		for z in [-3.,3.]:_strip(x,z,6.099)
	# A parked overhead trolley at the north end. Clear headroom over
	# the full length of the receiving lane.
	at(4.,0,0)
	for s in [-1,1]:
		Steel.beam(self,Vector3(s*3.36,5.844,-8.86),Vector3(s*3.36,5.844,8.86),.528,.326)
	Steel.beam(self,Vector3(-3.612,5.328,-5.609),Vector3(3.612,5.328,-5.609),.578,.39,OCHRE)
	for s in [-1.,1.]:
		box(s*3.358,5.556,-5.609,.574,.47,.923,FRAME,METAL)
	box(-1.376,5.032,-5.609,.943,.348,.706,OXIDE,METAL)
	for x in [-1.561,-1.191]:box(x,4.217,-5.609,.039,1.43,.04,INK,METAL)
	box(-1.376,3.436,-5.609,.541,.388,.269,OCHRE,print_face(20,METAL,9))
	box(-1.376,3.137,-5.609,.071,.238,.074,FRAME,METAL)
	box(-1.292,3.022,-5.609,.224,.076,.074,FRAME,METAL)
	box(-1.18,3.06,-5.609,.068,.147,.074,FRAME,METAL)

func _strip(x,z,top):
	at(x,0,z)
	lamps_at[0].append(Vector2(x,z))
	var y=top-.578
	tag_item("motor_strip","Đèn đôi xưởng máy","light",str(x,"/",z),"wide",SOURCE+"_strip")
	for s in [-1.,1.]:
		box(.727*s,top-.268,0,.043,.551,.043,FRAME,METAL)
		box(0,y-.131,.136*s,1.97,.091,.107,BULB,GLAZE,.011,1.39)
	box(0,y,0,2.163,.175,.475,"627771",METAL,.033)
	emitter(0,y-.328,0,5.624,1.063,1)
	end_item()

func illumination(x:float,z:float,level:int)->Color:
	var lit=super.illumination(x,z,level)
	if x>=-5. and x<=14. and absf(z)<depth:
		var lightwell=.5+.5*cos((z+1.48)*PI/3.)
		lit.r=maxf(lit.r,.36+.164*lightwell+.26*exp(-.397*pow(maxf(absf(x-4.)-2.,0),2.)-.082*pow(z-9.,2.)))
		lit.g=maxf(lit.g,.26+.357*lightwell)
		lit.b=maxf(lit.b,.45*smoothstep(5.45,8.96,z)*(1.-smoothstep(2.92,4.35,absf(x-4.))))
	return lit

func build_entry():
	layer="outside"
	at(-9,0,9)
	box(0,3.74,.268,3.61,.874,.162,FRAME,METAL,.038)
	word("REPAIR",0,3.742,.36,.074,PLASTER,0.)
	# Hinged steel canopy over the time clock entrance.
	for s in [-1.,1.]:
		Steel.beam(self,Vector3(1.551*s,3.702,.207),Vector3(1.551*s,2.914,1.226),.076,.067)
	box(0,2.963,.729,4.155,.156,1.521,SAGE,RIB,.014)
	box(0,2.921,1.482,4.192,.244,.167,FRAME,METAL)
	box(0,2.854,.67,1.032,.087,.194,BULB,GLAZE,0.,1.23)
	emitter(0,2.62,.71,3.92,.97,3)
	at(4,0,9)
	box(0,5.265,-.016,6.321,.362,.582,FRAME,METAL,.03)
	box(0,4.857,.093,6.018,.463,.159,"82918a",RIB)
	box(0,4.609,.122,6.164,.088,.198,OCHRE,METAL)
	box(0,5.903,.297,7.866,1.164,.158,FRAME,METAL,.045)
	box(0,5.923,.401,7.581,.98,.083,"335b59",METAL)
	word("MACHINE SHOP",0,5.94,.464,.089,LINEN,0.)
	for s in [-1.,1.]:
		base(s*3.572,.589,.891,.249,1.178,.255,OCHRE,METAL,.063)
		box(s*3.572,.88,.891,.268,.18,.27,INK,METAL)
		box(s*2.63,6.539,.524,.073,.096,.829,FRAME,METAL)
		box(s*2.63,6.51,.906,.706,.165,.216,"344043",METAL)
		box(s*2.63,6.389,.906,.595,.083,.173,BULB,CHINA,0.,1.21)
		emitter(s*2.63,5.207,.991,5.968,.922,3)
	at(-8.,0,-9.,180.)
	box(0,3.039,.337,3.33,.119,1.348,FRAME,RIB)
	box(0,2.881,.627,.928,.236,.128,BULB,CHINA,0.,1.15)
	emitter(0,2.487,.743,3.419,.83,3)
	box(0,3.531,.206,2.411,.866,.135,SAGE,METAL)
	word("STORES",0,3.536,.286,.051,LINEN,0.)

func build_wing():
	layer="outside"
	for s in [-1.,1.]:
		at(s*14.,0,0,s*90.)
		for x in [-8.585,8.585]:
			box(x,3.18,.336,.165,6.345,.171,"828778",METAL,.022)
			for y in [.53,3.066,5.623]:box(x,y,.258,.232,.133,.362,FRAME,METAL)
			box(x,.132,.478,.187,.216,.405,"7e8078",METAL)
			box(x,.17,.689,.142,.105,.038,INK,METAL)
		for i in 2:
			var x=(i*2.-1.)*3.
			box(x,5.562,.217,1.306,.873,.167,FRAME,METAL,.056)
			box(x,5.562,.313,1.186,.764,.122,CLAD,print_face(22,METAL,9))
	# Wall-mounted service box under the rear lintel.
	at(5.98,0,-9.,180.)
	box(0,1.229,.379,1.498,1.49,.44,"667775",METAL,.042)
	for s in [-1.,1.]:
		box(s*.362,1.234,.622,.682,1.324,.072,"899287",print_face(22,METAL,9))
		box(s*.276,.239,.389,.127,.517,.127,FRAME,METAL)
	box(0,2.516,.214,.112,1.192,.134,"758280",METAL)
	box(3.78,3.056,.211,7.635,.106,.103,"758280",METAL)

func age_lot():
	layer="wear"
	at(-12.,0,9.206)
	for i in 3:box(0,1.536+i*.624,0,2.641,.245,.113,WALNUT,WOOD,.011)
	layer="story"
	at(-5.148,0,2.26,-90.)
	# The hand-lettered notice and a blanket remain after the shift ends.
	box(0,1.615,0,1.737,1.059,.183,"734537",WOOD)
	box(0,1.687,.096,1.59,.756,.072,"b7a17b",CLOTH)
	word("RELIEF",0,1.861,.143,.038,INK,0.)
	for j in 4:box(0,1.648-.091*j,.137,1.118-.112*j,.037,.02,FRAME,CLOTH)
	at(-6.332,0,2.38)
	box(0,.13,0,1.436,.242,.809,"7a675c",CLOTH,.066)
	box(.391,.311,0,.503,.141,.668,"af9f7f",CLOTH,.043)
	box(-.337,.271,.021,.719,.068,.852,"5f7357",CLOTH,.026)
	layer="greenery"
	at(14.244,0,-5.,90.)
	for j in 9:
		var h=.277+.145*cos(j*2.259)
		box(-1.308+j*.32,h*.5,.062,.317,h,.271,"687b42" if j%2 else "586632",CLOTH)

func fit():
	fitted=true
	layer="decor"
	at(-13.024,0,4.683,90.)
	_intake()
	at(-6.722,0,8.158,180.)
	_locker()
	for row in [[-13.128,-1.329,90.],[-13.128,-6.707,90.],[-5.813,-1.396,-90.],[-5.813,-6.798,-90.]]:
		at(row[0],0,row[1],row[2])
		_shelves(int(row[0]<-10.)+2*int(row[1]<-5.))
	at(-10.979,0,-1.651)
	_drum_skid("stores")
	at(-1.947,0,-1.314)
	_lathe()
	at(-2.411,0,-7.912)
	_workbench()
	at(-3.731,0,2.95,90.)
	_cart("vernier")
	at(10.469,0,.608)
	_motor()
	at(10.297,0,-7.124)
	_compressor()
	at(4.444,0,-7.421)
	_drum_skid("inbound")
	at(9.268,0,7.641,180.)
	_cart("electrical")
	at(12.826,0,6.88,-90.)
	_spool_board()
	at(0,0,0)

func _intake():
	tag_item("dispatch_ledger","Quầy nhận phiếu máy","utility","intake","ledger",SOURCE+"_intake")
	hit(0,.535,0,3.627,1.071,1.181)
	box(0,.512,0,3.441,.969,1.031,FRAME,METAL,.028)
	box(0,.978,0,3.62,.141,1.176,HONEY,WOOD,.031)
	for j in 3:
		var x=1.114*(j-1)
		for i in 3:drawer(x,.219+.269*i,.524,1.079,.244,SAGE,METAL)
	# Bronze pigeonholes and yellow job cards. The tea stain matches an
	# enamel cup left on the short end of the counter.
	box(0,1.606,-.432,3.516,1.117,.209,"6c452e",WOOD)
	for j in 4:
		var x=-1.412+.701*j
		box(x,1.715,-.314,.641,.673,.082,"342f2c",METAL)
		for i in 2:
			box(x,1.378+.328*i,-.222,.646,.058,.31,OAK,WOOD)
			box(x+.049*sin(j*5.+i),1.465+.328*i,-.187,.493,.118,.275,
				"e4ce93" if (i+j)%3 else "cc8563",ink(41,CLOTH))
	box(1.366,1.719,-.277,.622,.717,.138,CLAD,print_face(18,METAL,9))
	box(.351,1.104,.212,.774,.113,.533,"97694c",CLOTH)
	box(.364,1.169,.212,.698,.023,.491,"dfd6b9",ink(41,CLOTH))
	box(.663,1.195,.185,.031,.03,.39,OXIDE,WOOD)
	cup(1.319,1.049,.272,.172,.189,"507773")
	var home=frame
	frame=home.translated_local(Vector3(-1.221,1.049,.201))
	land_set(.461,"755648","49362e")
	frame=home
	end_item()

func _locker():
	tag_item("works_lockers","Tủ đồ bảo hộ","utility","fitters","three",SOURCE+"_locker")
	hit(0,1.014,0,2.051,2.028,.807)
	for i in 3:
		var x=.674*(i-1)
		box(x,1.024,0,.668,1.966,.709,FRAME,METAL,.031)
		box(x,1.044,.373,.626,1.841,.072,SAGE,METAL)
		box(x,1.651,.418,.394,.272,.027,SAGE,print_face(22,METAL,9))
		word("0"+str(i+4),x,1.281,.421,.021,LINEN,0.)
		box(x-.198,1.009,.436,.082,.226,.114,INK,METAL,.011)
		box(x-.2,1.021,.494,.048,.159,.058,SILVER,METAL)
		box(x,.063,0,.599,.126,.623,INK,METAL)
	box(0,2.048,0,2.085,.093,.838,CLAD,METAL,.029)
	end_item()

func _shelves(slot:int):
	tag_item("motor_stores","Giá phụ tùng máy","utility","rack-"+str(slot),["coils","cartons","hubs","filters"][slot],SOURCE+"_shelves")
	hit(0,1.395,0,3.373,2.79,1.173)
	for s in [-1,1]:
		for t in [-1,1]:
			box(1.614*s,1.419,t*.516,.106,2.838,.106,FRAME,METAL)
			box(1.614*s,.064,t*.516,.166,.128,.154,SAGE,METAL)
	for level in 4:
		var y=.211+.796*level
		box(0,y-.071,0,3.293,.142,1.071,SAGE,METAL)
		box(0,y-.064,.541,3.325,.115,.075,OCHRE,METAL)
		for j in 3:
			var x=(j-1)*.997
			var mode=(slot+level+j/2)%4
			if level==3 and (j+slot)%2:continue
			box(x,y-.065,.587,.392,.097,.019,PAPERWHITE,ink(41,CLOTH))
			if mode==0:
				sculpt(Form.SPINDLE,x,y+.217,0,.649,.435,.649,"b3733e",METAL)
			elif mode==1:
				box(x,y+.231,-.041,.879,.462,.763,"bc8850",print_face(22,CLOTH,Faces.STACK))
			elif mode==2:
				Steel.pipe(self,Vector3(x,y+.304,-.292),Vector3(x,y+.304,.277),.608,CLAD,false)
				Steel.pipe(self,Vector3(x,y+.304,.262),Vector3(x,y+.304,.386),.339,STEEL_TONE,false)
			else:
				box(x,y+.2755,0,.856,.551,.696,"82795c",print_face(22,METAL,9))
	end_item()

const STEEL_TONE="879692"
func _drum_skid(slot):
	tag_item("station_drum_skid","Phuy dầu trên pallet","utility",slot,"sealed",SOURCE+"_drum_skid")
	hit(0,.686,0,1.966,1.372,1.392)
	for j in [-1,0,1]:box(j*.813,.077,0,.166,.154,1.403,WALNUT,WOOD)
	for j in [-2,-1,0,1,2]:box(0,.197,.282*j,1.965,.086,.242,HONEY,WOOD)
	for j in [-1,1]:
		var x=.493*j
		var c=OXIDE if (j==-1)==(slot=="stores") else SAGE
		sculpt(Form.ROLL,x,.771,0,.823,1.062,.823,c,METAL)
		for dy in [.282,.583,1.013,1.271]:
			sculpt(Form.ROLL,x,dy,0,.85,.047,.85,"573f34" if c==OXIDE else FRAME,METAL)
		sculpt(Form.ROLL,x+.239,1.319,0,.134,.039,.134,STEEL_TONE,METAL)
		box(x,.818,.409,.33,.238,.026,PAPERWHITE,ink(41,CLOTH))
	end_item()

func _lathe():
	tag_item("works_lathe","Máy tiện băng dài","utility","bed","seafoam",SOURCE+"_lathe")
	hit(0,.831,0,4.396,1.66,1.534)
	part_name="Bệ máy"
	for s in [-1,1]:
		box(s*1.534,.094,0,1.107,.188,1.487,FRAME,METAL,.03)
		box(s*1.534,.533,0,.964,.756,1.325,SAGE,METAL,.053)
		box(s*1.534,.538,.658,.721,.555,.096,CLAD,print_face(22,METAL,9))
	box(0,.924,0,4.347,.208,1.429,"426561",METAL,.039)
	box(0,1.063,0,4.283,.111,1.348,FRAME,METAL)
	for s in [-1,1]:box(0,1.161,s*.383,4.219,.087,.142,STEEL_TONE,METAL)
	part_name="Ụ quay"
	box(-1.621,1.531,0,1.074,.85,1.352,SAGE,METAL,.089)
	box(-1.653,1.577,.681,.733,.54,.062,STEEL_TONE,print_face(21,METAL,9))
	box(-1.628,2.015,0,.874,.131,1.04,"3c5f57",METAL,.042)
	Steel.pipe(self,Vector3(-1.105,1.603,0),Vector3(-.766,1.603,0),.745,STEEL_TONE)
	Steel.pipe(self,Vector3(-.804,1.603,0),Vector3(1.386,1.603,0),.283,"af8043",false)
	box(1.548,1.425,0,.666,.476,1.032,SAGE,METAL,.052)
	Steel.pipe(self,Vector3(1.129,1.606,0),Vector3(1.917,1.606,0),.352,FRAME)
	box(1.997,1.612,0,.226,.063,.1,SILVER,METAL)
	part_name="Bàn dao"
	box(.281,1.246,.199,.883,.214,1.147,CLAD,METAL,.036)
	box(.253,1.42,.413,.476,.169,.429,"424e4c",METAL,.033)
	box(.273,1.559,.389,.288,.119,.304,"8d6243",METAL)
	box(.272,1.646,.389,.102,.13,.103,STEEL_TONE,METAL)
	Steel.valve(self,Vector3(.268,1.243,.927),0.,.393)
	Steel.pipe(self,Vector3(-1.204,.872,.785),Vector3(1.333,.872,.785),.084,STEEL_TONE,false)
	for x in [-1.201,1.339]:box(x,.889,.745,.154,.159,.197,FRAME,METAL)
	end_item()

func _workbench():
	tag_item("winder_bench","Bàn nguội có ê tô","utility","north","vise",SOURCE+"_workbench")
	hit(0,1.053,0,4.464,2.106,1.584)
	for s in [-1.,1.]:
		for t in [-1.,1.]:box(s*2.024,.432,t*.468,.164,.864,.157,FRAME,METAL)
		box(s*2.024,.383,0,.108,.172,1.052,CLAD,METAL)
	box(0,.905,0,4.464,.156,1.319,HONEY,WOOD,.033)
	box(0,.811,.615,4.356,.119,.11,WALNUT,WOOD)
	box(0,.284,0,3.954,.077,.968,SAGE,METAL)
	for i in [-1,1]:
		box(i*1.056,1.648,-.557,2.109,1.342,.127,WALNUT,371*32+WOOD)
		box(i*1.056,2.311,-.497,2.11,.112,.274,FRAME,METAL)
	# Compact vise, toolbox and an enamel oil can against the pegboard.
	box(-1.433,1.054,.333,.641,.142,.63,OXIDE,METAL,.031)
	box(-1.433,1.21,.361,.272,.197,.856,OXIDE,METAL,.033)
	for z in [.222,.674]:
		box(-1.433,1.356,z,.418,.217,.172,"943b29",METAL,.034)
		box(-1.433,1.454,z,.507,.086,.183,STEEL_TONE,METAL)
	box(-1.433,1.203,.811,.063,.398,.06,SILVER,METAL)
	box(.693,1.169,.036,.786,.372,.438,OXIDE,print_face(51,METAL,Faces.TILL))
	sculpt(Form.HANDLE,.693,1.406,.046,.288,.126,.1,FRAME,METAL)
	sculpt(Form.ROLL,1.763,1.14,.242,.271,.316,.271,OCHRE,METAL)
	sculpt(Form.ROD,1.763,1.379,.242,.078,.166,.078,STEEL_TONE,METAL)
	end_item()

func _cart(slot):
	var c=OXIDE if slot=="vernier" else SAGE
	tag_item("works_cart","Xe dụng cụ","utility",slot,"rolling",SOURCE+"_cart")
	hit(0,.521,0,1.565,1.042,.782)
	for x in [-.503,.503]:
		for z in [-.289,.289]:
			Steel.pipe(self,Vector3(x,.118,z-.067),Vector3(x,.118,z+.067),.239,INK,false)
	box(0,.605,0,1.285,.805,.741,FRAME,METAL,.029)
	for i in 4:drawer(0,.313+.183*i,.365,1.221,.166,c,METAL)
	box(0,1.026,0,1.396,.091,.788,c,METAL,.029)
	for s in [-1,1]:box(.727,.902,s*.266,.224,.063,.071,STEEL_TONE,METAL)
	box(.819,.901,0,.078,.079,.614,SILVER,METAL)
	box(-.386,1.112,0,.472,.089,.528,"875d40",print_face(22,CLOTH,Faces.STACK))
	var home=frame
	frame=home.translated_local(Vector3(.243,1.094,.072)).rotated_local(Vector3.RIGHT,PI*.5)
	sculpt(Form.WRENCH,0,0,0,.136,.453,.047,STEEL_TONE,METAL)
	frame=home
	end_item()

func _motor():
	tag_item("works_rewind","Động cơ tháo rôto","utility","east","copper",SOURCE+"_motor")
	hit(0,.958,0,4.086,1.916,2.029)
	box(0,.079,0,4.047,.158,1.963,"877965",BLOCK)
	for x in [-1.579,-.049,.55,1.687]:
		box(x,.395,0,.317,.51,1.634,SAGE,METAL)
		box(x,.207,0,.462,.133,1.762,FRAME,METAL)
		box(x,.632,0,.404,.179,1.72,FRAME,METAL)
	part_name="Stato"
	Steel.pipe(self,Vector3(-1.803,1.359,0),Vector3(.079,1.359,0),1.453,SAGE,false)
	for j in 8:
		var x=-1.643+.202*j
		Steel.pipe(self,Vector3(x-.036,1.359,0),Vector3(x+.036,1.359,0),1.578,"406561",false)
	Steel.pipe(self,Vector3(.052,1.359,0),Vector3(.191,1.359,0),1.48,FRAME,false)
	Steel.pipe(self,Vector3(.172,1.359,0),Vector3(.203,1.359,0),1.031,"a96944",false)
	Steel.pipe(self,Vector3(.195,1.359,0),Vector3(.22,1.359,0),.746,INK,false)
	box(-1.038,2.162,0,.703,.329,.728,CLAD,print_face(22,METAL,9),.049)
	sculpt(Form.HANDLE,-.413,2.215,0,.37,.219,.159,STEEL_TONE,METAL)
	part_name="Cuộn rôto"
	Steel.pipe(self,Vector3(.392,1.203,0),Vector3(2.009,1.203,0),.196,SILVER,false)
	Steel.pipe(self,Vector3(.564,1.203,0),Vector3(1.722,1.203,0),.759,"ae6532")
	for i in 5:
		var x=.785+i*.176
		Steel.pipe(self,Vector3(x,1.203,0),Vector3(x+.087,1.203,0),.817,"c88845",false)
	for x in [.541,1.698]:
		box(x,.738,0,.358,.143,1.076,HONEY,WOOD)
		for s in [-1.,1.]:box(x,.852,s*.397,.305,.169,.181,WALNUT,WOOD)
	end_item()

func _compressor():
	tag_item("shop_air","Bình khí xưởng","utility","compressor","horizontal",SOURCE+"_compressor")
	hit(0,1.115,0,4.165,2.23,1.653)
	for s in [-1.,1.]:
		box(s*1.211,.257,0,.219,.514,1.32,FRAME,METAL)
		box(s*1.211,.051,0,.364,.102,1.529,CLAD,METAL)
	Steel.pipe(self,Vector3(-1.798,1.044,0),Vector3(1.798,1.044,0),1.376,"856752",false)
	for s in [-1.,1.]:
		Steel.pipe(self,Vector3(s*1.65,1.044,0),Vector3(s*1.743,1.044,0),1.46,"684836",false)
		Steel.pipe(self,Vector3(s*1.79,1.044,0),Vector3(s*1.984,1.044,0),1.023,"986c46",false)
	box(.472,1.728,0,2.241,.166,.951,CLAD,METAL)
	box(.97,2.1,0,.983,.644,.806,SAGE,print_face(22,METAL,9),.083)
	box(-.165,2.138,0,.828,.684,.733,FRAME,print_face(19,METAL,9),.039)
	Steel.run(self,[Vector3(-.52,2.151,0),Vector3(-1.24,2.151,0),Vector3(-1.24,1.677,0)],.188,STEEL_TONE)
	box(-1.048,1.19,.729,.523,.474,.173,FRAME,print_face(18,METAL,9))
	Steel.valve(self,Vector3(.718,1.2,.876),0.,.413)
	end_item()

func _spool_board():
	tag_item("cable_reels","Cuộn dây treo","utility","copper","rack",SOURCE+"_spool_board")
	hit(0,1.152,0,2.746,2.304,1.236)
	for x in [-1.196,1.196]:
		box(x,1.12,0,.119,2.24,.152,FRAME,METAL)
		box(x,.076,0,.362,.152,1.103,CLAD,METAL)
	var home=frame
	for i in 2:
		var y=.651+i*1.071
		Steel.pipe(self,Vector3(-1.349,y,0),Vector3(1.349,y,0),.116,SILVER,false)
		for j in [-1,0,1]:
			frame=home.translated_local(Vector3(.738*j,y,0)).rotated_local(Vector3.FORWARD,PI*.5)
			sculpt(Form.SPINDLE,0,0,0,.747,.571,.747,HONEY,WOOD)
			sculpt(Form.ROLL,0,0,0,.611,.428,.611,["923d29","455a54","bc7838"][j+1],METAL)
			frame=home
	end_item()

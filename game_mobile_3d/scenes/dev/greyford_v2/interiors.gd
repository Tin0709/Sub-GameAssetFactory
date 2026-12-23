extends "res://scenes/dev/greyford_v2/fixtures.gd"
var half_w:float
var half_d:float
var eaves:float
var paint:String
var accent:String
var kind:String
var variant:int
var domestic:bool
var hall:bool


func household() -> void:
	var w:=half_w
	var d:=half_d
	var private_x:=1.18
	var bath_end:=4.24
	var hall_z:=d-3.54
	var split:=-1.03 if variant%2 else -1.36
	var study:=kind=="RANGER" or (kind=="HOUSE" and variant in [1,4,7])
	var twin:=kind=="CABIN" or (kind=="HOUSE" and variant in [2,6])
	# Bedrooms and bathroom open independently off the short private hall.
	divide_door(true,private_x,-d,d,.19,1.62)
	divide_door(false,split,private_x,w,2.63 if variant%2==0 else 3.22)
	divide_door(false,hall_z,private_x,bath_end,2.56)
	divide_door(false,hall_z,bath_end,w,5.49)
	divide(bath_end,(hall_z+d)*.5,.15,d-hall_z)
	facing(2.71,d-1.86,2,bathroom.bind(0.,0.))
	box(4.17,.025,.22,4.72,.007,1.14,"bb916b")
	# The cooker and high cupboards are against the blind gable, clear of the rear window.
	facing(-w+.67,-d+5.65,1,pantry.bind(0.,0.))
	var table_x:=-3.26 if variant%3 else -2.82
	var table_z:=-d+2.19
	woven(table_x,table_z,3.17,2.18,"927049")
	facing(table_x,table_z,variant%2,dining_set.bind(0.,0.))
	mug(table_x-.53,.872,table_z,"849f9a")
	visit("cook",-w+1.96,-d+3.33)
	visit("dine",-1.276,table_z)
	if variant%2==0:
		dresser(-1.69,-d+.53,1.36,.85,2,"967354")
		notes(-1.81,.85,-d+.48)
	else:
		pot(-1.27,.036,-d+.68,1.15)
	# Older plans have an enclosed eat-in kitchen or a short serving counter.
	if kind=="HOUSE" and variant in [1,3,6]:
		var seam:=.859
		divide_door(false,seam,-w,-.69,-2.99,1.58)
		divide_door(true,-.69,-d,seam,-d+2.11,1.63)
		visit("kitchen pass",-2.98,seam-.72)
	elif kind=="HOUSE" and variant in [2,4,7]:
		divide(-.624,-d+1.96,.134,3.92)
		dresser(-2.31,-.576,2.42,.903,3,"526c68")
		box(-2.31,.903,-.576,2.55,.061,.847,LIP)
		mug(-1.52,.964,-.61)
		notes(-2.23,.964,-.59)
		visit("island",-2.43,-1.46)
	# Switch the TV wall, conversation area and storage as complete arrangements.
	var cx:=-w*.54
	var cz:=d-2.76
	if kind=="RANGER":
		dresser(cx,.51,3.27,1.,5,"60776b")
		desktop(cx+.49,1.,.46)
		notes(cx-.63,1.,.49)
		facing(-w+.53,2.28,1,cubbies.bind(0.,0.,5,"647356"))
		bench_row(cx,cz+1.87,2.48,PINE)
		visit("ranger desk",cx,1.53)
	else:
		var side_tv:=variant in [1,3,6]
		if side_tv:
			woven(cx,cz,3.76,3.57,"57746a")
			facing(-w+.56,cz,1,tv_unit.bind(0.,0.))
			facing(-2.04,cz,-1,lounge.bind(0.,0.,3))
			facing(-3.56,cz,1,low_table.bind(0.,0.))
			facing(-w+1.89,d-.48,2,library_case.bind(0.,0.))
			visit("lounge",-4.74,cz)
			reading_light(-1.91,.04,cz+1.72,1.69)
		else:
			woven(cx,cz,4.07,3.19,["aa5c43","85725d","987249"][variant%3])
			lounge(cx,cz-1.46,3)
			low_table(cx,cz+.01)
			facing(cx,d-.57,2,tv_unit.bind(0.,0.))
			facing(-w+.46,1.48,1,library_case.bind(0.,0.))
			facing(-w+1.08,cz+.45,1,lounge.bind(0.,0.,1))
			visit("lounge",cx+1.66,cz)
			reading_light(cx-1.62,.042,cz-1.47,1.73)
		pot(-w+.78,.03,d-.73,1.21)
	facing(.724,d-1.47,-1,dresser.bind(0.,0.,1.79,.9,3,PINE))
	box(.727,.90,d-1.49,.23,.082,.37,STEEL)
	woven(-.11,d-.89,1.46,.91,"82513e")
	# Headboard on a solid wall. Each bedside light is on a matching nightstand.
	var bz:=(-d+split)*.5
	facing(w-1.48,bz,-1,bedding.bind(0.,0.,1.94))
	for side in [-1.,1.]:
		var sz:float=bz+side*1.48
		facing(w-.61,sz,-1,dresser.bind(0.,0.,.72,.692,1,PINE))
		reading_light(w-.61,.692,sz,.62)
	facing(private_x+.45,-d+1.34,1,dresser.bind(0.,0.,2.08,2.08,3,PINE))
	woven(w-3.29,bz,.981,2.77,"757974")
	visit("bed",w-3.32,bz)
	if variant%2==0:
		facing(w-2.23,split-.52,2,dresser.bind(0.,0.,1.72,.79,3,WALNUT))
		pot(w-2.31,.79,split-.52,.48)
	else:
		freight_box(2.91,-d+.8,.68,1,true)
	# Front spare room: study, children's bedroom, bunks or a utility room.
	var mid:=(w+bath_end)*.5
	var sz:=d-1.83
	if study:
		facing(mid,d-.64,2,workstation.bind(0.,0.,kind!="RANGER"))
		facing(w-.51,hall_z+1.19,-1,library_case.bind(0.,0.))
		if kind=="RANGER":toolcase(cx+1.01,1.,.51)
	elif twin:
		bedding(w-.98,hall_z+1.43,1.24)
		for side in [-1.,1.]:
			for end in [-1.,1.]:box(w-.98+.62*side,.04,hall_z+1.43+1.16*end,.088,1.97,.089,WALNUT)
		box(w-.98,1.35,hall_z+1.43,1.31,.134,2.39,PINE)
		box(w-.98,1.48,hall_z+1.43,1.23,.192,2.31,"648477",.03)
		box(w-.98,1.67,hall_z+.72,1.,.127,.52,IVORY,.03)
		for i in 5:box(w-1.61,.26+i*.265,hall_z+2.26,.062,.057,.47,PINE)
		facing(5.13,d-.59,2,dresser.bind(0.,0.,1.14,.81,2,LIP))
	elif variant==5:
		facing(mid,d-.59,2,basin.bind(0.,0.,1.11))
		facing(w-.71,sz-.4,-1,washer.bind())
		facing(bath_end+.39,sz+.26,1,cubbies.bind(0.,0.,3,"65827a"))
	else:
		bedding(w-1.09,hall_z+1.43,1.34)
		facing(5.23,d-.59,2,dresser.bind(0.,0.,1.24,.78,2,LIP))
		reading_light(5.19,.78,d-.59,.56)
	visit("spare",5.36,sz-.51)

func washer() -> void:
	barrier(0,.03,0,.84,1.,.778,"e6dacf")
	box(.17,.832,.401,.362,.119,.042,FRAME)
	for i in 2:
		tube(Vector3(0,.466,.37+i*.075),Vector3(0,.466,.445+i*.075),.314-i*.072,Color(STEEL if i==0 else "29424a"))
	for i in 3:box(0,1.03+i*.081,0,.58,.081,.33,[IVORY,MINT,IVORY][i])


func wings() -> void:
	var school:=kind=="SCHOOL"
	var bays:=3 if school or kind=="CLINIC" else 2
	var aisle:=1.8
	var depth:=half_d*2./bays
	var width:=half_w-aisle
	for s in [-1.,1.]:
		var x:float=s*(aisle+width*.5)
		for i in bays:
			var z:float=-half_d+(i+.5)*depth
			var lobby:bool=i==bays-1 and s<0
			if i>0:divide(x,z-depth*.5,width,.16)
			if not lobby:divide_door(true,s*aisle,z-depth*.5,z+depth*.5,z,1.69)
			box(x,.024,z,width-.18,.008,depth-.19,"b58d64" if school or kind=="HOTEL" else "b0c6ba")
			var inner:=width*.5
			if school:
				divide_door(true,x,z-depth*.5,z+depth*.5,z+2.48,1.46)
				for k in [-1.,1.]:
					var cx:float=x+k*inner*.5
					var role:="class"
					if i==0 and s<0:role="library" if k<0 else "study"
					elif i==0:role="lab" if k>0 else "computers"
					elif lobby:role="nurse" if k<0 else "reception"
					elif i==2:role="canteen" if k<0 else "kitchen"
					facing(cx,z,0,school_room.bind(role))
			elif lobby:
				if kind=="CLINIC":
					var left:=x-width*.5
					divide(left+3.22,z+2.21,.15,3.58)
					divide_door(false,z+.42,left,left+3.22,left+1.63)
					facing(left+1.68,z+2.14,2,bathroom.bind(0.,0.,true))
					reception(x+1.61,z,width-3.22,depth)
				else:reception(x,z,width,depth)
			elif kind=="HOTEL":
				hotel_suite(x,z,width,depth,s)
			elif kind=="DENTAL":
				treatment(x,z,"dentist" if s>0 else "sterile",width,depth)
			else:
				# The outer specialty room connects to the inner consultation room.
				divide_door(true,x,z-depth*.5,z+depth*.5,z+1.86,1.46)
				var pair:Array
				if s<0:pair=["lab","consult"] if i==0 else ["ward","ward"]
				else:pair=[["surgery","sterile"],["consult","scan"],["triage","exam"]][i]
				for j in 2:treatment(x+(j-.5)*inner,z,pair[j],inner,depth)
	for s in [-1.,1.]:
		box(s*1.3,.032,0,.092,.004,2.*half_d-.38,accent)
	if school:
		for s in [-1.,1.]:
			for z in [-10.7,-6.5,-2.52,2.52,6.5]:
				facing(s*1.384,z,-int(s),cubbies.bind(0.,0.,4,"5f8482" if z<0 else "56718b"))

func reception(x:float,z:float,w:float,d:float) -> void:
	var n:=mini(3,int(w/2.2))
	var desk_x:=x+w*.175
	dispatch(desk_x,z-.52,w*.45,accent)
	visit("reception",desk_x,z+.59)
	var sx:=x-w*.5+.76
	facing(sx,z,1,bench_row.bind(0.,0.,minf(d-1.86,3.97),"497475"))
	if w>8:
		facing(x-w*.5+2.16,z,-1,low_table.bind(0.,0.))
		facing(x-1,z+d*.5-.69,2,dresser.bind(0.,0.,2.33,.8,3,PINE))
		pot(x-1,.8,z+d*.5-.69,.88)
		facing(x-w*.5+1.35,z-d*.5+.89,0,soda.bind(0.,0.))
		if w>12:
			facing(x-2.9,z,-1,bench_row.bind(0.,0.,2.86,"497475"))
	if d>6:
		dresser(desk_x,z-d*.5+.52,2.74,.89,n,"9b8972")
		volumes(desk_x-.91,.89,z-d*.5+.53,6)
		if kind=="CLINIC":medical_box(desk_x+.74,.89,z-d*.5+.58)

func hotel_suite(x:float,z:float,w:float,d:float,s:float) -> void:
	var outer:float=x+s*(w*.5-1.66)
	var inner:float=x-s*(w*.5-1.78)
	var rear:=z-d*.5
	var front:=z+d*.5
	divide(outer-s*1.54,rear+1.77,.15,3.54)
	divide_door(false,rear+3.54,outer-1.54,outer+1.54,outer)
	bathroom(outer,rear+1.85)
	for j in (2 if s>0 else 1):
		var bx:float=x-s*.62+j*(-s)*2.78
		bedding(bx,rear+1.41,1.72 if s>0 else 2.2)
		dresser(bx+s*(1.32 if s>0 else 1.56),rear+.51,.68,.67,1,PINE)
		reading_light(bx+s*(1.32 if s>0 else 1.56),.67,rear+.51,.54)
		visit("suite",bx,rear+3.45)
	facing(x,front-.52,2,tv_unit.bind(0.,0.))
	woven(x,z+.55,3.67,2.14,"82565a")
	facing(outer,front-.64,2,workstation.bind(0.,0.,false))
	facing(inner,front-.61,2,dresser.bind(0.,0.,2.27,1.96,3,PINE))

func medical_box(x:float,y:float,z:float) -> void:
	box(x,y,z,.598,.41,.323,IVORY,.027)
	box(x,y+.41,z,.285,.05,.065,FRAME)
	box(x,y+.085,z+.169,.085,.24,.016,RED)
	box(x,y+.161,z+.17,.24,.086,.016,RED)

func care_bed(x:float,z:float,surgical:=false) -> void:
	four_feet(x,z,1.,2.09,.65,STEEL)
	hit(x,.025,z,1.18,.89,2.35)
	box(x,.56,z,1.17,.14,2.32,STEEL)
	box(x,.70,z,1.15,.14,2.31,IVORY,.05)
	box(x,.84,z-.74,.89,.145,.51,"c2dcd7",.047)
	box(x,.84,z+.47,1.16,.061,1.38,"4e8974" if surgical else "789ea9",.026)
	for s in [-1.,1.]:
		for j in [-.6,.6]:box(x+s*.57,.61,z+j,.039,.427,.043,STEEL)
		box(x+s*.57,1.01,z,.04,.051,1.29,STEEL)
	box(x+.76,.03,z-.92,.31,.059,.33,FRAME)
	box(x+.76,.07,z-.92,.045,1.97,.045,STEEL)
	box(x+.67,2.,z-.92,.26,.053,.048,STEEL)
	box(x+.56,1.64,z-.92,.148,.36,.138,"87bcb6")
	if surgical:
		box(x-.871,.02,z-.76,.113,2.16,.114,STEEL)
		box(x-.49,2.16,z-.76,.89,.091,.106,STEEL)
		post(x-.09,2.07,z-.76,.29,.104,IVORY)
		post(x-.09,2.04,z-.76,.226,.03,GLOW)

func treatment(x:float,z:float,role:String,w:float,d:float) -> void:
	var rear:=z-d*.5+.55
	var front:=z+d*.5-.57
	var compact:=d<6.
	visit(role,x-1.36,z+.36)
	if role=="consult":
		workstation(x+.06,rear+.34)
		low_table(x+.09,z+.042)
		facing(x+.06,z+1.53,2,chair_at.bind(0.,0.,"728b80"))
		facing(x+.99,z+1.48,2,chair_at.bind(0.,0.,"728b80"))
		facing(x-.69,front,2,basin.bind(0.,0.,1.38))
		cubbies(x+1.86,rear,3,"96aba6")
		return
	if role in ["sterile","lab"]:
		dresser(x,rear,w-1.27,.96,6,"70958e")
		for j in 5:
			var bx:=x-1.67+j*.28
			post(bx,.96,rear,.093,.282,DAIRY[j])
			post(bx,1.242,rear,.076,.051,IVORY)
		medical_box(x+.32,.96,rear)
		desktop(x+1.53,.96,rear-.07)
		facing(x-1.19,front,2,basin.bind(0.,0.,1.83))
		facing(x+1.26,front,2,cubbies.bind(0.,0.,4,"7c9a9c"))
		if not compact:
			dresser(x+.26,z,2.49,.92,3,STEEL)
			notes(x+.21,.92,z)
			medical_box(x-.48,.92,z)
		return
	if role=="dentist":
		barrier(x,.06,z,.676,.54,1.39,STEEL)
		box(x,.59,z+.32,.84,.223,1.25,"478c91",.05)
		block(Vector3(x,1.03,z-.54),Vector3(.84,.99,.16),Color("4d9194"),Basis(Vector3.RIGHT,-.52),.046)
		box(x,1.43,z-.82,.53,.285,.181,IVORY,.043)
		box(x+.74,.06,z-.44,.08,2.08,.085,STEEL)
		box(x+.43,2.08,z-.44,.71,.072,.082,STEEL)
		box(x+.08,1.99,z-.44,.368,.099,.196,GLOW)
		chair_at(x-1.09,z-.64,FRAME)
	else:
		care_bed(x+.21,z,role=="surgery")
		if role=="scan":
			for side in [-1.,1.]:barrier(x+.21+side*.94,.05,z-.31,.39,1.79,.79,"bcbeb3")
			box(x+.21,1.84,z-.31,2.27,.47,.79,IVORY)
		if role=="ward":
			dresser(x-1.15,z-.93,.76,.77,1,PINE)
			mug(x-1.15,.77,z-.93)
			chair_at(x+1.69,z+.93,"63897a")
	basin(x-1.54,rear,1.19)
	dresser(x+.66,rear,2.96,.93,4,"688d8c")
	medical_box(x+.02,.93,rear)
	desktop(x+1.39,.93,rear-.09)
	if role=="triage":facing(x,front,2,bench_row.bind(0.,0.,3.42,"547a85"))
	elif role!="ward":facing(x,front,2,cubbies.bind(0.,0.,5,"939e9e"))
	else:facing(x,front,2,dresser.bind(0.,0.,2.7,.79,3,PINE))

func school_room(role:String) -> void:
	visit(role,-.22,2.41)
	match role:
		"library":
			for col in [-3.69,-1.31,1.31,3.69]:
				for j in 3:facing(col,-2.61+j*1.536,1,library_case.bind(0.,0.))
			facing(0.,3.84,2,dresser.bind(0.,0.,3.16,.96,4,PINE))
			return
		"study","canteen":
			var cols:=[-3.19,0.,3.19]
			if role=="study":
				cols=[-2.75,.48]
				# Partition records are in building coordinates, unlike furniture.
				var base:=fixture_frame.origin
				divide(base.x+2.33,base.z-2.67,.15,3.66)
				divide_door(false,base.z-.84,base.x+2.33,base.x+5.55,base.x+3.93)
				bathroom(3.96,-2.63,true)
			for col in cols:
				for row in [-1.9,.82]:dining_set(col,row)
			if role=="canteen":soda(-4.01,-3.72)
			else:facing(-4.99,-1.35,1,library_case.bind(0.,0.))
			return
		"kitchen":
			pantry(-4.56,-3.83)
			dresser(3.18,-3.81,3.14,.93,4,"879492")
			dispatch(0.,.56,6.33,"849554")
			for j in 6:mug(.77+j*.34,1.07,.58,"b55a33")
			return
		"nurse":
			treatment(1.64,0,"exam",6.9,9.)
			facing(-4.74,-.81,1,bench_row.bind(0.,0.,3.47,MINT))
			cubbies(-3.46,-3.93,5,"889c88")
			return
		"reception":
			reception(0.,0.,11.1,9.)
			return
	box(0,.83,-4.29,5.78,1.62,.122,"284c41")
	box(0,.8,-4.17,5.97,.105,.177,PINE)
	for j in 5:box(-1.88,1.18+j*.187,-4.219,1.31+(j%3)*.45,.025,.023,IVORY)
	for s in [-2.55,2.55]:box(s,.04,-4.29,.08,.823,.12,FRAME)
	facing(-3.79,-3.06,2,workstation.bind(0.,0.,true))
	cubbies(3.73,-3.93,4,"557b74")
	if role=="lab":
		for col in [-3.,0.,3.]:
			for row in [-1.44,.72]:
				basin(col,row,2.07)
				chair_at(col,row+.73,FRAME)
		return
	for col in 4:
		for row in 3:
			var x:float=(col-1.5)*2.45
			var z:float=-1.81+row*1.62
			four_feet(x,z,1.32,.61,.75,FRAME,.057)
			box(x,.731,z,1.4,.093,.68,PINE)
			hit(x,0,z,1.4,.82,.68)
			chair_at(x+.067*(row-1),z+.671,accent)
			if role=="computers":desktop(x,.824,z-.132)
			elif (row+col)%3==0:notes(x,.824,z)
			elif (row+col)%4==0:box(x,.824,z,.38,.064,.27,"54718b")


func business() -> void:
	match kind:
		"DINER","CAFE","PIES":eatery()
		"POLICE","POST","OFFICE","RADIO","BANK":administration()
		"CINEMA","CHAPEL","HALL":assembly()
		"PHARMA","MART","TOOLS":retail()
		_:assert(false,kind)

func eatery() -> void:
	var w:=half_w
	var d:=half_d
	var x:=-w*.55
	var pass_z:=-d+3.38
	# Back prep line, pickup counter, and an enclosed washroom opposite.
	pantry(-w+.85,-d+.697)
	if kind=="DINER":
		for s in [-1.,1.]:
			dining_set(s*3.02,3.31)
			notes(s*3.02+.44,.872,3.31)
			mug(s*3.02-.48,.872,3.31)
	elif kind=="CAFE":
		facing(-w+.49,-.07,1,library_case.bind(0.,0.))
	box(-w*.5-.45,.024,-d+1.94,w-.98,.009,3.59,"9a9480")
	dispatch(x,pass_z,w-1.59,"8b4936" if kind=="DINER" else "598073")
	for j in 3:mug(x+1.01+j*.313,1.07,pass_z,MINT if kind=="CAFE" else CREAM)
	if kind=="PIES":
		for j in 3:
			var bx:float=x-2.44+j*.58
			post(bx,1.07,pass_z,.264,.054,IVORY)
			post(bx,1.124,pass_z,.215,.132,"d68439")
			for i in 3:box(bx+(i-1)*.083,1.256,pass_z,.036,.008,.188,WALNUT)
	elif kind=="CAFE":
		box(x-1.79,1.07,pass_z,.86,.52,.51,FRAME,.025)
		box(x-1.79,1.34,pass_z+.22,.75,.13,.122,STEEL)
		mug(x-1.74,1.07,pass_z+.27)
	else:
		for j in 4:
			var sx:float=x+(j-1.5)*1.17
			post(sx,.034,pass_z+.792,.091,.615,STEEL)
			post(sx,.649,pass_z+.792,.28,.123,RED)
			hit(sx,0,pass_z+.792,.51,.77,.51)
	visit("counter",x,pass_z+1.67)
	visit("prep",x+1.58,-d+1.98)
	var wc:=w-1.69
	divide(wc-1.52,-d+1.76,.15,3.52)
	divide_door(false,-d+3.52,wc-1.52,w,wc)
	bathroom(wc,-d+1.83,true)
	soda(2.36,-d+.77)
	for s in [-1.,1.]:
		var cx:float=s*(w-2.56)
		if kind=="DINER":
			for j in 2:
				var bz:=.271+j*3.18
				bench_row(cx,bz+.87,2.34,"a74938")
				facing(cx,bz-.87,2,bench_row.bind(0.,0.,2.34,"a74938"))
				box(cx,.038,bz,.135,.709,.42,STEEL)
				box(cx,.747,bz,1.71,.075,.77,"e3c48e",.026)
				hit(cx,0,bz,1.71,.82,.77)
				mug(cx-.46,.822,bz)
				notes(cx+.36,.822,bz)
		elif kind=="CAFE" and s<0:
			woven(cx,2.94,3.85,3.23,"965849")
			lounge(cx,1.38,3)
			low_table(cx,2.86)
			facing(cx,4.43,2,lounge.bind(0.,0.,2))
		else:
			for j in 2:
				dining_set(cx,.467+3.09*j)
				mug(cx+.54,.872,.5+3.09*j)
		visit("seating",s*2.42,2.01)
		pot(s*1.68,.039,d-.71,1.22)

func administration() -> void:
	var w:=half_w
	var d:=half_d
	var split:=-.4
	for s in [-1.,1.]:
		var a:float=s*1.32
		var x:float=s*(w+1.32)*.5
		var width:=w-1.32
		var z:float=(-d+split)*.5
		divide_door(true,a,-d,split,z,1.47)
		divide(x,split,width,.155)
		box(x,.024,z,width-.18,.01,d+split-.19,"92887a" if s<0 else "958a79")
		visit("staff",a+s*.91,z)
		if kind=="BANK" and s>0:
			for j in range(-2,3):
				var px:float=x+j*1.11
				barrier(px,.04,-d+.77,1.09,2.33,1.04,"535d61")
				for i in 5:
					box(px,.099+i*.432,-d+1.295,1.02,.398,.066,"8c9190")
					box(px,.22+i*.432,-d+1.35,.26,.064,.088,FRAME)
			facing(x,split-.58,2,dresser.bind(0.,0.,3.44,.96,5,STEEL))
			for i in 3:notes(x-.63+i*.58,.96,split-.58,6)
		elif kind=="POLICE" and s>0:
			divide_door(false,z-.54,a,w,x,1.48)
			cubbies(x,-d+.61,10,"527086")
			for j in [-1.,1.]:bench_row(x+2.41*j,-d+2.42,3.37,"826042")
			facing(w-.71,-d+2.58,-1,basin.bind(0.,0.,1.44))
			workstation(x-1.13,z+1.21,false)
			facing(x-1.13,z+.489,2,chair_at.bind(0.,0.,STEEL))
			facing(w-.78,z+2.47,-1,bench_row.bind(0.,0.,3.18,STEEL))
			visit("locker",x,-d+2.)
		elif kind=="POST" and s<0:
			for i in 3:
				var px:float=x+(i-1)*1.69
				freight_box(px,-d+.92,1.14,2+i%2)
				freight_box(px,split-1.06,.923,1,i==1)
			visit("sorting",x,z)
		elif kind=="RADIO" and s>0:
			workstation(x,-d+.88)
			facing(x,split-.61,2,dresser.bind(0.,0.,3.643,1.,4,FRAME))
			for j in 14:
				for k in 3:box(x-1.47+j*.227,1.,split-.77+k*.155,.129,.062,.093,[MINT,IVORY,RED][k])
			for j in [-1.,1.]:box(x+1.47*j,1.01,split-.51,.192,.78,.241,BLACK)
		else:
			var count:=maxi(1,int(width/2.67))
			for j in count:workstation(x+(j-(count-1)*.5)*2.62,-d+.699)
			facing(x,split-.536,2,cubbies.bind(0.,0.,int(width/.67),"657273"))
			if d>9.:
				dining_set(x,z)
				notes(x+.46,.872,z)
	# Customers approach from +Z. Staff get a bypass at each end.
	var desk_x:=w*.525
	dispatch(desk_x,2.13,w*.634,accent)
	visit("service",desk_x,3.28)
	if kind=="BANK" or kind=="POST":
		dispatch(-desk_x,2.13,w*.634,accent)
		for sx in [-desk_x,desk_x]:
			for i in 4:notes(sx+1.16,1.07+i*.037,2.11,3)
		facing(-desk_x,d-.78,2,bench_row.bind(0.,0.,3.21,"637680"))
	elif kind=="POLICE":
		facing(-w+.62,d*.56,1,cubbies.bind(0.,0.,9,"536672"))
		for j in 2:
			for col in [-8.91,-5.77,-2.68]:workstation(col,1.21+j*3.32)
		facing(w-.63,4.06,-1,soda.bind(0.,0.))
		visit("patrol",-4.07,3.22)
		facing(-w*.54,d-.77,2,bench_row.bind(0.,0.,4.51,"526673"))
		facing(w*.58,d-.77,2,bench_row.bind(0.,0.,4.51,"526673"))
	else:
		# Seating faces its table. A clear strip links both offices to the street.
		lounge(-desk_x,1.089,3)
		low_table(-desk_x,2.61)
		woven(-desk_x,2.18,3.63,2.65,"8d654c")
		facing(-w+.543,d*.54,1,library_case.bind(0.,0.))
		if kind=="OFFICE":facing(-desk_x,d-.72,2,workstation.bind(0.,0.,false))
		else:pot(-desk_x,.027,d-.78,1.23)
	if kind!="POLICE":
		pot(w-.84,.03,d-.73,1.49)
		facing(desk_x,d-.64,2,dresser.bind(0.,0.,2.19,.83,3,PINE))

func assembly() -> void:
	var cinema:=kind=="CINEMA"
	var chapel:=kind=="CHAPEL"
	var w:=half_w
	var d:=half_d
	var back:=-d+2.44
	var lobby:=d-(4.83 if cinema else 3.06)
	# Service exit behind the screen, accessible from both side aisles.
	var span:=w*1.42
	divide(0,back,span,.18)
	if cinema:
		box(0,.21,back+.14,span,3.414,.12,FRAME)
		box(0,.44,back+.214,span-.72,2.98,.04,"cbd5d1")
		for s in [-1.,1.]:barrier(s*(span*.5-.72),.04,back+.64,.81,2.56,.75,BLACK)
		divide(0,lobby,w*1.39,.16)
		dispatch(-w*.51,lobby+1.68,5.41,"9a4239")
		soda(w*.45,lobby+.82)
		soda(w*.45+1.49,lobby+.82)
		visit("tickets",-w*.51,lobby+2.72)
	elif chapel:
		box(0,.37,back+.15,.238,3.26,.19,WALNUT)
		box(0,2.34,back+.15,1.91,.23,.19,WALNUT)
		dresser(0,back+1.31,3.97,1.,3,PINE)
		notes(0,1.,back+1.31)
		for s in [-1.,1.]:
			pot(s*2.76,.04,back+1.17,1.46)
			dresser(s*4.21,lobby+1.31,2.2,.92,2,PINE)
			volumes(s*4.21-.46,.92,lobby+1.31,6)
		box(0,.03,1.,1.88,.011,d*2.-3.1,"9e4139")
		facing(-w+.74,back+2.14,1,dresser.bind(0.,0.,2.63,1.,4,WALNUT))
		for j in 17:
			box(-w+.85,1.,back+1.16+j*.119,.412,.056,.109,IVORY)
			box(-w+.59,1.,back+1.16+j*.119,.145,1.+.29*cos(j*.4),.093,STEEL)
		facing(-w+1.94,back+2.14,1,bench_row.bind(0.,0.,1.38,WALNUT))
	else:
		dresser(0,back+.95,w,1.,6,WALNUT)
		for x in [-2.6,0.,2.6]:
			chair_at(x,back+.413,FRAME)
			notes(x,1.,back+1.)
		facing(-w*.5,d-.62,2,cubbies.bind(0.,0.,6,"777969"))
		facing(w*.5,d-.62,2,dresser.bind(0.,0.,3.22,.84,3,PINE))
	var rows:=maxi(1,floori((lobby-back-3.21)/1.53))
	for j in rows:
		var z:=lobby-1.234-j*1.53
		for s in [-1.,1.]:
			if cinema:
				for k in 10:
					var cx:float=s*(1.51+k*.893)
					bench_row(cx,z,.831,"893739")
					box(cx+.36,.43,z,.085,.298,.588,FRAME)
			else:bench_row(s*(w*.5-.29),z,w-3.24,PINE if chapel else "45636a")
	visit("audience",0,0)
	visit("side aisle",w-1.,back+1.)

func retail() -> void:
	var w:=half_w
	var d:=half_d
	var stock:=-d+3.89
	for s in [-1.,1.]:
		var x:float=s*(w+1.54)*.5
		divide(x,stock,w-1.54,.146)
		divide_door(true,1.54*s,-d,stock,-d+2.,1.44)
		visit("stock",x,-d+1.99)
		if kind=="PHARMA":
			cubbies(x,-d+.6,8,"719e98")
			facing(x,stock-.53,2,basin.bind(0.,0.,1.77))
		else:
			for j in 4:freight_box(x+(j-1.5)*1.37,-d+.828,1.11,1+(j%3))
		if kind=="MART":x=s*3.79
		var n:=2 if kind=="TOOLS" else 3
		for i in n:
			var z:=lerpf(stock+1.44,d-4.59,float(i)/(n-1))
			match kind:
				"PHARMA":
					dresser(x,z,3.27,.942,4,"f1e1c8")
					for j in 8:
						var px:float=x+(j-3.5)*.361
						box(px,.942,z,.277,.331,.23,IVORY)
						box(px,1.039,z+.122,.259,.124,.026,DAIRY[(i+j)%6])
				"TOOLS":
					dresser(x,z,4.27,.95,5,"6e7b80")
					toolcase(x-1.25,.95,z)
					toolcase(x,.95,z)
					carton(x+1.25,.95,z,.57,true)
				_:products(x,z,14,4)
			visit("display",x,z+.93)
		if kind=="TOOLS":
			for i in 3:facing(s*(w-1.),-.89+i*2.54,-int(s),generator.bind(0.,0.))
		elif kind=="MART":
			if s>0:
				for i in 3:facing(w-.79,-1.74+i*2.58,-1,soda.bind(0.,0.))
			else:
				for i in 3:
					facing(-w+.74,-1.74+i*2.58,1,dresser.bind(0.,0.,2.37,.81,3,"698364"))
					for j in 2:carton(-w+.73,.81,-2.23+i*2.58+j*1.1,.64,true)
			visit("side aisle",s*6.14,.76)
	dispatch(-w*.54,d-1.86,3.86,JADE_GREEN)
	visit("checkout",-w*.54,d-.82)
	if kind=="PHARMA":
		dispatch(w*.54,d-1.86,4.12,STEEL)
		medical_box(w*.54+1.33,1.07,d-1.86)
	elif kind=="MART":
		for i in 3:freight_box(w*.53+(i-1)*1.26,d-1.32,.88,1,true)
	else:generator(w*.48,d-1.48)


func workshop() -> void:
	var w:=half_w
	var d:=half_d
	var office_w:=clampf(w*.66,5.06,8.56)
	var room_x:=-w+office_w*.5
	var room_z:=-d+4.56
	divide(room_x,room_z,office_w,.154)
	divide_door(true,-w+office_w,-d,room_z,-d+2.43,1.37)
	box(room_x,.024,-d+2.28,office_w-.18,.01,4.34,"ad926f")
	workstation(room_x,-d+.78)
	facing(room_x,room_z-.51,2,cubbies.bind(0.,0.,5,"6e827b"))
	visit("dispatch",room_x,-d+2.66)
	for s in [-1.,1.]:
		box(s*2.32,.026,.23,.095,.006,d*2.-1.01,"d3a54e")
		visit("floor",s*2.71,1.31)
	match kind:
		"AUTO","FIRE":
			if kind=="AUTO":
				for s in [-1.,1.]:
					barrier(s*1.94,0,0,.36,3.75,.52,"446684")
					box(s*1.255,1.09,0,1.01,.22,.42,STEEL)
					hit(s*1.255,0,0,1.01,1.31,.42)
				for i in 3:
					var cx:=w-1.22
					var z:=-d+2.53+i*1.29
					for k in 3:
						post(cx,.03+k*.26,z,.46,.247,BLACK)
						post(cx,.267+k*.26,z,.281,.023,STEEL)
					hit(cx,0,z,.92,.82,.92)
				generator(w-2.46,d-1.62)
			else:
				# Keep the engine bay empty. Gear belongs on the way out of the ready room.
				facing(w-.6,.55,-1,cubbies.bind(0.,0.,18,"ae3c32"))
				facing(w-2.54,.42,-1,bench_row.bind(0.,0.,6.63,PINE))
				for i in 5:
					var cx:=3.66+i*1.64
					barrier(cx,.038,-d+1.05,1.48,1.23,1.24,STEEL)
					for k in 3:post(cx,1.27+k*.19,-d+1.05,.581,.18,"d1b989")
				pantry(-w+.93,room_z+.74)
				dining_set(-w+3.,room_z+3.02)
				divide(-w+office_w,room_z+2.07,.17,4.14)
				divide_door(false,room_z+4.14,-w,-w+office_w,-w+office_w-.99)
				# Enclose sleeping quarters from the apparatus bay and leave a side exit.
				divide_door(true,-w+office_w,room_z+4.14,d-2.24,d-3.22)
				divide(room_x,d-2.24,office_w,.15)
				for j in 3:
					var px:float=-w+1.08+j*2.28
					bedding(px,room_z+5.55,1.33)
					woven(px,room_z+7.39,1.26,.86,"786151")
				visit("crew beds",-w+3.34,room_z+7.47)
				for j in 3:
					facing(w-5.16,d-1.29-j*1.97,-1,dresser.bind(0.,0.,1.76,.875,2,RED))
					toolcase(w-5.16,.875,d-1.29-j*1.97)
				visit("ready room",-w+5.34,room_z+2.82)
				facing(room_x,d-.61,2,dresser.bind(0.,0.,3.2,.994,4,RED))
				facing(room_x,d-.61,2,toolcase.bind(0.,.994,0.))
			for j in (2 if kind=="AUTO" else 0):
				var z:=d-1.74-j*2.5
				facing(-w+.63,z,1,dresser.bind(0.,0.,2.31,.994,4,RED))
				facing(-w+.63,z,1,toolcase.bind(0.,.994,0.))
				facing(w-.61,z,-1,cubbies.bind(0.,0.,4,"516975"))
		"MILL":
			for s in [-1.,1.]:
				var cx:float=s*w*.41
				var run:=d*1.36
				barrier(cx,.033,0,2.18,.792,run,FRAME)
				for i in int(run/.401):
					var a:float=-run*.5+.21+i*.401
					tube(Vector3(cx-.99,.89,a),Vector3(cx+.99,.89,a),.125,Color(STEEL))
				for side in [-1.,1.]:barrier(cx+1.32*side,.02,0,.41,2.74,1.14,"a45938")
				box(cx,2.71,0,3.12,.389,1.13,"c29148")
				box(cx,1.25,0,.061,1.46,.705,STEEL)
				for j in 4:box(cx+(j-1.5)*.31,1.014,run*.246,.282,.171,run*.364,PINE)
				visit("mill line",cx-2.,.2)
				var control:float=cx+s*3.66
				dresser(control,-1.23,2.21,1.,3,"547474")
				desktop(control,1.,-1.38)
				notes(control+.74,1.,-1.21)
				if w>20.:
					for j in 3:freight_box(control+(j-1)*1.47,d-3.,1.22,2,j==0)
					if s>0:facing(w-1.32,-d+2.,-1,generator.bind(0.,0.))
				for i in range(0,int((d*2.-5.32)/4.62)):
					timber(s*(w-2.26),-d+7.37+i*4.62)
		"CIDER","POWER":
			for s in [-1.,1.]:
				var cx:float=s*(w-2.56)
				for j in range(0,floori((d*2.-(5. if s<0 else .4))/2.96)):
					var z:=d-1.93-j*2.96
					if kind=="CIDER":
						post(cx,.032,z,1.129,2.21,"958372")
						for y in [.21,1.92,2.23]:post(cx,y,z,1.154,.096,STEEL)
						post(cx,2.32,z,1.117,.373,"ab9f87",.63)
						box(cx,.43,z+1.23,.168,.168,.35,FRAME)
						hit(cx,0,z,2.23,2.64,2.41)
					else:
						facing(cx,z,-int(s),generator.bind(0.,0.))
						facing(s*(w-.59),z,-int(s),cubbies.bind(0.,0.,4,"475967"))
				if kind=="CIDER":
					for j in 4:freight_box(s*3.91,-d+5.74+j*1.27,.96,1,j%2==1)
			if kind=="POWER":
				dresser(w*.54,-d+.67,4.74,1.,5,FRAME)
				for j in 3:desktop(w*.54+(j-1)*1.36,1.,-d+.57)
				visit("controls",w*.54,-d+1.64)
		"BARN","FREIGHT","DEPOT":
			for s in [-1.,1.]:
				var lanes:=floori((w-3.)/3.69)
				for col in lanes:
					var x:float=s*(4.38+col*3.69)
					var limit:float=-d+(6.58 if s<0 and absf(x)>w-office_w-1.31 else 1.81)
					var z:=d-2.39
					while z>=limit:
						if kind=="BARN":
							for j in 3:
								for k in 2:
									box(x,.03+k*.722,z+(j-1)*.928,1.61,.707,.895,"bd9045" if j!=1 else "d2a052")
									for t in [-.51,.51]:box(x+t,.031+k*.722,z+(j-1)*.928,.081,.718,.906,"866035")
							hit(x,0,z,1.61,1.47,2.78)
						else:
							facing(x,z,1,pallet_rack.bind(kind=="FREIGHT"))
						visit("loading",x-s*1.56,z)
						z-=4.8
			if kind=="DEPOT":generator(w-1.44,d-1.09)

func timber(x:float,z:float) -> void:
	for k in 4:
		for j in 5:box(x+(j-2)*.396,.206+k*.319,z,.37,.226,4.04,PINE if j%2 else LIP)
		for side in [-1.,1.]:box(x,.104+k*.319,z+side*1.36,2.,.101,.17,WALNUT)
	hit(x,0,z,2.,1.4,4.04)

func pallet_rack(full:bool) -> void:
	hit(0,.034,0,3.09,2.99,1.34)
	for s in [-1.,1.]:
		for t in [-1.,1.]:box(s*1.51,.03,t*.62,.104,3.33,.1,"416072")
	for level in 3:
		var y:=.1+level*1.11
		box(0,y,0,3.13,.127,1.34,"b76532")
		for j in 3:
			if rng.randf()<(.16 if full else .44):continue
			var x:float=(j-1)*.952
			box(x,y+.127,0,.851,.756,1.12,"a77b51" if full else "b2986f")
			box(x,y+.13,0,.091,.758,1.13,"dfc79d")
			box(x-.236,y+.42,.564,.239,.164,.014,IVORY)


# Cluster a few traces around the task that was interrupted. Keep the route legible.
func trace_of_use() -> void:
	var w:=half_w
	var d:=half_d
	var paper_x:=1.79
	var paper_z:=d-1.17
	if domestic:
		if variant in [1,3,5]:return
		paper_x=-1.57
		paper_z=d-1.16
	elif hall:
		paper_x=-w+3.07
		paper_z=-d+2.66
	elif kind=="SCHOOL":
		paper_x=-.81
		paper_z=3.1
	elif kind=="CLINIC":
		paper_x=-5.13
		paper_z=d-2.31
	elif kind=="CINEMA":
		woven(0,d-1.11,3.35,1.24,"923b36")
		for s in [-1.,1.]:
			box(s*1.11,.029,0,.054,.012,2*d-9.91,"b07a52")
			for j in 8:box(s*1.11,.042,-5.46+j*1.53,.109,.014,.156,"e0af75")
	elif kind in ["OFFICE","POLICE","RADIO","POST","BANK"]:
		paper_x=w*.41
		paper_z=3.45
	for j in (2 if domestic else 4):
		var angle:=float(variant+j)*1.93
		var p:=Vector3(paper_x+.43*sin(angle),.047+j*.001,paper_z+.387*cos(angle))
		block(p,Vector3(.253,.004,.321),Color("d7cdb7" if j%2 else "bfac85"),Basis(UP,angle))
		for k in 3:block(p+Basis(UP,angle)*Vector3(0,.003,k*.045-.043),Vector3(.158,.002,.014),Color("8e846f"),Basis(UP,angle))


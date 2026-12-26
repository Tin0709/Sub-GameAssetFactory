extends "homestead.gd"
## County 6. Booster house with a riveted steel tank on four braced legs.
const SOURCE="../../world/waterworks.gd::"
const ENAMEL="dbdccb"
const DEEP="23555d"
const STEEL="527575"
const STRIPE="bd5031"
const TANK=-8.75

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["County 6",0.,8.],["Máy bơm",.22,.47],["Đồng hồ",-.94,1.57],["Chân tháp",4.92,-8.65]]
	yaw_stops=[0.,0.,90.,90.]
	shots=[["Tháp nước",16.,13.,31.,0.,12.,-7.],["Phòng máy",.28,1.56,1.53,2.21,.96,-1.76],["Đồng hồ",-.94,1.51,1.57,-3.84,1.45,.13],["Bồn chứa",12.,23.,4.,0.,23.,TANK]]

func build_plan():
	trim=ENAMEL
	accent=DEEP
	paper="c2c3ae"
	envelope([[-2.61,1.7,1.42],[0.,1.64],[2.59,1.74,1.42]],[],
		[[-1.59,1.47,1.62]],[[1.58,1.58,1.47]])
	cap()
	layer="roof"
	at(0,0,0)
	box(0,2.847,0,1.782,.221,.449,IRON,METAL,.015)
	box(0,2.732,0,1.683,.066,.372,BULB,CHINA,.012,1.63)
	zone(-2.,0.,4.15,6.24,"Điều khiển")
	zone(2.,0.,4.15,6.24,"Máy bơm")
	at(0,0,0)
	layer="walls"
	box(0,.008,0,7.98,.016,5.91,"928c7b",BLOCK)

func build_entry():
	at(0,0,depth)
	layer="roof"
	for i in 4:box(0,2.89-.07*i,.286+i*.449,3.68,.132,.459,DEEP,RIB,.012)
	layer="outside"
	for s in [-1,1]:
		base(s*1.5,1.28,1.62,.154,2.56,.154,DEEP,METAL)
		box(s*1.5,.156,1.62,.326,.31,.326,"aaa18a",STONE,.012)
		box(s*1.5,2.569,.83,.161,.164,1.74,STEEL,METAL,.009)
		box(s*1.5,2.285,1.62,.172,.116,.169,STRIPE,METAL)
	box(0,2.555,1.762,3.76,.573,.126,ENAMEL,METAL,.012)
	box(0,2.556,1.837,3.62,.466,.033,DEEP,METAL)
	word("FORK WATER",0,2.561,1.863,.053,ENAMEL,0.)
	box(0,2.487,.94,1.079,.071,.239,BULB,CHINA,.014,1.42)
	emitter(0,2.36,.93,4.4,1.25,3)
	for j in 6:box(0,-.055,j*.994+.502,2.78,.136,.974,"b3ab97",STONE,.012)

# Stepped shoulders use adjacent strips instead of coincident overlapping slabs.
func plate(y,h,r,c):
	var spans=[.48,.75,.92,1.]
	box(0,y,0,2*r*spans[0],h,2*r,c,METAL)
	for i in 3:
		for side in [-1,1]:
			box(side*r*(spans[i]+spans[i+1])*.5,y,0,r*(spans[i+1]-spans[i]),h,2*r*spans[2-i],c,METAL)

func build_wing():
	layer="outside"
	at(0,0,TANK)
	for x in [-2.84,2.84]:
		for z in [-2.84,2.84]:
			base(x,.359,z,1.16,.738,1.16,"a09784",STONE,.028)
			box(x,.804,z,.887,.158,.887,DEEP,METAL,.018)
			base(x,9.851,z,.426,18.03,.426,STEEL,METAL)
			for y in [1.04,6.7,12.4,18.13]:
				box(x,y,z,.566,.344,.566,DEEP,METAL,.01)
	base(0,9.321,0,.932,18.65,.932,ENAMEL,METAL,.073)
	for i in 8:box(0,1.67+2.23*i,0,1.04,.136,1.04,STEEL,METAL,.021)
	for j in 4:
		at(0,0,TANK,j*90.)
		for y in [6.7,12.4,18.13]:
			box(0,y,2.84,5.36,.215,.232,STEEL,METAL)
			for s in [-1,1]:
				frame.origin+=frame.basis*Vector3(0,y-2.841,2.84+s*.051)
				frame.basis*=Basis(Vector3.BACK,s*PI*.25)
				box(0,0,0,.097,7.77,.092,DEEP,METAL)
				at(0,0,TANK,j*90.)
		if j%2==0:
			for x in [-2.84,2.84]:box(x,18.814,0,.325,.511,8.12,DEEP,METAL)
	at(0,0,TANK)
	for j in 5:plate(16.86+j*.48,.48,1.2+j*.67,STEEL)
	plate(19.21,.32,5.17,DEEP)
	plate(19.76,.78,4.24,STEEL)
	plate(20.25,.2,4.29,STRIPE)
	plate(22.55,4.4,4.24,ENAMEL)
	plate(24.93,.36,4.29,DEEP)
	plate(25.23,.24,4.29,STRIPE)
	plate(25.47,.24,4.52,STEEL)
	for j in 7:plate(25.71+j*.24,.24,4.32-j*.593,DEEP)
	box(0,27.431,0,.69,.498,.69,STEEL,METAL)
	box(0,27.742,0,.91,.145,.91,ENAMEL,METAL,.019)
	box(0,28.02,0,.242,.437,.242,"f44123",CHINA,.032,2.3)
	for j in 4:
		at(0,0,TANK,j*90.)
		word("FORK",0,22.4,4.301,.166,DEEP,0.)
		box(0,23.364,4.258,2.76,.106,.061,STRIPE,METAL)
		box(0,21.447,4.258,2.76,.106,.061,STRIPE,METAL)
		for y in [19.7,20.33]:
			if j==2:
				for side in [-1,1]:box(side*1.345,y,4.731,1.96,.063,.066,ENAMEL,METAL)
			else:box(0,y,4.731,4.65,.063,.066,ENAMEL,METAL)
		for s in [-1,1]:
			box(s*2.02,22.525,4.251,.047,4.35,.061,"a6b2a7",METAL)
			for i in 2:box(s*(.815+1.473*i),19.88,4.731,.064,1.12,.064,STEEL,METAL)
			if s<0:continue
			frame.origin+=frame.basis*Vector3(s*3.52,0,3.52)
			frame.basis=frame.basis*Basis(Vector3.UP,s*PI*.25)
			for y in [19.7,20.33]:box(0,y,0,3.37,.063,.066,ENAMEL,METAL)
			box(0,19.88,0,.064,1.12,.064,STEEL,METAL)
			at(0,0,TANK,j*90.)
	# The rear ladder clears the lip and emerges into a break in the railing.
	at(0,0,TANK-5.38)
	hit(0,1.431,0,.721,1.789,.134)
	for side in [-1,1]:box(.34*side,10.48,0,.064,19.87,.064,"97a59d",METAL)
	for i in 56:box(0,.71+i*.339,0,.658,.053,.068,"93a899",METAL)
	for y in [6.7,12.4,18.13]:
		for side in [-1,1]:box(.34*side,y,1.266,.094,.107,2.58,DEEP,METAL)
	box(0,19.29,.164,.73,.16,.248,DEEP,METAL)
	at(0,0,TANK)
	box(0,1.064,3.01,.341,.352,5.38,STEEL,METAL,.058)
	for z in [1.,3.,5.16]:
		box(0,1.064,z,.461,.47,.131,DEEP,METAL,.035)
		base(0,.404,z,.436,.808,.261,"a09784",STONE)
	hit(0,1.04,3.01,.341,.409,5.38)

func fit():
	fitted=true
	layer="decor"
	furnishing_slot="pump"
	for j in 2:
		at(.32+j*2.25,0,-1.78)
		tag_item("lift_set","Bơm tăng áp","utility","pump"+str(j),"coupled",SOURCE+"fit")
		base(0,.126,0,1.49,.22,1.76,"ada898",BLOCK)
		hit(0,.877,-.07,1.32,1.34,1.73)
		box(0,.338,0,1.29,.213,1.592,IRON,METAL,.029)
		box(0,.698,.278,.753,.681,.878,DEEP,METAL,.117)
		for i in 6:
			box(0,.693,-.055+i*.13,.818,.705,.057,STEEL,METAL,.042)
		box(0,.684,.727,.591,.478,.059,INK,METAL,.043)
		for i in 5:box(0,.548+i*.068,.767,.479,.034,.039,IRON,METAL)
		box(0,.733,-.47,.944,.857,.517,"386d72",METAL,.13)
		box(0,1.623,-.49,.242,1.031,.24,STEEL,METAL,.048)
		for y in [1.285,1.913]:box(0,y,-.49,.412,.113,.387,DEEP,METAL,.025)
		box(0,1.566,-.257,.081,.088,.288,IRON,METAL)
		box(0,1.57,-.114,.311,.32,.123,INK,METAL,.079)
		box(0,1.57,-.036,.25,.25,.04,ENAMEL,CHINA,.069)
		box(0,1.61,-.011,.026,.084,.02,STRIPE,METAL)
		box(0,2.227,-.181,.273,.254,.871,STEEL,METAL,.041)
		box(0,2.3615,.15,.256,.469,.273,STEEL,METAL,.04)
		box(.472,.852,.521,.273,.132,.129,IRON,METAL,.01)
		box(.57,.871,.612,.341,.203,.128,STRIPE,METAL,.011)
		box(0,.537,-.927,.23,.225,.529,DEEP,METAL,.029)
		box(0,.312,-1.073,.224,.624,.229,STEEL,METAL,.027)
		end_item()
	at(1.442,0,-1.635)
	tag_item("feed_main","Ống góp nước","utility","trunk","green",SOURCE+"fit")
	box(0,2.745,0,3.413,.298,.318,DEEP,METAL,.049)
	box(0,2.741,-.747,.273,.276,1.53,DEEP,METAL,.037)
	for s in [-1,1]:
		box(s*.68,2.743,0,.169,.396,.392,STEEL,METAL,.031)
		box(s*1.71,2.743,0,.092,.363,.356,IRON,METAL,.035)
	end_item()
	at(-3.62,0,.45,90.)
	tag_item("meter_bank","Tủ điều khiển","utility","panel","analog",SOURCE+"fit")
	base(0,1.083,0,2.285,2.136,.528,"61706a",METAL,.032)
	for i in 3:
		var x=(i-1)*.74
		box(x,1.116,.286,.712,1.985,.084,"879386",METAL,.011)
		box(x,1.721,.349,.479,.334,.061,INK,METAL)
		box(x,1.752,.384,.402,.198,.013,ENAMEL,CHINA)
		box(x,1.74,.399,.024,.154,.022,STRIPE)
		for s in [-1,1]:
			box(x+s*.127,1.278,.358,.156,.156,.078,IRON,METAL,.03)
			box(x+s*.127,1.278,.419,.094,.097,.056,STRIPE if s<0 else "c0dd8a",CHINA,.01,.44 if s>0 else 0.)
		for j in 5:box(x,.38+j*.048,.335,.414,.023,.016,IRON)
		box(x,.895,.378,.13,.302,.105,INK,METAL,.01)
		box(x,.926,.491,.296,.113,.194,DEEP,METAL,.01)
	end_item()
	at(-2.31,0,-2.484)
	table(2.11,.771,.832)
	at(-2.45,.832,-2.464)
	tag_item("pump_book","Nhật ký áp lực","utility","log","1996",SOURCE+"fit")
	box(0,.054,0,.636,.108,.428,DEEP,CLOTH,.008)
	box(.022,.115,0,.561,.022,.397,ENAMEL,CLOTH)
	for i in 4:box(-.035,.129,-.13+.061*i,.352,.006,.016,IRON)
	box(.447,.022,.068,.036,.042,.344,"d89939",WOOD)
	end_item()
	at(-2.267,0,-1.62,180.)
	chair(0,0)
	at(-1.821,0,-2.893)
	box(0,1.69,0,.774,.852,.073,"87673f",WOOD,.009)
	box(0,1.69,.05,.693,.759,.046,ENAMEL,CLOTH)
	word("AUG",0,1.935,.087,.03,STRIPE)
	for j in 4:
		for i in 6:box((i-2.5)*.092,1.433+j*.092,.078,.067,.067,.014,IRON if i else STRIPE)

extends "res://scenes/dev/architecture/creek/storefront.gd"
## B – Chunky. Appliance faces +Z. All placements use finished floor level.
const WALNUT:="814a30"
const HONEY:="b97a49"
const MILK:="f4edda"
const PAPERWHITE:="e5d8ba"

func drawer(x,y,z,w,h,c,kind:=WOOD)->void:
	box(x,y,z,w,h,.068,c,kind,.013)
	box(x,y,z+.039,w-.072,h-.066,.026,Color(c).darkened(.075),kind,.006)
	box(x,y,z+.06,.247,.073,.024,INK,METAL,.006)
	box(x,y+.014,z+.084,.222,.061,.049,"c6b493",METAL,.011)

func cabinet(x,z)->void:
	tag_item("files","Tủ hồ sơ","office",furnishing_slot,"base","fixtures.gd::cabinet")
	hit(x,.93,z,.79,1.86,.84)
	box(x,.065,z,.69,.13,.73,INK,METAL,.011)
	box(x,.97,z,.792,1.72,.76,"395355",METAL,.021)
	box(x,1.854,z,.826,.079,.838,"69817e",METAL,.014)
	for j in 4:
		var y:=.342+j*.414
		drawer(x,y,z+.395,.717,.391,"63817c",METAL)
		box(x,y+.105,z+.453,.28,.083,.02,IRON,METAL)
		box(x,y+.105,z+.467,.244,.049,.013,PAPERWHITE)
		box(x-.023,y+.106,z+.475,.124,.013,.008,IRON)
	box(x+.28,1.761,z+.411,.056,.056,.042,SILVER,METAL,.011)
	end_item()

func chair(x,z)->void:
	tag_item("chair","Ghế gỗ","living",furnishing_slot,"base","fixtures.gd::chair")
	hit(x,.46,z,.658,.91,.67)
	for s in [-1,1]:
		for t in [-1,1]:
			box(x+s*.253,.232,z+t*.239,.111,.46,.114,WALNUT,WOOD,.012,0.,true)
		box(x+s*.25,.21,z,.078,.086,.413,OAK,WOOD,.009)
		box(x+s*.251,.727,z+.267,.099,.561,.104,HONEY,WOOD,.012,0.,true)
	box(x,.145,z+.235,.42,.074,.076,OAK,WOOD,.009)
	box(x,.438,z,.651,.106,.649,HONEY,WOOD,.017)
	box(x,.516,z-.048,.603,.092,.51,"496858",CLOTH,.031)
	for i in [-1,0,1]:box(x+i*.127,.741,z+.264,.07,.478,.068,OAK,WOOD,.009,0.,true)
	box(x,1.024,z+.267,.65,.151,.133,OAK,WOOD,.019)
	end_item()

func computer(x,y,z,compact:=false)->void:
	var start:=frame
	frame=frame.translated_local(Vector3(x,y,z))
	tag_item("computer","Máy tính","office",furnishing_slot,"base","fixtures.gd::computer")
	tagged.recipe=["computer_parts",compact]
	computer_parts(1,compact)
	end_item()
	frame=start

func computer_parts(version,compact):
	if version==0:
		computer_047()
		return
	part_name="Màn hình"
	var home=frame
	# Small writing desk has a shallower stand and a keyboard under the lip of the screen.
	if compact:frame=home.translated_local(Vector3(-.145,0,0))
	box(0,.041,-.067,.467,.082,.325 if compact else .381,"ac9f85",PLASTIC)
	box(0,.307,-.147,.522,.45,.302,"d6caad",19*32+PLASTIC)
	box(0,.34,.092,.665,.516,.176,PAPERWHITE,18*32+PLASTIC,.023)
	box(0,.363,.182,.54,.357,.002,"ffffff",FACEPLATE,0.,.47)
	part_name="Bàn phím"
	box(0,.026,.21 if compact else .267,.662,.052,.198 if compact else .229,"cebf9f",20*32+PLASTIC)
	part_name="Chuột"
	var pad_z=.155 if compact else .229
	box(.538,.008,pad_z,.272,.016,.302,"355859",22*32+CLOTH)
	box(.533,.054,pad_z,.125,.076,.182,PAPERWHITE,21*32+PLASTIC,.018)
	frame=home

func computer_047():
	part_name="Màn hình"
	box(0,.041,0,.467,.082,.397,"968a71",PLASTIC,.018)
	box(0,.309,-.092,.521,.486,.425,"c6b69a",PLASTIC,.034)
	box(0,.334,.087,.665,.53,.181,PAPERWHITE,PLASTIC,.036)
	box(0,.354,.18,.558,.388,.061,"9b8f76",PLASTIC,.016)
	box(0,.354,.207,.525,.355,.035,"182927",GLAZE,.011)
	box(0,.354,.227,.491,.329,.002,"ffffff",TERMINAL,0.,.3)
	for i in 3:box(.101+.048*i,.124,.185,.03,.024,.02,IRON,PLASTIC,.004)
	box(-.224,.124,.185,.061,.018,.019,"a0da85",0,0.,.87)
	for i in 5:
		for side in [-1,1]:box(side*.262,.224+.042*i,-.146,.009,.018,.21,"665e4b")
	part_name="Bàn phím"
	box(0,.021,.43,.662,.045,.235,"c0ad8c",PLASTIC,.008)
	for i in 4:
		for j in 12:
			if i==3 and j in range(3,9):continue
			box((j-5.5)*.051,.052,.352+i*.051,.044,.022,.041,PAPERWHITE if j<10 else SILVER,PLASTIC)
	box(0,.052,.505,.296,.021,.042,PAPERWHITE,PLASTIC)
	part_name="Chuột"
	box(.538,.009,.383,.272,.018,.302,"435c57",CLOTH,.006)
	box(.533,.052,.381,.117,.076,.179,PAPERWHITE,PLASTIC,.025)
	box(.53,.091,.328,.008,.006,.054,IRON)

func desk()->void:
	furnishing_slot="office"
	tag_item("desk","Bàn làm việc","office",furnishing_slot,"base","fixtures.gd::desk")
	hit(.23,.414,.041,2.61,.82,1.03)
	for s in [-1,1]:
		for t in [-1,1]:
			box(.23+s*1.17,.388,.036+t*.382,.139,.759,.141,WALNUT,WOOD,.012,0.,true)
		box(.23+s*1.17,.604,.036,.121,.173,.638,OAK,WOOD,.011)
	box(.23,.47,-.34,2.233,.438,.101,WALNUT,WOOD,.016)
	box(.23,.703,.433,2.206,.125,.097,WALNUT,WOOD,.012)
	box(.23,.799,.04,2.632,B_TOP,1.042,HONEY,WOOD,.02)
	box(.23,.742,.02,2.549,.046,.978,"70442e",WOOD,.009)
	box(.967,.411,.056,.727,.64,.814,"653e2b",WOOD,.02)
	for j in 3:drawer(.968,.214+j*.201,.47,.655,.188,OAK)
	end_item()
	computer(-.225,.851,-.06)
	tag_item("folders","Tập hồ sơ","office",furnishing_slot,"base","fixtures.gd::desk")
	for j in 3:
		box(.994,.879+.061*j,.089,.52,.059,.388,["99633a","538377","964431"][j],CLOTH,.009)
		box(.994,.88+.061*j,.285,.485,.045,.012,PAPERWHITE)
	end_item()
	tag_item("mug","Cốc sứ","kitchen",furnishing_slot,"green","fixtures.gd::desk")
	box(1.29,.947,-.219,.161,.192,.161,GREEN,CHINA,.021)
	box(1.29,1.043,-.219,.12,.008,.12,"423121")
	box(1.392,.946,-.219,.081,.102,.043,GREEN,CHINA,.012)
	end_item()
	chair(-.23,1.21)
	cabinet(-1.91,.32)
	tag_item("board","Bảng ghim","office",furnishing_slot,"base","fixtures.gd::desk")
	box(1.024,1.83,-.508,1.762,1.12,.112,WALNUT,WOOD,.021)
	box(1.024,1.83,-.448,1.633,.995,.033,"ba8857",CLOTH)
	for i in 4:
		var a:=.456+.37*i
		var b:=1.8+sin(i*5.)*.097
		box(a,b,-.418,.31,.453,.027,PAPERWHITE if i!=2 else "a1c4bd")
		for j in 4:box(a,b+.083-j*.058,-.401,.19-j*.017,.016,.01,"947d63")
		box(a,b+.201,-.401,.028,.037,.024,RED,METAL)
	end_item()

func wc_parts(version):
	if version==0:
		wc_047()
		return
	box(0,.2775,.012,.595,.555,.696,"f1eddf",BASIN)
	box(0,.425,-.515,.364,.11,.358,MILK,CHINA)
	box(0,.725,-.659,.618,.49,.354,"eae5d8",24*32+CHINA)
	box(0,1.0025,-.659,.653,.065,.391,MILK,25*32+CHINA)

func wc_047():
	var start=frame.translated_local(Vector3(.62,0,.227))
	box(0,.057,0,.447,.108,.604,"d9d0bb",CHINA,.031)
	box(0,.206,-.061,.366,.257,.485,MILK,CHINA,.07)
	box(0,.343,.017,.515,.206,.608,"e2dac4",CHINA,.068)
	box(0,.428,.012,.594,.13,.696,MILK,CHINA,.044)
	box(0,.498,.04,.405,.015,.507,"778b88",GLAZE,.004)
	for s in [-1,1]:
		box(s*.238,.532,.02,.122,.08,.522,"faf1dd",PLASTIC,.026)
		box(0,.531,.02+s*.307,.455,.079,.105,"faf1dd",PLASTIC,.026)
		for t in [-1,1]:
			frame=frame.translated_local(Vector3(.207*s,0.,.02+t*.261)).rotated_local(Vector3.UP,s*t*PI*.25)
			box(0,.533,0,.114,.083,.166,MILK,PLASTIC,.022)
			frame=start.translated_local(Vector3(-.62,0.,-.227))
	box(0,.457,-.481,.49,.118,.471,MILK,CHINA,.034)
	box(0,.724,-.659,.618,.521,.354,"ebe5d5",CHINA,.042)
	box(0,1.003,-.659,.653,.065,.391,MILK,CHINA,.021)
	box(-.205,.915,-.469,.126,.037,.052,SILVER,METAL,.009)

func washroom(compact:=false)->void:
	var start:=frame
	frame=start.translated_local(Vector3(-.62,0.,-.227))
	furnishing_slot="bath"
	tag_item("wc","Bồn cầu","bath",furnishing_slot,"base","fixtures.gd::washroom")
	hit(0,.35,-.131,.631,.7,1.111)
	tagged.recipe=["wc_parts"]
	wc_parts(1)
	end_item()
	# Mount on the vanity side in a narrow room.
	if compact:frame=frame.translated_local(Vector3(.887,0.,-.25)).rotated_local(Vector3.UP,PI).translated_local(Vector3(0.,0.,.02))
	tag_item("tissue","Giá giấy","bath",furnishing_slot,"base","fixtures.gd::washroom")
	box(-.794,.81,.087,.161,.065,.267,IRON,METAL,.012)
	box(-.671,.804,.087,.184,.181,.207,MILK,CLOTH,.042)
	box(-.578,.778,.087,.014,.212,.191,"efdfca",CLOTH)
	end_item()
	frame=start.translated_local(Vector3(.69,0.,-.688))
	tag_item("vanity","Chậu rửa","bath",furnishing_slot,"base","fixtures.gd::washroom")
	hit(0,.46,0,.86,.918,.82)
	box(0,.074,0,.635,.14,.565,INK,METAL,.015)
	box(0,.426,0,.796,.655,.648,"4e756d",WOOD,.017)
	for s in [-1,1]:
		box(s*.188,.436,.336,.36,.571,.06,"699083",WOOD,.009,0.,true)
		box(s*.188,.436,.37,.278,.47,.024,"577c73",WOOD,.006,0.,true)
		box(s*.074,.579,.405,.044,.146,.067,SILVER,METAL,.008)
	box(0,.768,0,.89,.088,.811,"ded6be",CHINA,.022)
	box(0,.817,.044,.568,.019,.482,"abbab5",CHINA)
	box(0,.832,.021,.084,.014,.082,IRON,METAL)
	for s in [-1,1]:
		box(s*.366,.865,0,.167,.174,.837,MILK,CHINA,.028)
	box(0,.865,.349,.579,.174,.142,MILK,CHINA,.02)
	box(0,.865,-.305,.579,.174,.227,MILK,CHINA,.02)
	box(0,1.083,-.294,.079,.284,.079,SILVER,METAL,.011)
	box(0,1.195,-.171,.087,.075,.286,"a7babd",METAL,.013)
	box(0,1.15,-.064,.069,.088,.068,IRON,METAL,.009)
	for s in [-1,1]:
		box(.157*s,.982,-.294,.077,.089,.087,SILVER,METAL,.013)
		box(.157*s,1.027,-.294,.042,.012,.042,RED if s<0 else "5989a7")
	end_item()
	tag_item("mirror","Gương và đèn","bath",furnishing_slot,"base","fixtures.gd::washroom")
	box(0,1.911,-.425,.938,1.19,.081,"39645f",METAL,.014)
	box(0,1.911,-.379,.839,1.081,.031,"9ebdca",GLAZE,.009)
	box(0,2.559,-.32,.811,.101,.283,IRON,METAL,.019)
	box(0,2.518,-.302,.748,.057,.224,BULB,0,.012,1.32)
	end_item()
	frame=start

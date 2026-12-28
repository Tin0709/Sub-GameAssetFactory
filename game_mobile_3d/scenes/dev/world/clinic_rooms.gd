extends RefCounted
## Interior addresses use one slot per room and fixed centimetre pivots.
## Patient flow is separate from the rear linen, lab and staff passage.
const Med=preload("medical_kit.gd")
const Kitchen=preload("kitchen_life.gd")
const SOURCE="../../world/clinic_rooms.gd::"
const FLOOR=.024
const PAPER="e4d8b6"
const TEAL="2c5c5a"
const BLUE="497885"
const UMBER="734832"
const CREAM="e9e0ca"
const STEEL="667675"
const RUST="9e4735"
var k

func furnish(home):
	k=home
	waiting()
	registration()
	charts()
	bath("patients",-16.033,12.82,-90.)
	office()
	for i in 3:examination(i)
	nursing()
	emergency()
	observation()
	breakroom()
	lockers()
	bath("staff",-1.928,-12.73,-90.)
	utility()
	laboratory()
	stores()
	radiology()
	evacuation()
	k.layer="decor"

func place(x,z,yaw=0.):
	k.at(x,FLOOR,z,yaw)

func wall_notice(x,z,yaw,slot,caption,colour):
	place(x,z,yaw)
	k.tag_item("clinic_notice","Thông báo treo tường","office",slot,caption,SOURCE+"wall_notice")
	k.box(0.,1.64,0.,1.728,1.167,.078,UMBER,k.WOOD,.017)
	k.box(0.,1.64,.042,1.634,1.071,.032,"bd945e",k.CLOTH)
	k.box(0.,2.005,.075,1.37,.244,.041,colour,k.PLASTIC,.009)
	k.word(caption,0.,2.005,.104,.026,CREAM,0.)
	for j in 4:
		var x0=-.586+j*.388
		var y0=1.498-.08*(j%2)
		k.box(x0,y0,.077,.304,.459,.025,[PAPER,"b7c9b9","eddbc4","efc199"][j],k.PACK)
		k.box(x0,y0+.184,.101,.035,.042,.024,RUST,k.PLASTIC)
		for i in 3:k.box(x0-.011*i,y0+.09-i*.071,.095,.228-.022*i,.023,.009,STEEL,k.PACK)
	k.end_item()

func waiting():
	k.furnishing_slot="waiting"
	# Two pairs of facing benches. Main axis from the street stays
	# open to the records hall and the chair transfer point.
	for u in [-9.32,-3.44]:
		Med.waiting(k,u,14.457,180.)
		Med.waiting(k,u,8.082,0.,"577584")
	Med.waiting(k,-10.328,11.18,90.,"9a6953")
	Med.water(k,-10.516,9.006,90.)
	Med.wheelchair(k,-2.282,12.681,108.)
	Med.poster(k,-10.918,10.941,90.,0)
	Med.clock(k,-10.918,9.082,90.)
	wall_notice(-10.858,13.028,90.,"family","FAMILY",TEAL)
	place(-6.79,13.11)
	k.furnishing_slot="waiting_table"
	k.table(1.62,.881,.479)
	k.tag_item("clinic_press","Tạp chí và sách tô màu","decor","waiting","county",SOURCE+"waiting")
	for j in 3:
		var old=k.frame
		k.frame=old.translated_local(Vector3(.44-.44*j,.48,.084*sin(2.73*j))).rotated_local(Vector3.UP,.32*sin(j*3.65))
		k.box(0.,.027,0.,.292,.054,.358,CREAM,k.PACK)
		k.box(0.,.062,0.,.304,.016,.366,[TEAL,RUST,"e0af56"][j],k.PACK)
		k.box(0.,.073,-.105,.24,.011,.064,PAPER,k.PACK)
		k.box(.031,.073,.043,.176,.011,.141,["81a887","efc571",BLUE][j],k.PACK)
		k.frame=old
	k.end_item()
	place(-7.863,14.547)
	k.furnishing_slot="waiting_fern"
	k.planter(0.,0.,0.,false)
	place(-2.042,7.674)
	k.furnishing_slot="lobby_fern"
	k.planter(0.,0.,0.)

func workstation(slot,x,z,yaw):
	k.furnishing_slot=slot
	Med.desk(k,x,z,yaw)
	place(x,z,yaw)
	k.chair(-.052,.859)

func counter(slot,x,z,yaw,w,title):
	place(x,z,yaw)
	k.tag_item("clinic_counter","Quầy tiếp đón","office",slot,title,SOURCE+"counter")
	k.hit(0.,.546,0.,w,1.092,.555)
	k.box(0.,.08,0.,w-.125,.16,.362,k.IRON,k.METAL)
	k.box(0.,.574,0.,w-.079,.873,.471,TEAL,k.RIB)
	k.box(0.,1.045,0.,w,.105,.584,"c8a270",k.WOOD,.018)
	k.box(0.,.933,.243,w-.071,.101,.112,"95633f",k.WOOD)
	k.box(0.,.612,.269,1.612,.432,.092,"183e42",k.PLASTIC,.012)
	k.word(title,0.,.621,.325,.034,CREAM,0.)
	for i in [-1,1]:
		k.box(i*w*.365,.57,.244,.079,.791,.062,"85a898",k.METAL)
	k.box(.275,1.112,.009,.421,.029,.284,"eee4cd",k.PACK)
	k.box(.281,1.133,.009,.264,.018,.153,TEAL,k.PACK)
	k.box(.251,1.15,.006,.191,.017,.067,PAPER,k.PACK)
	k.box(-.044,1.112,.111,.171,.029,.023,k.IRON,k.PLASTIC)
	k.end_item()

func registration():
	# The receptionist faces the seating area through the open side
	# of the lobby. Offset the work surface from the public writing shelf.
	counter("intake",2.24,11.19,-90.,4.61,"WELCOME")
	workstation("clerk",3.401,11.659,90.)
	Med.water(k,2.515,14.695,180.)
	Med.wheelchair(k,8.899,7.716,-21.)
	k.furnishing_slot="intake_files"
	for j in 3:
		place(9.968,9.51+j*1.06,-90.)
		k.furnishing_slot="intake_"+str(j)
		k.cabinet(0.,0.)
	Med.poster(k,10.518,13.46,-90.,1)
	Med.clock(k,10.518,12.29,-90.)
	place(7.63,14.161,180.)
	k.furnishing_slot="register_return"
	k.table(2.197,.764,.829)
	k.books(.289,.829,0.,4)
	k.mug(-.684,.829,.041,TEAL)
	place(6.853,8.04)
	k.furnishing_slot="intake_spare"
	k.chair(0.,0.)
	# Small intake badge fixed to the end of the partition.
	place(1.8,8.071,-90.)
	k.box(0.,1.651,.152,.376,.433,.138,UMBER,k.WOOD,.008)
	k.box(0.,1.653,.239,.291,.337,.061,TEAL,k.METAL)
	k.box(0.,1.652,.276,.167,.055,.023,PAPER,k.CHINA)
	k.box(0.,1.652,.276,.055,.167,.025,PAPER,k.CHINA)

func charts():
	for s in [-1,1]:
		for j in range(4 if s<0 else 3):
			place(-13.45+s*1.886,10.097+j*1.036,-90.*s)
			k.furnishing_slot="archive_"+str(s)+"_"+str(j)
			k.cabinet(0.,0.)
	workstation("proofs",-13.53,13.924,180.)
	wall_notice(-15.752,8.192,90.,"dispatch","STAFF",BLUE)

func bath(slot,x,z,yaw):
	# Both vanities sit on blind walls. A dogleg screen behind the WC
	# keeps the room private without taking width off the corridor.
	var start=k.furniture_rows.size()
	place(x, z, yaw)
	k.frame=k.frame.translated_local(Vector3(0.,0.,1.107))
	k.washroom(true)
	for j in range(start,k.furniture_rows.size()):k.furniture_rows[j].slot=slot+"_bath"
	var offset=-1.761 if slot=="patients" else 1.469
	place(x-1.094,z+offset)
	k.tag_item("clinic_screen","Vách ngăn vệ sinh","bath",slot,"porcelain",SOURCE+"bath")
	k.base(0.,.994,0.,2.011,1.988,.137,"80a297",k.PLASTIC,.017)
	k.box(0.,2.009,0.,2.114,.091,.183,STEEL,k.METAL)
	k.end_item()
	Med.poster(k,x if slot=="patients" else -1.882,z+offset+(-1.48 if slot=="patients" else 1.48),yaw,1)

func office():
	workstation("physician",-18.226,-1.856,180.)
	place(-17.124,-3.852)
	k.furnishing_slot="family_files"
	k.cabinet(0.,0.)
	place(-19.435,-.389)
	k.furnishing_slot="guest_chair"
	k.chair(0.,0.)
	Med.scale(k,-19.994,2.71,-161.)
	Med.poster(k,-16.083,.684,-90.,0)
	wall_notice(-16.141,-1.867,-90.,"schedule","CARE",TEAL)

func examination(i):
	var x=-13.65+i*4.75
	k.furnishing_slot="exam_"+str(i)
	var side=-1 if i==1 else 1
	Med.exam(k,x+.964*side,-1.256,0.,[TEAL,"5c7890","af7e5c"][i])
	Med.lamp(k,x+1.746*side,-2.187,-90.*side)
	Med.sink(k,x-.904*side,-4.058,0.)
	Med.cabinet(k,x+.868*side,-4.213)
	Med.poster(k,[-15.918,-6.602,-6.438][i],-1.74,90.*side,i%2)
	if i==2:
		Med.trolley(k,x-1.917*side,-.157,90.*side)
	else:
		Med.scale(k,x-1.862*side,-.557)
	place(x-1.759*side,2.253,-90.*side)
	k.furnishing_slot="parent_"+str(i)
	k.chair(0.,0.)
	Med.clock(k,x+1.546*side,3.518,180.)

func nursing():
	counter("triage",2.222,-.424,-90.,4.513,"CARE")
	workstation("triage_desk",3.165,-.337,90.)
	Med.trolley(k,7.61,-3.52,-90.)
	Med.cabinet(k,7.122,3.193,180.)
	Med.scale(k,7.864,1.786,-90.)
	Med.clock(k,3.07,-4.516)
	Med.poster(k,8.317,-2.385,-90.,0)

func emergency():
	k.furnishing_slot="casualty"
	# Two independent treatment bays with raised rails, oxygen, task
	# lights and a folding curtain. Leave the middle stretcher run clear.
	Med.stretcher(k,11.44,-2.724)
	Med.bed(k,17.876,-2.72,0.,"47757e")
	Med.monitor(k,10.248,-3.44,9.)
	Med.iv(k,12.188,-3.381)
	Med.oxygen(k,9.281,-4.039)
	Med.lamp(k,11.26,-4.055)
	Med.curtain(k,13.114,-2.691,90.,"86aaa8")
	Med.monitor(k,16.668,-3.341,12.)
	Med.iv(k,18.696,-3.361)
	Med.oxygen(k,19.482,-3.796)
	Med.trolley(k,19.978,-1.775,-90.)
	Med.viewer(k,17.777,-4.518)
	Med.clock(k,11.404,-4.518)
	Med.cabinet(k,9.464,3.19,180.)
	Med.fridge(k,10.813,3.031,180.)
	Med.sink(k,12.311,3.077,180.)
	Med.trolley(k,16.805,2.838,184.)
	Med.wheelchair(k,19.529,2.524,-156.)
	Med.poster(k,18.353,3.518,180.,1)

func observation():
	k.furnishing_slot="ward"
	for i in 3:
		var x=12.21+i*3.311
		Med.bed(k,x,13.643,180.,[BLUE,"477479","739297"][i])
		Med.iv(k,x+.864,14.13)
		if i<2:Med.curtain(k,x+1.688,13.556,90.)
	Med.monitor(k,11.182,14.11,166.)
	Med.oxygen(k,17.624,14.419)
	Med.trolley(k,19.97,10.128,-90.)
	Med.sink(k,18.407,7.367)
	Med.cabinet(k,19.986,7.285)
	Med.wheelchair(k,12.243,7.873,21.)
	Med.clock(k,13.842,6.982)
	Med.poster(k,10.682,10.021,90.,0)

func breakroom():
	# Anchor the extractor and upper cupboard to the locker partition.
	# The west windows are full width and the corner table gets both views.
	place(-12.661,-11.721,-90.)
	k.furnishing_slot="canteen"
	k.kitchen(TEAL)
	k.frame=k.frame.translated_local(Vector3(1.065,.944,-.054))
	Kitchen.brew(k,RUST)
	place(-16.371,-12.697)
	k.table(2.377,1.178,.798)
	for j in 3:
		var facing=180. if j==0 else 0.
		var x=-16.358 if j==0 else -16.991 if j==1 else -15.842
		place(x,-12.697,facing)
		k.furnishing_slot="canteen_"+str(j)
		k.chair(0.,.992)
		k.mug(-.231,.798,.346,[TEAL,RUST,CREAM][j])
	place(-16.371,-12.697,-8.)
	k.tag_item("clinic_lunch","Bữa trưa của ca trực","kitchen","canteen","shift",SOURCE+"breakroom")
	k.box(0.,.809,0.,1.718,.022,.383,"b16d46",k.CLOTH)
	for side in [-1,1]:k.box(side*.681,.824,0.,.067,.009,.381,PAPER,k.CLOTH)
	k.box(-.43,.84,0.,.319,.044,.297,PAPER,k.CHINA,.012)
	for y in [.888,.96]:k.box(-.43,y,0.,.21,.052,.201,"d5a968",k.PACK,.014)
	k.box(-.43,.924,0.,.223,.022,.213,"81914c",k.PACK)
	k.box(.369,.972,0.,.233,.304,.18,"d9ab54",k.PACK,.013)
	k.box(.369,1.163,0.,.235,.079,.115,PAPER,k.PACK)
	k.box(.369,1.217,0.,.238,.029,.022,RUST,k.PACK)
	k.box(.369,.988,.097,.163,.127,.02,CREAM,k.PACK)
	k.box(.369,.988,.111,.078,.071,.011,"b5612e",k.PACK)
	k.end_item()
	Med.water(k,-19.558,-7.728,180.)
	Med.clock(k,-20.606,-8.742,90.)
	wall_notice(-12.22,-8.523,-90.,"lunch","BREAK",RUST)
	place(-19.988,-14.603)
	k.furnishing_slot="day_flowers"
	k.planter(0.,0.,0.,false)

func lockers():
	k.furnishing_slot="locker"
	place(-11.686,-11.994,90.)
	k.tag_item("clinic_locker","Dãy tủ nhân viên","utility","night_shift","teal",SOURCE+"lockers")
	k.hit(0.,.934,0.,4.399,1.868,.509)
	k.box(0.,.117,0.,4.276,.234,.46,k.IRON,k.METAL)
	k.box(0.,1.01,-.032,4.412,1.805,.456,TEAL,k.METAL)
	for i in 8:
		var x=(i-3.5)*.542
		k.box(x,1.018,.216,.512,1.739,.069,"6b9186" if i%3 else "719498",k.METAL)
		k.box(x,1.372,.253,.192,.089,.026,PAPER,k.PACK)
		k.box(x-.149,1.004,.281,.082,.189,.079,k.IRON,k.METAL)
		for j in 3:k.box(x,1.789-j*.068,.254,.327,.029,.021,k.IRON,k.METAL)
	k.end_item()
	place(-9.581,-12.44,90.)
	k.table(2.913,.514,.466)
	Med.poster(k,-9.104,-12.619,-90.,0)

func utility():
	k.furnishing_slot="wash"
	Med.sink(k,-7.625,-14.881)
	Med.cabinet(k,-8.613,-9.513,90.)
	Med.trolley(k,-6.419,-12.944,-90.)
	place(-8.624,-11.959,90.)
	k.tag_item("linen_trolley","Xe vải sạch","utility","linen","mint",SOURCE+"utility")
	k.hit(0.,.539,0.,1.273,1.078,.621)
	for s in [-1,1]:
		for t in [-1,1]:
			k.box(.551*s,.084,.226*t,.123,.168,.147,k.INK,k.PLASTIC)
			k.box(.551*s,.61,.226*t,.064,.912,.064,STEEL,k.METAL)
	for y in [.199,.607,1.039]:
		k.box(0.,y,0.,1.287,.065,.601,STEEL,k.METAL)
		for j in 2:
			for i in range(2 if y>1. else 3):
				k.box((j-.5)*.54,y+.085+i*.107,0.,.459,.107,.419,[CREAM,"b7d6d1","d5e0cc"][(i+j)%3],k.CLOTH,.03)
	k.end_item()

func laboratory():
	k.furnishing_slot="pathology"
	Med.fridge(k,2.436,-14.397)
	Med.sink(k,3.789,-14.902)
	Med.lab(k,5.602,-14.872)
	Med.cabinet(k,7.669,-14.947)
	Med.trolley(k,8.491,-10.4,-90.)
	Med.poster(k,1.886,-12.056,90.,1)
	Med.clock(k,9.018,-12.671,-90.)
	place(5.216,-14.003)
	k.chair(0.,0.)
	workstation("laboratory",2.413,-9.26,90.)
	wall_notice(8.95,-8.724,-90.,"specimen","CARE",TEAL)

func stores():
	k.furnishing_slot="stock"
	for i in 3:
		Med.pharmacy(k,9.513,-9.344-i*1.892,90.)
	Med.fridge(k,10.494,-14.825)
	Med.cabinet(k,12.121,-14.959)
	Med.cabinet(k,13.583,-14.959)
	Med.trolley(k,14.335,-9.467,-90.)
	place(14.412,-12.789,-90.)
	k.table(2.089,.886,.829)
	k.tag_item("medical_relief","Hộp vật tư","utility","donations","shipment",SOURCE+"stores")
	for j in 3:
		var x=(j-1)*.601
		var h=.319 if j>0 else .443
		k.box(x,.829+h*.5,0.,.562,h,.51,"c69a6b",k.PACK,.012)
		k.box(x,.834+h,0.,.106,.021,.527,PAPER,k.PACK)
		k.box(x,.94,.265,.267,.142,.024,CREAM,k.PACK)
		k.box(x,.94,.279,.164,.037,.01,TEAL,k.PACK)
	k.end_item()

func radiology():
	k.furnishing_slot="xray"
	Med.exam(k,17.652,-13.312,0.,"93a6a1")
	Med.viewer(k,20.607,-11.415,-90.)
	Med.cabinet(k,15.485,-8.538,90.)
	Med.curtain(k,19.51,-8.61,0.,BLUE)
	Med.wheelchair(k,20.012,-13.651,-118.)
	place(16.334,-13.56)
	k.tag_item("radiography","Cột chụp phim","office","xray","swing",SOURCE+"radiology")
	k.hit(0.,1.129,0.,.74,2.258,1.661)
	k.box(0.,.072,0.,.74,.144,1.661,STEEL,k.METAL)
	k.box(0.,1.203,0.,.38,2.131,.474,"a6b4a7",k.METAL,.028)
	k.box(0.,1.244,.238,.116,1.894,.053,k.IRON,k.METAL)
	k.box(0.,2.041,0.,.573,.419,.624,BLUE,k.METAL,.03)
	k.box(.746,2.052,0.,1.091,.203,.252,STEEL,k.METAL)
	k.box(1.313,1.938,0.,.663,.487,.519,CREAM,k.PLASTIC,.035)
	k.box(1.313,1.607,0.,.346,.206,.392,k.IRON,k.METAL)
	k.box(1.313,1.53,0.,.414,.097,.453,"577775",k.METAL)
	k.box(1.313,1.92,.267,.42,.144,.039,BLUE,k.PLASTIC)
	k.end_item()

func evacuation():
	# These props stay out of the permanent contact grid and the far
	# shell. The two arrangements are held in a separate layer so only
	# the colliders belonging to the current era are usable.
	var was=k.stamp
	k.stamp=false
	k.layer="before_shift"
	var start=k.solid.get_child_count()
	k.furnishing_slot="waiting_before"
	Med.waiting(k,-6.951,11.882,180.,BLUE)
	Med.pharmacy(k,14.641,-10.841,-90.)
	for j in range(start,k.solid.get_child_count()):k.dayshift.append(k.solid.get_child(j))
	k.layer="after_shift"
	start=k.solid.get_child_count()
	k.furnishing_slot="triage_after"
	Med.stretcher(k,-7.59,9.158,81.)
	Med.iv(k,-8.034,9.971)
	Med.waiting(k,-8.845,12.613,-21.,BLUE)
	for j in range(start,k.solid.get_child_count()):k.nightshift.append(k.solid.get_child(j))
	place(-9.39,9.121,27.)
	for i in 2:
		k.box(0.,.191+.357*i,0.,.633,.357,.537,"b89363",k.PACK,.01)
		k.box(0.,.188+.357*i,.279,.329,.14,.027,CREAM,k.PACK)
		k.word("RX",0.,.184+.357*i,.299,.016,TEAL,0.)
	place(2.265,11.029,-90.)
	k.box(0.,1.486,0.,1.143,.778,.071,UMBER,k.WOOD,.014)
	k.box(0.,1.469,.041,1.043,.657,.021,PAPER,k.PACK)
	k.word("CLOSED",0.,1.595,.064,.023,RUST,0.)
	for i in 3:k.box(-.031*i,1.421-.077*i,.065,.664-.063*i,.029,.013,k.IRON,k.PACK)
	for i in 8:
		place(1.233+sin(i*2.3)*.545,9.47+.309*i,i*68.)
		k.box(0.,.012,0.,.289,.023,.36,PAPER,k.print_face(13,k.PACK,Med.TOP))
	place(12.4,-10.33,16.)
	for j in 5:
		var x=1.379*cos(.866*j)
		k.box(x,.053,-.371*j,.452,.106,.398,"c7a776",k.PACK)
		k.box(x,.112,-.371*j,.26,.018,.161,CREAM,k.PACK)
	k.layer="decor"
	k.stamp=was

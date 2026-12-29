extends RefCounted
## Slate Run Stone. The clerk faced the weighbridge and kept carbon copies
## behind her. The east side served the last shift. No wall-mounted items.
const SOURCE="../../world/slate_office_fit.gd::"
const GREEN="466659"
const SLATE="47585a"
const CLAY="994733"
const IVORY="e6d4a7"
const PAPER="e2cb8e"

static func furnish(b):
	var saved=b.frame
	var previous=b.furnishing_slot
	var section=b.layer
	b.layer="decor"
	b.furnishing_slot="weigh_clerk"
	b.at(-3.36,0,1.24)
	b.table(3.16,1.053,.814)
	b.at(-3.35,0,.265,180.)
	b.chair(0,0)
	b.at(-4.368,.814,1.389,180.)
	indicator(b)
	b.at(-3.33,.814,1.137,180.)
	tickets(b)
	b.at(-2.321,.814,1.288,180.)
	radio(b)
	b.furnishing_slot="scale_archive"
	b.at(-3.94,0,-2.587)
	b.chest(2.24,3)
	b.at(-4.013,.934,-2.573)
	archive(b)
	b.furnishing_slot="shift_table"
	b.at(3.292,0,.619)
	b.table(1.969,.994,.793)
	for i in [-1,1]:
		b.furnishing_slot="shift_north" if i<0 else "shift_south"
		b.at(3.292+.273*i,0,.619+i*.933,180. if i<0 else 0.)
		b.chair(0,0)
		b.at(3.292,.793,.619)
		b.mug(.582*i,0,.205*i,b.LINEN if i<0 else b.WINE)
	b.at(3.224,.793,.711,9.)
	lunch(b)
	b.at(2.064,0,-2.522)
	sink(b)
	b.at(4.192,0,-2.551)
	lockers(b)
	b.at(2.099,0,-3.076)
	b.tag_item("slate_hooks","Giá treo ca tráng men","kitchen","sink","hooks",SOURCE+"furnish","Góc nghỉ")
	b.box(0,1.903,.121,1.489,.083,.295,"785237",b.WOOD,.01)
	for x in [-.563,.563]:
		b.box(x,1.781,.038,.086,.218,.095,b.IRON,b.METAL)
	for j in 3:
		var x=-.37+j*.37
		var color=[IVORY,CLAY,GREEN][j]
		b.box(x,1.813,.166,.035,.134,.033,b.IRON,b.METAL)
		b.box(x+.046,1.759,.166,.112,.025,.025,b.IRON,b.METAL)
		if j==1:continue
		b.box(x+.013,1.714,.171,.084,.134,.031,color,b.CHINA,.015)
		b.box(x+.013,1.717,.191,.045,.082,.018,b.INK,b.METAL)
		b.box(x+.124,1.675,.161,.158,.193,.165,color,b.CHINA,.019)
		b.box(x+.124,1.774,.161,.177,.024,.177,b.INK,b.METAL)
	b.end_item()
	b.at(.055,0,-3.073)
	b.tag_item("slate_roster","Bảng ca trực cuối cùng","office","shift_card","1989",SOURCE+"furnish","Góc nghỉ")
	b.box(0,1.638,0,1.484,1.087,.066,"674631",b.WOOD,.015)
	b.box(0,1.638,.047,1.38,.98,.042,"a37c50",b.CLOTH)
	b.box(0,1.959,.08,1.249,.235,.019,GREEN,b.METAL)
	b.word("SHIFT 89",0,1.959,.103,.022,IVORY,0.)
	for j in 3:
		var x=(j-1)*.422
		b.box(x,1.486,.078,.358,.516,.016,IVORY if j!=1 else PAPER,b.CLOTH)
		for i in 5:b.box(x-.02,1.615-.061*i,.093,.202+((i+j)%3)*.041,.02,.012,SLATE)
		b.box(x,1.712,.101,.045,.044,.023,CLAY,b.METAL)
	b.end_item()
	b.frame=saved
	b.layer=section
	b.furnishing_slot=previous

static func indicator(b):
	b.tag_item("slate_indicator","Đầu cân xe tải","utility","dial","beam",SOURCE+"indicator","Bàn cân")
	b.box(0,.045,0,.827,.089,.451,SLATE,b.METAL,.013)
	b.box(0,.266,-.043,.709,.408,.298,GREEN,b.METAL,.026)
	b.box(0,.302,.115,.654,.236,.043,b.INK,b.METAL,.009)
	b.box(0,.302,.144,.592,.183,.023,IVORY,b.CHINA,.006)
	for j in 13:
		var h=.062 if j%3==0 else .032
		b.box((j-6)*.043,.366-h*.5,.158,.013,h,.009,b.INK,b.METAL)
	b.box(-.232,.281,.168,.022,.133,.014,CLAY,b.METAL)
	b.box(0,.138,.137,.521,.044,.058,b.INK,b.METAL,.005)
	b.box(.073,.138,.182,.109,.076,.054,b.SILVER,b.METAL,.008)
	b.box(.367,.259,0,.098,.119,.126,b.INK,b.PLASTIC,.012)
	b.end_item()

static func tickets(b):
	b.tag_item("slate_tickets","Phiếu cân và dấu tay","office","ticket_book","carbon",SOURCE+"tickets","Bàn cân")
	b.box(0,.018,0,.792,.036,.542,"514b39",b.CLOTH,.008)
	for i in 3:
		b.box(-.105+i*.011,.048+i*.019,.041,.421,.018,.276,[PAPER,"b9c3b6",IVORY][i],b.CLOTH,.003)
	for j in 3:
		b.box(-.14,.097,.029+j*.047,.215,.005,.012,SLATE,b.CLOTH)
	b.box(.053,.097,-.031,.083,.007,.044,CLAY,b.CLOTH)
	b.box(-.083,.104,.174,.399,.026,.037,"95754a",b.METAL,.004)
	b.box(.257,.069,.115,.184,.067,.147,b.INK,b.METAL,.007)
	b.box(.257,.106,.115,.153,.012,.112,CLAY,b.CLOTH)
	b.box(.257,.054,-.109,.175,.039,.113,b.INK,b.PLASTIC,.004)
	b.box(.257,.088,-.109,.186,.039,.12,b.OAK,b.WOOD,.006)
	b.box(.257,.149,-.109,.053,.107,.053,b.CEDAR,b.WOOD,.007)
	b.box(.257,.211,-.109,.101,.068,.099,b.WALNUT,b.WOOD,.017)
	b.end_item()

static func radio(b):
	b.tag_item("slate_dispatch","Bộ đàm điều xe","utility","dispatch","base",SOURCE+"radio","Bàn cân")
	b.box(0,.125,0,.578,.251,.347,SLATE,b.METAL,.016)
	b.box(0,.123,.175,.527,.194,.033,b.INK,b.METAL,.006)
	for j in 5:b.box(-.141,.061+.031*j,.195,.162,.012,.014,"817c69",b.METAL)
	b.box(.114,.161,.196,.188,.067,.017,"ad8853",b.CHINA,.004)
	b.box(.079,.161,.207,.017,.063,.011,CLAY,b.METAL)
	for x in [.061,.177]:b.box(x,.077,.215,.061,.065,.062,b.SILVER,b.METAL,.009)
	b.box(-.222,.484,-.093,.028,.496,.026,SLATE,b.METAL)
	b.box(-.345,.132,.01,.133,.223,.111,b.INK,b.PLASTIC,.019)
	for j in 3:b.box(-.346,.149+j*.021,.071,.079,.009,.017,b.IRON,b.METAL)
	b.box(-.179,.017,.044,.353,.028,.033,b.INK,b.PLASTIC)
	b.end_item()

static func archive(b):
	b.tag_item("slate_carbon_box","Hộp lưu cuống phiếu","office","archive","two",SOURCE+"archive","Bàn cân")
	for i in 2:
		var x=-.48+.954*i
		b.box(x,.198,0,.812,.396,.469,"aa8457",b.PACK,.008)
		b.box(x,.406,0,.846,.079,.497,"c69d68",b.PACK,.008)
		b.box(x,.253,.241,.329,.152,.018,IVORY,b.CLOTH)
		b.box(x,.274,.254,.198,.022,.012,SLATE,b.CLOTH)
		b.box(x,.222,.254,.12,.025,.012,CLAY if i else GREEN,b.CLOTH)
	b.end_item()

static func lunch(b):
	b.tag_item("slate_lunch","Hộp cơm ca mỏ","kitchen","shift","enamel",SOURCE+"lunch","Góc nghỉ")
	b.box(0,.113,0,.468,.225,.277,GREEN,b.METAL,.021)
	b.box(0,.246,0,.478,.076,.291,SLATE,b.METAL,.016)
	for s in [-1,1]:
		b.box(s*.129,.211,.148,.048,.092,.027,b.SILVER,b.METAL,.005)
		b.box(s*.088,.314,0,.031,.069,.039,b.INK,b.PLASTIC,.005)
	b.box(0,.355,0,.207,.032,.041,b.INK,b.PLASTIC,.006)
	b.end_item()

static func sink(b):
	b.tag_item("slate_washstand","Chậu rửa ca mỏ","kitchen","wash","enamel",SOURCE+"sink","Góc nghỉ")
	b.hit(0,.472,0,1.342,.944,.765)
	b.box(0,.405,0,1.241,.81,.686,SLATE,b.METAL,.016)
	for s in [-1,1]:
		b.box(s*.304,.447,.355,.585,.665,.048,GREEN,b.METAL,.009)
		b.box(s*.077,.649,.401,.049,.176,.06,b.SILVER,b.METAL,.007)
		b.box(s*.536,.866,0,.28,.131,.764,IVORY,b.CHINA,.013)
		b.box(0,.866,s*.307,.795,.131,.148,IVORY,b.CHINA,.011)
		b.box(s*.16,.976,-.301,.081,.101,.081,b.SILVER,b.METAL,.009)
	b.box(0,.816,0,.811,.029,.475,"64716d",b.METAL)
	b.box(.035,.835,-.072,.093,.013,.093,b.INK,b.METAL,.008)
	b.box(0,1.069,-.312,.065,.294,.065,b.SILVER,b.METAL,.008)
	b.box(0,1.195,-.164,.068,.067,.32,b.SILVER,b.METAL,.008)
	b.box(0,1.151,-.013,.068,.094,.073,b.SILVER,b.METAL,.008)
	b.end_item()

static func lockers(b):
	b.tag_item("slate_lockers","Tủ đồ thợ đá","utility","crew","three",SOURCE+"lockers","Góc nghỉ")
	b.hit(0,.972,0,1.827,1.944,.744)
	b.box(0,.071,0,1.686,.142,.617,b.INK,b.METAL,.009)
	b.box(0,1.028,0,1.811,1.78,.68,SLATE,b.METAL,.012)
	b.box(0,1.932,0,1.842,.055,.729,"798780",b.METAL,.008)
	for i in 3:
		var x=(i-1)*.591
		b.box(x,1.025,.352,.567,1.728,.063,["667b74","596f68","78837a"][i],b.METAL,.009)
		for j in 4:b.box(x,1.605+j*.055,.392,.32,.022,.022,"384b46",b.METAL)
		b.box(x,1.46,.397,.19,.08,.029,IVORY,b.METAL,.004)
		b.box(x-.186,.937,.405,.077,.254,.059,b.INK,b.METAL,.008)
		b.box(x-.177,.955,.448,.048,.161,.048,b.SILVER,b.METAL,.006)
	b.end_item()

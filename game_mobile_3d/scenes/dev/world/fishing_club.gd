extends "homestead.gd"
## Members keep their rods by the door; the south wall opens over the water.
const SOURCE="../../world/fishing_club.gd::"
const FIR="26483e"
const BRASS_PIN="edb147"
const OAR="bb7343"
const BONE_WHITE="efe2bf"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Hiên câu lạc bộ",0.,4.8],["Cần câu",-1.4,.94],["Bàn thắt mồi",1.25,.31],["Ra cầu gỗ",0.,-1.88]]
	yaw_stops=[0.,90.,-90.,0.]
	shots=[["Bảng hội",6.,3.4,13.,0.,2.,2.],["Tủ cần",.29,1.58,-.8,-3.,1.27,1.02],["Bàn thắt mồi",.56,1.54,1.42,3.,1.02,.12],["Cửa sau",.03,1.55,1.97,0.,1.,-4.83],["Giường trực",-.6,1.57,1.77,-2.6,.89,-1.39]]

func build_plan():
	trim="ddc499"
	accent=FIR
	paper="c49365"
	envelope([[-2.07,1.56,1.02],[0.,1.67],[2.07,1.56,1.02]],
		[[-2.13,1.81,.92],[0.,1.71],[2.13,1.81,.92]],
		[[-1.37,1.57,1.27]],[[.35,2.16,1.08]])
	cap()
	zone(-1.81,0.,3.62,5.7,"Góc nghỉ")
	zone(1.81,0.,3.62,5.7,"Bàn thắt mồi")

func approach(face):
	for i in 5:
		box(0,-.001,face+.309+i*.616,1.73,.032,.58,"a99473",WOOD,.009)

func build_entry():
	super.build_entry()
	layer="outside"
	at(0,0,depth+1.804)
	box(0,2.655,0,3.41,.594,.114,OAR,WOOD,.019)
	box(0,2.66,.072,3.254,.502,.051,FIR,WOOD,.011)
	word("WEST POND",0,2.656,.103,.052,BONE_WHITE,0.)
	for s in [-1,1]:
		box(s*1.391,2.649,.11,.136,.129,.029,BRASS_PIN,METAL,.009)
		box(s*1.26,2.52,-.279,.153,.137,.516,OAR,WOOD,.012)
		box(s*2.66,2.587,-.534,1.76,.142,.125,trim,WOOD,.014)
		box(s*2.66,2.58,-.457,.65,.224,.054,OAR,WOOD,.012)
		box(s*2.66,2.351,-.32,.066,.38,.066,IRON,METAL)
		box(s*2.66,2.189,-.32,.347,.112,.347,FIR,METAL,.021)
		box(s*2.66,2.045,-.32,.217,.194,.217,BULB,CHINA,.019,1.38)
		emitter(s*2.66,1.924,-.32,3.83,.9,3)
	at(0,0,-depth,180.)
	for i in 5:
		box(0,-.052,.228*i+.048,2.28,.131,.218,"987456",WOOD,.009)
	for s in [-1,1]:
		box(s*1.026,.393,.587,.108,.866,.109,WALNUT,WOOD,.013)
		box(s*1.026,.858,.587,.138,.112,.994,HONEY,WOOD,.014)
		box(s*2.14,2.61,.28,.474,.251,.254,FIR,METAL,.012)
		box(s*2.14,2.451,.287,.331,.086,.188,BULB,CHINA,.012,1.4)
		emitter(s*2.14,2.19,.434,4.,.81,3)

	at(-2.13,0,-depth-.235,180.)
	tag_item("pond_lifebuoy","Phao cứu hộ","utility","pier","1996",SOURCE+"build_entry")
	box(0,.51,0,.204,.728,.114,FIR,WOOD,.009)
	var hook=frame
	for j in 12:
		var t=PI*j/6.
		frame=hook*Transform3D(Basis(Vector3.BACK,t),Vector3(0,.517,.083))
		box(0,.305,0,.179,.139,.133,"c34928" if j%3 else BONE_WHITE,CLOTH,.019)
	frame=hook
	end_item()
	# Two paddles dry below the east eave, sheltered behind the corner.
	at(-width-.277,0,1.14,-90.)
	tag_item("pond_oars","Mái chèo gỗ tần bì","utility","bank","pair",SOURCE+"build_entry")
	for s in [-1,1]:
		box(.71*s,1.591,0,.101,.998,.265,FIR,WOOD,.009)
		box(-.269*s,1.559+s*.259,.178,1.924,.086,.083,HONEY,WOOD,.013)
		box(.878*s,1.559+s*.259,.175,.614,.242,.081,OAR,WOOD,.013)
		box(1.146*s,1.559+s*.259,.176,.092,.246,.091,BRASS_PIN,METAL,.008)
		box(-1.239*s,1.559+s*.259,.176,.094,.186,.092,HONEY,WOOD,.009)
		for dy in [1.211,1.729]:box(.71*s,dy,.152,.064,.077,.213,IRON,METAL,.008)
	end_item()

func fit():
	fitted=true
	layer="decor"
	furnishing_slot="watch"
	at(-2.68,0,-1.27,0.)
	bed(DENIM,1.27)
	at(-1.512,0,-2.17)
	chest(.788,2)
	lamp(.691)
	at(-2.974,0,1.486,90.)
	rack()
	at(-width+.23,0.,1.13,90.)
	tag_item("pond_champion","Cá vô địch hội câu năm 1988","utility","bass","local",SOURCE+"fit")
	tagged.shell_attachment=shell_ready
	box(0,2.526,0,1.83,.54,.098,WALNUT,WOOD,.023)
	box(0,2.532,.066,1.741,.465,.068,FIR,WOOD,.012)
	for j in 9:
		var hh=[.095,.198,.227,.259,.264,.225,.181,.133,.081][j]
		var x=.436-.116*j
		box(x,2.557,.143,.117,hh,.119,"86a070" if j%2 else "658a6e",WOOD,.009)
		box(x,2.557-hh*.347,.199,.113,hh*.268,.038,BONE_WHITE,WOOD,.005)
	for s in [-1,1]:box(-.604,2.567+.074*s,.144,.219,.124,.092,OAR,WOOD,.012)
	box(.333,2.601,.204,.056,.051,.035,INK,WOOD,.005)
	box(-.032,2.699,.141,.37,.071,.077,OAR,WOOD,.009)
	box(-.03,2.352,.118,.57,.069,.032,BRASS_PIN,METAL,.006)
	end_item()
	at(2.91,0,-.132,-90.)
	table(2.86,.922,.844)
	at(2.92,.844,.123,-90.)
	fly_box()
	at(2.11,0.,.197,-90.)
	chair(0.,0.)
	at(2.92,.844,-.81,-90.)
	mug(0,0,0,MOSS)
	at(2.908,0,2.083,180.)
	cooler()
	at(0,0,0)
	quilt(0,0,2.11,3.41,MOSS,LINEN)

func rack():
	tag_item("rod_stand","Giá cần câu máy","utility","club","cork",SOURCE+"rack")
	hit(0,.882,0,1.624,1.764,.49)
	for y in [.085,.82]:
		box(0,y,0,1.681,.114,.428 if y<.3 else .166,HONEY,WOOD,.017)
	for s in [-1,1]:box(.755*s,.578,-.06,.111,1.152,.176,WALNUT,WOOD,.011)
	for i in 5:
		var x=(i-2)*.284
		var shade=[FIR,WINE,IRON,FIR,OAR][i]
		var length=1.78+i*.103
		box(x,.341,.011,.073,.43,.073,"bf8851",WOOD,.013)
		box(x,length*.5+.25,.011,.032,length-.5,.032,shade,METAL,.007)
		box(x,.421,.107,.074,.049,.171,IRON,METAL,.004)
		box(x,.449,.192,.127,.141,.121,"99978a",METAL,.025)
		box(x,.55,.192,.108,.068,.097,shade,METAL,.013)
		for j in 4:
			var y=.937+j*(length-.962)/3.
			box(x,y,.039,.043,.034,.091,BRASS_PIN,METAL,.006)
	end_item()

func fly_box():
	tag_item("fly_tying","Hộp mồi giả và ê tô","utility","flies","trout",SOURCE+"fly_box")
	box(0,.056,0,.636,.105,.39,FIR,METAL,.014)
	box(0,.111,0,.601,.029,.351,"80634b",WOOD,.006)
	box(0,.242,-.172,.626,.292,.043,FIR,METAL,.009)
	box(0,.245,-.147,.527,.198,.014,LINEN,CLOTH,.004)
	for j in range(-1,2):
		box(j*.151,.147,0,.016,.039,.321,trim,WOOD)
	for i in 4:
		for j in 3:
			box((i-1.5)*.148,.145,.095*(j-1),.098,.039,.057,[BRASS_PIN,WINE,BONE_WHITE,MOSS][(i+j)%4],CLOTH,.008)
	box(.537,.028,0,.232,.056,.207,IRON,METAL,.011)
	box(.537,.171,0,.047,.315,.048,"97958b",METAL,.007)
	box(.491,.336,0,.194,.069,.057,IRON,METAL,.012)
	box(.386,.34,0,.066,.043,.036,WINE,CLOTH,.008)
	end_item()

func cooler():
	tag_item("catch_chest","Thùng giữ lạnh","utility","latch","brick",SOURCE+"cooler")
	hit(0,.304,0,.925,.608,.591)
	box(0,.243,0,.912,.486,.587,"a34835",PLASTIC,.035)
	box(0,.539,0,.947,.118,.62,BONE_WHITE,PLASTIC,.029)
	box(0,.466,.317,.163,.171,.05,WALNUT,PLASTIC,.009)
	for s in [-1,1]:
		box(s*.485,.317,0,.077,.192,.334,BONE_WHITE,PLASTIC,.009)
		box(s*.51,.312,0,.038,.09,.197,INK,METAL)
	end_item()

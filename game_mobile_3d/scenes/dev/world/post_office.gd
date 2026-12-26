extends "homestead.gd"
## Oak Lane branch. Public box lobby, parcel counter, workroom and rear dispatch.
const BLUE="25455f"
const BRASS="ca9b5b"
const LIMESTONE="ddc9a7"
const SOURCE="../../world/post_office.gd::"
func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Lối vào",0.,8.5],["Hòm thư",-3.9,2.65],["Quầy gửi",2.7,2.65],["Phân loại",.52,-1.3],["Cửa giao hàng",-3.45,-6.55]]
	yaw_stops=[0.,0.,0.,0.,180.]
	shots=[["Oak Lane",11,6,21,0,2,0],["Hộp thư",-.4,1.63,3.86,-3.8,1.2,1.4],["Bưu kiện",.9,1.61,3.6,4.,1.,1.1],["Phòng phân loại",2.,1.59,-1.68,-3.,1.4,-4.5]]

func build_plan():
	accent=BLUE
	trim=LIMESTONE
	paper="dfd6bc"
	envelope([[-4.54,2.93,.81],[0.,1.95],[4.54,2.93,.81]],
		[[-2.33,1.14,1.39],[3.45,1.81]],
		[[-2.43,2.41,1.26]],
		[[-3.18,2.37,1.14],[2.9,2.69,.93]])
	layer="walls"
	at(0,0,0)
	# Transom over the counter, pass-through on the clerk side.
	base(-4.26,1.49,1.21,5.94,2.98,.19,paper,CLOTH)
	base(3.95,2.637,1.21,6.56,.66,.19,paper,CLOTH)
	for x in [.81,4.,7.08]:base(x,1.673,1.21,.23,1.292,.21,WALNUT,WOOD)
	box(3.94,2.33,1.337,6.58,.21,.13,BLUE,WOOD,.015)
	partition(-5.2,-1.86,90.,6.14,-1.76)
	zone(-3.8,3.1,7.6,3.75,"Sảnh hòm thư")
	zone(3.7,3.1,7.4,3.75,"Gửi bưu phẩm")
	zone(-6.3,-1.9,2.2,6.19,"Kho bao thư")
	zone(-1.83,-1.9,6.6,6.19,"Phân loại")
	zone(4.4,-1.9,5.8,6.19,"Văn phòng")
	cap()

func build_entry():
	at(0,0,depth)
	layer="roof"
	box(0,2.94,1.29,6.02,.243,2.67,LIMESTONE,STONE,.02)
	box(0,3.095,1.29,6.22,.106,2.85,BLUE,METAL,.017)
	box(0,3.52,2.41,6.01,.86,.29,BLUE,METAL,.021)
	word("POST OFFICE",0,3.55,2.59,.076,CREAM,.28)
	box(0,3.139,2.576,5.96,.058,.08,BRASS,METAL,.006)
	box(0,2.57,2.36,5.26,.52,.26,LIMESTONE,STONE,.01)
	word("SYCAMORE FORK",0,2.57,2.515,.043,BLUE,0.)
	box(0,2.752,1.3,.81,.123,.52,BULB,CHINA,.012,1.6)
	emitter(0,2.42,1.23,5.,1.4,3)
	layer="outside"
	for side in [-1,1]:
		var x=2.447*side
		base(x,.312,2.33,.69,.624,.69,"ae8c6f",STONE)
		base(x,1.697,2.33,.509,2.15,.505,paint,BRICK)
		for h in [.659,2.702]:box(x,h,2.33,.69,.162,.69,LIMESTONE,STONE,.012)
		box(4.9*side,3.041,.21,5.3,.29,.32,LIMESTONE,STONE,.018)
		box(4.9*side,.502,.215,5.,.124,.213,LIMESTONE,STONE,.007)
	box(0,-.08,1.79,15.6,.172,3.59,"bcaf98",STONE,.009)
	at(0,0,0)
	box(0,-.06,9.84,2.62,.13,2.32,"cabc9f",STONE,.005)
	# Staff dispatch landing and roll-up shade.
	box(-3.45,-.06,-6.3,4.2,.14,2.5,"aba599",STONE,.01)
	box(-3.45,2.66,-6.13,4.32,.16,2.23,BLUE,RIB,.019)
	for x in [-5.38,-1.52]:base(x,1.3,-7.03,.149,2.6,.149,IRON,METAL)
	at(-4.94,0,7.41)
	tag_item("collection_box","Thùng nhận thư","utility","front","navy",SOURCE+"collection")
	for i in [-1,1]:
		for j in [-1,1]:box(.299*i,.173,.241*j,.08,.33,.093,IRON,METAL,.01)
	base(0,.722,0,.8,.837,.696,BLUE,METAL,.032)
	for j in 3:box(0,1.157+.071*j,0,.81-j*.065,.094,.694-j*.158,BLUE,METAL,.019)
	box(0,1.079,.351,.65,.109,.022,INK,METAL)
	box(0,1.137,.391,.695,.042,.1,SILVER,METAL,.007)
	box(0,.78,.355,.396,.295,.019,MILK,PACK)
	for i in 3:box(0,.828-.055*i,.368,.279,.022,.012,BLUE,PACK)
	end_item()

func build_wing():
	layer="outside"
	at(4.85,.006,6.08)
	tag_item("mail_bench","Ghế chờ hiên","living","porch","slats",SOURCE+"bench")
	for x in [-1.07,1.07]:
		for z in [-.22,.22]:box(x,.215,z,.128,.43,.12,BLUE,METAL,.01)
		box(x,.711,-.221,.128,.66,.126,BLUE,METAL,.01)
		box(x,.672,0,.152,.078,.635,BLUE,METAL,.009)
		box(x,.521,.225,.125,.31,.122,BLUE,METAL,.01)
	for j in 4:box(0,.443,j*.151-.22,2.63,.087,.134,HONEY,WOOD,.009)
	for j in 3:box(0,.62+j*.17,-.138,2.63,.14,.071,OAK,WOOD,.008)
	hit(0,.52,0,2.63,1.04,.626)
	end_item()
	at(0,0,0)
	for sign in [-1,1]:
		var px=1.62*sign
		box(px,1.63,depth+.189,.63,.815,.109,BLUE,METAL,.013)
		box(px,1.63,depth+.251,.51,.702,.032,MILK,PACK)
		for j in 5:box(px,1.411+.076*j,depth+.273,.356-.032*(j%3),.031,.016,BLUE,PACK)
		box(px,1.867,depth+.273,.413,.09,.016,RED,PACK)
	at(5.53,0,-2.15)
	tag_item("mail_cart","Xe đẩy túi thư","utility","dispatch","canvas",SOURCE+"cart")
	for x in [-.682,.682]:
		for z in [-.31,.31]:
			box(x,.123,z,.174,.227,.105,INK,METAL,.02)
			box(x,.24,z,.091,.135,.083,IRON,METAL)
			box(x,.653,z,.064,.781,.065,SILVER,METAL,.007)
		box(x,.656,0,.064,.61,.562,"b29b70",CLOTH,.012)
		box(x,1.035,0,.076,.074,.695,IRON,METAL,.011)
	for s in [-1,1]:
		box(0,.672,s*.31,1.312,.626,.042,"ae936a",CLOTH,.011)
		box(0,.993,s*.31,1.4,.077,.075,BLUE,METAL,.008)
	box(0,.321,0,1.54,.106,.811,BLUE,METAL,.013)
	hit(0,.55,0,1.54,1.,.81)
	end_item()

func age_lot():
	layer="wear"
	at(4.54,0,depth+.42)
	for j in 3:box(0,1.13+.396*j,0,3.4,.253,.113,CEDAR,WOOD,.013)
	layer="greenery"
	for j in 8:box(2.16+j*.24,.15,3.33,.29,.34+.16*sin(j),.37,MOSS,CLOTH)
	layer="story"
	at(0,0,0)
	for j in 7:box(1.5+.24*j,.021,3.65+.47*cos(j),.21,.015,.289,PAPERWHITE,PACK)
	box(-4.09,.377,2.46,1.3,.75,.81,OAK,WOOD,.022)
	word("RELIEF",-4.09,.45,2.884,.028,CREAM,0.)

func fit():
	fitted=true
	layer="decor"
	at(-4.24,0,1.5)
	tag_item("po_bank","Dãy hộp thư khóa","utility","lobby","brass",SOURCE+"bank")
	base(0,1.24,0,5.36,2.46,.38,WALNUT,WOOD)
	for j in 5:
		for i in 12:
			var x=-2.398+i*.436
			var y=.464+.379*j
			box(x,y,.21,.418,.359,.064,BRASS if (i+j)%3 else "aa7d44",METAL,.009)
			box(x-.064,y+.038,.25,.165,.075,.019,PAPERWHITE,PACK)
			box(x+.126,y,.257,.054,.063,.036,INK,METAL,.006)
	box(0,2.44,.237,5.51,.135,.154,HONEY,WOOD,.011)
	end_item()
	for i in 2:
		at(2.401+3.1*i,0,1.22)
		var slot="counter-"+str(i)
		tag_item("post_counter","Quầy bưu điện","office",slot,"oak",SOURCE+"counter")
		base(0,.473,0,3.009,.946,.882,OAK,WOOD)
		box(0,.982,0,3.067,.091,1.04,LIMESTONE,STONE,.014)
		for j in 3:box(-.96+.96*j,.49,.452,.883,.702,.04,WALNUT,WOOD,.012)
		box(0,.12,.46,3.,.2,.068,BLUE,WOOD)
		end_item()
		if i==0:
			tag_item("scale","Cân bưu phẩm","office",slot,"dial",SOURCE+"scale")
			box(0,1.135,0,.491,.216,.421,BLUE,METAL,.021)
			box(0,1.267,0,.57,.061,.455,SILVER,METAL,.01)
			box(0,1.149,.216,.34,.112,.019,INK,GLAZE)
			box(0,1.156,.231,.16,.027,.01,"b7edba",PLASTIC)
			end_item()
		else:
			furnishing_slot=slot
			computer(0,1.028,0,true)
	at(4.37,0,-4.37)
	furnishing_slot="clerk"
	desk()
	at(-.4,0,-4.32)
	furnishing_slot="sort"
	table(3.25,1.04,.81)
	tag_item("sorting","Ô phân loại thư","office","sort","elm",SOURCE+"sort")
	hit(0,1.44,-.19,3.1,1.26,.61)
	for j in 4:box(0,.86+.39*j,-.19,3.1,.086,.61,HONEY,WOOD,.009)
	for i in 7:box(-1.5+i*.5,1.45,-.19,.081,1.19,.607,OAK,WOOD,.008)
	for i in 6:box(-1.25+i*.5,.97+.39*(i%3),-.141,.36,.13,.51,MILK if i%2 else "cf9b65",PACK,.007)
	end_item()
	at(6.61,0,3.17,-90.)
	furnishing_slot="forms"
	table(2.59,.83,.96)
	tag_item("forms","Phiếu gửi và bút","office","forms","manila",SOURCE+"forms")
	for j in 2:
		box(-.74+j*.82,1.003,.014,.489,.086,.315,PAPERWHITE,PACK,.006)
		box(-.74+j*.82,1.051,.014,.274,.012,.097,MILK,PACK)
	box(.8,.982,.068,.038,.044,.285,BLUE,PLASTIC,.005)
	end_item()
	at(-6.31,0,-3.89)
	furnishing_slot="supply"
	cabinet(0,0)
	at(-7.1925,0,3.1,90)
	tag_item("valley_mural","Tranh thung lũng","decor","lobby","hills",SOURCE+"mural")
	box(0,1.62,0,2.82,1.46,.084,WALNUT,WOOD,.009)
	box(0,1.62,.05,2.68,1.34,.021,"94b2be",CLOTH)
	box(-.72,1.989,.07,.32,.32,.026,"f4c467",CLOTH)
	for i in 16:
		var x=(i-7.5)*.166
		var h=.69+.28*sin(.54*i)
		box(x,.96+.5*h,.09,.166,h,.018,"506565",CLOTH)
		var low=.33+.19*cos(.47*i)
		box(x,.96+.5*low,.111,.166,low,.02,"617638",CLOTH)
	end_item()

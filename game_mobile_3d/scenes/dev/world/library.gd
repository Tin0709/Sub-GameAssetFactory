extends "homestead.gd"
## Converted reading room between Park Street and Mill Green. Through passage
## stays clear between the two openings to preserve the neighbourhood shortcut.
const SOURCE="../../world/library.gd::"
const FIR="265552"
const BRASS="cf9f53"
const ASHLAR="e3d1ab"
const SPINES=["994332","5b776c","3c5059","9c8149","cfb888","743a34","435979","59744b"]

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Park",0.,9.],["Quầy mượn",-3.5,3.24],["Kệ sách",-1.22,-1.25],["Mục lục",-3.7,-2.82],["Thiếu nhi",3.1,-1.],["Bàn đọc",1.72,2.44],["Mill Green",0.,-7.91]]
	yaw_stops=[0.,0.,90.,0.,-45.,-90.,180.]
	shots=[["Park Street",10,4.5,18,0,2.,2.],["Mượn trả",-.81,1.6,3.43,-3.73,1.12,1.95],["Kệ sách",-.83,1.63,-1.13,-6.,1.28,-.73],["Bàn đọc",1.8,1.58,.03,4.16,.92,2.41],["Vườn",7.,3.,-13.,0.,2.,-3.]]

func build_plan():
	trim=ASHLAR
	accent=FIR
	paper="e7d9ba"
	envelope([[-5.01,2.79,.98],[0.,2.04],[5.01,2.79,.98]],[[-4.82,2.32,1.08],[0.,1.68],[4.64,3.52,1.52]],[[2.34,2.14,1.41]], [[-2.24,2.16,1.65],[2.31,2.11,.97]])
	zone(-4.15,2.33,6.34,4.46,"Quầy mượn trả")
	zone(-4.15,-2.23,6.34,4.65,"Kệ sách")
	zone(4.15,2.33,6.34,4.46,"Phòng đọc")
	zone(4.15,-2.23,6.34,4.65,"Góc thiếu nhi")
	zone(0,0,1.96,9.12,"Sảnh")
	cap()

func build_entry():
	at(0,0,depth)
	layer="roof"
	gable(0,depth+.56,2.56,3.01,3.149,1.34,spec[12],8,0.,90.)
	at(0,0,depth+2.5)
	box(0,2.993,-1.22,5.82,.331,3.31,ASHLAR,STONE,.019)
	box(0,2.752,.169,5.89,.659,.226,FIR,WOOD,.021)
	word("PUBLIC LIBRARY",0,2.745,.299,.051,CREAM,.14)
	for y in [2.459,3.053]:box(0,y,.291,5.91,.054,.035,BRASS,METAL,.006)
	for s in [-1,1]:
		for j in 3:
			box(s*(.13+j*.204),3.63+j*.063,.646,.198,.394,.104,CREAM,STONE,.012)
			box(s*(.13+j*.204),3.387+j*.063,.668,.216,.081,.098,FIR,WOOD)
	box(0,2.712,-1.237,.494,.216,.495,BULB,CHINA,.035,1.45)
	emitter(0,2.29,-1.237,4.93,1.75,3)
	layer="outside"
	at(0,0,depth)
	for s in [-1,1]:
		var x=2.49*s
		base(x,.315,2.44,.689,.63,.693,paint,BRICK)
		base(x,1.569,2.44,.434,1.889,.431,trim,STONE)
		for y in [.63,2.38]:box(x,y,2.44,.655,.188,.649,trim,STONE,.014)
		box(x,2.66,2.44,.548,.422,.354,trim,STONE,.012)
		for u in [3.13,6.916]:
			box(s*u,1.516,.216,.431,3.04,.353,paint,BRICK,.011)
			for y in [.32,2.812]:box(s*u,y,.236,.534,.246,.42,trim,STONE,.019)
		box(5.01*s,.721,.209,3.461,.172,.402,trim,STONE,.018)
		box(5.01*s,2.776,.237,3.424,.215,.333,trim,STONE,.018)
		box(5.01*s,.29,.226,4.069,.386,.289,"957860",BLOCK)
		box(5.01*s,2.752,.427,.38,.319,.127,"c2af8e",STONE,.011)
		box(s*1.32,1.983,.278,.159,.514,.246,IRON,METAL,.013)
		box(s*1.32,1.997,.425,.23,.34,.159,BULB,CHINA,.018,1.1)
	box(0,-.068,1.456,6.187,.168,2.914,"b2997b",STONE,.012)
	at(0,0,0)
	box(0,-.053,8.241,13.43,.136,1.735,"c3b598",STONE,.006)
	box(0,-.013,10.053,2.22,.05,1.898,"c3b598",STONE,.006)
	for j in 6:box(0,.011,7.415+j*.614,2.28,.019,.071,"9f664a",BRICK)
	at(0,0,-depth,180.)
	box(0,2.72,.77,3.87,.141,1.61,FIR,RIB,.016)
	for s in [-1,1]:base(1.677*s,1.331,1.282,.151,2.663,.164,FIR,WOOD)
	box(0,-.061,.812,3.98,.151,1.626,"b79773",STONE)
	box(0,2.444,.783,2.334,.456,.108,FIR,WOOD,.008)
	for side in [-1,1]:
		box(side*1.313,2.19,.232,.16,.403,.217,IRON,METAL,.008)
		box(side*1.313,2.219,.369,.23,.258,.116,BULB,CHINA,.015,1.28)
	emitter(0,2.141,1.,4.072,1.23,3)
	word("MILL GREEN",0,2.455,.852,.044,CREAM,.07)

func build_wing():
	layer="outside"
	at(3.86,0,6.44)
	tag_item("drop_box","Thùng trả sách","utility","outside","book",SOURCE+"build_wing","Hiên")
	base(0,.622,0,1.142,1.233,.812,FIR,METAL,.03)
	box(0,1.252,0,1.218,.126,.926,"416d68",METAL,.021)
	box(0,.904,.414,.881,.233,.047,INK,METAL)
	box(0,1.047,.496,.97,.073,.241,BRASS,METAL,.007)
	word("RETURNS",0,.61,.425,.023,CREAM,0.)
	box(0,.318,.412,.931,.172,.036,"1e3e3e",METAL)
	end_item()

func age_lot():
	layer="wear"
	at(-5.01,0,depth+.501)
	for j in 3:box(0,1.31+j*.411,0,3.285,.247,.127,CEDAR,WOOD,.009)
	layer="greenery"
	for j in 5:box(.17+j*.423,.172,.052,.435,.42+.15*sin(j),.467,MOSS,CLOTH)
	layer="story"
	at(1.821,0,depth+.237)
	box(0,1.357,0,.849,1.219,.069,WALNUT,WOOD,.009)
	box(0,1.346,.045,.76,1.05,.04,LINEN,PACK)
	word("SHELTER",0,1.562,.084,.018,WINE,0.)
	for i in 4:box(0,1.381-.097*i,.083,.438-.052*i,.032,.024,INK,PACK)

func fit():
	fitted=true
	layer="decor"
	# Two double-sided stacks, 1.35 m between heel boards.
	for i in 2:
		at(-3.81,0,-.21-i*1.97)
		stack(i)
	at(-4.23,0,-3.991)
	card_index()
	at(-4.24,0,2.098)
	checkout()
	furnishing_slot="desk"
	at(-5.1,0,2.098,180.)
	computer(0,1.003,0,true)
	at(-4.,0,2.098)
	books(.32,1.003,0,5)
	at(4.282,0,2.281)
	furnishing_slot="reading"
	table(2.93,1.238,.807)
	var saved=frame
	for i in 2:
		frame=saved.rotated_local(Vector3.UP,PI*i)
		for side in [-1,1]:
			furnishing_slot=str("reading",i,"_",side)
			chair(side*.79,1.062)
	frame=saved
	furnishing_slot="reading"
	at(4.282,0,2.281)
	lamp(.807,"466342")
	books(-1.27,.807,.015,5)
	open_book()
	at(4.181,0,-2.456)
	furnishing_slot="story"
	quilt(0,0,4.91,3.273,"38706c",LINEN)
	at(3.514,0,-3.692)
	sofa("ab573a",2)
	at(6.561,0,-2.083,-90)
	stack(2)
	# Children's picture book display underneath the forest reading poster.
	at(1.928,0,-4.104)
	tag_item("picture_rail","Sách tranh cho bé","decor","junior","fox",SOURCE+"fit","Góc thiếu nhi")
	base(0,.292,0,1.127,.584,.385,"a77847",WOOD,.019)
	for i in 3:
		var x=(i-1)*.338
		box(x,.687,.006,.304,.393,.115,[FIR,WINE,"446782"][i],PACK)
		box(x,.727,.073,.202,.163,.023,[BRASS,CREAM,"75a374"][i],CLOTH)
	box(0,.607,.128,1.146,.104,.127,HONEY,WOOD,.012)
	end_item()
	at(1.977,0,-4.357)
	tag_item("fox_tale","Áp phích giờ kể chuyện","decor","junior","read",SOURCE+"fit","Góc thiếu nhi")
	box(0,1.722,0,1.131,1.36,.129,FIR,WOOD,.013)
	box(0,1.722,.081,1.046,1.279,.036,"e2bc6f",PACK)
	word("READ",0,2.143,.113,.032,"753b28",0.)
	for s in [-1,1]:
		box(s*.253,1.873,.116,.165,.255,.038,"9e4729",PACK)
		box(s*.315,1.576,.118,.154,.299,.038,"b95c32",PACK)
		box(s*.177,1.378,.141,.188,.163,.025,LINEN,PACK)
	box(0,1.609,.137,.611,.423,.032,"c36235",PACK)
	for s in [-1,1]:box(s*.169,1.611,.164,.069,.094,.028,INK,PACK)
	box(0,1.39,.163,.181,.212,.029,LINEN,PACK)
	box(0,1.431,.191,.126,.087,.027,INK,PACK)
	end_item()
	# Pinboard placed on the inside of the masonry between entry and left window.
	at(-2.184,0,4.373,180.)
	tag_item("library_news","Lịch sinh hoạt thư viện","decor","news","summer",SOURCE+"fit","Quầy mượn trả")
	box(0,1.563,0,1.651,1.173,.083,WALNUT,WOOD,.013)
	box(0,1.563,.056,1.536,1.065,.036,"b28654",CLOTH)
	for i in 3:
		var x=(i-1)*.482
		var y=1.59+.128*sin(i*2.46)
		box(x,y,.091,.411,.59,.022,[LINEN,"bad0c2","dbaf73"][i],PACK)
		box(x,y+.158,.117,.293,.083,.031,[FIR,WINE,INK][i],PACK)
		for j in 3:box(x-.021,y+.01-.072*j,.117,.193+.058*sin(i+j),.027,.031,IRON,PACK)
		box(x,y+.246,.127,.042,.044,.044,WINE,METAL)
	end_item()

func stack(i):
	var junior=i==2
	var w=2.89 if junior else 4.385
	var count=3 if junior else 5
	var h=.236+count*.407
	tag_item("stacks","Kệ sách tranh" if junior else "Kệ sách hai mặt","office","row"+str(i),str(count),SOURCE+"stack","Góc thiếu nhi" if junior else "Kệ sách")
	hit(0,h*.5,0,w,h,.674)
	box(0,.086,0,w,.17,.644,CORD,WOOD)
	box(0,h-.044,0,w+.05,.088,.712,HONEY,WOOD,.013)
	box(0,h*.5,0,w,h-.087,.066,WALNUT,WOOD)
	for x in [-w*.5+.049,.0,w*.5-.049]:
		box(x,h*.5,0,.098,h-.095,.676,CEDAR,WOOD,.009)
	for j in count:
		var y=.192+j*.407
		box(0,y,0,w-.196,.081,.67,OAK,WOOD,.009)
		for side in ([1] if junior else [-1,1]):
			for half in [-1,1]:
				var n=8 if junior else 13
				var spacing=(w*.5-.211)/n
				for t in n:
					if t>=n-2 and (j+i+half+side)%3==0:continue
					var u=half*(.079+spacing*(t+.5))
					var idx=posmod(t*5+i+j*3+side*half+t/4,8)
					var height=.219+(idx%4)*.029
					box(u,y+.04+height*.5,.174*side,spacing-.008,height,.265,SPINES[idx],print_face(47,CLOTH,Faces.COVER))
					if t%4==0:box(u,y+.11,.312*side,spacing-.018,.046,.016,LINEN,PACK)
	for side in [-1,1]:
		var saved=frame
		frame=frame.translated_local(Vector3(w*.5*side,h-.29,0)).rotated_local(Vector3.UP,PI*.5*side)
		box(0,0,0,.537,.303,.042,FIR,WOOD,.007)
		word(["A-M","N-Z","KIDS"][i],0,0,.036,.019,CREAM,0.)
		frame=saved
	end_item()

func card_index():
	tag_item("card_catalog","Tủ phiếu mục lục","office","index","oak",SOURCE+"card_index","Kệ sách")
	base(0,.611,0,3.34,1.222,.598,CEDAR,WOOD,.017)
	box(0,1.256,0,3.427,.098,.671,HONEY,WOOD,.013)
	for i in 8:
		for j in 4:
			var x=(i-3.5)*.405
			var y=.285+j*.259
			box(x,y,.308,.384,.24,.063,OAK if (i+j)%3 else HONEY,WOOD,.009)
			box(x,y+.025,.35,.176,.085,.028,BRASS,METAL)
			box(x,y+.027,.369,.131,.053,.011,MILK,PACK)
			box(x,y-.063,.37,.107,.037,.084,CORD,METAL,.006)
	end_item()

func checkout():
	tag_item("book_counter","Quầy thủ thư","office","desk","fir",SOURCE+"checkout","Quầy mượn trả")
	base(0,.457,0,4.31,.914,.866,FIR,WOOD,.013)
	for i in 4:
		var x=(i-1.5)*1.038
		box(x,.489,.441,.969,.667,.042,"45685c",RIB)
		box(x,.49,.473,.863,.556,.037,FIR,WOOD)
	box(0,.951,0,4.473,.104,1.01,HONEY,WOOD,.017)
	box(0,.489,.52,2.242,.433,.079,WALNUT,WOOD,.012)
	word("CHECK OUT",0,.491,.574,.034,CREAM,0.)
	box(0,1.09,.159,.317,.173,.206,LINEN,PACK,.006)
	box(.0,1.204,.159,.233,.069,.159,WINE,WOOD)
	end_item()

func open_book():
	tag_item("reader","Sách mở","decor","table","cream",SOURCE+"open_book","Phòng đọc")
	box(.807,.835,.268,.661,.056,.467,WINE,CLOTH,.007)
	for side in [-1,1]:
		box(.807+.154*side,.886,.268,.294,.057,.418,LINEN,PACK)
		for j in 6:box(.807+.154*side,.919,.147+j*.044,.194 if j!=5 else .118,.011,.013,CORD,CLOTH)
	end_item()

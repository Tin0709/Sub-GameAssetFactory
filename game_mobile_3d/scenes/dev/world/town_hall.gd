extends "homestead.gd"
## Maple Street. The town clerk still works behind the branch bank wicket.
const SOURCE="../../world/town_hall.gd::"
const ROCK="deceb0"
const SHALE="918071"
const SAGE="345653"
const COPPER="538079"
const GOLD="dba953"
const OXBLOOD="823b2b"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Maple",0.,8.],["Tiếp dân",-3.42,2.31],["Hồ sơ",-2.7,-2.89],["Phòng họp",4.16,3.12],["Bục phát biểu",5.96,-1.89],["Cửa sau",0.,-6.49]]
	yaw_stops=[0.,0.,50.,0.,60.,180.]
	shots=[["Maple",8.,4.,15.,0.,2.,3.],["Quầy",-1.12,1.6,3.21,-3.98,1.18,.03],["Bên trong",-5.65,1.6,-1.66,-2.76,1.15,.23],["Kho",-1.55,1.6,-1.21,-4.13,1.12,-4.31],["Hội đồng",2.,1.64,3.24,4.45,1.,-2.34],["Cử tri",5.93,1.65,-3.3,3.49,1.,1.12],["Lối vào",.36,1.64,8.18,-.82,1.67,4.81],["Thị trấn",5.93,1.52,-.71,3.81,1.63,-4.57],["Địa chính",5.316,1.72,-1.816,1.514,1.63,-.347],["Lịch",-1.361,1.53,-2.226,1.46,1.58,-2.231],["Điền tờ khai",-3.242,1.62,1.584,-5.941,1.09,3.134]]

func build_plan():
	trim=ROCK
	accent=SAGE
	paper="e1d3b9"
	envelope([[-4.12,2.62,.84],[0.,1.81],[4.12,2.62,.84]],[[0.,1.61]],[[-2.77,1.91,1.08],[2.79,1.94,1.03]],[[-2.,1.93,1.14],[1.82,1.93,1.14]])
	partition(1.46,0.,90.,2.*(depth-.1655),-3.22)
	zone(-2.52,2.68,7.94,5.21,"Tiếp dân")
	zone(-2.52,-2.64,7.94,5.06,"Hồ sơ")
	zone(4.02,-2.72,4.92,4.84,"Hội đồng")
	zone(4.02,2.36,4.92,5.38,"Ghế công chúng")
	cap()

func build_roofs():
	layer="roof"
	at(0,0,0)
	box(0,3.11,0,13.44,.091,10.93,"575358",RIB,.009)
	for s in [-1,1]:
		at(0,0,s*depth,0 if s==1 else 180)
		box(0,3.52,0,13.6,.86,.396,paint,BRICK)
		box(0,3.99,0,13.82,.146,.624,SHALE,STONE)
		box(0,3.082,.041,13.751,.179,.594,ROCK,STONE)
		at(s*width,0,0,90*s)
		box(0,3.43,0,10.26,.684,.39,paint,BRICK)
		box(0,3.817,0,10.43,.126,.485,ROCK,STONE)
		layer="outside"
		for u in [-3.81,0.,3.81]:
			box(u,1.88,.221,.34,3.717,.271,paint,BRICK,.012)
			box(u,.387,.221,.53,.772,.391,SHALE,STONE,.014)
		layer="roof"
		at(4.13*s,0,-3.11)
		box(0,3.29,0,1.,.298,1.06,SHALE,METAL)
		box(0,3.572,0,.846,.395,.84,"b9b19d",METAL)
		box(0,3.787,0,.91,.052,.92,IRON,METAL)
		for j in 4:box(0,3.457+j*.069,.426,.721,.036,.061,INK,METAL,.004)
	at(0,0,depth)
	box(0,3.634,.124,13.78,.94,.604,ROCK,STONE,.016)
	box(0,4.15,.214,14.02,.176,.947,ROCK,STONE,.024)
	box(0,4.287,.223,14.143,.101,1.017,COPPER,METAL,.01)
	for j in range(-16,17):box(j*.406,4.002,.479,.192,.164,.267,"b7a788",STONE,.012)
	for s in [-1,1]:
		for x in [2.11,6.16]:
			box(s*x,3.734,.421,.854,.899,.256,SHALE,STONE)
			box(s*x,3.854,.54,.632,.773,.121,ROCK,STONE)
			box(s*x,4.249,.357,.984,.183,.903,ROCK,STONE)
	box(0,3.659,.476,3.619,.682,.204,SAGE,METAL,.019)
	word("SYCAMORE FORK",0,3.651,.593,.042,CREAM,.105)
	word("TOWN HALL",0,2.784,1.271,.032,GOLD,.16)
	for s in [-1,1]:
		box(s*4.12,3.535,.442,2.129,.419,.084,"c4b596",STONE)
		for i in range(-3,4):
			var h=.348-.081*abs(i)
			box(4.12*s+.266*i,3.535,.496,.183,h,.039,"9e8b68",STONE,.006)
			box(4.12*s+.266*i,3.535,.526,.09,h*.69,.046,ROCK,STONE,.006)
	box(0,4.397,.186,3.11,.251,.854,ROCK,STONE)
	box(0,4.611,.199,2.341,.245,.737,ROCK,STONE)
	box(0,4.765,.215,2.504,.079,.763,COPPER,METAL)
	word("1924",0,4.517,.641,.041,SHALE,0.)

func build_entry():
	layer="outside"
	at(0,0,depth)
	for s in [-1,1]:
		box(4.12*s,.371,.191,4.1,.74,.33,SHALE,STONE)
		box(4.12*s,.756,.222,4.11,.098,.392,ROCK,STONE)
		box(4.12*s,2.589,.231,3.389,.19,.362,ROCK,STONE)
		for u in [2.11,6.16]:
			var x=u*s
			base(x,1.523,.274,.596,3.043,.451,ROCK,STONE,.019)
			for j in 3:box(x+.149*(j-1),1.628,.499,.057,1.93,.021,"b8ab92",STONE,.005)
			for tier in [[.26,.519,.829],[.573,.111,.721],[2.754,.131,.728],[2.927,.211,.882]]:
				box(x,tier[0],.284,tier[2],tier[1],tier[2]-.135,ROCK,STONE,.018)
		box(1.368*s,1.935,.286,.158,.54,.297,IRON,METAL)
		box(1.368*s,1.958,.442,.203,.366,.177,BULB,CHINA,.018,1.56)
		for y in [1.75,2.166]:box(1.368*s,y,.442,.284,.058,.226,IRON,METAL,.007)
	box(0,2.786,.609,3.743,.276,1.299,SAGE,METAL,.022)
	box(0,2.921,.63,3.87,.081,1.32,COPPER,METAL,.012)
	box(0,2.652,.63,3.849,.063,1.319,GOLD,METAL,.01)
	box(0,2.616,.699,.812,.082,.314,BULB,CHINA,.018,1.31)
	emitter(0,2.29,.66,4.81,1.64,3)
	box(0,-.083,.907,3.59,.182,1.786,ROCK,STONE,.012)
	at(0,0,-depth,180)
	box(0,-.081,.652,2.21,.171,1.319,SHALE,STONE)
	box(0,2.728,.583,2.6,.146,1.324,COPPER,METAL,.016)
	box(0,2.631,.78,.66,.074,.182,BULB,CHINA,.016,1.06)
	emitter(0,2.342,.766,3.41,1.12,3)



func build_wing():
	layer="outside"
	at(-5.16,0,6.92)
	tag_item("civic_board","Thông báo thị trấn","office","maple","may",SOURCE+"build_wing","Maple")
	for x in [-1.06,1.06]:
		base(x,1.,0.,.14,2.,.151,SAGE,METAL,.012)
		box(x,.082,0.,.29,.207,.331,SHALE,STONE,.011)
	box(0,1.39,0.,2.361,1.252,.216,SAGE,WOOD)
	box(0,1.321,.119,2.211,.942,.041,"ad7448",CLOTH)
	box(0,2.068,0.,2.525,.132,.531,COPPER,METAL)
	word("TOWN NOTICES",0,1.903,.127,.021,CREAM,0.)
	for j in 4:
		var x=(j-1.5)*.532
		var y=1.31+sin(j*4.)*.069
		box(x,y,.159,.466,.662,.026,[PAPERWHITE,"bbd2c1","d6b688",LINEN][j],PACK)
		box(x,y+.156,.179,.342,.072,.017,[SAGE,WINE,IRON,SAGE][j],PACK)
		for k in 4:box(x-.021,y+.016-.068*k,.179,.263-.026*(k%2),.025,.015,INK,PACK)
		box(x,y+.281,.192,.046,.046,.031,WINE,METAL)
	end_item()
	# Rear downspouts drain away from the deed store.
	at(0,0,-depth,180.)
	for s in [-1,1]:
		box(s*5.94,1.544,.241,.134,3.03,.121,COPPER,METAL,.01)
		for y in [.52,2.62]:box(s*5.94,y,.249,.221,.072,.19,SAGE,METAL)
		box(s*5.94,.122,.448,.145,.136,.518,COPPER,METAL,.012)

func age_lot():
	layer="wear"
	at(4.12,0,depth+.498)
	for i in 3:box(0,1.23+i*.395,0,3.191,.223,.099,CEDAR,WOOD,.012)
	layer="greenery"
	at(3.02,0,depth+.868)
	for j in 6:box(.48*j,.178,0,.546,.41+.19*cos(j*1.42),.563,MOSS,CLOTH)
	layer="story"
	at(-5.16,0,7.135)
	box(0,1.329,0,1.91,.793,.047,LINEN,PACK)
	word("EVACUATION",0,1.484,.046,.027,OXBLOOD,0.)
	word("SCHOOL",0,1.172,.046,.026,SAGE,0.)
	at(1.45,0,depth+.279)
	box(0,1.032,0,.664,.41,.043,OXBLOOD,METAL,.009)
	word("CLOSED",0,1.04,.031,.016,LINEN,0.)

func fit():
	fitted=true
	layer="decor"
	at(-3.708,0,.13)
	wicket()
	at(-2.49,0,.132,180.)
	furnishing_slot="clerk"
	computer(0,1.023,0,true)
	at(-4.341,0,-1.08,180)
	furnishing_slot="records"
	chair(0.,0.)
	at(-4.441,0,-4.41)
	safe()
	for j in 2:
		at(-2.799+j*.923,0,-4.621)
		furnishing_slot="deeds"+str(j)
		cabinet(0,0)
	at(-4.081,0,4.531,180.)
	sofa("4c6458",2)
	at(3.96,0,-3.04)
	council()
	for i in 3:
		at(2.762+i*1.192,0,-4.046,180.)
		furnishing_slot="council"+str(i)
		chair(0,0)
	for r in 3:
		for k in 3:
			at(2.691+.972*k,0,.136+r*1.163)
			furnishing_slot="gallery"+str(r)+"_"+str(k)
			chair(0.,0.)
	at(3.56,0,-1.159)
	lectern()
	at(3.977,0,-5.1)
	town_seal()
	at(1.564,0,-.29,90.)
	plat()
	at(1.361,0,-2.164,-90.)
	clerk_board()
	at(0,0,0)
	for side in [-1,1]:
		# A timber chair rail protects the meeting-room walls below the sills.
		var x=6.408 if side==1 else 1.564
		var d=10.22 if side==1 else 7.507
		var z=0. if side==1 else -1.389
		box(x,.897,z,.074,.093,d,HONEY,WOOD,.01)
		for j in 2:
			box(x,.242+j*.45,z,.068,.105,d,WALNUT,WOOD,.011)
		for j in floori(d/.67):
			box(x,.47,z+(j+.5)*.67-d*.5,.052,.739,.058,CEDAR,WOOD,.006)
	at(1.994,0,-4.581)
	flagpole()
	furnishing_slot="foyer"
	at(-3.375,0,2.363)
	quilt(0,0,3.78,2.32,"7d3931",ROCK)
	at(-6.043,0,2.756,90.)
	writing_shelf()

func wicket():
	tag_item("clerk_window","Quầy hộ tịch","office","wicket","brass",SOURCE+"wicket","Tiếp dân")
	base(0,.474,0,5.218,.948,.866,WALNUT,WOOD)
	box(0,.965,0,5.311,.116,1.011,SHALE,STONE,.016)
	for j in 4:
		var x=(j-1.5)*1.271
		box(x,.49,.442,1.143,.657,.067,HONEY,WOOD)
		box(x,.49,.488,1.016,.542,.043,CEDAR,WOOD)
	for x in [-2.437,-.682,.522,2.421]:
		box(x,1.77,.322,.112,1.489,.127,WALNUT,WOOD)
		box(x,1.104,.322,.186,.179,.196,HONEY,WOOD,.011)
	for x in [-1.56,1.472]:
		for j in range(-4,5):
			box(x+.177*j,1.731,.336,.031,1.412,.034,GOLD,METAL,.006)
		box(x,1.687,.33,1.774,.043,.063,GOLD,METAL,.006)
	box(0,2.513,.326,5.13,.173,.249,HONEY,WOOD)
	box(0,2.417,.441,2.166,.431,.103,SAGE,METAL)
	word("TOWN CLERK",0,2.411,.516,.029,GOLD,0.)
	box(-.07,1.042,.227,.843,.038,.376,SAGE,CLOTH,.004)
	box(-.091,1.079,.25,.538,.045,.276,LINEN,PACK)
	box(-.307,1.101,.251,.051,.043,.239,OXBLOOD,WOOD)
	end_item()

func safe():
	tag_item("vault","Két lưu địa bạ","office","deeds","iron",SOURCE+"safe","Hồ sơ")
	base(0,1.14,0,2.18,2.28,1.28,"384548",METAL,.036)
	box(0,1.18,.646,1.938,1.98,.13,INK,METAL,.031)
	box(0,1.18,.722,1.741,1.811,.114,"53615f",METAL,.031)
	for s in [-1,1]:
		box(.881,1.18+s*.645,.735,.189,.353,.202,SILVER,METAL,.021)
		box(.0,1.18+s*.804,.796,1.571,.022,.026,GOLD,METAL)
		box(.783*s,1.18,.796,.022,1.609,.026,GOLD,METAL)
	box(-.457,1.264,.807,.311,.31,.114,IRON,METAL,.026)
	box(-.457,1.264,.923,.172,.174,.14,GOLD,METAL,.043)
	box(.195,1.126,.861,.177,.178,.173,SHALE,METAL,.021)
	var old=frame
	for i in 6:
		frame=old.translated_local(Vector3(.195,1.126,.974)).rotated_local(Vector3.BACK,i*PI/3.)
		box(0,.175,0,.055,.359,.072,SILVER,METAL,.013)
		box(0,.353,0,.428,.047,.081,GOLD,METAL,.012)
	frame=old
	word("DEEDS",0,1.772,.81,.023,GOLD,0.)
	end_item()

func council():
	tag_item("council","Bàn hội đồng","office","chamber","three",SOURCE+"council","Hội đồng")
	base(0,.419,0,3.608,.838,.831,WALNUT,WOOD)
	box(0,.88,0,3.75,.091,.944,HONEY,WOOD,.015)
	for j in range(-1,2):
		var x=j*1.192
		box(x,.426,.426,1.054,.633,.076,CEDAR,WOOD)
		box(x,.426,.471,.956,.534,.035,WALNUT,WOOD)
		box(x,.952,-.06,.632,.053,.46,SAGE,CLOTH,.008)
		box(x,.991,-.074,.462,.03,.326,LINEN,PACK)
		box(x,1.015,.321,.677,.182,.121,IRON,WOOD,.009)
		word("MAYOR" if j==0 else "COUNCIL",x,1.009,.394,.014,GOLD,0.)
		box(x+.436,.97,.082,.173,.102,.187,INK,METAL,.013)
		box(x+.436,1.171,.082,.032,.391,.032,IRON,METAL)
		box(x+.436,1.367,.063,.081,.082,.17,INK,CLOTH,.018)
	end_item()

func lectern():
	tag_item("floor_mic","Bục phát biểu","office","speaker","cedar",SOURCE+"lectern","Hội đồng")
	base(0,.504,0,.637,1.008,.435,CEDAR,WOOD)
	box(0,.086,0,.84,.167,.593,WALNUT,WOOD)
	box(0,1.048,0,.863,.115,.539,HONEY,WOOD)
	box(0,1.117,.241,.86,.09,.075,WALNUT,WOOD)
	box(0,1.122,-.041,.419,.03,.311,PAPERWHITE,PACK)
	box(.315,1.241,-.183,.038,.283,.041,IRON,METAL)
	box(.315,1.384,-.155,.074,.097,.159,INK,CLOTH,.021)
	end_item()

func town_seal():
	tag_item("seal","Phù hiệu Sycamore Fork","decor","seal","ridge",SOURCE+"town_seal","Hội đồng")
	for i in range(-4,5):
		var h=[1.93,1.91,1.741,1.39,.88][absi(i)]
		box(i*.214,1.863,.017,.214,h,.069,GOLD,METAL,.004)
		box(i*.194,1.863,.069,.194,h*.92,.048,SAGE,WOOD,.005)
		var peak=.218+.116*maxi(0,4-abs(i+2))+.101*maxi(0,3-abs(i-2))
		box(i*.151,1.547+peak*.5,.113,.151,peak,.022,ROCK,STONE,.004)
	for j in 3:box(0,1.493-j*.109,.116,1.188-j*.207,.057,.027,COPPER,METAL)
	box(.316,2.351,.152,.232,.236,.059,GOLD,METAL,.019)
	end_item()

func plat():
	tag_item("plat","Bản đồ địa chính","decor","meeting","maple",SOURCE+"plat","Hội đồng")
	box(0,1.838,.022,3.363,1.661,.082,WALNUT,WOOD,.013)
	box(0,1.838,.081,3.186,1.507,.048,PAPERWHITE,PACK)
	# 1:100 extract centred on Mill and Main, north up.
	for road in [[0,24,283,7.],[-46,-12,6.7,72],[14,-12,6.7,72],[60,-12,6.,72],[9,-49,115.,6.4],[37,46,7.,48],[-75,46,6.,48]]:
		box(road[0]*.01,1.838-road[1]*.01,.117,road[2]*.01,road[3]*.01,.016,SHALE,PACK)
	for lot in [[-16,-14,34,22],[45,-9,19,9],[26,-10,11,13],[-58,4,11,10],[34,-33,15,10],[79,-3,22,14],[-18,39,13,10],[14,41,11,15],[-43,39,34,12]]:
		box(lot[0]*.01,1.838-lot[1]*.01,.119,lot[2]*.01,lot[3]*.01,.014,OXBLOOD if lot[0]==26 else SAGE,PACK)
	for j in 5:
		box(.548+j*.159,1.43,.118,.111,.113,.017,HONEY,PACK)
		box(-1.212+j*.059,1.814+.149*j,.116,.419,.097,.016,"9aab75",PACK)
	word("SYCAMORE",-.947,2.421,.123,.017,IRON,0.)
	word("FORK",-.947,2.251,.123,.017,IRON,0.)
	word("1996",1.196,2.418,.123,.019,OXBLOOD,0.)
	end_item()

func clerk_board():
	tag_item("clerk_calendar","Lịch trực thị trấn","office","sept","1996",SOURCE+"clerk_board","Hồ sơ")
	box(0,1.655,.049,1.215,1.276,.074,CEDAR,WOOD)
	box(0,1.651,.093,1.094,1.131,.03,LINEN,PACK)
	box(0,2.066,.119,1.104,.311,.03,OXBLOOD,PACK)
	word("SEP 1996",0,2.063,.144,.019,LINEN,0.)
	for j in 30:
		var x=(j%7-3)*.144
		var y=1.803-floori(j/7.)*.145
		box(x,y,.122,.108,.107,.019,OXBLOOD if j in [1,9,23] else "b7b6a8",PACK)
		box(x,y,.138,.042,.025,.018,INK,PACK)
	end_item()

func flagpole():
	tag_item("chamber_flag","Cờ phòng họp","decor","pole","woven",SOURCE+"flagpole","Hội đồng")
	base(0,.066,0,.506,.132,.51,IRON,METAL,.023)
	box(0,1.353,0,.059,2.613,.059,GOLD,METAL,.007)
	box(0,2.671,0,.132,.161,.132,GOLD,METAL,.022)
	for j in 13:
		var d=.068+.012*sin(j)
		box(.314,2.489-j*.079,d,.667,.079,.051,LINEN if j%2 else OXBLOOD,CLOTH,.003)
	box(.162,2.25,.104,.332,.555,.058,"2c445f",CLOTH)
	for j in 4:
		for i in 3:box(.052+i*.113,2.46-j*.129,.142,.04,.038,.022,LINEN,PACK,.004)
	end_item()

func writing_shelf():
	tag_item("forms","Bàn điền tờ khai","office","permits","oak",SOURCE+"writing_shelf","Tiếp dân")
	base(0,.978,0,2.056,.115,.648,HONEY,WOOD,.016)
	for s in [-1,1]:
		box(.86*s,.513,-.104,.123,.926,.355,WALNUT,WOOD)
		box(.86*s,.177,-.063,.192,.259,.461,CEDAR,WOOD)
	box(0,.409,-.194,1.733,.149,.102,WALNUT,WOOD)
	for j in 3:
		box(-.613,1.087+j*.077,-.04,.654,.046,.486,CEDAR,WOOD,.006)
		box(-.613,1.127+j*.077,-.02,.579,.032,.405,[PAPERWHITE,"aebfb9",LINEN][j],PACK)
	for x in [-.911,-.315]:box(x,1.175,-.04,.043,.274,.495,WALNUT,WOOD,.007)
	box(.167,1.046,.014,.713,.022,.495,SAGE,CLOTH,.006)
	box(.113,1.069,.011,.295,.03,.378,PAPERWHITE,PACK,.004)
	for k in 5:box(.107,1.092,-.106+.053*k,.176+.062*(k%2),.016,.014,IRON,PACK)
	box(.395,1.078,.011,.03,.038,.243,"e5a34b",WOOD,.006)
	box(.759,1.151,-.066,.165,.231,.168,IRON,METAL,.019)
	for k in 3:box(.707+.048*k,1.312,-.067,.03,.175+.038*sin(k),.036,"d7a747",WOOD)
	end_item()

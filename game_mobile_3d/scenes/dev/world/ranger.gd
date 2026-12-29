extends "homestead.gd"
## Seasonal patrol post. Porch faces the approach from Bishop's field.
const SOURCE="../../world/ranger.gd::"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Hiên",0.,5.],["Trực đài",-1.2,1.6],["Góc nghỉ",-.7,-1.6],["Bếp sưởi",1.7,0.]]
	yaw_stops=[0.,90.,55.,-90.]
	shots=[["Lối lên",7.,4.7,15.,0.,2.,0.],["Trực đài",.21,1.61,.85,-3.5,1.1,1.7],["Góc nghỉ",0.,1.57,.0,-2.,1.,-3.],["Lò sưởi",-.5,1.67,1.1,3.6,1.,0.]]

func build_plan():
	trim="c8955a"
	accent="334941"
	paper="c89765"
	envelope([[-2.67,1.83,1.02],[0.,1.59],[2.61,1.82,1.02]],[[2.98,1.28,1.26]],
		[[-1.98,1.35,1.29],[1.44,2.32,1.01]],[[-2.39,1.05,1.28],[2.38,1.09,1.23]])
	cap()
	zone(-2.,0.,4.32,7.46,"Trực đài")
	zone(2.,0.,4.32,7.46,"Phòng lò sưởi")

func build_entry():
	super.build_entry()
	layer="outside"
	at(0,0,depth+2.459)
	box(0,2.553,0,3.94,.524,.112,"614029",WOOD,.019)
	box(0,2.553,.062,3.78,.432,.045,"26483e",METAL,.009)
	word("PINE KNOB",0,2.55,.096,.053,"f3db97",0.)
	for s in [-1,1]:
		box(s*1.36,2.365,-.324,.116,.11,.607,WALNUT,WOOD,.008)
		box(s*1.36,2.189,-.213,.052,.227,.054,IRON,METAL)
		box(1.69*s,2.55,.096,.052,.052,.027,trim,METAL)
		box(s*1.36,2.056,-.213,.289,.085,.267,IRON,METAL,.01)
		box(s*1.36,1.89,-.213,.194,.249,.194,BULB,CHINA,.02,1.6)
		box(s*1.36,1.745,-.213,.243,.049,.243,IRON,METAL,.008)
	emitter(0,1.94,-.84,3.91,.93,3)
	layer="roof"
	at(0,0,depth+.544)
	box(0,4.063,0,1.21,.891,.119,trim,WOOD,.018)
	box(0,4.063,.069,1.042,.747,.051,"302821",WOOD)
	for j in 5:box(0,3.779+.146*j,.133,1.006,.091,.093,accent,WOOD,.008)
	box(0,3.59,.057,1.388,.122,.279,trim,WOOD,.014)
	# Mast tied to the rear gable, below the skyline except for the whip.
	layer="roof"
	at(0,0,-depth-.56)
	for y in [3.24,4.32]:box(0,y,.16,.214,.093,.438,IRON,METAL)
	box(0,4.962,0,.073,3.66,.073,"817e77",METAL)
	for i in 3:box(0,5.95+i*.266,0,1.23-i*.21,.048,.053,"bbb4a1",METAL)
	box(0,6.94,0,.028,.53,.028,IRON,METAL)

func approach(face):
	for i in 9:
		var split=.19*sin(i*2.18)
		for s in [-1,1]:
			var size=.731+.084*cos(i*1.39+s)-split*s
			box(split+s*(size*.5+.026),-.039,face+.277+i*.553,size,.107,.502-.033*cos(i+s),["817868","9d8e76","897f73"][(i+s+3)%3],STONE,.021)

func build_wing():
	at(width+.71,0,1.99)
	layer="outside"
	tag_item("firewood","Giá củi khô","utility","porch","split",SOURCE+"build_wing")
	hit(0,.649,0,.836,1.298,2.243)
	for s in [-1,1]:
		box(s*.316,.111,0,.115,.206,2.376,WALNUT,WOOD,.012)
		for t in [-1,1]:box(s*.316,.71,t*1.089,.118,1.39,.093,OAK,WOOD,.01)
	for i in 6:
		for j in 10-i/3:
			var z=(j-4.5)*.204+.078*(i/3)
			var x=.039*cos(i*2+j*3.1)
			box(x,.32+i*.186,z,.838,.186,.197,CEDAR,WOOD,.036)
			box(x+.424,.32+i*.186,z,.02,.148,.159,"c9945d" if j%3 else HONEY,WOOD,.01)
	box(0,1.439,0,1.06,.122,2.448,accent,RIB,.013)
	end_item()

func fit():
	fitted=true
	layer="decor"
	furnishing_slot="patrol"
	at(-3.12,0,-2.16)
	bed(MOSS,1.32)
	at(-1.91,0,-2.95)
	chest(.92,2)
	lamp(.691)
	at(3.72,0,0,-90.)
	hearth(.394)
	at(2.67,0,-3.04)
	wardrobe()
	at(2.42,0,2.91,180.)
	sofa(WINE,2)
	at(.24,0,.04)
	quilt(0,0,3.25,2.57,DENIM,LINEN)
	at(-3.53,0,1.54,90.)
	table(2.55,.972,.79)
	at(-2.6,0,1.27,90.)
	chair(0,0)
	at(-3.52,.79,2.19,90.)
	radio()
	at(-3.57,.79,1.,90.)
	tag_item("patrol_log","Sổ tuần rừng","utility","day","ledger",SOURCE+"fit")
	box(0,.041,0,.647,.082,.414,"425749",CLOTH,.009)
	box(0,.087,0,.601,.016,.389,LINEN,CLOTH)
	box(.007,.099,0,.019,.008,.389,WALNUT)
	for j in 4:box(-.16,.096,j*.062-.12,.214,.004,.013,INK)
	box(.324,.016,.121,.303,.026,.025,"da9d39",WOOD,.003)
	end_item()
	at(.36,0,-depth+.254)
	tag_item("forest_sector","Bản đồ tuần tra","utility","sector","ridge",SOURCE+"fit")
	tagged.shell_attachment=shell_ready
	box(0,1.71,0,2.651,1.702,.096,WALNUT,WOOD,.014)
	box(0,1.71,.057,2.471,1.554,.035,"dfc995",CLOTH)
	for i in 15:
		var x=(i-7)*.15
		var band=roundi(2.*sin(i*.65))*.09
		box(x,1.654+band,.08,.15,.536,.014,"89965b" if i%4 else "97a15f",CLOTH)
		box(x,1.573+band,.091,.15,.151,.012,"568c98")
		if i%3==0:box(x,1.898+band,.105,.061,.061,.024,WINE,METAL)
	end_item()
	furnishing_slot="chart_drawers"
	at(.38,0,-3.02)
	chest(2.02,2)
	books(-.73,.694,0,7)

func radio():
	tag_item("patrol_radio","Máy vô tuyến","utility","vhf","handset",SOURCE+"radio")
	box(0,.205,0,.826,.405,.437,"474c44",METAL,.019)
	box(0,.199,.22,.758,.321,.032,"242722",METAL,.009)
	for j in 7:box(-.212,.093+j*.035,.242,.256,.013,.017,"716b57",METAL)
	box(.114,.265,.244,.267,.093,.022,"e6b647",CHINA,.004,.4)
	box(.156,.265,.261,.013,.087,.013,WINE)
	for j in 3:box(.038+.122*j,.121,.26,.078,.073,.067,"a09782",METAL,.012)
	box(-.311,.625,-.141,.024,.45,.024,INK,METAL)
	box(.475,.183,.082,.121,.227,.149,INK,METAL,.022)
	for i in 4:box(.475,.184+.02*i,.159,.09,.009,.013,IRON,METAL)
	end_item()

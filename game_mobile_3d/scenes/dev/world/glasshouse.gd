extends "homestead.gd"
## Holloway's propagation shed. Glass roof transmits direct sunlight, ribs cast
## real shadows. The two growing aisles join at the potting bench.
const SOURCE="../../world/glasshouse.gd::"
const FRAME="427466"
const CAP="d8dfc7"
const TERRA="b86448"
const BED="543b2c"
var roof_glass:ShaderMaterial

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Thềm",0.,6.43],["Luống gieo",-1.5,.1],["Vòi tưới",1.5,-2.],["Bàn đất",.1,-3.34]]
	yaw_stops=[0.,90.,-90.,0.]
	shots=[["Nhà kính",10,5.1,17,0,2,0],["Ươm giống",-.86,1.57,3.4,-2.9,.97,-.74],["Bàn đất",1.5,1.57,-2.24,0.,1.15,-4.55],["Hệ tưới",1.24,1.58,-2,2.96,1.23,1.]]

func _process(dt:float):
	super._process(dt)
	if roof_glass:
		roof_glass.set_shader_parameter("tint",Color(.62,.84,.81,.51*(1.-cover.amount)))
		glass_above.visible=cover.amount<1.

func illumination(x:float,z:float,level:int)->Color:
	var value=super.illumination(x,z,level)
	value.r=maxf(value.r,.82)
	return value

func build_plan():
	layer="walls"
	at(0,0,0)
	box(0,-.116,0,7.52,.244,10.48,"928a75",STONE,.012)
	for side in [-1,1]:
		at(side*width,0,0,side*90.)
		panel(0,10.2,6)
		box(0,2.742,.132,10.56,.145,.24,FRAME,METAL,.017)
		for z in [-depth,depth]:
			at(side*width,0,z)
			box(0,1.41,0,.205,2.82,.206,FRAME,METAL,.013)
		at(side*2.25,0,depth)
		panel(0,2.7,2)
		at(0,0,0)
		box(side*.91,1.334,depth,.16,2.668,.244,FRAME,METAL,.014)
		for j in 11:box(side*1.44,.023,4.62-j*.931,1.174,.034,.894,"c1b49a",STONE,.007)
	at(0,0,-depth,180.)
	panel(0,7.2,5)
	rooms.append([Rect2(-width,-depth,width*2,depth*2),0,"Nhà ươm"])

func panel(cx,w,count):
	base(cx,.312,0,w,.624,.222,"a0523c",BRICK,.011)
	hit(cx,1.69,0,w,2.116,.136)
	box(cx,.648,0,w,.103,.296,CAP,STONE,.012)
	pane(cx,1.724,0,w-.046,2.057)
	for y in [1.7,2.688]:box(cx,y,0,w,.08,.152,FRAME,METAL,.008)
	for j in range(1,count):box(cx+(float(j)/count-.5)*w,1.714,0,.102,2.09,.13,CAP,METAL,.009)

func build_roofs():
	layer="roof"
	for side in [-1,1]:
		at(1.838*side,3.533,0)
		frame.basis=Basis(Vector3.BACK,-side*.406)
		for j in 7:box(0,0,-5.1+j*1.7,4.065,.164,.142,CAP,METAL,.011)
		for r in [-1,1]:box(r*.713,0,0,.084,.105,10.628,FRAME,METAL,.009)
		frame.basis*=Basis(Vector3.RIGHT,PI*.5)
		pane(0,0,0,4.,10.46)
		layers.glass.get_child(-1).reparent(glass_above,false)
		for s in [-1,1]:
			at(0,0,depth*s)
			for j in 6:
				var high=1.42-j*.257
				pane(side*(.297+.599*j),2.714+high*.5,0,.596,high)
				layers.glass.get_child(-1).reparent(glass_above,false)
				if j%2==0 and (j>0 or side>0):box(side*.599*j,2.708+.5*high,0,.095,high+.09,.104,FRAME,METAL,.009)
		at(0,0,side*depth)
		box(0,2.716,0,7.38,.153,.197,FRAME,METAL,.012)
	batch_glass(glass_above)
	roof_glass=glass_mat.duplicate()
	roof_glass.set_shader_parameter("tint",Color(.62,.84,.81,.51))
	glass_above.get_child(0).material_override=roof_glass
	at(0,0,0)
	box(0,4.334,0,.232,.175,10.65,FRAME,METAL,.018)
	for z in [-3.4,0.,3.4]:
		box(0,2.81,z,7.2,.12,.093,CAP,METAL,.009)
		box(0,3.521,z,.107,1.427,.099,CAP,METAL,.008)
		lamps_at[0].append(Vector2(0,z))
		emitter(0,2.31,z,4.41,1.28,1)
		box(0,2.681,z,1.63,.147,.31,FRAME,METAL,.014)
		box(0,2.57,z,1.58,.078,.283,BULB,CHINA,.015,1.02)

func build_entry():
	layer="outside"
	at(0,0,depth)
	box(0,2.498,.14,2.51,.531,.144,FRAME,WOOD,.019)
	word("HOLLOWAY",0,2.491,.225,.048,CAP,0.)
	for s in [-1,1]:
		box(s*1.848,1.124,.197,1.781,2.215,.09,FRAME,WOOD,.016)
		for i in 5:box(s*1.848+.32*(i-2),1.183,.255,.302,1.862,.055,"598470",WOOD,.009)
		box(s*1.163,1.014,.341,.065,.396,.132,IRON,METAL,.012)
	box(0,2.211,.293,5.83,.084,.174,IRON,METAL,.008)
	box(0,.013,.722,2.19,.061,1.21,"b2a994",STONE,.012)

func build_wing():
	layer="outside"
	at(width+.59,0,-3.89)
	base(0,.666,0,.846,1.332,.891,"456969",RIB,.043)
	for h in [.09,.72,1.26]:box(0,h,0,.902,.095,.936,IRON,METAL,.017)
	box(0,1.378,0,.703,.126,.697,FRAME,METAL,.022)
	box(0,2.07,0,.129,1.289,.133,CAP,METAL,.012)
	box(-.244,2.69,0,.608,.126,.135,CAP,METAL,.009)
	box(0,.303,.539,.11,.103,.227,"b28a54",METAL,.016)
	box(0,.249,.621,.108,.156,.104,"b88c57",METAL,.014)
	box(0,.377,.53,.065,.107,.065,IRON,METAL,.007)
	box(0,.443,.53,.241,.048,.065,"b63b2c",METAL,.007)

func age_lot():
	layer="story"
	at(-1.836,1.451,depth+.342)
	box(0,0,0,1.266,.469,.045,"ceb48b",WOOD,.012)
	word("NO WATER",0,0,.032,.031,"7e3827",0.)
	layer="greenery"
	for i in 7:
		box(.255*i-.78,-1.326,-.012,.269,.21+.189*sin(i),.39,"66753b",CLOTH,.026)

func fit():
	fitted=true
	layer="decor"
	for s in [-1,1]:
		for j in 3:
			at(s*2.84,0,2.45-2.21*j,-90.*s)
			table("row"+str(s,"/",j),2.15)
			flats(j,s)
		at(0,0,s*1.179)
		table("island"+str(s),1.42,.93,2.275)
		seedlings(s)
	at(0,0,-4.39)
	table("potting",4.245)
	potting()

func table(slot,w,h=.87,d=.97):
	tag_item("green_bench","Bàn ươm","utility",slot,str(w),SOURCE+"table")
	hit(0,.5*h,0,w,h,d)
	for x in [-1,1]:
		for z in [-1,1]:box(x*(w*.5-.089),h*.5,z*(d*.5-.083),.113,h,.117,FRAME,METAL,.012)
	for y in [.24,h-.104]:
		for s in [-1,1]:box(0,y,s*(d*.5-.061),w,.132,.102,OAK,WOOD,.012)
	for j in 4:box(0,h-.039,(j-1.5)*d*.25,w+.029,.078,d*.25-.017,"a77b4f",WOOD,.008)
	end_item()

func flats(j,s):
	tag_item("green_stock","Cây trong chậu","utility",str(s,"/",j),str(j),SOURCE+"flats")
	for i in 5:
		var x=(i-2)*.402
		var c=TERRA if j!=2 else "334a45"
		box(x,1.017,0,.305,.294,.305,c,CHINA,.016)
		box(x,1.142,0,.351,.081,.352,c,CHINA,.012)
		box(x,1.187,0,.299,.021,.289,BED)
		var h=.286+.11*sin(i*2.+s)+.12*j
		box(x,1.182+.5*h,0,.059,h,.064,"658344")
		box(x,1.189+h*.648,0,.33,.107,.168,"537435",CLOTH,.018)
		box(x,1.19+h*.826,0,.18,.155,.361,"769431",CLOTH,.021)
		if j!=2:box(x,1.239+h,.012,.169,.15,.204,["eebe54","bb4d34","e48e49"][(i+j)%3],CLOTH,.022)
	box(0,1.91,0,2.215,.069,.061,IRON,METAL,.005)
	for x in [-.786,.786]:
		box(x,2.68,-.37,.058,.052,.809,FRAME,METAL,.005)
		box(x,2.29,0,.04,.784,.04,IRON,METAL)
		box(x,1.827,0,.098,.106,.097,"738986",METAL,.009)
	end_item()

func seedlings(s):
	tag_item("green_seedlings","Khay cây con","utility",str(s),"starts",SOURCE+"seedlings")
	for j in 3:
		var z=(j-1)*.729
		box(0,.997,z,1.3,.134,.652,"3c4a43",PLASTIC,.016)
		box(0,1.069,z,1.226,.023,.592,BED)
		for i in 5:
			for k in [-1,1]:
				var x=(i-2)*.223
				var y=1.125+.031*cos(j+i*1.46+k)
				box(x,y,z+k*.136,.183,.1,.093,"51833d",CLOTH,.016)
				box(x,y+.067,z+k*.136,.111,.113,.189,"86a445",CLOTH,.014)
		box(-.556,1.206,z,.146,.254,.033,CAP,PLASTIC,.006)
		box(-.556,1.286,z+.018,.103,.043,.01,TERRA)
	end_item()

func potting():
	tag_item("green_potting","Bàn sang chậu","utility","tools","1996",SOURCE+"potting")
	box(0,1.698,-.431,4.15,1.64,.075,OAK,WOOD,.013)
	for j in 2:
		box(0,1.589+.492*j,-.203,4.218,.092,.512,"ba935e",WOOD,.012)
		for i in 8:
			var x=.49*(i-3.5)
			var y=1.819+.492*j
			box(x,y,-.191,.359,.364,.178,["ded2b2","c99250","bc653c"][(j+i)%3],CLOTH,.018)
			box(x,y+.112,-.092,.287,.076,.026,FRAME)
			box(x,y-.035,-.092,.14,.148,.026,["74933a",TERRA,"ba7e3b","a64531"][(i+2*j)%4])
			box(x+.036,y+.041,-.076,.094,.041,.03,"4e722e",CLOTH)
	for i in 4:
		for j in 3-i%2:
			box(-1.79+i*.35,.986+.127*j,.14,.264,.232,.258,TERRA,CHINA,.014)
			box(-1.79+i*.35,1.087+.127*j,.14,.293,.065,.29,"ce7850",CHINA,.009)
	box(.092,.987,.09,1.249,.234,.684,FRAME,METAL,.016)
	box(.092,1.113,.09,1.14,.035,.594,BED)
	box(1.577,1.108,.102,.515,.476,.421,"81918a",METAL,.021)
	for s in [-1,1]:box(1.577+s*.202,1.456,.1,.057,.255,.067,IRON,METAL)
	box(1.577,1.601,.1,.46,.062,.063,IRON,METAL)
	box(1.577,1.347,.131,.271,.015,.176,IRON)
	for j in 4:box(1.292-j*.113,1.061+.074*j,.098,.15,.102,.135,SILVER,METAL,.009)
	box(.939,1.323,.098,.099,.143,.203,IRON,METAL,.019)
	box(.886,1.331,.098,.021,.107,.158,SILVER,METAL,.005)
	end_item()

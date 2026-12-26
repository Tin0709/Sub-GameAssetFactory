extends "homestead.gd"
## Central stair family. Two bedrooms and a workroom above the public floor.
## Use the original Hawkins stair, closed stringers, floor masks and fittings.
func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	batch_glass(glass_above)
	stops=[["Hiên",entrance,depth+.86],["Phòng khách",-2.29,3.77],["Bếp",1.99,-3.69],["Chân thang",0.,3.91],["Chiếu nghỉ",0.,-3.78,H],["Phòng ngủ",-2.47,3.77,H],["Phòng làm việc",3.15,-3.7,H]]
	yaw_stops=[0.,51.,-63.,0.,180.,72.,-56.]
	shots=[["Mặt tiền",11,5.5,23,0,3.71,0],["Cầu thang",0,1.6,4.79,0,2.,-.2],["Phòng trẻ",-1.76,4.81,-4.36,-4.,4.24,-1.41],["Phòng làm việc",2.85,4.81,-4.65,4.,4.3,-.64] if address!="Ridge-7" else ["Máy thu",2.73,4.86,-4.53,4.6,4.265,-5.98],["Khách", -2.16,1.62,4.59,-4.52,1.,1.12]]
	if not defer_fit:bind_storey()

func bind_storey():
	upper=mat.duplicate()
	high_field=SunMap.bake(illumination.bind(1))
	use_light(upper,high_field)
	upper.set_shader_parameter("loft",true)
	for key in ["up","decor_up"]:
		for part in layers[key].get_children():part.material_override=upper
	storey.channel="upper_fade"
	storey.setup(upper,[layers.up,layers.decor_up])

func stream(nearby:bool):
	super.stream(nearby)
	if nearby and not upper:bind_storey()
	if upper:layers.decor_up.visible=nearby
	if not nearby:
		low=false
		if transitioning():set_process(true)

func room(p:Vector3)->String:
	if absf(p.x)<.95 and absf(p.z)<2.69:return "Cầu thang"
	for entry in rooms:
		if entry[1]==floor_index and entry[0].has_point(Vector2(p.x,p.z)):return entry[2]
	return "Hành lang" if absf(p.x)<width and absf(p.z)<depth else "Sân"

func build_plan():
	style=2
	var ridge=address=="Ridge-7"
	var rowe=address=="Six-4"
	var axis=3.46 if not ridge else 4.06
	for j in 2:
		floor_y=j*H
		layer="up" if j else "walls"
		var face=[[-axis,2.38 if rowe else 1.92,.9],[entrance,1.64],[axis,2.15,.9]]
		if j:
			face=[[-axis,1.85,1.],[0.,1.24,1.1],[axis,1.85,1.]]
			if ridge:face=[[-5.,1.33,.94],[-2.91,1.33,.94],[0.,1.52,1.12],[4.09,2.61,1.]]
			if rowe:face=[[-3.75,2.56,1.02],[3.75,2.56,1.02]]
		facade(0,depth,0.,width,face)
		facade(0,-depth,180.,width,[[-axis,1.53,1.19],[0.,1.35,1.] if j else [0.,1.56],[axis,1.39,1.5]])
		for s in [-1,1]:
			facade(width*s,0,90.*s,depth,[[-2.74,1.57,1.09],[2.39,1.77,1.12]])
		at(0,floor_y,0)
		for s in [-1,1]:
			for k in [-1,1]:box(width*s,1.523,depth*k,.376,3.046,.376,trim,WOOD,.016)
			box(0,2.921,s*depth,width*2-.376,.21,.419,trim,WOOD,.015)
		if j==0:
			box(0,-.177,0,width*2+.42,.29,depth*2+.42,"837769",BLOCK,.017)
			box(0,-.041,0,width*2-.12,.086,depth*2-.12,"bf8d61",WOOD,.003)
		else:
			# The slab follows each lot, only the 1.70 x 5.20 opening is invariant.
			for s in [-1,1]:
				base(s*(width+.85)*.5,-.112,0,width-.85,.224,depth*2,"bc966f",WOOD,.004)
				base(0,-.112,s*(depth+2.6)*.5,1.7,.224,depth-2.6,"bc966f",WOOD,.004)
				box(s*width,-.114,0,.4,.31,2.*depth+.42,trim,WOOD,.013)
				box(0,-.113,s*depth,2.*width-.4,.31,.403,trim,WOOD,.013)
			hit(.918,.53,0,.14,1.06,5.188)
			for n in 18:box(.918,.513,(n-8.5)*.294,.099,1.07,.099,HONEY,WOOD,.013,0.,true)
			box(.918,1.022,0,.172,.133,5.293,CEDAR,WOOD,.013)
		for s in [-1,1]:
			var offset=2.394 if s==1 and j else 1.235
			wall_run(offset*s,0,90,2.*(depth-.1655),[-3.68,3.68])
			if s<0 or (j and not ridge) or (rowe and not j):
				var near=offset+.081
				var far=width-.1655
				partition(s*(near+far)*.5,0,0.,far-near)
		for s in [-1,1]:
			zone(0,4.12*s,2.46,depth-2.64,"Chiếu nghỉ" if j else "Sảnh",j)
			zone(-axis,s*depth*.5,width-1.32,depth,("Phòng ngủ" if s>0 else "Phòng trẻ") if j else ("Phòng khách" if s>0 else "Tắm giặt"),j)
			zone(axis,s*depth*.5,width-1.32,depth,("Phòng riêng" if s>0 else "Thư phòng") if j else ("Phòng ăn" if s>0 else "Bếp"),j)
	cap()
	stairs()

func build_roofs():
	super.build_roofs()
	floor_y=0.

func fit():
	fitted=true
	layer="decor"
	if address=="Oak-4":
		stargazing()
		return
	var ridge=address=="Ridge-7"
	furnishing_slot="lounge"
	at(-width+.854,0,2.39,90.)
	sofa("835645" if ridge else "586c80",3 if ridge else 2)
	at(-width+2.47,0,2.39,90.)
	quilt(0,0,2.92,2.51,MOSS if ridge else WINE,LINEN)
	table(1.52,.827,.43)
	mug(.48,.43,-.13,DENIM)
	at(-width+2.45,0,.679)
	crt()
	furnishing_slot="porch-books"
	at(-width+1.76,0,depth-.804,180.)
	chest(1.94)
	books(-.84,.934,.016,4)
	at(-3.63,0,1.336-depth)
	washroom(true,0.,.017)
	at(.647-width,0,-2.11,90.)
	tub()
	at(-2.22,0,-.72,180.)
	laundry()
	furnishing_slot="kitchen"
	if ridge:
		at(width-.658,0,-2.81,-90.)
	else:
		at(width-1.91,0,-depth+.659)
	kitchen("af9056" if ridge else "547677",1.,.479)
	at(width-2.373,0,2.89)
	dining()
	layer="decor_up"
	furnishing_slot="master"
	at(1.59-width,H,2.35,90.)
	bed("798651" if ridge else "95564c")
	at(1.-width,H,.69)
	chest(1.02,2)
	lamp(.691,LINEN,true)
	at(1.71-width,H,depth-.74,180.)
	wardrobe()
	furnishing_slot="child"
	if ridge:
		at(1.66-width,H,-depth+1.51)
		bed("a66c36",1.39)
		at(3.257-width,H,.809-depth)
		chest(1.31,2)
		lamp(.691)
		at(2.15-width,H,-.79,180.)
		table(2.31,.91,.793)
		chair(-.45,1.02)
		books(.32,.793,-.08,4)
		at(2.15-width,H,-3.22)
		quilt(0,0,2.5,1.53,WINE,LINEN)
	else:
		at(1.58-width,H,-1.31,90.)
		bed(MOSS,1.43)
		at(.71-width,H,-3.63,90.)
		chest(1.588)
		books(-.62,.934,0,4)
		at(-3.64,H,-depth+.67)
		table(2.36,.87,.758)
		chair(-.53,1.)
		mug(.671,.758,0,WINE)
		at(-3.54,H,-2.83)
		quilt(0,0,2.54,1.46,DENIM,LINEN)
	upper_east()

func upper_east()->void:
	furnishing_slot="study"
	if address=="Oak-4":
		at(width-.81,H,-2.61,-90.)
		table(2.67,1.,.79)
		computer(.51,.79,0)
		books(-.991,.79,0,6)
		chair(.391,1.034)
	elif address=="Ridge-7":
		at(4.34,H,.678-depth)
		table(3.27,1.07,.833)
		chair(.43,1.129)
		books(-1.31,.833,.016,5)
		receiver()
	else:
		at(4.16,H,-.747,180.)
		table(2.733,.967,.791)
		chair(.134,1.04)
		sewing()
	furnishing_slot="spare"
	if address=="Ridge-7":
		at(width-.85,H,1.53,-90.)
		sofa(MOSS,2)
		at(width-2.44,H,1.62,-90.)
		quilt(0,0,3.19,2.19,DENIM,LINEN)
		table(1.17,.774,.43)
		books(-.38,.43,.11,4)
	elif address=="Six-4":
		at(width-1.21,H,1.71)
		bed(WINE,1.32)
		at(3.29,H,.76)
		chest(1.29,2)
		lamp(.691)
	else:
		at(4.66,H,.71)
		chest(1.42)
		books(-.51,.934,0,6)
		at(4.89,H,2.66,-90.)
		sofa(WINE,1)
		at(4.13,H,4.83,180.)
		table(1.89,.746,.75)
		chair(0,1.039)

const SOURCE="../../world/hall_house.gd::"

func receiver():
	tag_item("shortwave","Máy thu sóng ngắn","decor","bishop-radio","walnut",SOURCE+"receiver")
	box(.36,1.09,-.117,1.361,.517,.52,WALNUT,WOOD,.026)
	box(.36,1.09,.149,1.306,.459,.061,"45413b",METAL,.009)
	for i in 8:box(-.249+i*.057,1.109,.183,.027,.316,.017,INK,RIB)
	box(.612,1.164,.189,.688,.168,.026,"ce9546",GLAZE,.008,.24)
	for j in 14:box(.316+.046*j,1.195,.207,.013,.037+.032*int(j%3==0),.012,INK,PACK)
	for j in 3:box(.368+.239*j,.977,.209,.112,.098,.093,SILVER,METAL,.012)
	box(.92,1.773,-.239,.032,.863,.032,IRON,METAL,.004)
	end_item()

func sewing():
	tag_item("treadle","Máy may và vải","decor","rowe-hem","enamel",SOURCE+"sewing")
	box(.176,.832,0,.888,.082,.498,CREAM,METAL,.015)
	box(.423,1.063,-.016,.301,.451,.322,CREAM,METAL,.02)
	box(.154,1.273,-.016,.824,.203,.369,CREAM,METAL,.026)
	box(-.181,1.11,0,.141,.217,.214,IRON,METAL,.014)
	box(-.181,.938,.014,.023,.133,.024,SILVER,METAL)
	box(.624,1.161,.0,.107,.248,.234,IRON,METAL,.021)
	box(.441,1.445,-.034,.081,.173,.084,WINE,CLOTH,.009)
	box(.19,1.265,.179,.508,.049,.024,"46716b",METAL,.004)
	box(-.695,.814,0,.878,.041,.662,DENIM,CLOTH,.009)
	box(-.856,.872,.03,.524,.079,.613,"ba7954",CLOTH,.011)
	end_item()

extends "res://scenes/dev/architecture/creek/fixtures.gd"
## Local fronts look along +Z. Feet, doors, drawers and joints stay chunky.
const LINEN:="f6ddb0"
const MOSS:="77834f"
const DENIM:="52779a"
const WINE:="a44b38"
const BIRCH:="e0ab6d"
const CEDAR:="985732"
const CORD:="543831"
const SKY:="95c6cb"

func legs(w,d,h,t:=.128)->void:
	for i in [-1,1]:
		for j in [-1,1]:box(i*(w-t)*.5,h*.5,j*(d-t)*.5,t,h,t,WALNUT,WOOD,.014,0.,true)

func cushion(x,y,z,w,d,c,turn:=0.)->void:
	var home:=frame
	frame=home.translated_local(Vector3(x,y,z)).rotated_local(Vector3.UP,turn)
	box(0,0,0,w,.206,d,c,CLOTH,.064)
	box(0,.081,0,w-.105,.081,d-.08,c,CLOTH,.026)
	frame=home

func quilt(x,z,w,d,c,trim)->void:
	tag_item("rug","Thảm dệt","decor",furnishing_slot,str(c,"-",w,"x",d),"living.gd::quilt")
	box(x,.018,z,w,.021,d,c,CARPET,.005)
	for side in [-1,1]:
		for i in int(w*8):
			box(x-w*.5+.096+.125*i,.016,z+side*(d*.5+.039),.064,.019,.084,trim,CLOTH)
	end_item()

func sofa(c,n:=3)->void:
	tag_item("sofa","Sofa","living",furnishing_slot,str(c,"-",n),"living.gd::sofa")
	var w:=n*.714+.42
	hit(0,.48,0,w,.96,1.02)
	legs(w-.12,.85,.22)
	box(0,.272,0,w-.1,.24,.92,c,CLOTH,.043)
	for i in n:
		var x:float=(i-(n-1)*.5)*.714
		box(x,.475,.116,.704,.221,.809,c,CLOTH,.047)
		box(x,.79,-.35,.703,.92,.29,c,CLOTH,.061)
		box(x,.521,.52,.663,.021,.012,Color(c).lightened(.08),CLOTH)
	var home:=frame
	for k in [-1,1]:
		box(k*(w/2-.103),.551,0,.218,.683,1.04,c,CLOTH,.05)
		if k==1 and n==1:continue
		frame=home.translated_local(Vector3(k*(w*.5-.46),.806,-.006)).rotated_local(Vector3.FORWARD,k*.164).rotated_local(Vector3.RIGHT,-1.19)
		cushion(0,0,0,.469,.47,LINEN if k<0 else "d4864d")
		frame=home
	end_item()

func bed(c,w:=1.89)->void:
	tag_item("bed","Giường ngủ","bedroom",furnishing_slot,str(c,"-",w),"living.gd::bed")
	hit(0,.36,0,w,.72,2.29)
	tagged.recipe=["bed_parts",c,w]
	bed_parts(1,c,w)
	end_item()

func bed_parts(version,c,w):
	if version==0:
		bed_047(c,w)
		return
	var rail=.425
	var lintel=1.081
	var clear=w-.36
	var back=-.974
	var z=back-.09
	# Rear posts are also the rear legs. Rails and slats share stop planes.
	for sign_x in [-1,1]:
		var x=sign_x*(w-.18)*.5
		box(x,.625,z,.18,1.25,.18,CEDAR,WOOD,0.,0.,true)
		box(x,.105,.996,.18,.21,.18,WALNUT,WOOD,0.,0.,true)
	box(0,(.21+rail)*.5,.07,w,rail-.21,2.088,CEDAR,WOOD)
	box(0,(.21+rail)*.5,z,clear,rail-.21,.18,CEDAR,WOOD)
	box(0,(lintel+1.245)*.5,z,clear,1.245-lintel,.163,HONEY,WOOD)
	if version==2:
		box(0,(lintel+rail)*.5,z,clear,lintel-rail,.105,HONEY,17*32+WOOD)
	else:
		var n=6 if w>1.5 else 4
		for i in n:
			box(clear*((i+.5)/n-.5),(rail+lintel)*.5,z,.094,lintel-rail,.105,WALNUT,INFILL,0.,0.,true)
	var fold=-.333
	var sheet=.747
	box(0,(rail+sheet)*.5,(back+fold)*.5,w-.022,sheet-rail,fold-back,LINEN,CLOTH)
	box(0,(rail+.825)*.5,(fold+1.16)*.5,w+.064,.825-rail,1.16-fold,c,10*32+CLOTH,.044)
	var pillows=2 if w>1.5 else 1
	for i in pillows:
		box((i-(pillows-1)*.5)*w*.446,sheet+.107,-.662,w*(.408 if pillows==2 else .745),.214,.468,MILK,12*32+CLOTH,.054)

func bed_047(c,w):
	legs(w,2.23,.211,.18)
	box(0,.327,0,w,.232,2.23,CEDAR,WOOD,.023)
	for k in [-1,1]:box(k*(w*.5-.085),.808,-1.064,.185,.879,.184,CEDAR,WOOD,.021,0.,true)
	for i in 7:box((i-3)*(w-.32)/7.,.828,-1.065,.092,.61,.102,WALNUT,WOOD,.012,0.,true)
	box(0,1.152,-1.065,w-.16,.169,.144,HONEY,WOOD,.016)
	# Head of mattress meets a single wrapped duvet. Stripe uses metric height.
	box(0,.59,-.668,w-.028,.315,.644,LINEN,CLOTH,.064)
	box(0,.58,.407,w+.064,.45,1.506,c,THROW,.045)
	box(0,.81,-.305,w+.055,.093,.21,Color(c).lightened(.19),CLOTH,.028)
	for k in [-1,1]:
		if w>1.5:cushion(k*w*.224,.851,-.678,w*.404,.451,MILK,k*.074)
	if w<=1.5:cushion(0,.851,-.678,w*.72,.451,MILK)

func chest(w:=1.22,n:=3)->void:
	tag_item("chest","Tủ ngăn kéo","bedroom",furnishing_slot,str(w,"-",n),"living.gd::chest")
	var h:=.205+n*.243
	hit(0,h*.5,0,w,h,.599)
	if w<1. and n==2:
		tagged.recipe=["nightstand",w,n]
		nightstand(1,w,n)
	else:chest_047(w,n)
	end_item()

func nightstand(version,w,n):
	if version==0:
		chest_047(w,n)
		return
	var top=.205+n*.243
	var sill=.104
	var cap=top-.086
	for sx in [-1,1]:
		for sz in [-1,1]:box(sx*(w*.5-.112),sill*.5,sz*.183,.13,sill,.13,WALNUT,WOOD,0.,0.,true)
	box(0,(sill+cap)*.5,0,w-.056,cap-sill,.521,CEDAR,16*32+WOOD)
	box(0,(cap+top)*.5,0,w,top-cap,.62,HONEY,15*32+WOOD)
	var pitch=(cap-sill-.032)/n
	for i in n:
		# Single movable face per drawer, keep its optional pull in the same span.
		part_name="Ngăn "+str(i+1)
		var y=sill+.016+(i+.5)*pitch
		box(0,y,.291,w-.142,pitch-.014,.061,HONEY,(12+version)*32+WOOD)
		if version==2:box(0,y,.344,.234,.06,.045,"deb276",METAL)

func chest_047(w,n):
	var h=.205+n*.243
	legs(w-.082,.49,.104)
	box(0,h*.5+.029,0,w-.048,h-.15,.49,CORD,WOOD,.017)
	for s in [-1,1]:box(s*(w*.5-.063),h*.5+.026,0,.087,h-.102,.55,CEDAR,WOOD,.011,0.,true)
	for i in n:drawer(0,.26+.243*i,.256,w-.23,.222,HONEY)
	box(0,h-.043,0,w,.086,.62,HONEY,WOOD,.014)

func wardrobe()->void:
	tag_item("wardrobe","Tủ quần áo","bedroom",furnishing_slot,"base","living.gd::wardrobe")
	base(0,1.02,0,1.5,2.04,.63,CORD,WOOD)
	box(0,2.077,0,1.58,.108,.72,HONEY,WOOD,.017)
	for s in [-1,1]:
		box(.366*s,1.062,.352,.712,1.897,.096,CEDAR,WOOD,.017,0.,true)
		box(.366*s,1.07,.404,.56,1.693,.038,HONEY,WOOD,.008,0.,true)
		box(.101*s,1.06,.444,.064,.301,.077,SILVER,METAL,.012)
	end_item()

func lamp(y,c=LINEN)->void:
	tag_item("lamp","Đèn bàn","light",furnishing_slot,c,"living.gd::lamp")
	emitter(.052,y+.411,.033,2.92,.73,2)
	box(0,y+.034,0,.293,.068,.26,WALNUT,WOOD,.013)
	box(0,y+.207,0,.099,.302,.098,HONEY,WOOD,.016)
	for i in 3:box(0,y+.358+i*.108,0,.437-i*.043,.113,.428-i*.043,c,CLOTH,.022,.67)
	box(0,y+.66,0,.074,.071,.078,WALNUT,WOOD,.012)
	end_item()

func books(x,y,z,qty:int)->void:
	tag_item("books","Bộ sách","decor",furnishing_slot,qty,"living.gd::books")
	for i in qty:
		var h:=.227+.034*(i%3)
		var a:float=x+.083*i
		var c:String=[MOSS,DENIM,WINE,LINEN,CORD][i%5]
		box(a,y+h*.5,z,.078,h,.184,c,SPINE,.005)
	end_item()

func crt()->void:
	furnishing_slot="media"
	chest(1.62,2)
	tag_item("crt","TV đèn hình","living",furnishing_slot,"base","living.gd::crt")
	box(0,1.044,0,1.085,.731,.599,CORD,WOOD,.047)
	box(0,1.062,.304,1.012,.653,.074,"413e38",PLASTIC,.016)
	box(-.072,1.072,.345,.772,.538,.075,"191e28",GLAZE,.022)
	box(-.072,1.075,.38,.682,.446,.022,"384451",GLAZE,.006)
	for i in 2:box(.399,1.248-.116*i,.352,.082,.081,.054,SILVER,METAL,.013)
	for j in 5:box(.393,.852+j*.041,.345,.123,.019,.018,INK)
	box(0,1.44,0,.253,.09,.124,INK,PLASTIC,.012)
	var was:=frame
	for s in [-1,1]:
		frame=was.translated_local(Vector3(s*.127,1.57,0)).rotated_local(Vector3.BACK,-s*.77)
		box(0,0,0,.024,.396,.028,IRON,METAL)
	frame=was
	end_item()

func table(w,d,h)->void:
	tag_item("table","Bàn gỗ","living",furnishing_slot,str(w,"x",d,"x",h),"living.gd::table")
	hit(0,h*.5,0,w,h,d)
	legs(w-.174,d-.142,h-.074,.139)
	box(0,h-.142,0,w-.193,.142,d-.146,CEDAR,WOOD,.014)
	box(0,h-.052,0,w,B_TOP,d,HONEY,WOOD,.017)
	if h<.6:box(0,.148,0,w-.224,.076,d-.207,CEDAR,WOOD,.013)
	end_item()

func mug(x,y,z,c)->void:
	tag_item("mug","Cốc sứ","kitchen",furnishing_slot,c,"living.gd::mug")
	box(x,y+.073,z,.148,.143,.139,c,CHINA,.024)
	box(x,y+.145,z,.101,.008,.099,CORD)
	box(x+.1,y+.075,z,.068,.079,.036,c,CHINA,.01)
	end_item()

func dining()->void:
	furnishing_slot="dining"
	table(1.47,.89,.793)
	for s in [-1,1]:
		furnishing_slot="seat-a" if s<0 else "seat-b"
		tag_item("plate","Bộ đĩa ăn","kitchen",furnishing_slot,"base","living.gd::dining")
		box(.26*s,.801,s*.21,.627,.014,.37,MOSS,CLOTH)
		box(.23*s,.825,s*.181,.27,.047,.24,MILK,CHINA,.014)
		end_item()
		mug(-.014*s,.809,.274*s,WINE if s>0 else LINEN)
		var save:=frame
		frame=save.rotated_local(Vector3.UP,PI if s<0 else 0.)
		chair(.23,.789)
		frame=save

func kitchen(c)->void:
	# 3.92 m run. Range, sink and fridge.
	part_name="Tủ bếp"
	tag_item("kitchen","Bếp và bồn rửa","kitchen",furnishing_slot,c,"living.gd::kitchen")
	base(0,.43,0,3.04,.856,.742,c,WOOD)
	box(0,.092,.376,3.017,.101,.03,INK)
	for i in 5:
		var x:float=-.41+i*.425
		box(x,.495,.402,.411,.667,.064,c,WOOD,.013,0.,true)
		box(x,.483,.431,.323,.556,.026,Color(c).darkened(.08),WOOD,.008,0.,true)
		box(x-.099,.684,.471,.055,.178,.061,SILVER,METAL,.012)
		if i==4:
			box(x,1.995,-.158,.426,.832,.441,c,WOOD,.015)
			box(x,1.995,.067,.409,.811,.054,Color(c).lightened(.09),WOOD,.01,0.,true)
			box(x+.115,1.751,.104,.047,.17,.052,SILVER,METAL,.008)
	box(0,.889,0,3.122,.109,.871,PAPERWHITE,STONE,.018)
	part_name="Chậu rửa"
	box(.226,.951,.047,.818,.023,.557,SILVER,METAL)
	box(.226,.967,.052,.662,.016,.434,IRON,METAL)
	box(.226,1.133,-.255,.077,.38,.077,SILVER,METAL,.011)
	box(.226,1.306,-.124,.078,.079,.309,SILVER,METAL,.012)
	part_name="Bếp lò"
	box(-1.081,.473,.41,.834,.765,.123,MILK,METAL,.012)
	box(-1.081,.433,.48,.721,.46,.04,INK,GLAZE,.012)
	box(-1.081,.698,.526,.72,.052,.092,IRON,METAL,.009)
	for i in 4:
		box(-1.361+i*.185,.785,.492,.08,.081,.069,IRON,METAL,.013)
		box(-1.276+i%2*.395,.957,-.19+floorf(i*.5)*.388,.312,.058,.292,INK,METAL,.014)
		box(-1.276+i%2*.395,.989,-.19+floorf(i*.5)*.388,.212,.028,.182,IRON,METAL)
	box(-1.08,1.795,-.164,.896,.174,.523,CREAM,METAL,.021)
	box(-1.08,1.794,-.448,.842,.127,.057,IRON,METAL,.006)
	box(-1.08,1.702,-.171,.693,.021,.321,IRON,RIB,.004)
	end_item()
	tag_item("fridge","Tủ lạnh","kitchen",furnishing_slot,"base","living.gd::kitchen")
	base(-1.989,.949,0,.851,1.897,.782,"cdc6a9",METAL,.029)
	for i in 2:
		box(-1.989,.676+i*.951,.419,.858,1.251-i*.698,.107,MILK,METAL,.029)
		box(-1.716,1.033+i*.473,.501,.071,.333,.066,IRON,METAL,.01)
	for i in 3:box(-2.243+.164*i,1.6+.062*(i%2),.48,.111,.124,.024,[WINE,MOSS,DENIM][i],PLASTIC,.005)
	end_item()

func laundry()->void:
	tag_item("laundry","Máy giặt","utility",furnishing_slot,"base","living.gd::laundry")
	base(0,.474,0,.795,.948,.706,MILK,METAL,.03)
	box(0,.505,.359,.563,.564,.043,IRON,METAL,.013)
	box(0,.502,.392,.429,.424,.052,"476777",GLAZE,.015)
	for i in 3:box(-.179+i*.17,.862,.369,.081,.066,.046,IRON,METAL,.011)
	for i in 3:box(.043,.984+.08*i,0,.496,.087,.419,[MOSS,MILK,LINEN][i],CLOTH,.026)
	end_item()

func tub()->void:
	tag_item("tub","Bồn tắm","bath",furnishing_slot,"base","living.gd::tub")
	hit(0,.305,0,1.75,.61,.807)
	box(0,.162,0,1.717,.31,.797,MILK,CHINA,.042)
	for s in [-1,1]:
		box(0,.41,s*.365,1.751,.353,.116,MILK,CHINA,.027)
		box(s*.817,.41,0,.134,.351,.647,MILK,CHINA,.023)
	box(.636,.604,-.249,.069,.303,.066,SILVER,METAL,.012)
	box(.558,.735,-.245,.209,.061,.071,SILVER,METAL,.012)
	box(.812,.647,.041,.171,.124,.499,DENIM,CLOTH,.031)
	end_item()

func landscape()->void:
	tag_item("landscape","Tranh phong cảnh","decor",furnishing_slot,"base","living.gd::landscape")
	box(0,0,0,1.548,.89,.075,CORD,WOOD,.016)
	box(0,0,.04,1.385,.751,.002,"ffffff",SCENERY)
	end_item()

func planter(x,y,z,floral:=true)->void:
	tag_item("planter","Chậu cây","decor",furnishing_slot,"base","living.gd::planter")
	box(x,y+.17,z,.413,.364,.413,WINE,CHINA,.033)
	box(x,y+.344,z,.489,.074,.487,"bf6944",CHINA,.016)
	box(x,y+.385,z,.414,.023,.414,CORD)
	var save:=frame
	for i in 7:
		frame=save.translated_local(Vector3(x,y+.378,z)).rotated_local(Vector3.UP,2.4*i).rotated_local(Vector3.RIGHT,.184+.137*i)
		box(0,.19,0,.067,.392,.054,MOSS)
		box(0,.356,0,.174,.279,.136,"597437" if i%2==0 else "829434",CLOTH,.033)
		if floral and i%2==0:box(0,.496,0,.158,.136,.156,WINE if i%3==0 else LINEN,CLOTH,.033)
	frame=save
	end_item()

func hearth()->void:
	tag_item("hearth","Lò sưởi","living",furnishing_slot,"base","living.gd::hearth")
	base(0,1.431,0,2.208,2.862,.713,"876052",BRICK)
	box(0,.109,.421,2.582,.217,.79,"a98e7d",STONE,.018)
	box(0,.711,.374,1.387,.974,.055,"282021")
	for k in [-1,1]:
		box(k*.791,.781,.429,.195,1.119,.219,"c18c69",BRICK,.012)
		box(k*.452,.372,.671,.074,.388,.083,INK,METAL)
		box(0,.414+k*.086,.539,1.027,.157,.173,CEDAR,WOOD,.054)
	box(0,1.321,.435,1.834,.228,.176,"bb7959",BRICK,.015)
	box(0,1.543,.201,2.454,.171,.873,HONEY,WOOD,.021)
	end_item()
	frame=frame.translated_local(Vector3(0,2.245,.38))
	landscape()

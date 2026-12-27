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
	box(0,0,0,w,.206,d,c,ink(24,CLOTH),.051)
	frame=home

func quilt(x,z,w,d,c,trim)->void:
	tag_item("rug","Thảm dệt","decor",furnishing_slot,str(c,"-",w,"x",d),"living.gd::quilt")
	var prev=frame
	frame=frame.translated_local(Vector3(x,.024,z)).rotated_local(Vector3.RIGHT,-PI*.5)
	sculpt(2,0,0,0,w,d+.156,.005,c,print_face(34,CLOTH))
	frame=prev
	end_item()

func sofa(c,n:=3)->void:
	tag_item("sofa","Sofa","living",furnishing_slot,str(c,"-",n),"living.gd::sofa")
	var w:=n*.714+.42
	hit(0,.48,0,w,.96,1.02)
	legs(w-.12,.85,.22)
	box(0,.272,0,w-.1,.24,.92,c,CLOTH,.043)
	for i in n:
		var x:float=(i-(n-1)*.5)*.714
		box(x,.475,.116,.704,.221,.809,c,ink(24,CLOTH),.047)
		box(x,.79,-.35,.703,.92,.29,c,ink(24,CLOTH),.061)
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
		box(.366*s,1.062,.362,.712,1.897,.108,HONEY,ink(23,WOOD),0.,0.,true)
		box(.101*s,1.06,.444,.064,.301,.077,SILVER,METAL,.012)
	end_item()

func lamp(y,c=LINEN,corner_socket:=false)->void:
	tag_item("lamp","Đèn bàn","light",furnishing_slot,c,"living.gd::lamp")
	# In a tight corner the finial projects a square umbra onto the adjoining wall.
	# Seat the socket towards that corner, still inside the shade.
	if corner_socket:emitter(-.056,y+.431,-.06,2.92,.73,2)
	else:emitter(.095,y+.426,.073,2.92,.73,2)
	box(0,y+.034,0,.293,.068,.26,WALNUT,WOOD,.013)
	box(0,y+.207,0,.099,.302,.098,HONEY,WOOD,.016)
	for i in 3:box(0,y+.358+i*.108,0,.437-i*.043,.108,.428-i*.043,c,ink(45,CLOTH),0.,.67)
	box(0,y+.66,0,.074,.071,.078,WALNUT,WOOD,.012)
	end_item()

func books(x,y,z,qty:int)->void:
	tag_item("books","Bộ sách","decor",furnishing_slot,qty,"living.gd::books")
	for i in qty:
		var h:=.227+.034*(i%3)
		var a:float=x+.083*i
		var c:String=[MOSS,DENIM,WINE,LINEN,CORD][i%5]
		box(a,y+h*.5,z,.078,h,.184,c,print_face(47,CLOTH,Faces.COVER))
	end_item()

# Preserve approved furniture placements unless a new lot requests a flush fit.
var television_lift:=0.
func crt()->void:
	furnishing_slot="media"
	chest(1.62,2)
	var cabinet:=frame
	frame=frame.translated_local(Vector3.UP*television_lift)
	tag_item("crt","TV đèn hình","living",furnishing_slot,"base","living.gd::crt")
	box(0,1.044,0,1.085,.731,.599,CORD,WOOD,.047)
	box(0,1.062,.304,1.012,.653,.092,"413e38",ink(21,PLASTIC))
	box(0,1.44,0,.253,.09,.124,INK,PLASTIC,.012)
	var was:=frame
	for s in [-1,1]:
		frame=was.translated_local(Vector3(s*.127,1.57,0)).rotated_local(Vector3.BACK,-s*.77)
		box(0,0,0,.024,.396,.028,IRON,METAL)
	frame=cabinet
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
	cup(x,y,z,.148,.145,c)
	end_item()

func dining()->void:
	furnishing_slot="dining"
	table(1.47,.89,.793)
	for s in [-1,1]:
		furnishing_slot="seat-a" if s<0 else "seat-b"
		tag_item("plate","Bộ đĩa ăn","kitchen",furnishing_slot,"base","living.gd::dining")
		box(.26*s,.801,s*.21,.627,.014,.37,MOSS,print_face(35,CLOTH,Faces.TOP))
		sculpt(Form.PLATE,.245*s,.836,s*.181,.31,.056,.31,MILK,print_face(36,CHINA,Faces.COVER))
		end_item()
		mug(-.014*s,.809,.274*s,WINE if s>0 else LINEN)
		var save:=frame
		frame=save.rotated_local(Vector3.UP,PI if s<0 else 0.)
		chair(.23,.789)
		frame=save

func fridge_door(index:int)->int:
	return 38+index

func kitchen(c,fit_x:=1.,back_depth:=.48)->void:
	# Same modular run in each house. Fit across the alcove, keep heights/depths fixed.
	var start:=frame
	frame=frame.scaled_local(Vector3(fit_x,1.,1.))
	part_name="Tủ bếp"
	tag_item("kitchen","Bếp và bồn rửa","kitchen",furnishing_slot,c,"living.gd::kitchen")
	hit(0,.43,0,3.04,.856,.742)
	box(0,.356,0,3.04,.708,.742,c,WOOD)
	box(0,.092,.376,3.017,.101,.03,INK)
	for i in 5:
		var x:float=-.41+i*.425
		box(x,.495,.405,.411,.667,.077,c,ink(23,WOOD),0.,0.,true)
		box(x-.099,.684,.471,.055,.178,.061,SILVER,METAL,.012)
		if i==4:
			var front:=.0625
			box(x,1.995,(front-back_depth)*.5,.426,.832,front+back_depth,c,WOOD,.015)
			box(x,1.995,.067,.409,.811,.054,Color(c).lightened(.09),WOOD,.01,0.,true)
			box(x+.115,1.751,.104,.047,.17,.052,SILVER,METAL,.008)
	part_name="Chậu rửa"
	basin_top(0,0,3.122,.871,.944,.234,.226,.047,.723,.478,true)
	tap(.226,.944,-.293)
	part_name="Bếp lò"
	box(-1.081,.473,.41,.834,.765,.123,MILK,ink(30,METAL))
	box(-1.081,.698,.509,.72,.052,.092,IRON,METAL)
	for i in 4:
		box(-1.276+i%2*.395,.96,-.19+floorf(i*.5)*.388,.312,.041,.292,INK,ink(29,METAL))
	box(-1.08,1.795,-.164,.896,.174,.523,CREAM,METAL,.021)
	box(-1.08,1.794,-(.422+back_depth)*.5,.842,.127,back_depth-.422,IRON,METAL,.006)
	box(-1.08,1.702,-.171,.693,.021,.321,IRON,RIB,.004)
	end_item()
	tag_item("fridge","Tủ lạnh","kitchen",furnishing_slot,"base","living.gd::kitchen")
	base(-1.989,.949,0,.851,1.897,.782,"bdb69f",METAL,0.)
	for i in 2:
		box(-1.989,.674+i*.938,.427,.858,1.253-i*.689,.092,MILK,print_face(fridge_door(i),METAL))
		box(-1.672,1.033+i*.473,.506,.063,.333,.066,IRON,METAL)
	end_item()
	frame=start

func laundry()->void:
	tag_item("laundry","Máy giặt","utility",furnishing_slot,"base","living.gd::laundry")
	base(0,.474,0,.795,.948,.706,MILK,print_face(40,METAL),0.)
	box(0,.417,.368,.564,.563,.04,IRON,print_face(41,GLAZE))
	end_item()

func tub()->void:
	tag_item("tub","Bồn tắm","bath",furnishing_slot,"base","living.gd::tub")
	hit(0,.305,0,1.75,.61,.807)
	box(0,.046,0,1.75,.092,.807,MILK,print_face(42,CHINA,Faces.TOP))
	surround(0,.32,0,1.75,.456,.807,"e8e2d1",CHINA,0,0,1.482,.582)
	surround(0,.579,0,1.77,.062,.831,MILK,CHINA,0,0,1.477,.578)
	var wall=frame
	frame=frame.rotated_local(Vector3.UP,-PI*.5)
	tap(0,.61,.0-.808)
	frame=wall
	box(-.807,.662,0,.154,.104,.412,DENIM,print_face(43,CLOTH,Faces.COVER))
	end_item()

func landscape()->void:
	tag_item("landscape","Tranh phong cảnh","decor",furnishing_slot,"base","living.gd::landscape")
	box(0,0,0,1.548,.89,.075,CORD,WOOD,.016)
	box(0,0,.04,1.385,.751,.002,"ffffff",SCENERY)
	end_item()

func planter(x,y,z,floral:=true)->void:
	tag_item("planter","Chậu cây","decor",furnishing_slot,"base","living.gd::planter")
	earthen(x,y,z,.477,.402)
	var save:=frame
	for i in 7:
		frame=save.translated_local(Vector3(x,y+.306,z)).rotated_local(Vector3.UP,2.4*i).rotated_local(Vector3.RIGHT,.184+.137*i)
		box(0,.165,0,.037,.34,.04,MOSS)
		sculpt(Form.LEAF,0,.341,0,.192,.324,.077,"597437" if i%2==0 else "829434",print_face(45,CLOTH,Faces.PAIR))
		if floral and i%2==0:box(0,.492,0,.142,.121,.13,WINE if i%3==0 else LINEN,print_face(46,CLOTH,Faces.ALL))
	frame=save
	end_item()

func hearth(art_depth:=.38)->void:
	tag_item("hearth","Lò sưởi","living",furnishing_slot,"base","living.gd::hearth")
	base(0,1.431,0,2.208,2.862,.713,"876052",BRICK)
	box(0,.109,.421,2.582,.217,.79,"a98e7d",STONE,.018)
	box(0,.711,.374,1.387,.974,.055,"282021")
	for k in [-1,1]:
		box(k*.791,.781,.429,.195,1.119,.219,"c18c69",BRICK,.012)
		box(k*.452,.372,.671,.074,.388,.083,INK,METAL)
		box(0,.374+k*.0785,.544,1.027,.157,.173,CEDAR,WOOD,.054)
	box(0,1.321,.435,1.834,.228,.176,"bb7959",BRICK,.015)
	box(0,1.543,.201,2.454,.171,.873,HONEY,WOOD,.021)
	end_item()
	frame=frame.translated_local(Vector3(0,2.245,art_depth))
	landscape()

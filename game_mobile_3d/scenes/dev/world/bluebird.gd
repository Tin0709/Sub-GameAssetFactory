extends "homestead.gd"
## Former general store on Mill Road. A 1970s refit left the brick parapet intact.
const SOURCE="../../world/bluebird.gd::"
const POOL="326b87"
const SEA="79b9b8"
const FOAM="f4e6ca"
const RUST_RED="b94230"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Vỉa hè",0.,9.3],["Máy giặt",-4.36,1.7],["Máy sấy",4.22,1.3],["Bàn gấp",.0,.0],["Phòng máy",0.,-4.6]]
	yaw_stops=[0.,90.,-90.,90.,-90.]
	shots=[["Mill Road",9,4,22,0,2,5],["Máy giặt",-.3,1.65,4.28,-5,1,1.71],["Bàn gấp",.44,1.7,-1.81,3.,1,1.4],["Phòng máy",-.8,1.64,-4.28,4,1.4,-5.1]]

func build_plan():
	trim=FOAM
	paper="ddd7bd"
	accent=POOL
	envelope([[-4.65,2.36,.65],[-2.15,1.72,.65],[0.,1.75],[2.15,1.72,.65],[4.65,2.36,.65]],
		[[-2.02,1.27,1.62],[0.,1.56],[3.43,2.23,1.54]],
		[[-4.74,1.57,1.55]],[[4.52,1.84,1.07]])
	layer="walls"
	at(0,0,0)
	box(0,.009,0,12.51,.012,12.71,"d0c8ad",TILE)
	for s in [-1,1]:
		box(s*3.65,.019,1.61,.245,.01,9.44,SEA,TILE)
		box(s*3.65,.02,1.61,.083,.012,9.44,POOL,TILE)
	partition(0,-3.,0,12.51,0.)
	at(0,0,0)
	for x in [-4.,0.,4.]:
		zone(x,1.76,4.,9.52,"Giặt" if x<0 else "Gấp đồ" if x==0 else "Sấy")
	zone(0,-4.75,12.81,3.47,"Kỹ thuật")
	cap()

# The four light probes feed the shared residential light field. The visible
# fixtures in the public room are continuous fluorescent strips, not pendants.
func zone(x,z,w,d,title,l:=0)->void:
	if z<0:
		super.zone(x,z,w,d,title,l)
		return
	rooms.append([Rect2(x-w*.5,z-d*.5,w,d),l,title])
	lamps_at[l].append(Vector2(x,z))
	at(x,0,z)
	emitter(0,2.369,0,4.89,1.38,1)

func under_roof(f:Vector3)->bool:
	# Start lifting the deep parapet as Jade passes the sidewalk seam.
	var edge=10.69 if cover.inside else 10.14
	if absf(f.x)<6.79 and f.z>=depth and f.z<edge:
		cover.inside=true
		return true
	return super.under_roof(f)

func build_roofs():
	layer="roof"
	at(0,0,0)
	box(0,3.18,0,13.22,.226,13.41,"635e5b",TAR,.014)
	for s in [-1,1]:
		box(6.42*s,3.49,0,.37,.89,13.04,paint,BRICK,.01)
		box(6.42*s,3.961,0,.453,.099,13.17,FOAM,STONE,.013)
		box(0,3.49,6.52*s,13.2,.89,.37,paint,BRICK,.01)
		box(0,3.961,6.52*s,13.42,.099,.46,FOAM,STONE,.013)
		# Insulated ducts rising above the dryer bank.
		for j in 3:
			var z=-1.72+1.84*j
			box(s*5.79,3.65,z,.45,.77,.45,IRON,METAL,.021)
			box(s*5.79,4.05,z,.59,.21,.58,SILVER,METAL,.02)
			box(s*5.79,4.182,z,.64,.082,.655,POOL,METAL,.009)
	box(0,4.22,6.52,9.82,1.64,.4,paint,BRICK,.009)
	box(0,5.09,6.52,10.04,.159,.56,FOAM,STONE,.011)
	box(0,4.22,6.82,9.42,1.44,.214,POOL,METAL,.024)
	word("BLUEBIRD",0,4.23,6.96,.145,FOAM,.67)
	for s in [-1,1]:
		for j in 3:box(s*(3.69+.12*j),4.018+.21*j,6.953,.834-j*.163,.106,.051,SEA,METAL,.009,.43)

	layer="roof"
	for x in [-4.,0.,4.]:
		for z in [-1.37,3.38]:
			at(x,0,z)
			tag_item("wash_light","Đèn trần đôi","light",str(x,"_",z),"strip",SOURCE+"wash_light")
			box(0,2.892,0,.47,.143,1.83,POOL,METAL,.013)
			for k in [-1,1]:box(.114*k,2.788,0,.134,.078,1.783,BULB,CHINA,.008,1.28)
			end_item()

func build_entry():
	layer="roof"
	at(0,0,depth)
	box(0,2.84,1.04,13.54,.213,2.14,POOL,RIB,.014)
	box(0,2.81,2.104,13.58,.568,.232,FOAM,METAL,.017)
	word("COIN LAUNDRY",0,2.81,2.245,.054,POOL,0.)
	for s in [-1,1]:
		for y in [2.753,2.893]:box(s*4.55,y,2.237,4.22,.068,.033,SEA,METAL,.006)
	for j in 4:
		var x=-4.68+j*3.12
		box(x,2.702,1.,1.43,.08,.235,BULB,CHINA,.008,1.46)
		emitter(x,2.46,1.,3.94,.92,3)
	layer="outside"
	box(0,-.061,.945,13.54,.138,1.96,"d0c4ab",STONE,.013)
	for s in [-1,1]:
		box(s*3.76,.359,.199,5.31,.46,.088,POOL,RIB,.01)
		box(s*3.76,.611,.279,5.4,.087,.242,FOAM,STONE,.012)
		base(s*6.38,1.38,1.805,.128,2.72,.128,SEA,METAL)
	at(0,0,-depth,180.)
	box(0,2.72,.85,3.44,.15,1.72,POOL,RIB,.012)
	box(0,-.059,.99,3.44,.144,2.01,"ab9e86",STONE,.012)
	word("STAFF",0,2.52,.231,.032,POOL,0.)

func build_wing():
	layer="outside"
	for s in [-1,1]:
		at(s*6.12,0,-depth-.318,180.)
		box(0,1.75,0,.15,3.5,.168,SILVER,METAL,.016)
		for y in [.41,2.42]:box(0,y,0,.198,.111,.195,IRON,METAL,.009)

func age_lot():
	layer="wear"
	at(-4.65,0,depth+.38)
	for j in 3:box(0,1.01+j*.448,0,2.77,.274,.106,OAK,WOOD,.009)
	layer="story"
	at(1.12,0,4.13)
	for j in 5:box(.37*j,.032,.74*sin(j),.269,.02,.298,PAPERWHITE,PACK)
	layer="greenery"
	at(0,0,0)
	for j in 7:box(-5.7+.18*j,.164,-7.18+.17*sin(j),.241,.348+.16*cos(j),.269,MOSS,CLOTH)

func fit():
	fitted=true
	layer="decor"
	for i in 6:
		at(-5.709,.017,-2.21+1.042*i,90.)
		furnishing_slot="wash-"+str(i)
		laundry()
		at(5.707,.017,-2.211+1.042*i,-90.)
		tag_item("dryer","Máy sấy đôi","utility","dry-"+str(i),"coin",SOURCE+"dryer")
		base(0,1.08,0,.986,2.16,.856,"dedaca",METAL,.018)
		for j in 2:
			var y=.51+j*1.04
			box(0,y,.459,.667,.686,.074,IRON,print_face(41,GLAZE))
			box(-.364,y,.491,.053,.292,.099,SILVER,METAL,.009)
			box(0,y+.431,.447,.963,.141,.057,POOL,METAL,.006)
			box(.28,y+.431,.493,.171,.054,.037,INK,PLASTIC)
			box(-.23,y+.431,.489,.171,.081,.033,FOAM,PACK)
		end_item()
	for s in [-1,1]:
		at(s*2.56,.018,.69,90.*s)
		furnishing_slot="island-"+str(s)
		table(3.66,1.19,.931)
		tag_item("folding","Khăn sạch và giỏ","utility",furnishing_slot,"linen",SOURCE+"folding")
		box(0,.956,0,3.72,.05,1.245,FOAM,PLASTIC,.013)
		for j in 4:box(.895,1.0225+j*.083,.087,.721,.083,.509,SEA if j%2 else MILK,CLOTH,.021)
		box(-1.,1.012,0,.76,.067,.48,POOL,PLASTIC,.011)
		for k in [-1,1]:
			box(-1.,1.321,.245*k,.827,.047,.045,SEA,PLASTIC,.009)
			box(-1.+.39*k,1.321,0,.047,.047,.49,SEA,PLASTIC,.009)
			for j in 8:box(-1.36+.102*j,1.171,.235*k,.042,.29,.036,SEA,PLASTIC)
			for j in 4:box(-1.+.375*k,1.171,-.15+.101*j,.031,.29,.046,SEA,PLASTIC)
		end_item()
		at(s*3.66,.017,5.77,180.)
		tag_item("waiting_row","Ghế chờ nhựa","living","bench-"+str(s),"vinyl",SOURCE+"waiting_row")
		hit(0,.46,0,2.51,.92,.643)
		for k in [-1,1]:
			box(k*.864,.199,0,.109,.393,.107,IRON,METAL,.008)
			box(k*.864,.04,0,.194,.077,.586,IRON,METAL,.009)
		box(0,.363,0,2.56,.093,.129,SILVER,METAL,.01)
		for k in 4:
			var x=-.945+.63*k
			var color=POOL if k%2 else SEA
			box(x,.461,0,.581,.108,.59,color,PLASTIC,.024)
			box(x,.696,-.267,.568,.54,.109,color,PLASTIC,.027)
		end_item()
	at(-2.27,.016,-2.508)
	tag_item("change_machine","Máy đổi xu","utility","quarters","coin",SOURCE+"change_machine")
	base(0,.895,0,1.08,1.79,.617,POOL,METAL)
	box(0,1.51,.323,.983,.331,.063,FOAM,METAL,.008)
	word("CHANGE",0,1.51,.371,.024,POOL,0.)
	box(0,1.14,.321,.476,.19,.058,SILVER,METAL,.011)
	box(0,1.14,.366,.382,.062,.053,INK,METAL)
	box(0,.725,.347,.42,.268,.099,INK,METAL,.01)
	box(0,.591,.414,.455,.072,.182,IRON,METAL,.01)
	end_item()
	at(2.412,.016,-2.534)
	tag_item("soap_vendor","Máy bán xà phòng","utility","suds","mint",SOURCE+"soap_vendor")
	base(0,.89,0,1.66,1.78,.571,SEA,METAL)
	word("SOAP",0,1.56,.314,.037,FOAM,.19)
	for k in 4:
		var x=-.58+.38*k
		box(x,1.173,.298,.31,.369,.065,FOAM if k%2 else RUST_RED,PACK,.007)
		box(x,1.16,.337,.27,.092,.015,POOL,PACK)
		box(x,.861,.32,.132,.091,.076,SILVER,METAL,.008)
	box(0,.562,.299,1.47,.327,.061,INK,METAL)
	end_item()
	at(3.931,.016,-5.765)
	furnishing_slot="maintenance"
	desk()
	at(-4.496,.016,-5.49)
	tag_item("water_heat","Bình nóng và đường ống","utility","supply","plant",SOURCE+"water_heat")
	for k in [-1,1]:
		var x=.69*k
		base(x,1.,0,1.24,2.,1.22,"c3c1ae",METAL,.068)
		for y in [.18,1.83]:box(x,y,0,1.26,.084,1.24,IRON,METAL,.027)
		box(x,1.17,.622,.343,.53,.028,FOAM,PACK)
		box(x,1.3,.641,.31,.091,.021,RUST_RED,PACK)
		box(x,2.37,0,.163,.74,.162,"a46847",METAL,.021)
	box(0,2.731,0,2.49,.168,.165,"a46847",METAL,.018)
	end_item()

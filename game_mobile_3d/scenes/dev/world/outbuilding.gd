extends "homestead.gd"
## Three secondary farms with drive-in bays. Use farm atlas panels and the
## residential streaming path so a rural visit costs no extra resident interiors.
const SOURCE="../../world/outbuilding.gd::"
const STRAW="d6a34d"
const ZINC="828685"
const PINE="bc8150"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Sân",0.,9.5],["Cửa kho",0.,depth-.82],["Gian trái",-1.33,0.],["Gian phải",1.33,.1]]
	yaw_stops=[0.,0.,90.,-90.]
	shots=[["Sân",8.,6.,16.,0.,1.75,0.],["Trong kho",.2,1.61,depth-.3,-3.1,1.21,-1.],["Dụng cụ",0.,1.65,-.1,4.32,1.,.18]]

func build_plan():
	layer="walls"
	var crib=address=="Farm-H"
	var pack=address=="Farm-F"
	trim="ebd7ab" if not crib else "936440"
	accent=spec[12]
	paper="b98458"
	at(0,0,0)
	box(0,-.114,0,2*width+.28,.252,2*depth+.283,"877568",STONE,.016)
	for s in [-1,1]:
		for k in [-1,1]:
			base(s*width,1.53,k*depth,.346,3.06,.346,trim,WOOD,.015)
			box(s*width,.256,k*depth,.411,.52,.411,"927d64",STONE,.015)
		# Board-and-batten front around a clear 3.55 m opening.
		var length=width-2.02
		var x=s*(1.85+length*.5)
		base(x,1.49,depth,length,2.98,.212,paint,WOOD,.009)
		box(x,.196,depth+.121,length,.37,.087,WALNUT,WOOD,.009)
		for j in 7:box(x+length*(j-3)/7.,1.632,depth+.128,.078,2.53,.067,paint,WOOD,.008)
		box(1.878*s,1.41,depth+.034,.207,2.82,.339,trim,WOOD,.014)
		if crib:
			at(s*width,0,0,90.*s)
			hit(0,1.5,0,2.*depth-.35,2.99,.215)
			for j in 15:box(0,.127+j*.2,0,2.*depth-.342,.159,.157,paint,WOOD,.009)
			for x1 in [-2.19,0,2.19]:box(x1,1.508,.105,.136,3.,.103,trim,WOOD,.012)
			at(0,0,0)
		else:
			facade(s*width,0,90.*s,depth,[[-1.71,1.91,1.33],[1.68,1.79,1.33]] if pack else [[0.,2.27,1.74]])
			at(0,0,0)
	box(0,2.869,depth,2.*width,.386,.413,trim,WOOD,.021)
	facade(0,-depth,180.,width,[[-2.83,1.614,1.41],[2.83,1.614,1.41]] if pack else [[0.,2.32,1.62]])
	zone(0,0,2*width,2*depth,spec[1])
	cap()
	at(0,0,0)
	for s in [-1,1]:
		var z=s*(depth-.66)
		for j in [z,z*.37]:
			box(0,2.839,j,2*width-.286,.238,.21,WALNUT,WOOD,.015)
			for k in [-1,1]:
				var current=frame
				frame=current.translated_local(Vector3(k*(width-.753),2.457,j)).rotated_local(Vector3.BACK,.79*k)
				box(0,0,0,.126,1.121,.157,OAK,WOOD,.011)
				frame=current
		box(s*(width-.234),2.677,0,.18,.159,depth*2-.372,CEDAR,WOOD,.014)
		for j in [-1,1]:
			layer="walls"
			box(s*(width-.245),1.353,j*(depth-.66),.176,2.673,.184,OAK,WOOD,.011)
		layer="roof"
	# Running boards stop above Jade and stay below the cross ties.
	box(0,2.912,0,.067,.067,2*depth,IRON,METAL)
	box(0,2.605,-depth+.23,2*width-.452,.202,.137,WALNUT,WOOD,.014)

func build_entry():
	at(0,0,depth)
	layer="outside"
	box(0,2.734,.369,8.24,.114,.122,IRON,METAL,.014)
	for s in [-1,1]:
		var x=2.974*s
		base(x,1.355,.312,1.984,2.626,.151,"637975" if address=="Farm-F" else paint,WOOD,.014)
		for n in 7:box(x+(n-3)*.263,1.34,.391,.237,2.399,.046,paint,WOOD,.005)
		for k in [-1,1]:
			box(x,.146 if k<0 else 2.53,.434,2.,.162,.117,trim,WOOD,.01)
			box(x+.689*k,2.65,.476,.097,.287,.089,IRON,METAL,.009)
		var prev=frame
		frame=prev.translated_local(Vector3(x,1.334,.439)).rotated_local(Vector3.BACK,s*.86)
		box(0,0,0,2.846,.136,.119,trim,WOOD,.009)
		frame=prev
		box(x-s*.83,1.22,.495,.073,.323,.11,IRON,METAL,.008)
	box(0,-.071,1.611,4.32,.16,3.211,"a28c73",STONE,.009)
	layer="roof"
	var run=spec[6][2]
	for j in 4:
		box(0,3.213-.064*j,(j+.5)*run/4.,8.91,.118,run/4.,spec[12],RIB,.011)
	box(0,2.93,run,8.99,.135,.12,ZINC,METAL,.011)
	box(0,2.889,.63,.563,.185,.323,BULB,CHINA,.015,1.21)
	emitter(0,2.474,.82,4.1,.72,3)
	if address=="Farm-F":
		at(0,0,depth+.181)
		box(0,3.677,0,5.61,.77,.154,"3b534b",WOOD,.02)
		word("FINLEY",0,3.68,.102,.089,trim,.0)
		for s in [-1,1]:
			box(s*2.22,3.526,-.131,.132,.789,.121,WALNUT,WOOD,.009)
			box(s*2.22,3.66,-.49,.137,.12,.69,WALNUT,WOOD,.01)
			for y in [3.392,3.941]:box(s*2.653,y,.081,.064,.064,.061,ZINC,METAL,.006)
	if address=="Farm-H":
		at(0,0,depth+.563)
		box(0,3.951,0,1.96,.82,.166,trim,WOOD,.013)
		for j in 4:box(0,3.691+j*.168,.107,1.72,.101,.094,WALNUT,WOOD,.008)
	if address=="Farm-P":
		at(0,0,depth+.592)
		for x in [-1.06,1.06]:box(x,4.14,-.963,.131,1.64,1.961,WALNUT,WOOD,.012)
		box(0,4.145,0,2.41,1.657,.11,WALNUT,WOOD,.01)
		for j in 9:box((j-4)*.24,4.145,.079,.226,1.48,.06,PINE,WOOD,.009)
		for y in [3.361,4.928]:box(0,y,.143,2.5,.129,.148,trim,WOOD,.012)
		box(0,5.1,.413,.174,.21,1.73,WALNUT,WOOD,.014)
		box(0,4.896,1.12,.118,.311,.11,IRON,METAL,.006)

func build_wing():
	layer="outside"
	at(0,0,0)
	for s in [-1,1]:
		box((width+.216)*s,1.49,-depth+.24,.131,3.,.154,ZINC,METAL,.011)
		box((width+.334)*s,.09,-depth+.24,.382,.151,.147,ZINC,METAL,.009)

func age_lot():
	at(0,0,0)
	layer="wear"
	for i in 2:box(0,1.58+.48*i,-depth-.272,2.98,.189,.076,OAK,WOOD,.01)
	layer="greenery"
	for j in 9:box(-width+.277*j,.143,depth+.73+.18*cos(j),.367,.323+.151*sin(j),.317,MOSS,CLOTH,.021)
	layer="story"
	for j in 3:box(2.44+.56*j,.068,depth+.955+.175*j,.352,.145,.406,"746451",PACK,.017)

func fit():
	fitted=true
	layer="decor"
	match address:
		"Farm-H":
			at(0,.018,-depth+.691)
			tag_item("feed_barrels","Thùng chứa hạt","utility","end","galvanized",SOURCE+"grain")
			for j in 3:
				var x=(j-1)*.966
				hit(x,.51,0,.814,1.012,.811)
				sculpt(Form.DRUM,x,.504,0,.816,1.014,.819,"788079",print_face(97,METAL,Faces.WRAP))
				sculpt(Form.ROLL,x,.974,0,.711,.083,.714,STRAW,360*32+CLOTH)
			end_item()
			for s in [-1,1]:
				at(3.529*s,.014,-.12)
				tag_item("crib","Ngăn chứa bắp","utility",str(s),"slats",SOURCE+"crib")
				hit(0,.823,0,2.13,1.673,5.314)
				box(0,.588,0,2.02,1.152,5.22,"c38932",360*32+CLOTH,.026)
				for n in 8:
					for k in [-1,1]:
						box(k*1.04,.139+n*.21,0,.114,.167,5.341,OAK,WOOD,.014)
						box(0,.139+n*.21,2.614*k,1.974,.167,.122,PINE,WOOD,.01)
				for j in 5:box(-s*1.136,.875,(j-2)*1.297,.138,1.74,.157,WALNUT,WOOD,.009)
				for j in 9:
					for n in 5:box(-.773+n*.386,1.151+.11*sin(j+n),-2.284+.556*j,.404,.323,.581,"dcaa49" if (j+n)%3 else "c5943f",360*32+CLOTH,.03)
				end_item()
		"Farm-F":
			at(-4.673,.014,0.,90.)
			furnishing_slot="grading"
			table(4.25,1.411,.911)
			for j in 3:
				at(-4.674,.931,-1.299+j*1.29)
				bushel("apples-"+str(j),true)
			for j in 4:
				at(4.912,.014,-2.67+j*1.271,90)
				bushel("ship-"+str(j),false)
			at(3.411,.014,-3.324)
			furnishing_slot="ledger"
			table(1.71,.851,.823)
			books(-.692,.823,.08,3)
			chair(.252,1.05)
			at(-.45,.014,-3.681)
			tag_item("packing_scale","Cân thùng cơ","utility","scales","steel",SOURCE+"scale")
			base(0,.12,0,1.4,.235,1.04,"475454",METAL)
			box(0,.242,0,1.32,.06,1.017,ZINC,METAL,.014)
			box(0,.86,-.427,.168,1.261,.138,IRON,METAL,.008)
			box(0,1.48,-.427,.796,.497,.282,"495252",METAL,.025)
			box(0,1.5,-.274,.686,.371,.038,LINEN,CHINA,.011)
			for j in 9:box((j-4)*.071,1.61,-.251,.018,.078,.012,INK,METAL)
			box(.071,1.486,-.243,.022,.214,.012,"99452f",METAL)
			end_item()
		"Farm-P":
			at(0,0,.272-depth)
			tag_item("hay_tools","Chĩa cỏ và cào","utility","end","ash",SOURCE+"tools")
			for x in [-1.32,1.32]:box(x,1.15,0,.161,2.25,.113,WALNUT,WOOD,.012)
			for y in [.46,1.59]:box(0,y,.064,3.59,.174,.112,OAK,WOOD,.009)
			for j in 4:
				var x=-.981+j*.654
				box(x,1.266,.161,.071,1.714,.086,PINE,WOOD,.008)
				box(x,.484,.168,.413,.064,.079,IRON,METAL,.007)
				for k in 4:box(x+(k-1.5)*.123,.332,.165,.036,.276,.046,ZINC,METAL)
			end_item()
			for s in [-1,1]:
				at(4.*s,.017,-.32)
				tag_item("hay_stack","Kiện cỏ trên kê gỗ","utility",str(s),"straw",SOURCE+"stack")
				for n in 4:box((n-1.5)*.66,.084,0,.184,.168,5.654,WALNUT,WOOD)
				for i in 2:
					for j in 6:
						var qty=2+(j+i+int(s>0))%2 if j<4 else 1
						var x=(i-.5)*1.243
						var z=(j-2.5)*.904
						hit(x,.18+qty*.32,z,1.24,qty*.64,.884)
						for k in qty:
							box(x,.49+k*.64,z,1.228,.632,.88,"d5a750" if k%2 else STRAW,360*32+CLOTH,.024)
							for t in [-1,1]:box(x+.342*t,.49+k*.64,z,.04,.637,.892,"89642d",CLOTH,.004)
				end_item()

func bushel(slot,full):
	tag_item("fruit_crate","Sọt táo","utility",slot,"apple" if full else "empty",SOURCE+"bushel")
	hit(0,.344,0,.924,.684,.743)
	box(0,.043,0,.86,.086,.686,PINE,WOOD,.011)
	for s in [-1,1]:
		for t in [-1,1]:box(s*.369,.34,t*.254,.091,.663,.083,WALNUT,WOOD,.011)
		for i in 3:
			box(0,.149+.202*i,.336*s,.915,.156,.066,PINE,WOOD,.009)
			box(.424*s,.149+.202*i,0,.062,.156,.61,OAK,WOOD,.007)
	if full:
		for i in 4:
			for j in 3:box((i-1.5)*.183,.558+.049*sin(j+i),(j-1)*.16,.183,.186,.176,"a73220" if (i+j)%4 else MOSS,CLOTH,.039)
	end_item()

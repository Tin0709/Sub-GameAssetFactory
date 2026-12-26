extends "homestead.gd"
## Two mixed-grade classrooms flanking a central passage from the
## Park Street gate to the schoolyard. Local +Z looks north.
const SOURCE="../../world/school.gd::"
const NAVY="294954"
const KEYSTONE="e5d3a9"
const GOLD="e4ae4f"

func build_lot(id:String,defer_fit:=false):
	super.build_lot(id,defer_fit)
	stops=[["Cổng trường",0.,12.],["Sảnh",0.,2.6],["Lớp nhỏ",-3.35,.12],["Lớp lớn",3.35,.12],["Văn phòng",-4.51,4.57],["Phòng giáo viên",4.51,4.57],["Sân sau",0.,-10.31]]
	yaw_stops=[0.,0.,54.,-54.,180.,180.,180.]
	shots=[["Park Street",14.,5.,25.,0.,2.71,5.],["Sảnh",.32,1.59,6.85,0.,1.42,-3.],["Lớp nhỏ",-3.,1.64,.76,-7.5,1.29,-6.4],["Lớp lớn",3.,1.64,.76,7.5,1.29,-6.4],["Văn phòng",-3.1,1.56,4.35,-5.63,1.12,7.45],["Sân sau",-6.9,3.2,-20.4,0.,2.7,-3.]]

func build_plan():
	trim=KEYSTONE
	accent=NAVY
	paper="ede1c3"
	var side=[[-6.04,3.12,.87],[-2.06,3.12,.87],[2.6,1.27,1.18],[6.17,1.58,1.76]]
	envelope([[-9.63,1.72,1.78],[-5.19,3.54,.92],[0.,2.12],[5.19,3.54,.92],[9.63,1.72,1.78]],
		[[-9.82,1.53,.95],[-3.31,1.18,1.36],[0.,2.04],[3.31,1.18,1.36],[9.82,1.53,.95]],
		side,[[-6.17,1.58,1.76],[-2.6,1.27,1.18],[2.06,3.12,.87],[6.04,3.12,.87]])
	for s in [-1,1]:
		wall_run(2.12*s,-3.376,90.,9.717,[-3.436])
		partition(6.762*s,1.563,0,9.105)
		partition(2.12*s,6.02,90.,4.43)
		partition(7.85*s,6.02,90.,4.43)
		wall_run(6.762*s,3.723,0.,9.105,[-2.25,2.78] if s>0 else [-2.78,2.25])
		zone(6.8*s,-3.43,9.28,9.83,"Lớp nhỏ" if s<0 else "Lớp lớn")
		zone(4.96*s,6.08,5.72,4.64,"Văn phòng" if s<0 else "Phòng giáo viên")
		zone(9.63*s,6.08,3.52,4.64,"Vệ sinh đông" if s<0 else "Vệ sinh tây")
		zone(7.*s,2.64,8.74,2.14,"Hành lang đông" if s<0 else "Hành lang tây")
	zone(0.,0.,4.24,16.8,"Sảnh chính")
	cap()

func build_roofs():
	super.build_roofs()
	# Brick central pediment, set forward of the long classroom eaves.
	gable(0,8.32,3.23,3.566,3.56,1.85,spec[12],9,0.,90.)
	at(0,0,11.24)
	box(0,3.244,-1.303,6.72,.44,3.061,KEYSTONE,STONE,.014)
	box(0,3.082,.18,6.53,.836,.24,NAVY,WOOD,.016)
	for y in [2.72,3.448]:box(0,y,.307,6.57,.071,.066,GOLD,METAL,.009)
	word("FORK SCHOOL",0,3.07,.313,.073,CREAM,.09)
	box(0,4.016,.272,1.73,.659,.204,KEYSTONE,STONE,.015)
	word("1936",0,4.023,.39,.052,NAVY,.0)
	for s in [-1,1]:
		box(s*2.91,2.939,-1.26,.47,.345,3.13,KEYSTONE,STONE,.011)
		box(s*3.17,3.513,-1.362,.284,.223,3.349,KEYSTONE,STONE,.011)
	# Bell cupola stands astride the ridge.
	at(0,0,1.4)
	box(0,5.094,0,2.23,.808,2.26,KEYSTONE,WOOD,.015)
	box(0,5.431,0,2.51,.206,2.51,NAVY,METAL,.022)
	box(0,6.234,0,1.764,1.591,1.764,KEYSTONE,WOOD,.015)
	for j in 4:
		at(0,0,1.4,j*90.)
		box(0,6.227,.91,1.33,1.251,.105,NAVY,WOOD,.008)
		for i in 6:box(0,5.772+i*.18,1.015,1.19,.095,.156,"819492",METAL,.009)
	for i in 6:box(0,7.04+.225*i,0,2.61-.422*i,.236,2.61-.422*i,NAVY,RIB,.012)
	box(0,8.52,0,.116,.593,.116,GOLD,METAL,.009)

func build_entry():
	layer="outside"
	at(0,0,depth)
	box(0,-.068,1.492,6.723,.167,2.985,"bcaa8d",STONE,.012)
	for s in [-1,1]:
		var x=2.91*s
		base(x,1.402,2.537,.624,2.81,.684,paint,BRICK)
		for y in [.228,2.571]:box(x,y,2.537,.786,.295,.812,trim,STONE,.019)
		for j in [2.67,7.82,11.15]:
			box(s*j,1.512,.213,.454,3.021,.324,paint,BRICK,.009)
			for y in [.236,2.727]:box(s*j,y,.222,.55,.246,.46,trim,STONE,.016)
		for j in [5.19,9.63]:
			var size=3.99 if j<6. else 2.154
			box(j*s,2.691,.225,size,.223,.387,KEYSTONE,STONE,.012)
			box(j*s,.432,.208,size+.174,.472,.234,"935244",BRICK,.014)
		box(s*1.604,2.009,.273,.287,.553,.18,IRON,METAL,.018)
		box(s*1.604,2.009,.392,.199,.443,.113,BULB,CHINA,.018,1.47)
	emitter(0,2.315,1.34,5.2,1.72,3)
	at(0,0,-depth,180.)
	box(0,2.71,.86,4.03,.194,1.89,NAVY,RIB,.014)
	for s in [-1,1]:base(s*1.73,1.285,1.558,.192,2.57,.194,trim,WOOD)
	box(0,-.062,1.04,4.18,.153,2.11,KEYSTONE,STONE)
	emitter(0,2.14,.798,4.1,1.21,3)
	at(0,0,0)

func build_wing():
	layer="outside"
	at(0,0,-depth,180.)
	for s in [-1,1]:
		for x in [2.04,4.49,8.55,11.14]:
			box(x*s,1.509,.206,.403,3.009,.37,paint,BRICK,.012)
			box(x*s,.34,.212,.524,.574,.45,KEYSTONE,STONE,.018)
		box(s*6.52,1.58,.212,2.68,1.766,.157,KEYSTONE,STONE,.014)
		box(s*6.52,1.58,.317,2.34,1.478,.081,NAVY,WOOD,.011)
		word("HOME" if s<0 else "HAWKS",s*6.52,1.581,.367,.063,CREAM,.07)
		box(s*1.357,2.078,.221,.261,.388,.197,BULB,CHINA,.02,1.14)
	at(0,0,0)
	# Deep red and cream tile stripe across the passage.
	layer="walls"
	box(0,.007,0,4.041,.009,16.436,"b9ac93",TILE)
	box(0,.008,2.644,22.562,.009,1.966,"c5bba5",TILE)
	for side in [-1,1]:
		box(side*1.29,.017,0,.199,.015,16.43,"914637",TILE)
		for z in [-5.04,-.8,3.63,7.38]:
			box(side*1.369,.026,z,.448,.015,.458,NAVY,TILE)
	at(0,0,0)

func age_lot():
	layer="wear"
	at(5.19,0,depth+.514)
	for i in 3:box(0,1.19+.415*i,0,3.976,.294,.144,CEDAR,WOOD,.009)
	layer="greenery"
	for i in 7:box(-1.66+i*.413,.154,.072,.44,.395+.228*sin(i*2.54),.51,"627444",CLOTH)
	layer="story"
	at(-1.821,0,depth+.676)
	box(0,1.522,0,1.094,1.268,.081,CORD,WOOD,.01)
	box(0,1.518,.049,.976,1.14,.043,LINEN,PACK)
	word("MEALS",0,1.817,.079,.028,WINE,0.)
	word("REAR",0,1.521,.079,.03,NAVY,0.)
	for j in 3:box(0,1.259-j*.066,.078,.722-.127*j,.032,.016,IRON,PACK)
	at(0,0,0)

func fit():
	fitted=true
	layer="decor"

	for s in [-1,1]:
		classroom(s)
		# Both washrooms use the approved kit. Scope their identifiers
		# to the teaching wing, as the original fixture assumes one bath.
		var first=furniture_rows.size()
		at(9.145*s,0,6.24,90.*s)
		washroom(true)
		for i in range(first,furniture_rows.size()):
			furniture_rows[i].slot="wash_e" if s<0 else "wash_w"
	# Principal and staff room off the front hall.
	at(-7.17,0,5.683,90.)
	desk()
	furnishing_slot="teachers"
	at(4.95,0,6.116,90.)
	table(2.18,1.09,.788)
	for i in [-1,1]:
		at(4.95,0,6.116,90.*i)
		furnishing_slot="faculty"+str(i)
		chair(0,1.05)
		mug(.51,.789,.199,RED if i>0 else NAVY)
		at(i*1.791,0,-3.391,-90.*i)
		cubbies(i)
		at(i*2.03,0,-.46,-90.*i)
		box(-.52*i,2.512,.09,1.421,.421,.105,NAVY,WOOD,.011)
		word("1-3" if i<0 else "4-6",-.52*i,2.512,.155,.034,CREAM,0.)
		at(0,0,3.63,180.)
		for u in [4.512,9.542]:
			box(-i*u,2.546,.063,1.72,.43,.097,NAVY,WOOD,.012)
			word(("OFFICE" if i<0 else "STAFF") if u<6 else "WC",-i*u,2.557,.121,.031,CREAM,0.)
		at(1.992*i,0.,6.12,-90.*i)
		tag_item("notice_board","Bảng tin nhà trường","office",str(i),"hall",SOURCE+"fit","Sảnh")
		box(0,1.63,0,2.929,1.587,.085,WALNUT,WOOD,.016)
		box(0,1.625,.049,2.758,1.442,.037,"ba8857",CLOTH)
		word("FALL FAIR" if i<0 else "FORK HAWKS",0,2.045,.08,.04,NAVY,0.)
		for j in 5:
			var x=(j-2)*.509
			var y=1.433+.096*cos(j+2*i)
			box(x,y,.081,.422,.552,.026,[LINEN,"a9ced0","e4c966",LINEN,"e7ac8f"][j],PACK)
			box(x,y+.22,.106,.045,.046,.038,WINE,METAL)
			for line in 3:box(x,y+.065-line*.077,.098,.312-.04*line,.024,.013,IRON,PACK)
		end_item()
	at(0,0,0)

func classroom(s):
	var young=s<0
	var code="A" if young else "B"
	var seat="b35e42" if young else "376067"
	for row in 3:
		for col in 4:
			var x=3.84+2.03*col
			if young:x+=.29 if col%2==0 else -.29
			at(x*s,0,-4.367+row*1.68,0.)
			var n=row*4+col
			tag_item("student_station","Bàn ghế học sinh","office",code+str(n),code,SOURCE+"classroom","Lớp "+code)
			hit(0,.404,.247,.954,.81,1.165)
			# Tube frames, a shelf under the writing surface and a moulded back.
			for side in [-1,1]:
				var u=.396*side
				for v in [-.232,.218]:box(u,.332,v,.065,.664,.061,IRON,METAL,.009)
				box(u,.058,.0,.085,.074,.548,INK,METAL,.008)
				for v in [.37,.714]:box(u*.52,.211,v,.052,.405,.051,IRON,METAL,.007)
				box(u*.52,.559,.747,.047,.421,.059,IRON,METAL,.006)
			box(0,.501,0,.778,.072,.449,NAVY,METAL,.01)
			box(0,.661,0,.955,.081,.625,HONEY,WOOD,.014)
			box(0,.415,.546,.519,.082,.467,seat,PLASTIC,.021)
			box(0,.763,.771,.527,.241,.084,seat,PLASTIC,.017)
			if n%4!=2:
				box(-.105,.729,-.014,.28,.053,.367,["57748c",MOSS,RED,GOLD][n%4],PACK,.007)
				box(-.111,.728,-.013,.271,.033,.372,CREAM,PACK)
			if n%3==0:box(.224,.719,.067,.033,.032,.218,SUN,WOOD)
			end_item()
	# Both classes put their work up inside the hallway wall.
	at(2.237*s,0,-3.951,90.*s)
	tag_item("student_art","Tranh học sinh","decor",code,code,SOURCE+"classroom","Lớp "+code)
	box(0,1.829,0,4.84,.109,.102,OAK,WOOD,.01)
	for j in 5:
		var x=(j-2)*.923
		var ink_color=["a94c36","427062","99853e","52698e","9d5938"][j]
		box(x,1.452,.056,.787,.818,.026,LINEN,PACK)
		box(x,1.817,.085,.082,.09,.052,ink_color,METAL)
		if young:
			box(x-.111,1.36,.074,.322,.266,.017,ink_color,PACK)
			box(x-.11,1.298,.087,.095,.153,.013,NAVY,PACK)
			for r in 3:box(x-.112,1.519+.052*r,.076,.434-.114*r,.059,.021,"7b4936",PACK)
			box(x+.171,1.286,.084,.045,.318,.023,CEDAR,PACK)
			box(x+.166,1.494,.092,.197,.236,.024,MOSS,PACK)
		else:
			box(x,1.42,.076,.524,.548,.019,NAVY,PACK)
			for y in [-1,0,1]:box(x,1.44+.092*y,.092,.349-.105*abs(y),.093,.021,ink_color,PACK)
			box(x-.14,1.597,.092,.035,.036,.026,CREAM,PACK)
	end_item()
	at(6.53*s,0,-8.13)
	tag_item("chalkboard","Bảng phấn","office",code,code,SOURCE+"classroom","Lớp "+code)
	box(0,1.58,0,4.889,1.566,.172,OAK,WOOD,.018)
	box(0,1.58,.089,4.697,1.408,.055,"24423c",CLOTH)
	box(0,.862,.153,4.86,.092,.222,WALNUT,WOOD,.009)
	word("A B C D E" if young else "COUNTY MAP",-.862,1.911,.122,.037,CREAM,0.)
	word("1 2 3 4 5" if young else "1996",-.885,1.479,.122,.032,"c4c9aa",0.)
	for i in 9:
		var y=1.38+.064*i
		box(.81+.18*sin(i*.61),y,.123,.124,.072,.01,"abc0c2",PACK)
		if i%2==0:box(1.263+.124*i,y,.124,.133,.077,.013,GOLD,PACK)
	box(-1.28,.964,.15,.258,.112,.118,INK,CLOTH,.006)
	end_item()
	furnishing_slot="teacher"+code
	at(4.58*s,0,-6.481,180.)
	table(1.796,.836,.771)
	mug(.488,.772,.167,NAVY)
	chair(0,1.024)
	at(9.62*s,0,-7.417)
	furnishing_slot="shelves"+code
	chest(1.8,2)
	books(.0,.694,.0,5)

func cubbies(s):
	tag_item("lockers","Tủ đồ học sinh","office",str(s),"blue",SOURCE+"cubbies","Sảnh")
	hit(0,.91,0,4.373,1.819,.521)
	box(0,.946,0,4.372,1.802,.49,NAVY,METAL,.017)
	for j in 8:
		var x=(j-3.5)*.538
		box(x,.944,.254,.514,1.698,.068,"50777d" if j%3 else "4b7179",METAL,.011)
		for slot in 3:box(x,1.621-slot*.059,.296,.252,.028,.02,INK,METAL)
		box(x-.139,.986,.325,.073,.184,.092,SILVER,METAL,.009)
		box(x,1.354,.307,.151,.071,.033,KEYSTONE,PACK)
	end_item()

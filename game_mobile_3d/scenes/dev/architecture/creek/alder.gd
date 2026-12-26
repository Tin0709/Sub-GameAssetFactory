extends "res://scenes/dev/architecture/creek/shop.gd"
## Alder Foods, c. 1996. Receiving and utility entrance on the north apron.
const ENTRY:=-6.
const EXIT:=5.

func build()->void:
	name="AlderFoods"
	begin()
	envelope()
	fascia()
	plant()
	yard()
	interior()
	frontage()
	stamp=false
	age()
	finish()
	plants.setup(self)
	ambient.bind_alder(mat)
	cover.setup(mat,[layers.roof,layers.crown,layers.ceiling,layers.sign])
	condition(false)
	open_roof(false)
	print("ALDER modules=",count," batches=",find_children("*","MultiMeshInstance3D",true,false).size()," colliders=",solid.get_child_count())

func envelope()->void:
	layer="shell"
	at(0,0,0)
	box(0,-.055,0,34.2,.125,20.1,"dbcba8",TILE)
	for x in [-15.9,15.9]:box(x,.011,0,.28,.012,19.8,GREEN,TILE)
	for s in [-1,1]:
		at(s*16.82,0,0,s*90.)
		base(0,2.53,0,19.28,5.1,.36,BUFF,BLOCK)
		box(0,.72,.195,19.52,1.52,.12,CLAY,BRICK)
		box(0,1.52,.24,19.50,.13,.19,TRIM,STONE,.022)
		for i in [-9.76,-4.,2.,9.76]:
			box(i,2.45,.24,.56,5.,.39,"9b503c",BRICK,.029)
			box(i,.25,.29,.59,.53,.46,"968776",STONE,.03)
		for h in [3.85,4.16]:
			box(0,h,.218,19.53,.21,.132,RED if h<4 else SUN,METAL,.01)
		box(0,4.85,.28,19.85,.52,.32,GREEN,RIB,.024)
		for x in [-2.91,4.9]:
			box(x,2.43,.35,.165,4.92,.17,IRON,METAL,.018)
			box(x,.22,.466,.21,.29,.37,IRON,METAL,.02)
			for h in [.64,2.6,4.4]:box(x,h,.365,.245,.11,.209,SILVER,METAL)
		if s==1:
			box(.5,2.74,.46,7.4,1.62,.14,GREEN,WOOD,.035)
			word("ALDER FOODS",.5,2.79,.56,.095)
		else:
			for j in 3:
				box(-7.+j,2.6,.242,.85,1.06,.13,IRON,METAL)
				for k in 7:box(-7.+j,2.19+k*.13,.352,.77,.06,.11,SILVER,METAL)
	at(0,0,-9.82,180.)
	# Open loading shutter and separate staff exit.
	for seg in [[-17.,-11.7],[-10.1,9.],[12.6,17.]]:
		var w:float=seg[1]-seg[0]
		var x:float=seg[0]+w*.5
		base(x,2.5,0,w,5.,.36,"c1ad8a",BLOCK)
		box(x,.63,.227,w-.012,1.28,.12,CLAY,BRICK)
	layer="crown"
	for p in [[-10.9,1.6,2.6],[10.8,3.6,3.4]]:
		base(p[0],(5.+p[2])*.5,0,p[1],5.-p[2],.36,BUFF,BLOCK)
		for sign_x in [-1,1]:box(p[0]+sign_x*(p[1]*.5+.06),p[2]*.5+.014,.2,.18,p[2],.27,IRON,METAL,.018)
	box(10.8,3.22,.21,3.65,.49,.26,SILVER,RIB,.02,0.,true)
	box(10.8,3.98,.42,6.9,.48,1.5,GREEN,RIB,.04)
	word("RECEIVING",10.8,4.025,1.183,.048,CREAM)
	word("EXIT",-10.9,2.99,.183,.063,RED)
	for i in [-13.,-4.,3.,10.8]:
		box(i,3.58,.44,.87,.32,.6,IRON,METAL,.024)
		box(i,3.46,.66,.69,.13,.28,BULB,0,.014,1.1)
	layer="shell"
	at(0,0,9.8)
	for x in [-15.43,15.43]:base(x,2.52,0,3.06,5.04,.42,CLAY,BRICK,.025)
	layer="crown"
	base(0,4.05,0,28.05,2.0,.4,BUFF,BLOCK)
	layer="shell"
	for section in [[-14.,-7.32],[-4.68,3.68],[6.32,14.]]:
		store_window(section[0],section[1])
	for x in [ENTRY,EXIT]:
		sliding_entry(x)
	at(0,0,0)

func fascia()->void:
	for x in [-15.65,-9.65,-2.65,2.39,9.62,15.55]:
		base(x,1.7,12.55,C_POST,3.48,.34,GREEN,METAL,.029)
		box(x,.46,12.55,.62,.94,.62,CLAY,BRICK,.037)
		box(x,.956,12.55,.69,.14,.68,TRIM,STONE,.028)
		box(x,3.23,12.55,.56,.25,.5,DARK,METAL,.026)
	layer="crown"
	box(0,4.13,9.99,34.6,1.98,.46,"e6d2ad",RIB,.036)
	box(0,4.89,10.28,34.63,.28,.26,GREEN,METAL,.022)
	box(0,3.52,11.51,33.,C_LINTEL,3.6,"f3dfbb",METAL,.04)
	for i in 3:
		box(0,3.54+.175*i,13.25-.22*i,33.32,.205,.66,[GREEN,"398176","50907a"][i],METAL,.023)
	box(0,3.379,13.28,33.35,.13,.69,SUN,METAL,.017)
	box(0,3.251,13.28,33.35,.15,.64,RED,METAL,.015)
	for i in 9:box(-14+i*3.5,3.33,11.6,2.48,.092,.24,BULB,0,.016,1.45)
	layer="sign"
	# Enamel sign, stepped sunset and two firs.
	box(-2.,5.41,10.4,16.4,3.06,.58,DARK,METAL,.082)
	box(-2.,5.41,10.73,16.18,2.85,.18,CREAM,METAL,.025)
	box(-2.,5.41,10.84,15.94,2.61,.1,GREEN,METAL,.018)
	for s in [-1,1]:
		box(-2.+s*11.8,4.47,10.268,7.1,.31,.10,RED,METAL)
		box(-2.+s*11.8,4.21,10.273,7.1,.16,.11,SUN,METAL)
	word("ALDER",-2.94,5.46,10.965,.253,"fff0c4",.53)
	word("FOODS",3.26,5.24,10.93,.137,"ffe08d",.56)
	for h in [4.49,6.14]:box(3.28,h,10.953,4.05,.108,.13,SUN,METAL,.009,.32)
	badge(-8.33,5.45,10.933,1.)
	for x in [-6,5]:
		for s in [-1,1]:box(x+s*.772,3.296,12.63,.054,.178,.054,IRON,METAL)
		box(x,2.95,12.63,2.13,.54,.14,RED,METAL,.018)
		word("ENTER" if x<0 else "EXIT",x,2.95,12.702,.051,BULB,.64)
	layer="shell"

func badge(x,y,z,s:float)->void:
	for j in 9:
		var width:float=[.72,1.4,1.78,1.98,2.,1.98,1.78,1.4,.72][j]
		box(x,y+(.88-j*.22)*s,z,width*s,.22*s,.09,RED if j>5 else SUN,0,0.,.4)
	for i in 2:
		var k:=s*(1.-i*.29)
		for j in 4:
			box(x+(-.23+i*.66)*s,y+(.51-.34*j)*k-i*s*.22,z+.07+i*.052,(.2+j*.31)*k,.34*k,.09,DARK)

func plant()->void:
	layer="roof"
	box(0,5.04,0,34.1,.28,20.06,"847f76",TAR)
	for i in range(-7,8):
		box(i*2.15,5.181,0,.036,.014,19.8,"655f58")
	for s in [-1,1]:
		parapet(s,34.,20.)
	for p in [[-10.,-4.,0.],[5.,-2.,90.],[11.,-5.,180.]]:
		at(p[0],5.18,p[1],p[2])
		condenser()
	at(0,0,0)
	for p in [[-11.,-6.],[12.,4.],[14.,-1.],[-4.,3.],[-2.,-6.]]:
		box(p[0],5.25,p[1],.88,.19,.88,IRON,METAL)
		box(p[0],5.68,p[1],.42,.91,.42,SILVER,METAL,.04)
		box(p[0],6.14,p[1],.65,.16,.65,"d8ceba",METAL,.027)
	for patch in [[-12.,6.,3.,1.8],[-9.75,6.,1.5,1.],[7.,-7.,3.,2.],[4.,-7.,.9,2.]]:
		box(patch[0],5.185,patch[1],patch[2],.013,patch[3],"746f67",TAR)
	for i in 2:
		box(.289+i*.16,5.32,-7.4+i*.31,20.873-i*.32,.14,.136,"b4ac92",METAL,.018)
		box(-10.21+i*.32,5.32,-6.026+i*.155,.15,.14,2.611-i*.31,SILVER,METAL)
	for i in 10:box(-9+i*2,5.24,-7.24,.27,.15,.92,DARK,METAL)
	box(12.8,5.3,6.,2.2,.3,1.71,DARK,STONE,.041)
	box(12.8,5.51,6.,2.,.23,1.5,SILVER,RIB,.043)
	layer="ceiling"
	for x in [-12,-6,0,6,12]:
		box(x,4.662,0,.22,.49,19.6,IRON,METAL,.022)
		for z in [-7.,-2.,3.,7.]:
			tag_item("strip","Đèn tuýp","light",str("row",[-12,-6,0,6,12].find(x),"-",[-7.,-2.,3.,7.].find(z)),"alder","alder.gd::plant")
			box(x,4.32,z,3.84,.21,.56,"e8dcc1",METAL,.033)
			box(x,4.21,z,3.62,.081,.43,"fff4d4",0,.01,2.5)
			end_item()
	layer="shell"

func yard()->void:
	layer="yard"
	box(0,-.105,17.05,42.,.16,16.,"827e75",ROAD)
	box(0,-.054,11.77,35.,.17,3.71,"c4b9a5",STONE,.028)
	for i in range(-8,9):box(i*2.,.034,11.77,.025,.008,3.66,"817868")
	for a in [-14.,-.5,13.]:
		box(a,.061,13.58,6.1,.14,.23,"e8b43e",STONE,.024)
	for i in range(-5,6):
		var x:=i*2.86+1.15
		box(x,-.012,21.61,.123,.025,5.53,"f0ce77")
		if i==-3:
			for j in 8:
				at(-6.01,0,19.2+.68*j,-16.)
				box(0,-.01,0,2.27,.028,.092,"efddb0")
			at(0,0,0)
		if i<5 and i!=-3:
			box(x+1.43,.049,23.63,1.84,.15,.29,"c7ba96",STONE,.028)
			for sign_x in [-1,1]:box(x+1.43+sign_x*.59,.124,23.63,.3,.018,.29,SUN)
	for i in 6:box(-6.,-.012,14.12+i*.8,2.5,.024,.38,"dfd2ac")
	for x in [-8.,-4.,3.,7.,-16.5,16.4]:
		bollard(x,13.06)
	for x in [-18.8,18.8]:
		box(x,-.082,-1.6,4.2,.12,25.,"aaa396",STONE)
	box(-.5,-.096,-13.9,39.,.147,8.1,"978c79",ROAD)
	for x in [-13.03,-8.5]:
		bollard(x,-11.32)
	for i in 3:
		box(-10.8,-.012,-12.3-i*1.55,3.04,.016,.11,"f0c660")
	# Receiver's apron is 22.5 mm below the finished shop floor.
	var apron:=-.096+.147*.5
	for i in 2:
		at(-5.7+i*1.81,apron,-11.6,182.-i*7.)
		pallet(0.,0.,0.)
		for j in 2+i:carton(.075,.172+j*.39,0,1.14,.39,.97)
		hit(0,.6,0,1.35,1.22,1.2)
	at(2.,apron,-11.8,180.)
	for side in [-1,1]:
		base(side*2.12,.97,-.22,.22,1.94,2.99,"907f66",BLOCK)
		box(side*2.12,1.94,-.22,.31,.11,3.05,"c7b598",STONE,.024)
	base(0,.665,0,3.26,1.33,1.83,"395947",METAL,.075)
	box(0,1.38,0,3.41,.18,2.,DARK,RIB,.03)
	for x in [-1.44,0.,1.44]:box(x,.68,.91,.13,1.3,.14,GREEN,METAL)
	at(0,0,0)
	for x in [6,7.25,8.5]:
		box(x,1.32,-10.32,1.1,1.43,.63,SILVER,METAL,.045)
		box(x,1.68,-10.65,.88,.35,.09,IRON,RIB)
		box(x,.38,-10.33,.14,.82,.16,IRON,METAL)
	for x in [14.5,15.32]:box(x,3.,-10.37,.09,6.,.11,SILVER,METAL)
	for i in 16:box(14.91,.4+i*.35,-10.38,.84,.059,.1,IRON,METAL)
	light(-10.8,3.13,-10.7,5.5,1.3)
	at(-17.65,0,22.5,-14.)
	base(0,2.7,0,.36,5.4,.36,DARK,METAL,.034)
	for turn in [0.,180.]:
		at(-17.65,0,22.5,-14.+turn)
		box(0,4.91,.151,5.21,2.07,.33,GREEN,METAL,.065)
		word("ALDER",0,5.25,.351,.132,CREAM,.7)
		word("FOODS",0,4.4,.3355,.067,SUN,.62)
		box(0,3.33,.145,4.9,.97,.29,CREAM,METAL,.021,.38)
		word("PEACHES .69",0,3.33,.31,.057,RED,0.)
	at(0,0,0)
	for x in [-14.28,-12.97]:
		tag_item("soda","Máy bán nước","shop","red" if x<-14 else "green","red" if x<-14 else "green","alder.gd::yard","Sân trước")
		base(x,1.16,10.79,1.21,2.28,1.17,RED if x< -14 else GREEN,METAL,.043)
		box(x,1.89,11.39,1.09,.56,.073,CREAM,METAL,0.,.55)
		word("POP",x,1.9,11.445,.049,RED)
		box(x,.46,11.4,.8,.29,.08,INK)
		box(x+.27,1.19,11.392,.375,.746,.068,RED,ink(32,PLASTIC),0.,.14)
		box(x-.188,1.183,11.38,.391,.662,.046,INK,ink(34,PLASTIC))
		end_item()
	at(-15.91,0,10.09)
	tag_item("orchard","Bảng trái cây","decor","front","base","alder.gd::yard","Sân trước")
	box(0,1.84,0,1.74,1.67,.16,OAK,WOOD,.034)
	box(0,1.84,.092,1.65,1.49,.029,DARK)
	word("LOCAL",0,2.29,.109,.045,SUN)
	word("ORCHARD",0,1.92,.109,.035)
	word("PEACHES",0,1.53,.109,.035,SUN)
	end_item()
	at(0,0,0)
	tag_item("cart","Dãy xe đẩy","market","front","row","alder.gd::yard","Sân trước")
	for i in 4:cart(9.1+i*.91,11.14)
	hit(10.48,.5,11.14,3.57,1.,1.15)
	end_item()
	tag_item("crate","Chồng sọt hàng","market","front","base","alder.gd::yard","Sân trước")
	for j in 3:
		box(-11.,.2375+j*.415,10.86,1.66,.415,1.12,OAK,WOOD,.024)
		box(-11.,.3275+j*.415,11.44,1.32,.09,.06,DARK)
	hit(-11.,.6525,10.86,1.66,1.245,1.12)
	end_item()

func frontage()->void:
	# Narrow curb gardens keep both driveways open. The lamps line up with the bay ends.
	layer="yard"
	at(0,0,0)
	for x in [-17.64,16.96]:
		var z:=22.5 if x<0 else 23.59
		var w:=4.12 if x<0 else 2.17
		base(x,.08,z,w,.19,2.14,"beaf92",STONE,.037)
		box(x,.183,z,w-.34,.04,1.83,"775638",TAR)
	for x in [-14.89,17.13]:
		at(x,0,24.)
		tag_item("post","Đèn bãi xe","light","west" if x<0 else "east","base","alder.gd::frontage","Sân trước")
		base(0,.51,0,.49,1.07,.5,"a8997f",STONE,.045)
		box(0,3.51,0,.185,5.46,.185,IRON,METAL,.015)
		box(0,6.23,-.54,.18,.21,1.28,IRON,METAL,.013)
		box(0,6.17,-1.41,.88,.327,1.21,"464439",METAL,.04)
		box(0,6.0,-1.41,.76,.157,1.09,BULB,0,.019,1.13)
		light(0,5.76,-1.53,9.15,2.44)
		end_item()
	at(0,0,0)
	# A storm grate and recessed tar repairs. Keep an uninterrupted threshold.
	for x in [-11.41,13.12]:
		box(x,-.014,14.39,1.18,.018,.75,DARK)
		for i in 9:box(x-.52+.13*i,-.002,14.39,.068,.013,.7,IRON,METAL)
	for x in [-13.8,9.7,16.6]:
		for i in 3:
			box(x+.23*i,-.022,16.3+.46*i,.78,.008,.449,"766e62",ROAD)
	# Local notices in a glazed frame on the sheltered return.
	at(15.51,0,10.0925)
	box(0,1.82,0,2.17,1.72,.165,OAK,WOOD,.032)
	box(0,1.82,.092,1.96,1.53,.055,"966635",CLOTH)
	box(0,2.32,.132,1.98,.441,.046,GREEN)
	word("THE CREEK",0,2.34,.1635,.031)
	for i in 4:
		box(-.684+i*.454,1.62+cos(i*2.)*.07,.139,.39,.69,.04,[CREAM,"e4ac66","a6c4ba","e4dec4"][i],CLOTH)
		for j in 3:box(-.684+i*.454,1.81+cos(i*2.)*.07-j*.119,.173,.26,.045,.03,IRON)
		box(-.684+i*.454,1.923+cos(i*2.)*.07,.171,.044,.047,.03,RED)
	# Emergency door swung clear of the exit, conduit, meter boxes and downspout.
	at(11.74,0,-10.94,90.)
	base(0,1.27,0,1.64,2.57,.106,GREEN,METAL)
	box(0,1.12,-.102,1.42,.13,.18,SILVER,METAL,.02)
	box(0,1.84,-.06,.47,.4,.035,IRON,METAL)
	at(0,0,0)
	for x in [6,7.25,8.5]:
		box(x,3.51,-10.15,.089,3.1,.104,IRON,METAL,.01)
		box(x,1.09,-10.653,.42,.31,.04,SUN,METAL)
		for j in [-1,0,1]:box(x+.099*j,1.09,-10.685,.03,.23,.029,INK)
	box(7.25,4.67,-10.16,2.76,.14,.151,IRON,METAL)
	for x in [-15.87,-1.67]:
		box(x,2.62,-10.15,.21,5.18,.17,"938873",METAL,.024)
		box(x,.172,-10.38,.22,.23,.61,IRON,METAL,.016)
		for y in [.44,3.66]:box(x,y,-10.16,.278,.14,.209,DARK,METAL)
	# Local closedown vignette behind checkout 3.
	layer="story"
	at(7.64,-.055+.125*.5,8.68,-27.)
	tag_item("cart","Xe đẩy","market","story","single","alder.gd::frontage","Sảnh")
	cart(0,0)
	end_item()
	for j in 3:box(.17*cos(j*3.),.78,.216*sin(j*4.),.253,.34,.184,TINS[j],PACK,.016)
	at(0,0,0)

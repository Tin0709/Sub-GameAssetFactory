extends "res://scenes/dev/architecture/creek/fixtures.gd"
## Reusable neighbourhood grocer fixtures. Module faces +Z.
const TINS:=["d64830","f1a540","55847a","d77643","8c352e","608040","eee0ae","d2b46a"]
const PAPER:=["98b1ad","d4b76c","f8e9cd","587089","c05d37","8d503e","e9d39b","639290"]
const HERBS:=["688844","72873a","405d39","779c43"]
const TEA:="407269"
const SAND:="ccae84"
const PAINT:="dfd5b8"
const COOL:="b8e5e8"

func pallet(x,y,z)->void:
	for i in [-1,0,1]:box(x+i*.54,y+.06,z,.14,.12,1.21,OAK,WOOD)
	for i in 6:box(x,y+.14,z-.51+i*.207,1.31,.064,.17,"bc9060",WOOD,.008)

func interior()->void:
	layer="fit"
	partitions()
	for i in 5:
		at(-7.6+3.52*i,0,.83)
		tag_item("aisle","Kệ hai mặt","market",i,i,"retail.gd::interior")
		gondola(i)
		end_item()
	at(-13.4,0,1.15)
	for i in 3:produce(-.8+i*1.47,0,[RED,"7ba246","e69430"][i])
	at(-12.43,0,5.07,90.)
	produce(0,0,"d5532e")
	produce(1.6,0,"8caa53")
	at(-15.95,0,.95,90.)
	for i in range(-1,2):
		frame.origin.z=.92+i*2.66
		tag_item("shelf","Kệ áp tường","market",str("west",i),"wide","retail.gd::interior")
		rack(2.57,4,3,true)
		end_item()
	at(15.99,0,.25,-90.)
	cold_wall(5,2.45)
	at(.62,0,-3.49)
	cold_wall(4,2.52)
	at(-12.,0,-3.39)
	tag_item("bakery","Quầy bánh mì","market",furnishing_slot,"base","retail.gd::interior")
	bakery()
	end_item()
	at(11.64,0,.34)
	tag_item("freezer","Tủ đông","market","rear","base","retail.gd::interior")
	freezer()
	end_item()
	at(11.64,0,3.82)
	tag_item("freezer","Tủ đông","market","front","base","retail.gd::interior")
	freezer()
	end_item()
	for i in 3:
		at(.25+i*3.39,0,5.92)
		tag_item("register","Quầy thu ngân","market",i,i,"retail.gd::interior")
		register(i+1)
		end_item()
	at(12.92,0,7.04,180.)
	tag_item("service","Quầy dịch vụ","market",furnishing_slot,"base","retail.gd::interior")
	counter()
	end_item()
	rooms()
	frame=Transform3D.IDENTITY

func partitions()->void:
	# Rooms share a rear cross-corridor. Leave 1.6 m clear at staff openings.
	at(0,0,-4.35)
	var lo:=-16.64
	for gap in [-5.9,8.58,16.64]:
		var hi:float=gap-.94 if gap<16. else gap
		base((lo+hi)*.5,2.28,0,hi-lo,4.56,.24,PAINT,BLOCK)
		box((lo+hi)*.5,3.22,.135,hi-lo,.33,.058,GREEN)
		if gap<16.:
			base(gap,3.65,0,1.88,1.9,.24,PAINT)
			for s in [-1,1]:box(gap+.94*s,1.38,0,.15,2.74,.35,TEA,METAL,.02)
			box(gap,2.82,.14,2.07,.35,.17,GREEN,METAL)
			word("STOCK" if gap<0 else "STAFF",gap,2.82,.24,.039)
		lo=gap+.94
	at(0,0,0)
	for x in [-3.6,1.35,6.3,9.42,12.52]:
		base(x,1.69,-7.73625,.2,3.38,3.8075,PAINT,BLOCK)
	# Fit between actual jamb faces, including the east masonry return.
	for item in [[-3.5,1.25,"BREAK"],[1.45,6.2,"OFFICE"],[6.4,9.32,"WC"],[12.62,16.64,"COLD"]]:
		at((item[0]+item[1])*.5,0,-5.93)
		var w:float=item[1]-item[0]
		for s in [-1,1]:
			base(s*(w+1.4)/4.,1.69,0,(w-1.4)*.5,3.38,.195,PAINT,BLOCK)
			box(.688*s,1.21,.055,.12,2.43,.245,TEA,METAL,.02)
		base(0,2.9,0,1.4,.96,.195,PAINT)
		box(0,2.65,.108,1.55,.39,.09,GREEN)
		word(item[2],0,2.65,.173,.036)
		base(-.555,1.19,-.79,.093,2.37,1.35,TEA,WOOD,.018)
		box(-.45,1.,-1.27,.09,.1,.22,SUN,METAL)
		if item[2]=="OFFICE":
			box(1.46,1.72,.112,1.18,1.26,.06,IRON,METAL)
			for k in 7:box(1.46,1.26+k*.15,.16,1.08,.063,.073,SAND)

func gondola(index:int)->void:
	var length:=3.32 if index==0 else 3.72
	hit(0,.91,0,1.965,1.82,length+.06)
	box(0,.9,0,1.13,1.8,length-.084,IRON,METAL,.026)
	box(0,.084,0,1.84,.18,length-.04,DARK,RIB)
	box(0,.153,0,1.94,.052,length+.03,"b48148",METAL,.01)
	# Inset cores avoid intersecting the stock.
	for s in [-1,1]:
		var last:=frame
		frame=frame.rotated_local(Vector3.UP,s*PI*.5)
		frame=frame.translated_local(Vector3(0,0,.74))
		rack(length,4,index,false)
		frame=last
	for s in [-1,1]:
		box(0,.913,s*length*.5,1.13,1.79,.084,SAND,WOOD,.021)
		box(0,1.32,s*(length*.5+.051),.98,.64,.048,TEA if index%2 else RED,METAL,.009)
	box(0,1.85,0,1.91,.125,length+.08,"ede0bf",METAL,.014)
	box(0,2.17,length*.5-.32,.085,.83,.11,IRON,METAL)
	box(0,2.56,length*.5-.23,1.41,.74,.14,GREEN,METAL,.022)
	word("0"+str(index+1),0,2.56,length*.5-.139,.065)
	word(["GRAIN","SOUP","TEA","SOAP","HOME"][index],0,1.32,length*.5+.086,.026)
	for k in range(2):
		for j in range(3):
			box(-.59+k*1.17,1.931,(j-1)*length/3.,.043,.043,length/3.,SILVER,METAL)

func rack(w:float,levels:int,theme:int,standalone:bool):
	if standalone:
		hit(0,.93,0,w,1.86,.84)
		box(0,.973,-.36,w-.206,1.906,.12,"857357",WOOD,.018)
		for s in [-1,1]:box(s*(w*.5-.057),1.,0,.103,2.,.87,OAK,WOOD,.017)
		box(0,1.99,0,w,.126,.94,OAK,WOOD,.015)
	var depth:=.86 if standalone else .49
	for j in levels:
		var y:=(.205 if not standalone else .16)+j*.414
		box(0,y,.01,w-(.21 if standalone else 0.),.085,depth-(.15 if standalone else 0.),"d3c5aa",METAL,.012)
		box(0,y,depth*.5+(.026 if not standalone else -.049),w,.069,.045,RED if j%2==0 else GREEN)
		products(w-.16,y+.04,depth*.5-.135,theme,j)

func products(w:float,y:float,z:float,theme:int,row:int)->void:
	var old:=layer
	layer="goods"
	stamp=false
	var line:=floori(w/.224)
	var dx:=w/line
	var hue:=0
	var h:=.3
	for i in line:
		if i%4==0:
			hue=(theme*2+i/4+row*3+rng.randi_range(0,1))%8
			h=rng.randf_range(.2,.275)
		if i>0 and i<line-1 and rng.randf()<.058:continue
		var x:float=-w*.5+(i+.5)*dx
		layer="reserve" if ((i/3+row*7+theme*3)%5)<3 else "goods"
		var c:String=(TINS if theme<3 else PAPER)[hue]
		var front:=z+rng.randf_range(-.024,.019)
		if theme==1:
			box(x,y+.107,front,dx*.86,.214,.19,c,LABEL)
			box(x,y+.221,front,dx*.84,.023,.185,SILVER,METAL)
		elif theme in [3,5]:
			box(x,y+h*.45,front,dx*.81,h*.9,.201,c,LABEL)
			box(x,y+h*.91,front,dx*.56,.054,.12,c)
			box(x,y+h+.04,front,.081,.037,.091,RED if hue%2==0 else CREAM)
		else:
			box(x,y+h*.5,front,dx*.91,h,.207,c,LABEL)
		if i%4==1:box(x,y-.045,z+.192,.15,.054,.018,"fff0c5")
	stamp=true
	layer=old

func produce(x,z,c)->void:
	tag_item("produce","Quầy rau quả","market",c,c,"retail.gd::produce")
	base(x,.486,z,1.399,.72,2.18,"704831",WOOD,.046)
	box(x,.07,z,1.25,.14,2.03,DARK)
	for h in [.2,.46,.71]:box(x,h,z,1.43,.063,2.21,OAK,WOOD,.013)
	for s in [-1,1]:
		box(x+.657*s,.99,z,.098,.36,2.14,OAK,WOOD,.013)
		box(x,.966,z+1.046*s,1.38,.29,.08,"bd8a52",WOOD,.012)
	box(x,.99,z,1.28,.23,.081,SAND,WOOD)
	box(x,.83,z+1.105,.72,.38,.055,DARK,METAL,.012)
	word({RED:".89","7ba246":".49","8caa53":".79","d5532e":".59"}.get(c,".69"),x,.84,z+1.146,.041,CREAM)
	var old:=layer
	layer="fresh"
	for j in 8:
		for i in 5:
			var y:=1.01+.08*sin(i*.8)+rng.randf_range(-.04,.05)
			var px:float=x+(i-2)*.226+rng.randf_range(-.034,.03)
			var pz:float=z+(j-3.5)*.237
			box(px,y,pz,.236,.227,.233,Color(c).lightened(rng.randf_range(.0,.17)),0,.057)
			if (i+j)%3==0:box(px+.04,y+.123,pz,.088,.051,.08,"46602a")
	layer=old
	end_item()

func cold_wall(n:int,width:float,labels:=["MILK","BUTTER","EGGS","CHEESE","JUICE"]):
	var old:=frame
	for i in n:
		frame=old.translated_local(Vector3((i-(n-1)*.5)*width,0,0))
		tag_item("cooler","Tủ mát","shop",str(n,"-",labels[i]),str(width,"-",labels[i]),"retail.gd::cold_wall")
		hit(0,1.2,0,width,2.4,1.15)
		box(0,1.37,-.46,width,1.82,.22,INK,METAL,.022)
		box(0,.22,0,width,.49,1.13,SILVER,RIB,.02,0.,true)
		for j in 4:
			box(0,.52+j*.424,.065,width-.03,.06,.83,SILVER,METAL)
			products(width-.12,.55+j*.424,.24,5,j)
		var margin:=minf(.486*width,width*.5-.043)
		for k in [-1,0,1]:
			box(margin*k,1.34,.51,.076,2.09,.115,IRON,METAL,.013)
			box(margin*k+.036,1.34,.57,.023,2.01,.02,COOL,0,0.,.73)
		for k in [-1,1]:
			box(k*.124,1.38,.61,.058,.59,.097,SILVER,METAL,.013)
			for y in [1.15,1.61]:box(k*.124,y,.555,.047,.052,.037,IRON,METAL,.004)
		pane(0,1.36,.535,width-.08,2.04)
		box(0,2.45,0,width,.37,1.17,GREEN,METAL,.021)
		box(0,2.27,.28,width-.24,.053,.47,COOL,0,0.,1.3)
		word(labels[i],0,2.46,.607,.037)
		end_item()
	frame=old

func freezer():
	base(0,.53,0,1.66,1.06,2.75,"ebe2c8",METAL,.047)
	box(0,.81,0,1.69,.155,2.78,TEA,METAL)
	box(0,1.061,0,1.77,.115,2.82,SILVER,METAL,.025)
	for s in [-1,1]:
		box(0,1.125,s*.67,1.58,.041,1.24,"71959a",METAL,.009)
		box(0,1.17,s*.19,.58,.091,.089,IRON,METAL,.018)

func bakery():
	base(0,.51,.68,6.84,1.04,1.38,OAK,WOOD,.031)
	box(0,1.08,.68,6.98,B_TOP,1.45,CREAM,STONE,.021)
	box(0,.644,1.401,3.74,.516,.09,GREEN,METAL,.014)
	word("FRESH DAILY",0,.643,1.46,.046)
	for i in 3:
		box(-2.25+i*2.25,1.75,.72,2.23,.099,1.28,GREEN,METAL,.02)
		pane(-2.25+i*2.25,1.42,1.33,2.18,.59)
	for x in [-2.25,0.,2.25]:box(x,1.641,1.385,.46,.051,.089,IRON,METAL,.012)
	for i in 4:box(-3.38+2.25*i,1.42,1.34,.078,.72,.085,SILVER,METAL)
	box(0,2.7,-.66,6.9,1.01,.21,RED,WOOD,.018)
	word("BAKERY",0,2.7,-.54,.098)
	layer="fresh"
	for i in 17:
		for j in 2:
			if (i+j*4)%7==0:continue
			var x:float=-3.04+i*.38
			var z:float=.39+j*.55
			box(x,1.27,z,.35,.29,.51,"d39746" if i%3 else "b77839",0,.068)
			for k in [-1,1]:box(x,1.419,z+k*.09,.187,.012,.046,"e7b871")
	layer="fit"

func register(i:int):
	base(0,.54,0,1.18,.87,2.67,TEA,METAL,.031)
	box(0,.061,0,1.1,.122,2.57,INK)
	box(0,.32,1.335,1.11,.039,.028,SUN)
	box(0,.62,1.335,.84,.4,.045,DARK,METAL,.011)
	word("ALDER",0,.62,1.373,.023)
	box(0,1.,0,1.31,B_TOP,2.81,SILVER,METAL,.022)
	box(0,1.068,-.58,1.11,.04,1.53,INK,RIB)
	box(.023,1.077,.41,.79,.034,.38,DARK,METAL)
	box(.043,1.1,.41,.58,.02,.039,RED,0,0.,.8)
	box(.49,1.36,.59,.48,.59,.39,"d7c6a4",METAL,.043)
	box(.49,1.47,.8,.39,.24,.05,DARK)
	box(.49,1.48,.83,.29,.043,.02,"8ef5bc",0,0.,.42)
	box(-.44,1.87,-.19,.09,1.67,.09,IRON,METAL)
	box(-.44,2.67,-.19,.59,.64,.47,RED if i==3 else GREEN,METAL,.04)
	word(str(i),-.44,2.67,.062,.063,CREAM,.61)
	box(-.44,2.99,-.19,.57,.097,.42,BULB,0,.016,.85)
	for k in 3:box(-.32+k*.23,1.24,1.05,.21,.35,.28,SAND,WOOD,.013)

func counter():
	base(0,.54,0,4.7,1.08,1.15,OAK,WOOD,.028)
	box(0,1.12,0,4.79,B_TOP,1.23,CREAM,STONE,.026)
	word("SERVICE",0,.63,.602,.065)
	box(.98,1.43,0,.72,.51,.62,"d3bb96",METAL,.045)
	box(.98,1.52,.323,.5,.22,.04,INK)
	box(-1.75,1.298,0,.314,.251,.31,"b35836",CHINA,.024)
	box(-1.75,1.421,0,.359,.077,.359,"df9456",CHINA,.013)
	box(-1.75,1.464,0,.308,.023,.309,"503925",TAR)
	for i in 4:box(-.91,1.23+i*.081,.1,.51,.079,.4,PAINT,CLOTH,.012)

func rooms()->void:
	layer="staff"
	# Reserve a through route between the exterior shutter, pallets and the shop.
	for x in [-15.68,-8.13]:
		at(x,0,-7.62,90.)
		tag_item("storage","Kệ kho","utility","left" if x<-10 else "right","base","retail.gd::rooms","Kho")
		hit(0,1.35,0,3.89,2.7,1.29)
		for s in [-1,1]:
			for t in [-1,1]:box(s*1.89,1.4,t*.57,.109,2.82,.111,GREEN,METAL,.014)
		for h in [.23,1.17,2.14]:
			box(0,h,0,3.91,.11,1.23,RED,METAL,.017)
			for j in 4:carton(-1.38+j*.91,h+.062,.04,.84,.65,.79)
		end_item()
	at(0,0,0)
	# Date stamp, scale, kraft bags and bins on the receiving bench.
	tag_item("packing","Bàn đóng gói","utility","pack","base","retail.gd::rooms","Kho")
	base(-14.19,.48,-4.96,4.34,.94,.885,"78654e",WOOD,.022)
	box(-14.19,.99,-4.96,4.46,.118,.959,SILVER,METAL,.026)
	box(-13.49,1.21,-4.96,.89,.32,.75,CREAM,METAL,.036)
	box(-13.49,1.385,-4.96,.84,.066,.71,IRON,METAL,.011)
	box(-13.49,1.22,-5.345,.51,.15,.028,DARK)
	at(-13.49,1.216,-5.37,180.)
	word("1.25",0,0,0,.015,"8bda92",.65)
	at(0,0,0)
	for i in 6:box(-15.+sin(i)*.036,1.102+.078*i,-4.94,.68,.075,.52,SAND if i%2 else PAINT,CLOTH,.01)
	for i in 3:box(-14.64+i*.58,.526,-5.415,.48,.39,.08,"937652",WOOD,.018)
	at(-13.71,2.12,-4.52,180)
	box(0,0,0,3.55,.82,.104,GREEN,METAL,.017)
	word("PACKING",0,0,.072,.058)
	end_item()
	at(0,0,0)
	tag_item("pallet","Pallet hàng","utility","floor","base","retail.gd::rooms","Kho")
	pallet(-12.83,0.,-7.63)
	hit(-12.83,.52,-7.63,1.46,1.05,1.29)
	for i in 2:
		for j in 2:carton(-13.12+i*.59,.19+j*.49,-7.63,.58,.48,1.)
	end_item()
	tag_item("sink","Bồn rửa inox","kitchen","staff","base","retail.gd::rooms","Nhân viên")
	base(-4.4,.46,-8.38,1.34,.93,1.87,SILVER,METAL)
	box(-4.4,1.,-8.38,1.39,.11,1.96,CREAM,STONE)
	box(-4.4,1.06,-8.78,.89,.02,.77,IRON,METAL)
	faucet(-4.4,1.06,-9.26)
	end_item()
	at(-1.13,0,-9.21)
	furnishing_slot="staff"
	tag_item("locker","Dãy tủ đồ","utility",furnishing_slot,"base","retail.gd::rooms")
	for i in 4:
		var x:float=-1.78+i*.55
		base(x,1.04,0,.54,2.08,.67,"66827b",METAL,.021)
		box(x,1.053,.328,.479,1.944,.043,"5d736f",METAL,.012)
		for j in 3:box(x,1.69+j*.11,.354,.33,.051,.018,DARK)
		box(x+.14,1.12,.358,.081,.21,.069,SILVER,METAL)
	end_item()
	tag_item("microwave","Tủ và lò vi sóng","kitchen",furnishing_slot,"base","retail.gd::rooms")
	base(1.46,.49,0,1.4,.98,.83,OAK,WOOD)
	box(1.46,1.22,0,1.11,.47,.69,CREAM,METAL,.03)
	box(1.31,1.22,.354,.67,.31,.029,INK,GLAZE)
	box(1.31,1.22,.373,.534,.189,.016,"354348",RIB)
	box(1.714,1.22,.394,.061,.351,.073,IRON,METAL,.012)
	box(1.868,1.343,.352,.178,.081,.03,DARK)
	for j in 3:
		for t in 3:box(1.811+j*.055,1.245-t*.06,.359,.044,.046,.031,IRON if t!=2 else RED,PLASTIC)
	for i in 2:drawer(1.138+.654*i,.49,.418,.632,.804,OAK)
	box(1.46,.951,0,1.472,.08,.866,"8d653e",WOOD,.019)
	end_item()
	tag_item("bowl","Bát sứ","kitchen",furnishing_slot,"base","retail.gd::rooms")
	box(-.18,.89,1.39,.29,.18,.29,CREAM,METAL,.034)
	box(-.18,.984,1.39,.21,.018,.21,"5b402d")
	end_item()
	tag_item("staff_table","Bàn nghỉ","living",furnishing_slot,"base","retail.gd::rooms")
	base(-.12,.75,1.39,2.23,.114,.76,"c48e52",WOOD)
	for s in [-1,1]:box(-.12+s*.91,.35,1.4,.141,.76,.69,OAK,WOOD)
	end_item()
	chair(-1.613,1.65)
	at(3.84,0,-9.12)
	desk()
	at(7.89,0,-8.51)
	washroom()
	at(14.6,0,-9.09)
	tag_item("shelf","Kệ kho","market","utility","long","retail.gd::rooms","Kỹ thuật")
	rack(3.38,4,5,true)
	end_item()
	tag_item("fan","Quạt thông gió","utility","utility","base","retail.gd::rooms","Kỹ thuật")
	box(0,2.56,-.19,2.74,.68,.74,IRON,RIB,.031)
	for s in [-1,1]:box(s*.67,2.55,.21,.51,.52,.1,DARK,RIB)
	end_item()
	frame=Transform3D.IDENTITY
	light(-10.8,3.3,-6.7,5.,1.13)
	light(0.,3.13,2.37,6.,.92)
	light(-13.,3.52,1.,5.,1.5)

func carton(x,y,z,w,h,d)->void:
	box(x,y+h*.5,z,w,h,d,SAND,WOOD,.017)
	box(x,y+h*.5,z,w*.14,h+.009,d+.012,"d8bd87")
	box(x-w*.22,y+h*.39,z+d*.508,w*.22,h*.19,.014,CREAM)

func faucet(x,y,z)->void:
	box(x,y+.16,z,.075,.34,.075,SILVER,METAL)
	box(x,y+.31,z+.1,.07,.07,.271,SILVER,METAL,.014)

func age()->void:
	# Distinct seasonal overlay. No changes to collision or permanent shop geometry.
	stamp=false
	layer="wear"
	for i in 75:
		var x:=rng.randf_range(-16,16)
		var z:=rng.randf_range(11.2,23.2)
		at(x,.036 if z<13.62 else (-.019 if absf(x+6.)>1.25 or z>18.38 else .006),z,rng.randf_range(-24.,24.))
		box(0,0,0,rng.randf_range(.14,.51),.012,rng.randf_range(.1,.31),["8d7958","736046","9b824e"][i%3],CLOTH)
	for i in 32:
		at(rng.randf_range(-15,15),.025,rng.randf_range(-3,8),rng.randf_range(-60.,60.))
		box(0,0,0,.33,.01,.22,"d8c89a",CLOTH)
		box(.016,.006,0,.23,.003,.049,"af7f51")
	layer="story"
	at(0,0,0)
	for j in 3:
		frame=Transform3D(Basis(Vector3.BACK,(-.094 if j%2 else .068)),Vector3(-11.,1.+.58*j,10.22))
		box(0,0,0,5.7,.31,.13,"916439",WOOD,.017)
		for s in [-1,1]:box(2.56*s,0,.076,.058,.069,.032,IRON,METAL)
	at(-3.44,1.64,10.09,-3.)
	for s in [-1,1]:box(s*.51,.65,0,.024,.56,.023,IRON)
	box(0,0,0,1.52,.82,.1,"845032",WOOD,.016)
	word("CLOSED",0,0,.074,.036)
	at(0,0,0)
	for i in 3:carton(2.4+i*.43,.018,8.8+sin(i)*.57,.41,.37,.59)
	stamp=true

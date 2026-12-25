extends "res://scenes/dev/architecture/creek/kit.gd"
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
		at(-7.6+3.52*i,0,-.5)
		gondola(i)
	at(-13.4,0,1.15)
	for i in 3:produce(-.8+i*1.47,0,[RED,"7ba246","e69430"][i])
	at(-12.43,0,5.07,90.)
	produce(0,0,"d5532e")
	produce(1.6,0,"8caa53")
	at(-15.95,0,.95,90.)
	for i in range(-1,2):
		frame.origin.z=.92+i*2.66
		rack(2.57,4,3,true)
	at(15.99,0,.25,-90.)
	cold_wall(5,2.45)
	at(.62,0,-3.49)
	cold_wall(4,2.52)
	at(-12.,0,-3.39)
	bakery()
	at(11.64,0,.34)
	freezer()
	at(11.64,0,3.82)
	freezer()
	for i in 3:
		at(.25+i*3.39,0,5.92)
		register(i+1)
	at(12.92,0,7.04,180.)
	counter()
	rooms()
	frame=Transform3D.IDENTITY

func partitions()->void:
	# Rooms share a rear cross-corridor. Leave 1.6 m clear at staff openings.
	at(0,0,-4.35)
	var lo:=-16.7
	for gap in [-5.9,8.58,16.7]:
		var hi:float=gap-.94 if gap<16. else gap
		base((lo+hi)*.5,2.28,0,hi-lo,4.56,.24,PAINT,BLOCK)
		box((lo+hi)*.5,3.22,.135,hi-lo,.33,.058,GREEN)
		if gap<16.:
			base(gap,3.65,0,1.88,1.9,.24,PAINT)
			for s in [-1,1]:box(gap+.94*s,1.37,0,.15,2.74,.35,TEA,METAL,.02)
			box(gap,2.82,.14,2.07,.35,.17,GREEN,METAL)
			word("STOCK" if gap<0 else "STAFF",gap,2.82,.24,.039)
		lo=gap+.94
	for x in [-3.6,1.35,6.3,9.42,12.52]:
		base(x,1.69,-7.87,.2,3.38,3.98,PAINT,BLOCK)
	for item in [[-1.12,4.73,"BREAK"],[3.83,4.74,"OFFICE"],[7.86,2.93,"WC"],[10.97,2.91,"WC"],[14.59,3.91,"COLD"]]:
		at(item[0],0,-5.93)
		var w:float=item[1]
		for s in [-1,1]:
			base(s*(w+1.4)/4.,1.68,0,(w-1.4)*.5,3.36,.195,PAINT,BLOCK)
			box(.688*s,1.21,.055,.12,2.43,.245,TEA,METAL,.02)
		base(0,2.9,0,1.4,.96,.195,PAINT)
		box(0,2.65,.108,1.55,.39,.09,GREEN)
		word(item[2],0,2.65,.173,.036)
		box(-.53,1.19,-.79,.093,2.37,1.35,TEA,WOOD,.018)
		box(-.45,1.,-1.27,.09,.1,.22,SUN,METAL)
		if item[2]=="OFFICE":
			box(1.46,1.72,.112,1.18,1.26,.06,IRON,METAL)
			for k in 7:box(1.46,1.26+k*.15,.16,1.08,.063,.073,SAND)

func gondola(index:int)->void:
	var length:=3.94 if index==0 else 4.36
	base(0,.85,0,1.13,1.7,length,IRON,METAL,.026)
	# Inset cores avoid intersecting the stock.
	for s in [-1,1]:
		var last:=frame
		frame=frame.rotated_local(Vector3.UP,s*PI*.5)
		frame=frame.translated_local(Vector3(0,0,.74))
		rack(length,4,index,false)
		frame=last
	for s in [-1,1]:
		box(0,.93,s*length*.5,1.13,1.84,.084,SAND,WOOD,.021)
		box(0,1.32,s*(length*.5+.051),.98,.64,.048,TEA if index%2 else RED,METAL,.009)
	box(0,1.79,0,1.91,.125,length+.08,"ede0bf",METAL,.014)
	box(0,2.17,length*.5-.32,.085,.83,.11,IRON,METAL)
	box(0,2.56,length*.5-.23,1.41,.74,.14,GREEN,METAL,.022)
	word("0"+str(index+1),0,2.56,length*.5-.139,.065)
	word(["GRAIN","SOUP","TEA","SOAP","HOME"][index],0,1.32,length*.5+.086,.026)
	for k in range(2):
		for j in range(3):
			box(-.59+k*1.17,1.865,-1.61+j*1.5,.043,.12,1.45,SAND,METAL)

func rack(w:float,levels:int,theme:int,standalone:bool):
	if standalone:
		hit(0,.93,0,w,1.86,.84)
		box(0,1.,-.36,w,2.,.12,"857357",WOOD,.018)
		for s in [-1,1]:box(s*(w*.5-.057),1.,0,.103,2.,.87,OAK,WOOD,.017)
		box(0,1.99,0,w,.126,.94,OAK,WOOD,.015)
	var depth:=.86 if standalone else .49
	for j in levels:
		var y:=.205+j*.414
		box(0,y,.01,w,.085,depth,"d3c5aa",METAL,.012)
		box(0,y,depth*.5+.026,w,.069,.045,RED if j%2==0 else GREEN)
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
			h=rng.randf_range(.202,.318)
		if i>0 and i<line-1 and rng.randf()<.058:continue
		var x:float=-w*.5+(i+.5)*dx
		var c:String=(TINS if theme<3 else PAPER)[hue]
		var front:=z+rng.randf_range(-.024,.019)
		box(x,y+h*.5,front,dx*.91,h,.207,c,PACK)
		if theme==2 or theme==5:
			box(x,y+h+.023,front,.092,.058,.105,CREAM)
		box(x,y+h*.54,front+.106,dx*.77,h*.32,.012,CREAM if hue!=6 else RED)
		if i%4==1:box(x,y-.045,z+.192,.15,.054,.018,"fff0c5")
	stamp=true
	layer=old

func produce(x,z,c)->void:
	base(x,.426,z,1.399,.85,2.18,"704831",WOOD,.046)
	for s in [-1,1]:
		box(x+.657*s,.99,z,.098,.36,2.14,OAK,WOOD,.013)
		box(x,.966,z+1.046*s,1.38,.29,.08,"bd8a52",WOOD,.012)
	box(x,.99,z,1.28,.23,.081,SAND,WOOD)
	box(x,.83,z+1.105,.72,.38,.055,DARK,METAL,.012)
	word(".69",x,.84,z+1.146,.041,CREAM)
	var old:=layer
	layer="fresh"
	for j in 8:
		for i in 5:
			var y:=1.01+.08*sin(i*.8)+rng.randf_range(-.04,.05)
			var px:=x+(i-2)*.226+rng.randf_range(-.034,.03)
			var pz:=z+(j-3.5)*.237
			box(px,y,pz,.236,.227,.233,Color(c).lightened(rng.randf_range(.0,.17)),0,.057)
			if (i+j)%3==0:box(px+.04,y+.123,pz,.088,.051,.08,"46602a")
	layer=old

func cold_wall(n:int,width:float):
	var old:=frame
	for i in n:
		frame=old.translated_local(Vector3((i-(n-1)*.5)*width,0,0))
		hit(0,1.2,0,width,2.4,1.15)
		box(0,1.32,-.46,width,2.63,.22,INK,METAL,.022)
		box(0,.22,0,width,.49,1.13,SILVER,RIB,.02,0.,true)
		for j in 4:
			box(0,.52+j*.424,.02,width,.06,.92,SILVER,METAL)
			products(width-.12,.55+j*.424,.24,5,j)
		for k in [-1,0,1]:
			box(width*.486*k,1.34,.51,.076,2.09,.115,IRON,METAL,.013)
			box(width*.486*k+.036,1.34,.57,.023,2.01,.02,COOL,0,0.,.73)
		for k in [-1,1]:box(k*.124,1.38,.61,.058,.59,.097,SILVER,METAL,.013)
		pane(0,1.36,.535,width-.08,2.04)
		box(0,2.45,0,width,.37,1.17,GREEN,METAL,.021)
		box(0,2.27,.28,width-.24,.053,.47,COOL,0,0.,1.3)
		word(["MILK","BUTTER","EGGS","CHEESE","JUICE"][i],0,2.46,.607,.037)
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
	for i in 3:
		box(-2.25+i*2.25,1.75,.72,2.23,.099,1.28,GREEN,METAL,.02)
		pane(-2.25+i*2.25,1.42,1.33,2.18,.59)
	for i in 4:box(-3.38+2.25*i,1.42,1.34,.078,.72,.085,SILVER,METAL)
	box(0,2.7,-.66,6.9,1.01,.21,RED,WOOD,.018)
	word("BAKERY",0,2.7,-.54,.098)
	layer="fresh"
	for i in 17:
		for j in 2:box(-3.04+i*.38,1.27,.39+j*.55,.35,.29,.51,"d39746" if i%3 else "b77839",0,.068)
	layer="fit"

func register(i:int):
	base(0,.49,0,1.18,.97,2.67,TEA,METAL,.031)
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
	for i in 4:box(-1.5,1.23+i*.081,.1,.51,.079,.4,PAINT,CLOTH,.012)

extends RefCounted
## Local, deterministic pixel artwork. Pages are addressed by print id minus 10.
## Horizontal coordinates follow wood grain. Whiteware and cloth are tinted by instance.
const SIZES=[Vector2i(30,24),Vector2i(30,7),Vector2i(12,7),Vector2i(24,7),Vector2i(24,7),
	Vector2i(12,10),Vector2i(24,16),Vector2i(30,11),Vector2i(21,17),Vector2i(14,15),
	Vector2i(21,8),Vector2i(4,6),Vector2i(9,10),Vector2i(17,12),Vector2i(20,16),
	Vector2i(20,12),Vector2i(20,22),Vector2i(18,2),Vector2i(20,3),Vector2i(10,8),
	Vector2i(32,32),Vector2i(32,14),Vector2i(24,6),Vector2i(12,24),Vector2i(16,9),Vector2i(12,15),
	Vector2i(16,18),Vector2i(12,14),Vector2i(16,16),Vector2i(16,16),Vector2i(30,20),Vector2i(24,20),
	Vector2i(18,28),Vector2i(16,20),Vector2i(18,9),Vector2i(16,10),Vector2i(16,14),Vector2i(24,6),
	Vector2i(12,12),Vector2i(16,8),Vector2i(16,20),Vector2i(12,20),Vector2i(20,16),Vector2i(16,14),
	Vector2i(12,18),Vector2i(24,8),Vector2i(20,16),Vector2i(16,16),Vector2i(32,24),Vector2i(32,16),
	Vector2i(17,11),Vector2i(17,11),Vector2i(17,11),Vector2i(12,12),Vector2i(16,16),
	Vector2i(32,24),Vector2i(24,10),Vector2i(14,12),Vector2i(24,16),Vector2i(20,14),
	Vector2i(32,24),Vector2i(32,24),Vector2i(32,16),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24),Vector2i(32,32),Vector2i(32,24),Vector2i(32,24),Vector2i(32,16),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24),Vector2i(32,32),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24),Vector2i(32,24)]
const LABELS=["0","1","2","3","4","5","6","7","8","9","10","01","02","03","04","05","GRAIN","SOUP","TEA","SOAP","HOME",".89",".49",".79",".59",".69","MILK","BUTTER","EGGS","CHEESE","JUICE","SODA","BEER","FRESH DAILY","BAKERY","ALDER","SERVICE","1.25","PACKING","CLOSED","PHONE","POP","FINCH","SELF","WASTE","ICE","AIR","PAY HERE","CASH","2.49","LOTTO","HOUSE","DECAF","DARK","FRESH COFFEE","CREEK","TROUT DERBY","LIVE","BAIT","RED","REG","PLUS","SUPER","1.19","1.29","1.39","OPEN  24 HRS","LOCAL","ORCHARD","PEACHES","PEACHES .69","STOCK","STAFF","BREAK","OFFICE","WC","COLD","EXIT","ENTER","RESTROOM","NO FUEL","WELCOME","32","34","36","38","40","42","44","46","48","50","PINE HOLLOW","MOTEL","VACANCY","LAUNDRY","SYCAMORE","FORK","VOLUNTEER","FIRE DEPT","STATION 1","ENGINE 1","SFVFD","RESCUE","GEAR","CLINIC","FIRE","KEEP CLEAR","MILLER & SONS","HARDWARE","HOLLOW CREEK","PHARMACY","MOONLIGHT","VIDEO","TOOLS","PAINT","SUPPLIES","REPAIR","PICK UP","PRESCRIPTIONS","FIRST AID","CARE","FAMILY","HORROR","ACTION","SCI-FI","NEW RELEASES","RETURNS","RENTALS","MEMBERS","FILM","RX","NIGHTFALL","ORION","HIGHWAY ZERO","CAMP","BLACKWATER","SUMMER","RANGER","SIGNAL","STEEL PATROL","EST. 1948","SYCAMORE","FORK","COMMUNITY","CHURCH","SUNDAY","10 AM","WELCOME","DINNER","OFFICE","RESTROOM","ALDER","HOLLOW RX","RELIEF","1912","STATION 1","SHELTER","MISSING","KITCHEN"]
var font
func letters(label,x,y,c):
	for i in label.length():
		if not font.has(label[i]):continue
		for j in 7:
			for col in 5:
				if font[label[i]][j] & (16>>col):bar(x+6*i+col,y+j,1,1,c)

var page:Image
var size:Vector2i

func bar(x,y,w,h,c):
	page.fill_rect(Rect2i(x,y,w,h),Color(c))

func outline(i,c):
	bar(i,i,size.x-2*i,1,c)
	bar(i,size.y-i-1,size.x-2*i,1,c)
	bar(i,i,1,size.y-2*i,c)
	bar(size.x-i-1,i,1,size.y-2*i,c)

func wood():
	page.fill(Color("ad683d"))
	for y in size.y:
		var x=(y*7+y/3)%size.x
		bar(x,y,3+y%6,1,["bd7647","9e5934","b77140","a76438"][y%4])
		if x>6:bar(1,y,x-5,1,"a35c35" if y%3 else "b87442")

func art(i):
	match i:
		0,1: # Indigo camp blanket, woven broken stripe and stepped tension folds.
			page.fill(Color("d8d8d8"))
			for row in [[2,1,8],[15,2,10],[10,4,7],[3,8,4],[22,7,7],[20,8,6],[14,10,5],[5,15,11],[10,16,4],[24,15,5],[3,21,6]]:
				bar(row[0],row[1],row[2],1,"c1c1c1" if row[0]%2 else "eaeaea")
			for x in [0,1,9,25,28,29]:
				bar(x,0,1,2+x%5,"b9b9b9" if x%2 else "eeeeee")
			if i==0:
				for x in [2,26]:
					bar(x,0,1,24,"b4b4b4")
					bar(x+1,0,1,24,"ededed")
				bar(0,0,30,3,"eeeeee")
				for x in range(2,28,3):bar(x,1,2,1,"dadada")
				for x in [6,23]:
					for j in 3:bar(x-2+j,12-abs(j-1),1,1,"b6b6b6")
				bar(0,3,30,1,"a6a6a6")
			var j=size.y-4
			bar(0,j,30,1,"a8a8a8")
			bar(0,j+1,30,1,"fff2cc")
			bar(0,j+3,30,1,"bdbdbd")
			for x in range(1,30,4):bar(x,j+2,1,1,"ececec")
		2:
			page.fill(Color("fff4db"))
			outline(0,"e4cdaf")
			bar(1,1,10,1,"f6e1be")
			bar(2,2,3,1,"e1c4a7")
			bar(9,2,1,2,"e3c9a6")
			bar(8,4,2,1,"f2dbbb")
			bar(2,5,7,1,"fffcf2")
		3,4:
			wood()
			outline(0,"713e2a")
			bar(1,1,22,1,"d58c51")
			bar(2,5,20,1,"96512c")
			for x in [1,22]:bar(x,1,1,5,"c6814c")
			bar(8,3,8,2,"623721")
			if i==3:
				bar(8,2,8,2,"d1934e")
				bar(9,2,6,1,"ffe2a3")
				bar(9,3,6,1,"b87a3f")
		5,6,7:
			wood()
			if i==5:
				for y in [3,7]:bar(0,y,12,1,"a36038")
				outline(0,"bf7941")
				bar(2,2,4,1,"b87543")
				bar(8,6,3,1,"945831")
			else:
				outline(0,"8a492c")
				outline(1,"cd854a")
				outline(2,"8b4e2d")
				if i==7:
					for x in [10,19]:
						bar(x,2,1,7,"7b442b")
						bar(x+1,2,1,7,"db9356")
		8: # Plastic bezel and control strip
			page.fill(Color("ecdfbe"))
			outline(0,"d6c8aa")
			bar(1,1,19,13,"8c826e")
			bar(2,2,17,12,"574f49")
			bar(2,15,3,1,"536462")
			bar(2,15,1,1,"a2ed9d")
			for x in [12,14,16,18]:bar(x,15,1,1,"655e56")
		9:
			page.fill(Color("d7cbb1"))
			for y in [2,4,6,8]:
				bar(2,y,9,1,"756856")
				bar(2,y+1,9,1,"f6e9cf")
			bar(0,12,14,1,"afa389")
			bar(12,0,1,15,"b2a58f")
		10:
			page.fill(Color("948b7a"))
			for y in range(0,8,2):
				for x in range(0,21,2):
					bar(x,y,1,1,"94b2b4" if x>=16 else "e3d3b4")
			bar(4,6,9,1,"fff1d5")
			bar(14,4,2,1,"d09a69")
		11:
			page.fill(Color("ecdfbf"))
			bar(0,2,4,1,"978975")
			bar(2,0,1,2,"685f54")
			bar(0,3,1,3,"cfbd96")
		12:
			page.fill(Color("37585c"))
			outline(0,"26474b")
			bar(6,7,2,1,"afbe9c")
			bar(7,6,1,1,"afbe9c")
		13: # Boot screen with a tiny phosphor mountain and a cursor
			page.fill(Color("142834"))
			for y in 12:
				bar(10-y,y,2,1,"203e47")
				bar(14-y,y,1,1,"213942")
			for x in 9:bar(1+x,2+abs(x-4),1,1,"79ceaf")
			for x in 7:bar(7+x,3+abs(x-3),1,1,"d8a963")
			bar(1,8,15,1,"579b9c")
			bar(2,10,6,1,"96cab1")
			bar(10,10,2,1,"e6dba8")
		14,15,16,17,18:
			page.fill(Color("f4f1e3"))
			if i==14:
				bar(0,0,20,1,"cfcfc4")
				bar(2,2,4,2,"768e93")
				bar(2,2,3,1,"c2d2ce")
				bar(18,2,1,10,"fffdf5")
				bar(0,15,20,1,"dedccc")
			elif i==15:
				outline(0,"dcd9cb")
				bar(1,1,18,1,"fffef6")
			elif i==16:
				for x in [4,13]:bar(x,0,3,2,"869d9f")
				bar(0,2,20,1,"e1e0d4")
			elif i==17:bar(0,1,18,1,"bdc3bc")
			else:bar(0,0,20,1,"e0dfd2")
		19:
			wood()
			outline(0,"885030")
			outline(1,"c37c4c")

		_:
			if i>=60:fire_print(i)
			else:stock(i)

func bake(glyphs):
	font=glyphs
	var sheet=Image.create_empty(512,1600,false,Image.FORMAT_RGBA8)
	for i in SIZES.size():
		size=SIZES[i]
		page=Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBA8)
		art(i)
		var origin=Vector2i(i%12,i/12)*40
		if i>=60:origin.y+=320
		for y in 40:
			for x in 40:
				sheet.set_pixelv(origin+Vector2i(x,y),page.get_pixel(clampi(x-4,0,size.x-1),clampi(y-4,0,size.y-1)))
	preload("retail_prints.gd").new().paint(self,sheet)
	preload("parish_prints.gd").new().paint(self,sheet)
	preload("farm_prints.gd").new().paint(self,sheet)
	# 84x20 pitches, padded by 4px. Only coverage matters on a decal.
	page=sheet
	for i in LABELS.size():letters(LABELS[i],4+(i%6)*84,204+(i/6)*20+(320 if i>=142 else 240 if i>=108 else 88 if i>=96 else 0),"ffffff")
	preload("details.gd").new().paint(self,sheet)
	preload("../../world/medical_prints.gd").new().paint_extension(self,sheet,112,16)
	preload("../../world/turbine_prints.gd").new().paint_extension(self,sheet,128,8)
	sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)

# Translucent ink here is a tint weight, never surface alpha.
func stock(i):
	var coal="253139"
	var ivory="ffe8bc"
	var dusk="354450"
	var shine="c3cfbf"
	var field="c8c8c800"
	var shade="89898900"
	var sun="eeeeee00"
	page.fill(Color(field))
	match i:
		20: # Finch analog LCD, payment slot and three grade paddles
			page.fill(Color(coal))
			outline(0,"485958")
			bar(2,2,20,14,"a1be92")
			bar(3,3,18,12,"c8dcb0")
			for y in [4,10]:
				for j in 4:
					var digit=[1,2,4,3,1,0,4,4][j+(4 if y==10 else 0)]
					numeral(digit,4+j*4+(1 if j>=2 else 0),y,coal)
				bar(11,y+4,1,1,coal)
			bar(23,3,7,3,shine)
			bar(24,4,5,1,"151c21")
			for j in 12:bar(24+j%3*2,8+j/3*2,1,1,"ef6136" if j==11 else ivory)
			for j in 3:
				var x=2+j*10
				bar(x,17,8,5,"b9ce9f")
				bar(x,23,8,7,["ffb441","e67b47","88b994"][j])
				for k in 2:numeral([8,7,8,9,9,3][j*2+k],x+k*4,24,coal)
				for k in 3:bar(x+1+2*k,18,1,3,dusk)
		21:
			page.fill(Color("443934"))
			bar(1,1,23,12,"17252c")
			bar(2,2,21,10,"324a58")
			for j in 6:bar(3+j,7-j,3,1,"526574")
			for j in [2,6]:
				bar(26,j,4,3,shine)
				bar(27,j,1,2,coal)
			for j in [10,12]:bar(25,j,6,1,"171916")
		22,23,33: # stiles, inset rails, shadow of a finger pull
			outline(0,shade)
			outline(1,sun)
			for j in range(3,size.y-2,4):bar(3+(j%3),j,4,1,"ababab00")
			if i==23:
				for x in [3,6,8]:bar(x,4+x%4,1,9+x%3,"b5b5b500")
			if i==33:
				bar(4,2,8,3,coal)
				bar(5,3,6,1,ivory)
		24: # upholstered seat front
			bar(0,1,16,1,sun)
			bar(0,7,16,1,shade)
			for x in range(1,16,3):bar(x,6,2,1,"e0e0e000")
			for x in [1,13]:bar(x,2,1,2,shade)
		25,26,27: # wheat, soup, dairy
			outline(0,shade)
			bar(1,1,size.x-2,1,sun)
			bar(1,3,size.x-2,2,ivory)
			bar(1,size.y-3,size.x-2,1,ivory)
			if i==25:
				for j in 3:
					bar(3,6+j*2,2,1,"ffa331")
					bar(6,6+j*2,2,1,"ffca58")
				bar(5,6,1,6,ivory)
			elif i==26:
				bar(2,8,12,3,"e39a54")
				bar(4,11,8,2,ivory)
				for x in [5,8,11]:bar(x,6,1,2,ivory)
			else:
				for j in 4:bar(5-j,6+j,2+j*2,1,ivory)
				bar(4,10,4,1,"92b2bc")
		28: # crust and flour slashes
			outline(0,shade)
			for j in [3,7,11]:
				for x in range(4,12):bar(x,j+(x-4)/4,1,2,ivory)
		29:
			page.fill(Color("3a3c3a"))
			outline(1,"12161a")
			outline(3,"797873")
			outline(5,"1c272c")
			bar(6,6,4,4,"444849")
		30:
			page.fill(Color("eddcbb"))
			for j in 4:
				bar(3+7*j,1,3,3,coal)
				bar(4+7*j,1,1,2,shine)
			bar(2,6,26,13,coal)
			bar(4,9,22,8,dusk)
			for j in range(5,15):bar(j,14-j/3,2,1,"55575a")
		31:
			page.fill(Color("f6e8cd"))
			bar(1,1,22,4,"8f998c")
			for x in [2,6,18]:bar(x,2,3,2,coal)
			bar(10,2,5,2,"b7cfb1")
		32:
			page.fill(Color("992f27"))
			outline(0,coal)
			for j in 5:
				bar(1,2+5*j,16,4,["ebb334","eee6cd","579bac","c35335","478271"][j])
				bar(13,3+j*5,3,2,ivory)
				bar(2,4+j*5,6+j%3,1,coal)
		34:
			page.fill(Color("a5b4a9"))
			bar(9,1,7,3,coal)
			for j in 12:bar(8+j%3*3,5+j/3*3,2,2,coal)
			bar(1,1,5,15,dusk)
		35:
			page.fill(Color(dusk))
			for j in 4:
				for k in 7:bar(k*2+1,1+j*2,1,1,"bc372a" if k==0 else ivory if k<4 else "88877a")
		36:
			outline(0,shade)
			bar(1,1,14,1,sun)
			bar(7,5,2,3,"804428")
			bar(9,4,4,2,"476c34")
			bar(2,4,2,2,"efbf78")
		37:
			page.fill(Color("232f2c"))
			bar(1,1,22,4,"9acf93")
			for j in [2,6,11,14,18]:bar(j,2,2,2,coal)
		38:
			outline(0,shade)
			for j in [2,4,6,8]:bar(2,j,8,1,coal)
		39:
			bar(0,0,16,1,shade)
			for x in [3,6,9,12]:bar(x,1,1,7,sun)
		41:
			outline(0,shade)
			bar(2,2,6,2,"9c6041")
			for j in 5:bar(2,6+2*j,8-j%3,1,"856b59")
			bar(9,15,2,3,"af4035")
		40:
			outline(0,shade)
			bar(1,2,10,2,ivory)
			for j in range(3,13):bar(j,4+j%3,2,2,["ad5241","608773","50779b"][j%3])
			bar(2,15,6,2,shine)
		42:
			page.fill(Color("d5c9b6"))
			bar(1,1,13,14,coal)
			bar(2,2,11,12,dusk)
			bar(15,1,4,4,"72977a")
			for y in [7,10,13]:bar(15,y,3,1,coal)
		43:
			page.fill(Color("685141"))
			for x in [1,11]:
				bar(x,2,4,9,coal)
				for y in [3,5,7,9]:bar(x,y,4,1,"525251")
			bar(6,2,4,3,ivory)
			bar(7,3,1,2,"b54129")
		44:
			outline(0,shade)
			bar(2,4,8,3,ivory)
			bar(3,5,5,1,coal)
			for y in [12,14]:bar(2,y,8,1,shade)
		45:
			for x in range(1,24,3):bar(x,0,1,8,shade)
			bar(0,7,24,1,sun)
		46:
			page.fill(Color("faecd1"))
			for x in [2,9,14]:
				bar(x,4+x%3,4,4,["797e4c","b3512b","bc903b"][x%3])
				bar(x,5+x%3,3,1,ivory)
			bar(1,14,7,1,shine)
		47:
			outline(1,sun)
			for x in range(2,15,3):bar(x,3,1,10,shade)

		48: # Creek trout notice
			page.fill(Color("e6cd92"))
			letters("CREEK",1,1,"28414c")
			for j in 7:
				bar(5,10+j,5-abs(3-j)/2,1,"386e65")
				bar(9+abs(3-j)*2,10+j,19-abs(3-j)*4,1,"2b6459")
			bar(11,14,14,1,"db823c")
			bar(23,12,2,1,ivory)
			for x in [2,29]:bar(x,2,1,1,"b63629")
		49:
			page.fill(Color("f3e3c1"))
			outline(0,"d1b786")
			for j in 8:
				var row=[[1,5],[2,7],[3,9],[4,12],[0,12],[2,11],[5,10],[7,9]][j]
				bar(4+row[0]*2,4+j,(row[1]-row[0])*2,1,"c43528")
			bar(24,8,2,1,coal)
			bar(28,8,2,1,"ec941c")
			bar(14,10,6,1,"ec941c")

		50,51,52:
			outline(0,shade)
			letters(str(32+(i-50)*2),3,2,ivory)
		53:
			page.fill(Color("573525"))
			outline(0,ivory)
			outline(1,"a58b6c")
			bar(3,2,5,1,"835941")
			bar(2,3,1,2,"896245")
		54:
			page.fill(Color("283238"))
			outline(0,shine)
			for k in range(2,14,2):bar(1,k,14,1,"536569")
			bar(6,6,4,4,"85928c")

		55: # Pine Hollow letterhead. Sunset over the two ridges.
			page.fill(Color("255559"))
			for y in 11:
				var h=[2,4,5,5,6,6,6,5,5,4,2][y]
				bar(20-h,y+3,h*2,1,"f5b54e")
			for x in 32:
				var y=9+absi(x-9)/2 if x<19 else 10+absi(x-26)/2
				bar(x,y,1,24-y,"6aaca0")
				var z=14+absi(x-22)/3
				bar(x,z,1,24-z,"da8247")
			for tree in [[10,3,5],[23,9,3],[4,12,2]]:
				for h in range(tree[2]*3):
					var radius=1+h/3
					bar(tree[0]-radius,tree[1]+h,radius*2+1,1,"123737")
				bar(tree[0]-1,tree[1]+tree[2]*3,3,4,"123737")
			bar(0,21,32,3,"123737")
			outline(0,ivory)
		56: # Through-wall console, enamel face.
			page.fill(Color("d9cab0"))
			outline(0,"ac9e84")
			for y in range(2,9,2):bar(2,y,15,1,"524942")
			bar(18,2,4,5,ivory)
			bar(19,3,2,1,"bc522d")
			bar(19,5,2,1,"3e756d")
		57:
			page.fill(Color("b09268"))
			bar(3,2,8,8,"edd6a6")
			for x in range(4,10,2):
				for y in range(3,10,2):bar(x,y,1,1,coal)
		58: # Five hooks, two brass keys left.
			wood()
			outline(0,coal)
			for x in range(3,22,4):
				bar(x-1,2,3,2,ivory)
				bar(x,6,1,2,coal)
				if x==7 or x==19:
					bar(x-1,7,3,4,"cc5736")
					bar(x,10,1,4,"ffcc6e")
					bar(x+1,12,1,1,"ffcc6e")
		59:
			page.fill(Color("874a33"))
			outline(0,"61392c")
			for x in [3,15]:
				bar(x,0,2,14,"52372f")
				bar(x,5,2,2,"ecbb58")
			bar(7,8,6,4,ivory)
			bar(8,9,4,1,"37736b")

func numeral(d,x,y,c):
	for j in 5:
		for k in 3:
			if [31599,11415,29671,29647,23497,31183,31215,29257,31727,31695][d] & (1<<(14-j*3-k)):
				bar(x+k,y+j,1,1,c)

# Station 1 · the first 512 rows stay byte-compatible at mip zero.
func fire_print(i):
	var wine="a33326"
	var ivory="fff0c5"
	var steel="95a6ad"
	var coal="223139"
	var gold="ffbb46"
	var cherry="d94728"
	page.fill(Color(coal))
	match i:
		60: # brass Maltese cross
			for j in 24:
				var h=absi(j-12)
				var w=8 if h>5 else 16-(5-h)/2
				bar(16-w,j,w*2,1,gold)
				if h<11:bar(18-w,j,w*2-4,1,wine)
			for j in 7:
				for k in 5:
					if font["1"][j] & (16>>k):bar(9+k*3,5+j*2,3,2,ivory)
		61: # pump manifold
			outline(0,steel)
			for x in [3,10,17,24]:
				bar(x,3,5,5,ivory)
				bar(x+1,4,3,3,coal)
				bar(x+2,3,1,3,cherry)
				for y in [10,17]:
					bar(x,y,5,2,gold if y==17 else "81c4cd")
					bar(x+1,y+3,3,2,steel)
		62:
			page.fill(Color(steel))
			for j in range(2,30,3):bar(j,1,2,14,coal)
			bar(0,7,32,2,steel)
			bar(14,6,5,4,wine)
		63:
			page.fill(Color("bf392b"))
			outline(0,"712723")
			for j in range(2,23,3):bar(1,j,30,1,"a52c24")
			bar(12,17,8,4,steel)
			bar(13,18,6,2,coal)
		64:
			page.fill(Color("273b45"))
			for j in 14:bar(j,14-j,6,1,"476270")
			bar(1,1,30,4,"577884")
			bar(0,21,32,2,coal)
			bar(6,20,18,1,"16252c")
			outline(0,coal)
		65: # radio
			outline(0,steel)
			bar(2,3,15,7,"80a482")
			for x in range(3,16,3):bar(x,5,2,3,coal)
			for j in range(13,22,2):bar(2,j,16,1,"516673")
			for x in [21,26]:
				bar(x,5,4,4,gold if x==21 else cherry)
				bar(x,13,4,5,steel)
		66: # laminated map, west station, creek, forks, bridges
			page.fill(Color("b1b289"))
			for x in range(2,30,3):
				for y in range(6,27,4):bar(x,y,2,2,"d0c59c")
			for x in 32:
				bar(x,25+roundi(sin(.6*x)),1,2,"5792a2")
				if x>9:bar(x,19-int((x-9)*.61),1,1,ivory)
			bar(0,19,32,1,ivory)
			for x in [5,10,21,26]:bar(x,6,1,24 if x==21 else 14,ivory)
			for x in [8,19,27]:bar(x,11,3,2,coal)
			bar(1,14,3,4,wine)
			bar(0,0,32,5,"386661")
			outline(0,"61533e")
		67: # 1978 crew print
			page.fill(Color("aa7b57"))
			bar(3,3,26,12,"664a3e")
			bar(0,17,32,7,"cfab7c")
			for x in range(3,28,5):
				bar(x,9,4,3,"edbc84")
				bar(x,12,4,7,"363137")
				bar(x,15,4,1,"deb562")
				bar(x-1,8,6,1,"dbad54")
				bar(x,6,4,2,"c88f42")
			outline(0,ivory)
		68:
			page.fill(Color(ivory))
			bar(0,0,32,6,wine)
			numeral(9,12,1,ivory)
			numeral(6,17,1,ivory)
			for x in range(3,31,4):
				for y in range(8,23,3):bar(x,y,2,2,wine if x==3 else coal)
			outline(0,coal)
		69:
			page.fill(Color("344149"))
			for x in [4,15,25]:bar(x,3,4,7,"18222a")
			for j in [10,14]:bar(0,j,32,1,gold)
			bar(15,0,2,16,"716244")
		70:
			page.fill(Color(wine))
			letters("BBQ",7,3,ivory)
			for i2 in 3:bar(8+6*i2,12,4,4,gold)
			bar(4,18,24,2,ivory)
			outline(1,gold)
		71:
			page.fill(Color("50656a"))
			for j in [3,5,7,19,21]:bar(6,j,20,1,coal)
			bar(3,10,3,6,steel)
			bar(12,11,9,2,ivory)
			outline(0,coal)
		72:
			page.fill(Color("74533b"))
			for x in range(2,30,5):
				bar(x,3,4,11,steel)
				bar(x+1,12,2,9,cherry if x%2 else gold)
		73:
			page.fill(Color("e2c68c"))
			for y in range(3,29,5):
				bar(3,y,26,4,ivory)
				bar(5,y+1,5+y%7,2,"4c6e70")
				bar(22,y+1,4,2,wine)
		74:
			page.fill(Color(ivory))
			bar(12,2,7,14,wine)
			bar(8,6,15,6,wine)
			bar(4,18,23,2,coal)
			for j in 7:bar(23+mini(j,6-j),16+j,3,1,coal)
		75:
			page.fill(Color("b4a886"))
			for y in range(1,23,4):bar(2,y,28,2,"d9ceab")
			for x in [5,24]:bar(x,0,3,24,"765238")
		76:
			page.fill(Color("294865"))
			for j in 9:
				for col in (6 if j%2==0 else 5):bar(2+col*5+(j%2)*2,2+j*2,2,1,"fff1d4")
		_:
			page.fill(Color("ad3130"))
			outline(0,coal)

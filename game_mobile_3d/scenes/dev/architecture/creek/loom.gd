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
	Vector2i(12,18),Vector2i(24,8),Vector2i(20,16),Vector2i(16,16),Vector2i(18,14),Vector2i(16,12),
	Vector2i(24,16),Vector2i(24,12),Vector2i(20,8),Vector2i(14,12),Vector2i(16,16),Vector2i(20,10)]
const LABELS=["0","1","2","3","4","5","6","7","8","9","10","01","02","03","04","05","GRAIN","SOUP","TEA","SOAP","HOME",".89",".49",".79",".59",".69","MILK","BUTTER","EGGS","CHEESE","JUICE","SODA","BEER","FRESH DAILY","BAKERY","ALDER","SERVICE","1.25","PACKING","CLOSED","PHONE","POP","FINCH","SELF","WASTE","ICE","AIR","PAY HERE","CASH","2.49","LOTTO","HOUSE","DECAF","DARK","FRESH COFFEE","CREEK","TROUT DERBY","LIVE","BAIT","RED","REG","PLUS","SUPER","1.19","1.29","1.39","OPEN  24 HRS","LOCAL","ORCHARD","PEACHES","PEACHES .69","STOCK","STAFF","BREAK","OFFICE","WC","COLD","EXIT","ENTER","RESTROOM","NO FUEL","WELCOME","32","34","36","38","40","42","44","46","48","50"]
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
			page.fill(Color("80796b"))
			for y in range(0,8,2):
				for x in range(0,21,2):
					bar(x,y,1,1,"91b4ba" if x>=16 else "fff1d5")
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
			for x in 9:bar(1+x,2+abs(x-4),1,1,"86e2c3")
			for x in 7:bar(7+x,3+abs(x-3),1,1,"e8b975")
			bar(1,8,15,1,"579b9c")
			bar(2,10,6,1,"aed8bb")
			bar(10,10,2,1,"f6edba")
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

		_:stock(i)

func bake(glyphs):
	font=glyphs
	var sheet=Image.create_empty(512,512,false,Image.FORMAT_RGBA8)
	for i in SIZES.size():
		size=SIZES[i]
		page=Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBA8)
		art(i)
		var origin=Vector2i(i%12,i/12)*40
		for y in 40:
			for x in 40:
				sheet.set_pixelv(origin+Vector2i(x,y),page.get_pixel(clampi(x-4,0,size.x-1),clampi(y-4,0,size.y-1)))
	# 84x20 pitches, padded by 4px. Only coverage matters on a decal.
	page=sheet
	for i in LABELS.size():letters(LABELS[i],4+(i%6)*84,204+(i/6)*20,"ffffff")
	sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)

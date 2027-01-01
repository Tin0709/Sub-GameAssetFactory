extends "res://scenes/dev/architecture/creek/retail_prints.gd"
# The ink weight (fourth channel) mixes solid colour with the item's dye.
# Rows start on a 4-pixel boundary to preserve all earlier mip footprints.
const K="1d2930"
const M="737f7e"
const S="abb8b5"
const P="fff3d7"
const B="324f67"
const L="83ebb1"
const W="884528"
const A="de9a48"
const DYE="cacaca00"
const SHADE="90909000"
const LIGHT="f3f3f300"
var loom_ref
func paint(l,dst):
	paint_extension(l,dst,0,112)

# Slot 112 continues the partial final row. Existing panels and glyph
# positions remain unchanged, including at the two padded mip levels.
func paint_extension(l,dst,offset:int,count:int):
	loom_ref=l
	for t in count:
		p=Image.create_empty(32,24,false,Image.FORMAT_RGBA8)
		l.page=p
		l.size=Vector2i(32,24)
		p.fill(Color(DYE))
		draw_panel(t)
		var slot=offset+t
		var corner=Vector2i(slot%12*40,1128+slot/12*40)
		for y in 32:
			for x in 40:
				dst.set_pixelv(corner+Vector2i(x,y),p.get_pixel(clampi(x-4,0,31),clampi(y-4,0,23)))

func text(label,x,y,c):
	loom_ref.letters(label,x,y,c)
func border(i,c):
	loom_ref.outline(i,c)
func panel(x,y,w,h,c):
	r(x,y,w,h,K)
	r(x+1,y+1,w-2,h-2,c)
func grille(x,y,w,h):
	r(x,y,w,h,K)
	for j in range(y+1,y+h-1,2):
		for i in range(x+1+j%3%2,x+w-1,2):r(i,j,1,1,"515556")
func diagonal(x,y,n,c):
	for i in n:r(x+i,y-i,1,1,c)
func stud(x,y):
	r(x,y,2,2,K)
	r(x,y,2,1,S)
func fasteners():
	for x in [1,29]:
		for y in [1,21]:stud(x,y)
func scales(y):
	for j in 3:
		for x in range(13+j%2*2,24,4):
			r(x,y+2*j,2,1,"b86c30")
			r(x+1,y+1+2*j,2,1,"ffdc79")
func draw_panel(t):
	match t:
		0,1,42: # Sloped enamel or brushed steel, basket strainer
			p.fill(Color("b3c2c5" if t==0 else "dfdfd5"))
			border(0,"798d91" if t==0 else "a9b9b9")
			border(1,"95a9ac" if t==0 else "c3cecb")
			r(3,21,25,1,"d8e5de")
			var x=25 if t==42 else 16
			var y=12 if t==42 else 9
			disc(x,y,3,P)
			disc(x,y,2,M)
			r(x-1,y,3,1,K)
			r(x,y-1,1,3,K)
		2,3:
			border(2,M)
			disc(16,12,8,RED if t==2 else SKY)
			r(12,6,6,1,P)
		4,5:
			r(1,8,30,15,SHADE)
			panel(8,9,14,14,"586364")
			for j in 4:
				for i in 3:
					r(10+i*4,10+j*3,3,2,P)
					r(11+i*4,10+j*3,1,1,M)
			for j in 4:
				r(24,10+j*3,5,2,RED if j==3 else S)
				r(24,10+j*3,1,1,GOLD if t==5 else TEAL)
				r(3,10+j*3,4,1,S)
			r(2,7,27,1,LIGHT)
		6:
			for x in [1,25]:
				grille(x,12,6,9)
				r(x,3,6,2,SHADE)
		7:
			panel(1,3,30,19,"a19582")
			r(3,6,26,1,P)
			panel(8,9,16,6,M)
			r(9,11,14,2,K)
			stud(26,16)
		8:
			panel(1,12,30,11,M)
			for j in 3:
				for i in 7:r(3+4*i,13+3*j,3,2,[P,P,P,S,GOLD,TEAL,RED][i])
			r(4,5,6,6,P)
			r(3,9,8,1,K)
		9,28,56:
			for j in [4,6,8,10]:
				for x in [3,18]:r(x,j,11,1,M)
			r(15,15,14,6,P)
			r(16,16,6,1,K)
			for i in range(16,28,2):r(i,18,1,2,K)
			fasteners()
		10,12:
			panel(2,2,28,16,"142e2b")
			r(4,4,24,1,"38504b")
			text("2.49",4,7,L)
			r(3,20,9,2,RED)
			for x in [22,25,28]:r(x,20,2,1,TEAL)
		11,27,55:
			for x in range(4,29,2):r(x,4,1,8,SHADE)
			r(3,15,26,1,LIGHT)
		13:
			p.fill(Color("e6e4cd"))
			text("ICE",7,1,"265371")
			r(0,8,32,1,SKY)
			for x in [1,16]:
				panel(x,9,15,14,"bfdbdb")
				r(x+2,10,11,1,P)
				r(x+2,21,11,1,"85a7ac")
				for y in [11,18]:r(x+(0 if x==1 else 12),y,3,2,M)
				r(x+(11 if x==1 else 2),13,2,6,K)
		14,15,16:
			p.fill(Color("23594e" if t!=15 else "385b4c"))
			for x in [1,6,24,29]:
				r(x,0,2,24,"163932")
				r(x,1,1,22,"487366")
			for y in [1,20,22]:
				r(0,y,32,1,"172f30")
				r(4,y-1,23,1,"447363")
			for i in 6:r(2+i*5,22-i%3,1+i%3,1,W if i%2 else "866742")
			if t!=16:
				r(10,9,12,8,"e8d9bd")
				r(11,10,10,2,RED if t==14 else A)
				for j in 2:r(12,13+j*2,8-j*3,1,K)
			fasteners()
		17:
			p.fill(Color("252929"))
			border(0,"161b1c")
			for x in range(3,30,5):
				r(x,2,3,19,"151b1d")
				r(x,2,1,19,"495052")
			for x in [3,22]:r(x,0,6,2,M)
			r(11,20,10,2,K)
		18,81:
			for y in [0,4,21]:r(0,y,32,1,LIGHT)
			r(0,19,32,2,SHADE)
			for x in [1,8,23,30]:
				r(x,3,1,17,SHADE)
				stud(x,10)
			r(2,21,4,1,"966645")
		19:
			r(0,0,32,4,"db8857")
			r(0,4,32,2,"843920")
			for y in [8,16,22]:r(0,y,32,1,"f1b97e")
			for i in 8:
				diagonal(i*4,13,3,"deb46d")
				r(i*4+3,13,1,2,W)
		20:
			p.fill(Color("473224"))
			for j in 5:
				for i in 5:r(1+6*i+j%2,2+4*j,2+(i+j)%3,2,"725039" if i%2 else "38281d")
		21:
			p.fill(Color("6c412e"))
			r(0,0,18,3,W)
			r(0,21,32,3,"231f20")
			r(0,20,32,1,A)
			r(4,4,7,14,"7b5036")
			for y in range(4,16,3):
				r(12,y,5,1,"d39659")
				r(12,y,1,2,K)
			for x in range(1,31,4):r(x,23,2,1,"73503a")
			r(22,17,8,2,"b2703c")
			r(2,16,2,3,"573521")
		22,23:
			for i in 3:
				var y=i*8
				r(0,y,32,8,[RED,TEAL,W][i])
				r(2,y+1,29,6,"dfcda5")
				for j in [2,5]:r(3,y+j,25,1,"f8edcf")
				if t==22:
					r(5+i*7,y+1,8,3,[A,SKY,GOLD][i])
					r(6+i*7,y+2,6,1,K)
		24:
			p.fill(Color("a54d39"))
			r(0,0,4,24,"813929")
			r(4,0,1,24,"d47a50")
			r(14,5,14,7,"eadaae")
			for y in [6,8,10]:r(16,y,7+y%3,1,M)
			r(14,21,10,3,GOLD)
		25:
			for x in [0,16]:
				panel(x,0,16,24,S)
				r(x+3,3,10,2,M)
				r(x+3,3,10,1,P)
				for j in [17,19]:r(x+4,j,8,1,M)
		26:
			p.fill(Color("dcd5be"))
			panel(1,1,19,22,"454447")
			grille(3,4,15,15)
			diagonal(3,12,8,"505358")
			r(3,20,8,1,S)
			panel(22,2,9,6,"142e2b")
			for x in [24,26,28]:r(x,4,1,2,L)
			for i in 3:
				for j in 4:r(22+3*i,10+3*j,2,2,RED if j==3 and i==2 else M)
		29,31,36:
			for y in [1,3,19,21]:r(0,y,32,1,TEAL if t!=31 else P)
			for x in range(1,31,6):
				disc(x,10,2,"c3ab78" if t!=31 else SHADE)
				r(x,10,1,1,P)
			if t==36:
				for y in [7,14]:r(0,y,32,1,"918a76")
		30,37,32,85:
			var core=t==32
			p.fill(Color("eee7d7" if t!=85 else K))
			for y in 24:
				for x in 32:
					var rad=Vector2((x-15.5)*.75,y-11.5).length()
					if core:
						if rad<4:r(x,y,1,1,W if rad>3 else K)
						elif int(rad)%3==0:r(x,y,1,1,"dbd6c9")
					elif t==85:
						if rad<10:r(x,y,1,1,P if rad>8 or rad<3 else "8dabb1")
					elif absf(rad-9.7)<.6 or absf(rad-7.6)<.46:r(x,y,1,1,TEAL)
					elif int(rad)==6:r(x,y,1,1,"d2c6ad")
			if t==37:
				for x in [4,27]:
					for y in [8,11,14]:r(x,y,1,1,W)
		33:
			for x in range(1,31,3):r(x,18,2,1,"d9c9b4")
			r(0,23,32,1,"c8b799")
		34,35,44:
			for j in range(1,24,2):
				for i in range(j%4,32,4):r(i,j,2,1,LIGHT if j%4==1 else SHADE)
			border(1,P)
			border(2,SHADE)
			for i in [5,15,25]:
				for j in range(-4,5):
					var u=4-abs(j)
					r(i-u,11+j,2+2*u,1,P)
					if u>=2:r(i-u+2,11+j,2*u-2,1,TEAL if t==34 else A)
				r(i,11,2,1,RED)
			for x in range(0,32,2):
				for y in [0,23]:r(x,y,1,1,"dec595")
			if t==44:
				for x in [3,8,23,27]:r(x,0,2,16+x%7,SHADE)
		108,109,110,111:
			parlour(t)
		102,103,104,105,106,107:
			door_notes(t)
		38,39:
			border(0,M)
			border(1,LIGHT)
			r(26,0,1,24,SHADE)
			if t==39:
				r(3,4,10,13,P)
				r(4,5,8,10,SKY)
				for i in 7:r(4+i,13-abs(3-i),1,2,TEAL)
				r(6,3,2,3,RED)
				r(16,9,6,10,"e9ce79")
				for y in [11,14,16]:r(17,y,4,1,W)
				r(18,7,3,3,TEAL)
			else:
				r(8,2,8,5,GOLD)
				r(10,2,2,1,RED)
				r(10,4,4,1,W)
				for j in [20,21]:r(2,j,22,1,M)
		40:
			border(0,M)
			panel(1,1,30,5,S)
			r(2,2,8,3,P)
			r(4,3,4,1,K)
			for i in 3:disc(16+5*i,3,1,K)
			r(12,3,1,1,RED)
			for j in [20,22]:r(21,j,8,1,M)
		41:
			p.fill(Color("ded9c9"))
			for i in 5:disc(16,12,11-i,[M,S,K,B,"253543"][i])
			diagonal(10,13,6,"52778a")
			diagonal(11,14,6,"52778a")
			r(27,9,3,6,K)
		43:
			r(0,0,32,4,LIGHT)
			r(0,15,32,3,SHADE)
			for x in range(0,32,3):r(x,6,2,2,P)
			for x in [2,11,27]:r(x,1,2,13,SHADE)
		45:
			r(15,0,2,24,LIGHT)
			for y in [8,14,20]:
				diagonal(16,y,6,LIGHT)
				diagonal(10,y+3,5,SHADE)
		46:
			disc(16,12,8,"f1bc5f")
			disc(16,12,5,W)
			for i in [11,15,20]:r(i,11,1,2,GOLD)
		47:
			for j in [1,4,17,21]:r(0,j,32,1,GOLD)
			r(6,6,20,7,P)
			for j in [7,9,11]:r(9,j,13+j%4,1,K)
		48,49:
			p.fill(Color("decfb2"))
			for j in range(1,24,3):r(0,j,32,1,P)
			r(0,0,32,2,B)
			r(0,22,32,2,B)
		50:
			p.fill(Color(B))
			for j in range(1,24,3):r(0,j,5,1,S)
			r(6,0,1,24,SKY)
			r(10,3,19,9,P)
			for y in [5,7,9]:r(12,y,10+y%6,1,K)
			for i in 10:
				r(11+i,20-4+abs(5-i),1,1,GOLD)
				r(18+i,20-3+abs(5-i),1,1,GOLD)
		51,53:
			r(0,5,32,2,LIGHT)
			r(0,7,32,1,K)
			r(0,21,32,3,SHADE)
			for x in [3,24]:
				panel(x,4,5,9,M)
				r(x+1,6,3,3,P)
				stud(x+2,10)
			if t==51:
				r(10,12,12,6,"e1cd8d")
				r(11,13,10,2,K)
				r(11,16,7,1,RED)
		52,57:
			border(1,SHADE)
			fasteners()
			for x in [7,21]:r(x,7,4,10,K)
			if t==57:
				grille(3,4,11,15)
				panel(17,4,12,15,M)
				for y in [6,10,14]:r(18,y,10,3,K)
		54:
			p.fill(Color(K))
			border(0,M)
			grille(2,3,13,18)
			panel(16,3,14,7,"d99b4c")
			for i in range(17,29,2):r(i,4,1,1+i%3,K)
			r(23,3,1,6,RED)
			for j in range(17,29,3):r(j,11,2,2,P)
			for x in [19,26]:
				disc(x,17,3,S)
				disc(x,17,2,K)
				r(x,15,1,2,P)
		58:
			r(0,1,32,2,A)
			r(0,19,32,4,"50291c")
			panel(2,4,28,14,GOLD)
			text("1996",4,7,W)
		59:
			p.fill(Color("ce7731"))
			for y in [5,6,9,14,15,17]:r(1,y,30,1,"eba13c")
			r(3,7,17,1,"ffe494")
			disc(6,10,2,K)
			r(6,9,1,1,P)
			r(2,13,4,1,W)
			r(10,8,1,7,W)
			r(9,14,1,2,W)
			scales(9)
			for x in [26,28,30]:r(x,6,1,11,GOLD)
		60,61:
			if t==60:p.fill(Color("34474c"))
			for y in [1,3,11,12,18,21]:
				r(0,y,32,1,S if t==60 else SHADE)
			for x in [2,6,19,26]:r(x,2+x%7,2,10+x%5,LIGHT)
			r(0,20,32,2,RED)
			r(0,22,32,1,K)
		62:
			p.fill(Color(K))
			for j in 5:disc(16,12,11-2*j,[S,RED,M,K,GOLD][j])
			r(16,11,10,2,S)
		63:
			for y in range(1,23,2):r(0,y,32,1,SHADE)
			for y in [0,21]:r(0,y,32,3,"c49861")
			for j in 16:r(4+j,18-j,2,1,LIGHT)
		64:
			p.fill(Color("c89860"))
			disc(16,12,10,P)
			disc(16,12,5,W)
		65,66,67,68,69:
			border(1,P)
			text("ABCDE"[t-65],13,9,P)
			for x in [6,23]:r(x,11,3,3,GOLD)
		70:
			for j in 5:
				r(4+j*3,5,2,13,LINEN_PRINT)
				r(4+j*3,7+j*2,2,2,RED)
			disc(25,12,5,P)
			disc(25,12,3,M)
			r(25,7,1,4,K)
		71:
			r(2,4,28,7,M)
			r(5,7,22,2,K)
			for x in [3,6,9]:r(x,18,2,2,TEAL)
		72:
			for y in range(3,22,3):r(3,y,15+y%5,1,M)
			for y in [3,6,12,18]:r(24,y,5,1,K)
		73:
			r(0,17,32,7,K)
			for x in [2,6,10]:
				r(x,19,3,3,RED if x<6 else GOLD)
			for y in [18,20,22]:r(17,y,12,1,M)
		74:
			p.fill(Color("5c3628"))
			border(0,K)
			r(1,1,30,5,"939794")
			r(4,4,2,16,"ceaa8f")
			r(2,7,28,1,A)
			for y in range(5,21,3):r(20,y,4+y%2*3,1,P)
		75:
			r(4,3,24,15,TEAL)
			text("WASH",4,7,P)
			for j in [19,21]:r(4,j,24,1,M)
		76:
			for y in [1,3,20]:r(0,y,32,1,K)
			for i in range(2,30,4):r(i,10-i%3,2,3,A)
		77:
			p.fill(Color("acb8b5"))
			for x in [4,8,24]:r(x,1,2,22,"dbe3d7")
			panel(9,2,4,19,K)
			for j in range(4,20,3):r(10,j,2,1,P)
			r(14,6,12,9,RED)
			text("96",14,7,P)
			for y in [0,21]:r(0,y,32,2,M)
		78,83:
			p.fill(Color("9ca9af"))
			for y in 24:
				r(0,y,3,1,P)
				if t==78:r(28-int(y*.5),y,5 if y%2 else 2,1,K)
			if t==83:
				r(13,0,6,18,M)
				r(14,0,2,18,P)
			else:
				r(4,3,15,4,B)
				r(6,4,8,1,P)
				diagonal(5,17,10,"ccd1cf")
		79:
			for x in [3,26]:stud(x,6)
			r(6,2,19,1,LIGHT)
			r(7,9,18,1,SHADE)
		80:
			p.fill(Color("a9b8be"))
			r(13,8,6,7,M)
			r(10,9,12,7,"d8dbd0")
			text("12",10,9,K)
			for y in [4,20]:r(1,y,30,1,P)
		82:
			p.fill(Color("954130"))
			r(26,0,6,24,S)
			r(30,0,2,24,P)
			r(7,3,6,13,"542f22")
			stud(16,7)
		84:
			for x in range(0,32,4):r(x,11,2,12,SHADE)
			panel(11,3,10,8,K)
			r(12,4,8,3,RED)
			r(0,21,32,3,K)
		86:
			border(0,M)
			panel(3,1,13,3,K)
			r(5,2,7,1,L)
			r(19,1,10,2,TEAL)
			for i in range(4,29,3):r(i,21,1,2,M)
		87:
			p.fill(Color("46616a"))
			border(0,K)
			border(1,S)
			for i in 3:
				var y=3+6*i
				r(5,y+5,25,1,P)
				for x in range(6,29,5):
					r(x,y+1,4,4,"e5e6ca")
					r(x+1,y,2,1,[SKY,RED,A][i])
					r(x,y+3,4,1,TEAL)
			r(11,9,12,8,TEAL)
			text("RX",11,9,P)
		88:
			r(0,1,32,2,SHADE)
			r(0,19,32,2,SHADE)
			text("CREEK",1,6,P)
			r(10,15,12,1,GOLD)
		89:
			p.fill(Color("f2e4ca"))
			border(0,RED)
			border(2,"cba579")
			r(0,6,32,1,W)
			for x in [4,25]:
				panel(x,3,4,5,M)
				r(x,4,4,1,P)
			r(5,10,4,10,RED)
			r(2,13,10,4,RED)
			text("AID",13,11,TEAL)
		90:
			for y in [1,17,21]:
				r(0,y,32,2,SHADE)
				for x in range(2,32,7):stud(x,y)
			r(9,6,14,7,P)
			r(12,7,8,2,RED)
			r(12,11,5,1,K)
		91:
			disc(16,12,11,M)
			disc(16,12,9,K)
			disc(16,12,8,S)
			panel(11,8,10,8,M)
			for xy in [[15,2],[15,20],[6,11],[24,11]]:stud(xy[0],xy[1])
		92:
			disc(16,4,4,K)
			disc(16,4,3,P)
			r(15,2,2,3,TEAL)
			r(16,4,3,1,RED)
			r(5,9,22,12,P)
			r(7,10,18,2,K)
			for i in 3:
				r(7,13+i*3,3,2,RED)
				r(11,13+i*3,12-i*3,1,K)
		93:
			for j in [1,3,5,19,21]:r(2,j,27,1,K)
			r(9,8,14,8,GOLD)
			text("01",10,8,K)
		94,95:
			for j in 5:
				r(9+j,2+j,2,1,SHADE)
				r(21-j,2+j,2,1,LIGHT)
			r(15,5,2,19,K)
			for j in [7,11,15,19]:r(15,j,2,1,P)
			for x in [9,18]:
				r(x,10,5,5,SHADE)
				r(x,10,5,1,LIGHT)
			for y in [15,19]:
				r(0,y,32,2,GOLD if t==94 else SHADE)
				r(0,y+1,32,1,P if t==94 else LIGHT)
		96:
			p.fill(Color("d6b477"))
			for x in range(2,30,4):
				r(x,1,2,5-x%3,"be9157")
				r(x,20+x%3,2,4,"ecd19d")
			r(3,5,26,15,"f3deb0")
			r(3,5,26,2,TEAL)
			text("FEED",4,8,W)
			r(6,16,20,3,TEAL)
			for x in range(8,25,4):r(x,17,2,1,GOLD)
		97:
			for y in [1,7,20]:
				r(0,y,32,2,SHADE)
				r(0,y+1,32,1,LIGHT)
				for x in [3,15,27]:stud(x,y)
		98:
			border(1,M)
			panel(6,6,20,10,B)
			text("112",7,7,P)
			r(12,2,8,3,K)
		99:
			for y in range(7,24,3):
				r(0,y,32,1,SHADE)
				r(1,y+1,30,1,LIGHT)
			r(29,0,1,24,K)
			r(28,8,3,2,GOLD)
		100:
			r(0,20,32,4,K)
			r(1,17,30,2,SHADE)
			r(4,2,24,1,LIGHT)
			for i in [6,9,12,15]:
				r(6,i,20,1,A)
				for j in [5,24]:stud(j,i)
		101:
			p.fill(Color(K))
			border(0,S)
			text("04",3,8,L)
			r(16,7,4,4,L)
			r(17,8,2,2,K)
			text("C",22,8,L)
const LINEN_PRINT="e4dcb9"

# The last six unused cells of row nine. Both doors are 32x24 but
# a texel on the bottom door is twice as tall as the one above it.
func door_notes(t):
	border(0,M)
	border(1,LIGHT)
	if t<105:
		for j in [20,21]:r(2,j,22,1,M)
		# A clean door, a child's crayon drawing, or a pad with a coupon.
		if t==103:
			r(5,5,15,8,SHADE)
			r(4,4,15,8,P)
			r(5,10,13,1,"71944c")
			r(7,7,7,3,RED)
			r(9,8,2,2,"693224")
			r(6,7,9,1,"803724")
			r(8,6,5,1,"b55633")
			r(15,5,2,1,GOLD)
			r(16,8,1,2,"67573c")
			r(15,7,3,2,TEAL)
			r(10,3,3,2,B)
			r(10,3,2,1,SKY)
		if t==104:
			r(13,3,9,8,SHADE)
			r(12,2,9,8,"ffe19a")
			for i in 3:
				r(14,4+i*2,5-i,1,W)
			r(15,2,3,1,RED)
			r(4,6,6,2,TEAL)
			r(5,6,3,1,P)
		return
	# A tiny manufacturer badge remains on the unadorned freezer.
	r(3,3,6,2,S)
	r(3,3,5,1,"486371")
	if t==106:
		# Instant photo of the blue ridge at dusk, cream margin.
		r(11,6,12,14,SHADE)
		r(10,5,12,14,P)
		r(11,6,10,10,"e59563")
		r(17,8,2,2,"ffdf92")
		for i in 10:
			var h=3+maxi(0,4-absi(i-3))
			r(11+i,16-h,1,h,"516880")
			r(11+i,15-i/3,1,1+i/3,"263d4c")
		r(13,4,4,3,RED)
		r(13,4,3,1,"ff8251")
		r(5,13,2,3,TEAL)
	if t==107:
		# Month grid with the family appointment circled.
		r(5,9,15,13,SHADE)
		r(4,8,15,13,P)
		r(4,8,15,3,TEAL)
		for j in 3:
			for i in 6:r(6+2*i,12+3*j,1,2,M if i<5 else RED)
		r(9,14,3,3,RED)
		r(10,15,1,1,P)
		for x in [6,15]:r(x,7,2,2,GOLD)

# Top projections, 108–111 complete the existing 112-slot route.
# Four-texel padding keeps the small prints separate through mip 2.
func parlour(t):
	match t:
		108:
			for j in 8:
				for i in 8:
					r(i*4,j*3,4,3,"f2c682" if (i+j)%2==0 else "674032")
		109:
			p.fill(Color("242629"))
			border(1,K)
			r(1,2,30,1,"616669")
			r(0,5,32,1,"14171a")
			for x in [6,25]:
				r(x-4,7,8,12,M)
				r(x-3,8,6,10,"15181a")
				disc(x,13,3,"b2ad96")
				disc(x,13,1,K)
			r(11,8,10,10,P)
			r(11,8,10,2,RED)
			r(12,12,8,1,K)
			r(12,14,5,1,K)
			r(11,20,11,1,"434446")
		110:
			p.fill(Color("27345a"))
			r(0,0,32,4,"1a2432")
			r(5,2,22,1,P)
			for j in [3,6,9,13,24,29]:r(j,5+j%6,1,1,P)
			disc(20,10,5,"ffd07f")
			disc(18,9,4,"27345a")
			for x in 32:
				var ridge=11+int(mini(absi(x-6),absi(x-26))*.53)
				r(x,ridge,1,24-ridge,"576984")
				var hill=13+int(absi(x-17)*.44)
				r(x,hill,1,24-hill,"122735")
			r(1,18,30,5,"ba492b")
			r(5,19,22,1,P)
			r(8,21,16,1,P)
		111:
			p.fill(Color("e5cea4"))
			for j in 3:
				for i in 4:
					var x=i*8
					var y=j*8
					var patch=[RED,B,"688674"][(i+j*2)%3]
					for k in 7:
						r(x,y+k,7-k,1,patch)
					r(x+5,y+5,2,2,patch)
			border(0,"754736")

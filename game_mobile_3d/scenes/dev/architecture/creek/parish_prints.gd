extends "res://scenes/dev/architecture/creek/retail_prints.gd"
# Tiles 132–155. Leaded diamond panes, hand lettered stone, music and relief work.
const MOSS="798060"
func paint(loom,page):
	for i in 24:
		p=Image.create_empty(32,24,false,Image.FORMAT_RGBA8)
		loom.page=p
		loom.size=Vector2i(32,24)
		paint_one(loom,i if i<12 else 2+i%4,maxi(0,(i-8)/4))
		for y in (40 if i<12 else 32):
			for x in 40:page.set_pixel((i%12)*40+x,(928 if i<12 else 1056)+y,p.get_pixel(clampi(x-4,0,31),clampi(y-4,0,23)))

func paint_one(l,i,rel):
	if i<2:
		p.fill(Color("302d41"))
		for x in range(1,31):
			for y in range(1,23):
				var a=absi(x-15)
				var b=absi(y-11)
				if x in [15,16] or y in [7,16] or (a+b*3)%14<2:continue
				r(x,y,1,1,["508ba0","79c6cb","db815b","6e6dbc","d4dbb2","f7bf59"][(a/4+y/4+i*2)%6])
		for j in [1,29]:r(j,1,2,22,GOLD)
		for j in [1,22]:r(1,j,30,1,GOLD)
		disc(15,11,7,"302d41")
		disc(15,11,6,TEAL if i==1 else "9c393a")
		for j in range(-4,5):r(15-(4-abs(j)),11+j,9-2*abs(j),1,WHITE if i else GOLD)
		disc(15,11,2,"fb9454" if i else WHITE)
	elif i<6:
		var c=["90877d","c0b7a7","819297","ac9e86"][i-2]
		p.fill(Color(c))
		for j in 31:r(j*11%30,(j*9+i*j*j)%23,2,1,"918b80" if j%2 else "b4afa1")
		for y in [1,22]:r(1,y,30,1,"d7cbb2")
		l.letters(["HALL","REED","BELL","HALE"][i-2],4,4,"403b38")
		l.letters(str([1924,1911,1938,1956][i-2]+[0,11,23,37][rel]),4,13,"585149")
		for j in 8:r((j*j+i)%28,21+(j%2),4,2,MOSS)
	elif i==6:
		p.fill(Color("362322"))
		for j in 16:r(j*2,1,1,22,WHITE)
		for j in 15:
			if j%7 not in [2,6]:r(j*2+1,0,1,14,"130f19")
	elif i in [7,8,9]:
		p.fill(Color(["912e2c","e4ca93","314f5a"][i-7]))
		l.letters(["MEAL","LOST","HYMN"][i-7],4,3,IRON if i==8 else WHITE)
		if i==8:
			r(3,12,9,10,IRON)
			r(6,13,4,5,WHITE)
			r(4,19,7,3,SKY)
			for j in 3:r(15,13+j*3,13-j*2,1,IRON)
		else:
			r(2,12,28,1,GOLD)
			l.letters("6 PM" if i==7 else "104",5,15,WHITE)
	elif i==10:
		p.fill(Color("aa7457"))
		r(2,2,28,20,"d2c185")
		for j in 4:
			r(4+j*6,5+j%2,5,14,IRON)
			r(4+j*6,7+j%2,5,4,"f2d2a2")
			r(3+j*6,13,7,6,[TEAL,NAVY,RED,MOSS][j])
	else:
		p.fill(Color("e2cbb2"))
		l.letters("1996",4,2,RED)
		for j in 5:
			for k in 7:r(3+k*4,11+j*2,2,1,IRON if k else RED)

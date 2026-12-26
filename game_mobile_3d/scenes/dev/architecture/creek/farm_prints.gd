extends "res://scenes/dev/architecture/creek/retail_prints.gd"
# 156..167, small motifs on the shared padded sheet.
func paint(l,dst):
	for i in 12:
		p=Image.create_empty(32,24,false,Image.FORMAT_RGBA8)
		l.page=p
		l.size=Vector2i(32,24)
		p.fill(Color("ebd8a2"))
		match i:
			0:
				p.fill(Color("d29942"))
				for j in 92:r((j*17+j*j*3)%29,(j*5+j/4)%24,2+j%2,1,"f7c35e" if j%3 else "af712e")
				for x in [6,24]:
					r(x,0,2,24,"865431")
					r(x,0,1,24,"bf9861")
			1:
				r(0,2,32,2,RED)
				r(0,20,32,2,RED)
				l.letters("FEED",4,9,TEAL)
			2:
				p.fill(Color("496542"))
				r(0,4,32,10,GOLD)
				l.letters("H 72",4,6,"344333")
				for j in 6:r(4+j*4,16,2,5,IRON)
			3:
				p.fill(Color("272d31"))
				for j in 9:r(3+j*3,1,1,22,"929583")
				r(11,4,10,5,GOLD)
			4,5:
				p.fill(Color("2e503d"))
				for y in [1,22]:r(0,y,32,1,"b79555")
				l.letters("HOLLO" if i==4 else "WAY",2,4,WHITE)
				l.letters("FARM" if i==4 else "1926",3,14,GOLD)
			6:
				p.fill(Color("e9ce90"))
				r(1,1,30,13,"77afb1")
				r(3,6,12,9,RED)
				r(5,4,8,3,IRON)
				for j in 4:
					var x=6+6*j
					r(x,9+j%2,5,12,[NAVY,TEAL,RED,IRON][j])
					r(x,10+j%2,5,4,"f5ce9e")
			7:
				l.letters("ALDER",1,2,TEAL)
				for j in 4:r(3,12+j*3,26-j*3,1,IRON)
			8:
				p.fill(Color("492b24"))
				for j in 4:
					r(1+8*j,5,6,17,["b45431","688044","913734","b87228"][j])
					r(1+8*j,3,6,3,"c0bdaa")
					r(1+8*j,11,6,5,WHITE)
					r(2+8*j,7,1,4,GOLD)
			9:
				p.fill(Color("374342"))
				for j in 8:r(2+j*4,0,1,24,"718276")
				for j in 6:r(0,2+j*4,32,1,"718276")
			10:
				p.fill(Color("7b8d37"))
				for j in 40:r(j*11%30,j*7%20,2,4,["9aaf43","68782e","b6ae42"][j%3])
			11:
				p.fill(Color("774729"))
				for j in 4:
					r(3+j*7,4,2,14,IRON)
					r(2+j*7,12,4,9,RED if j%2 else GOLD)
					r(1+j*7,3,6,4,"b1b2a2")
		for y in 40:
			for x in 40:dst.set_pixel(i*40+x,1088+y,p.get_pixel(clampi(x-4,0,31),clampi(y-4,0,23)))

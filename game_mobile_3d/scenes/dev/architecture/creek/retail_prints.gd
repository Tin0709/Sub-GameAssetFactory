extends RefCounted
# Dedicated suffix of the common atlas. A plate represents a coherent run of stock.
const GOLD="ffca5e"
const WHITE="fff1cf"
const TEAL="1d7068"
const RED="b13e31"
const NAVY="222141"
const LILAC="b993db"
const IRON="31363c"
const SKY="65b4c0"
const MIX=["b04030","4e8991","f2bc56","758652","6c517d","e39248","e7dbb5","30496d"]
var p:Image
func r(x,y,w,h,c):
	p.fill_rect(Rect2i(x,y,w,h),Color(c))

func disc(x,y,radius,c):
	for j in range(-radius,radius+1):
		var u=floori(sqrt(radius*radius-j*j))
		r(x-u,y+j,2*u+1,1,c)

func paint(loom,page):
	for t in range(84,128):
		p=Image.create_empty(32,24,false,Image.FORMAT_RGBA8)
		loom.page=p
		loom.size=Vector2i(32,24)
		draw(loom,t)
		for y in 40:
			for x in 40:page.set_pixel(t%12*40+x,640+(t-84)/12*40+y,p.get_pixel(clampi(x-4,0,31),clampi(y-4,0,23)))

func draw(l,t):
	if t>=100 and t<=107:
		movie(l,t-100)
		return
	if t<=86:
		p.fill(Color([RED,TEAL,NAVY][t-84]))
		if t==84:
			disc(15,11,10,GOLD)
			r(14,7,4,13,IRON)
			r(8,6,15,5,IRON)
			r(20,9,4,3,GOLD)
			r(15,13,1,6,RED)
		elif t==85:
			r(12,2,8,20,WHITE)
			r(6,8,20,8,WHITE)
			l.letters("RX",10,8,TEAL)
		else:
			disc(14,11,10,GOLD)
			disc(18,8,8,NAVY)
			for q in [Vector2i(4,4),Vector2i(26,17),Vector2i(21,8)]:
				r(q.x-2,q.y,5,1,WHITE)
				r(q.x,q.y-2,1,5,WHITE)
			r(28,3,1,1,LILAC)
		return
	if t<=89:
		p.fill(Color("a87946"))
		for x in range(1,32,3):
			for y in range(1,24,3):r(x,y,1,1,"65412e")
		for j in 4:
			var x=4+8*j
			if t==89 and j!=1:continue
			r(x-1,4,3,1,IRON)
			r(x-1,6,2,15,RED if j%2==0 else "efd097")
			if t==87:
				r(x-3,5,6,4,IRON)
				r(x-3,5,6,1,"afb8ae")
				r(x+1,8,2,3+j,GOLD if j==1 else IRON)
			else:
				r(x-1,6,2,12,"c5cbc2")
				for y in [5,17]:
					r(x-2,y,5,4,"c5cbc2")
					r(x-1,y,3,2 if y==5 else 3,"986437")
		return
	if t in [90,91,92,93,94,95,96,97,98,99,114,117]:
		var qty=4 if t in [90,92,96,117] else 8
		var w=32/qty
		p.fill(Color("403534" if t<94 else "425960"))
		for j in qty:
			var x=j*w
			var c=MIX[(j*3+t)%8] if t<94 or t>=114 else [SKY,TEAL,"7faa6d","cc6461","618cba"][(j/2+t)%5]
			if t==92:
				for radius in [3,2,1]:disc(x+3,11,radius,[IRON,GOLD,"b58344","e7cf95"][radius])
				continue
			r(x,1,w-1,22,WHITE if t in [94,95,96,97] else c)
			r(x,3,w-1,4,c if t>=94 and t<100 else WHITE)
			r(x,10,w-1,6,c if t>=94 and t<100 else "e4c987")
			r(x,18,w-1,2,IRON)
			if t==96:
				r(x+2,12,4,2,WHITE)
				r(x+3,10,2,6,WHITE)
			if t==90:
				for y in [1,20]:r(x,y,w-1,3,"a49f93")
			if t in [95,99]:
				r(x,0,3,4,"45656a")
				r(x+1,1,2,3,WHITE)
			if t==117:
				r(x+1,5,5,11,NAVY)
				disc(x+3,9,2,c)
		return
	if t<=113:
		p.fill(Color("231e27"))
		for j in 11:
			var c=MIX[(t*3+j*5+j/3)%8]
			r(j*3,1,2,22,c)
			r(j*3,2,2,2,WHITE)
			r(j*3,6,1,5+j%5,NAVY)
			r(j*3,19,2,2,GOLD if j%2 else WHITE)
		return
	match t:
		115:
			p.fill(Color(NAVY))
			r(3,3,26,9,LILAC)
			r(4,5,24,6,"131320")
			l.letters("TAPES",1,14,GOLD)
		116:
			p.fill(Color("4d5454"))
			r(2,2,28,7,"1d302c")
			for j in 6:r(10+j*3,4,2,3,"90cda0")
			for j in 3:
				for i in 7:r(2+i*4,11+j*4,3,3,WHITE if i<6 else RED)
		118,119,120:
			p.fill(Color([RED,TEAL,NAVY][t-118]))
			l.letters(["49","AID","NEW"][t-118],7,4,WHITE)
			r(2,14,28,2,GOLD)
			for x in range(4,29,4):r(x,18,2,2,WHITE)
		_:
			p.fill(Color("252634"))
			r(3,3,26,18,"575264")
			r(4,4,24,16,NAVY)
			for x in [9,22]:disc(x,12,4,"9994a0")
			r(12,6,8,12,WHITE)
			r(13,8,6,3,RED)

func movie(l,i):
	var c=[RED,"cf6331","347594","c99155","217869","d68f65","9075b0","677491"][i]
	p.fill(Color(c))
	disc(20,8,6,GOLD if i%2 else WHITE)
	for x in 32:
		var y=11+roundi(2*sin(.39*x+i))
		r(x,y,1,24-y,NAVY)
	if i in [0,4,5]:
		for x in [3,7,25,28]:
			r(x,6,1,9,IRON)
			for j in 4:r(x-j,3+2*j,2*j+1,2,IRON)
		r(12,10,7,5,IRON)
		r(14,11,2,2,GOLD)
	elif i in [1,7]:
		for j in 6:r(15-j,10+j,2*j+2,1,"b1978e")
		r(13,11,8,3,IRON)
		for x in [14,19]:r(x,12,1,1,RED)
	elif i==3:
		r(9,6,7,8,NAVY)
		r(6,4,13,2,NAVY)
		r(10,2,6,3,NAVY)
	else:
		for j in 11:r(2+(j*5)%28,1+(7*j)%10,1,1,WHITE)
		r(6,8,17,2,NAVY)
		r(11,6,7,2,NAVY)
	r(0,15,32,9,NAVY)
	var title=["DUSK","ZERO","ORION","WEST","CAMP","LAKE","RADIO","STEEL"][i]
	l.letters(title,16-title.length()*3,16,GOLD if i%2 else WHITE)

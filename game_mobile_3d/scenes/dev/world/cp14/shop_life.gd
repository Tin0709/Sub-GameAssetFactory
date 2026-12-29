extends RefCounted
## Mill Road's north walk. Survey metres, y at the finished paving.
## Batch with the district kit. Keep the curb half of the walk clear.
const Walk=preload("../mill_sidewalk.gd")
const STEEL="3d5251"
const CREAM="f2e2bd"
const RED="b83e35"
var p

func build(plan,_buildings):
	p=plan
	var saved=p.frame
	# Bell's waiting seat is west of the door, clear of the barber pole.
	at(435.12,443.78,.072)
	Walk.bench(p)
	at(432.41,444.,.034)
	flower_box(1.43,"ba613f","f7bf54")
	# Leave the VHS return slot accessible. A painted cassette display
	# faces the walk under the Moonlight canopy.
	at(450.67,443.65,.057)
	rentals()
	at(461.71,443.77,.057)
	hardware()
	at(472.58,443.64,.057)
	Walk.bench(p)
	at(476.24,443.83,.034)
	flower_box(1.49,"507c71","ec978e")
	at(480.28,443.74,.068)
	Walk.bench(p)
	at(488.13,443.84,.068,-7.)
	laundry()
	patio()
	p.frame=saved

func at(x,z,y,angle=0.):
	p.frame=Transform3D(Basis(Vector3.UP,deg_to_rad(angle)),Vector3(x-600.,y,z-450.))

func foot(w,d,h):
	p.wall(0,h*.5,0,w,h,d)
	p.shade(0,0,w*.93,d*.9,.23,.67)

func flower_box(width,paint,petal):
	foot(width,.61,.68)
	p.box(0,.21,0,width,.42,.57,paint)
	p.box(0,.426,0,width+.065,.108,.634,"e0c6a2")
	p.box(0,.483,0,width-.098,.021,.493,"573c2f")
	var count=roundi(width/.32)
	for j in count:
		var x=width*((j+.5)/count-.5)
		var z=.096*cos(2.6*j)
		var h=.22+.064*sin(j*2.14)
		p.box(x,.49+h*.5,z,.28,h,.403,["537234","758e39","688445"][j%3],j*.45)
		p.box(x,.524+h*.22,-z,.316,h*.64,.33,"40643b",j*.86)
		p.box(x,.506+h,z,.145,.102,.126,petal,.67)
		p.box(x+.091,.477+h,z-.11,.11,.083,.13,CREAM)

func rentals():
	foot(1.35,.54,1.35)
	p.box(0,.696,0,1.31,1.31,.343,"493655")
	for side in [-1,1]:
		p.box(side*.661,.717,0,.065,1.413,.51,"876079")
	p.box(0,1.39,0,1.397,.13,.5,"d7a45e")
	for row in 3:
		var y=.127+row*.408
		p.box(0,y,.145,1.28,.05,.242,"d3a97d")
		for col in 5:
			var x=(col-2)*.246
			var ink=["393752","b75154","28767c","cd894c","395575"][(col+row*2)%5]
			p.box(x,y+.194,.211,.214,.334,.072,ink)
			p.box(x,y+.302,.251,.168,.043,.015,CREAM)
			p.box(x,y+.164,.253,.102,.137,.017,"e8a061" if col%2 else "71969b")

func hardware():
	# Exterior paint display with a stack of terracotta pots.
	foot(2.17,.648,1.05)
	for x in [-1.,1.]:
		for z in [-.23,.23]:p.box(x,.47,z,.093,.94,.093,"856342")
	for row in 2:
		var y=.172+row*.446
		p.box(0,y,0,2.176,.093,.64,"bc8c51")
		for col in 5:
			var x=(col-2)*.392
			var hue=["33635b","ae4733","e5be53","507c97","466349"][(row*3+col)%5]
			p.box(x,y+.213,.065,.34,.332,.334,"dfd1ab")
			p.box(x,y+.226,.065,.351,.154,.345,hue)
			p.box(x,y+.392,.065,.364,.041,.362,"aeb0a4")
			p.box(x,y+.419,.065,.27,.017,.27,hue)
	at(456.4,443.65,.057)
	foot(1.47,.535,.67)
	for j in 3:
		var x=(j-1)*.488
		p.box(x,.167,0,.376,.334,.366,"ac5639")
		for i in (3-j):p.box(x,.34+i*.125,0,.442,.115,.437,"cb7040")
		p.box(x,.404+(2-j)*.125,0,.341,.023,.343,"713e2e")

func laundry():
	foot(.98,.625,.84)
	for x in [-.36,.36]:
		for z in [-.214,.214]:
			p.box(x,.096,z,.154,.192,.072,"3c4342")
			p.box(x,.32,z,.043,.42,.045,"9da7a8")
	p.box(0,.452,0,.964,.081,.588,"517e8c")
	for y in [.596,.784]:p.box(0,y,0,1.,.049,.618,"84b9bf")
	for j in 7:
		for s in [-1,1]:p.box((j-3)*.154,.624,s*.292,.031,.362,.034,"679ba8")
	for i in 3:p.box(.053*i-.068,.59+.168*i,0,.761,.168,.532,[CREAM,"c0826c","e1dcbc"][i],i*.13)
	p.box(-.488,.82,0,.049,.699,.052,"a4adac")
	p.box(-.488,1.183,0,.068,.076,.593,STEEL)

func patio():
	# Reuse the old wheel stops as the feet of two flower troughs.
	# A broad middle aisle joins the existing sidewalk to the rear.
	for x in [495.,499.]:
		at(x,442.46,.17)
		flower_box(1.65,"98503e","e69c48")
	for x in [494.2,499.71]:
		at(x,439.92,.014)
		table(RED if x<497 else "367b76")
	at(497.07,435.67,.014,90.)
	table("")
	# Slatted windbreak and boxwood buffer towards the delivery lane.
	for i in 5:
		at(493.+2.*i,433.52,.014)
		p.box(0,.627,0,.142,1.253,.146,STEEL)
		p.box(0,1.278,0,.188,.091,.194,"d6b67f")
		if i==4:continue
		for j in 5:p.box(1.,.224+j*.186,0,1.87,.149,.073,"946541" if j%2 else "ab7951")
	at(497.,433.52,.014)
	foot(8.14,.166,1.16)
	for x in [493.55,500.45]:
		at(x,434.08,.014)
		flower_box(2.33,"714434","f6c964")
	at(502.09,440.67,.014,90.)
	flower_box(2.22,"824432","f6c964")

func table(canvas):
	foot(1.78,1.794,.82)
	for x in [-.595,.595]:
		p.box(x,.252,0,.141,.152,1.697,STEEL)
		p.box(x,.387,0,.151,.749,.163,STEEL)
		for side in [-1,1]:p.box(x,.325,side*.739,.146,.208,.119,STEEL)
	for j in 5:p.box(0,.779,.183*(j-2),1.832,.092,.174,"d49e5e" if j%2 else "c69052")
	for side in [-1,1]:
		for z in [.661,.829]:p.box(0,.459,z*side,1.837,.093,.161,"a15137")
	# Mustard, ketchup and a tin napkin dispenser.
	p.box(.485,.929,0,.206,.21,.147,"a4b2af")
	p.box(.485,1.039,0,.135,.051,.066,CREAM)
	for i in 2:
		p.box(.23+.117*i,.934,.055,.087,.218,.083,[RED,"e7b947"][i])
		p.box(.23+.117*i,1.074,.055,.042,.073,.044,CREAM)
	if canvas=="":return
	p.box(0,1.419,0,.082,2.829,.082,STEEL)
	var previous=p.crown
	p.crown=true
	# Alternating panels in stepped concentric bands. The district canopy
	# path clears the cloth when Jade passes behind the table.
	for k in 4:
		var radius=1.42-k*.344
		var y=2.174+.156*k
		var width=radius*2./7.
		for j in 7:
			var depth=radius*2.-maxi(0,absi(j-3)-1)*.364
			p.box((j-3)*width,y,0,width,.163,depth,canvas if j%2==0 else CREAM)
	p.box(0,2.753,0,.32,.094,.32,canvas)
	p.crown=previous

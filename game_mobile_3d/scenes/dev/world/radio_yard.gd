extends RefCounted
## County relay on the saddle. The open south service lane doubles as a turnaround.
const PIPE="727b72"
const DARK="4b5352"

static func build(p):
	var old=p.frame
	preload("radio_steel.gd").build(p,-823.,456.)
	p.place(-816.,460.,0)
	p.frame.origin.y=p.terrain.ground(-816.,460.)
	var bench=p.frame
	# Crushed stone in the fenced bay, concrete at the generator and feed line.
	p.patch(-7.,-4.,12.1,12.1,"998657",.016)
	p.patch(-.47,-4.,.96,1.64,"aba190",.021)
	p.patch(-6.,5.49,10.,6.98,"937a54",.013)
	p.patch(2.,5.72,5.98,3.38,"998657",.017)
	# Vehicle sweep widens towards the west, with stray chips on the grass.
	for j in 15:
		var x=-10.625+j*.75
		var edge=[.32,.83,1.25,1.42,1.43,1.77,1.41,1.13,1.24,.92,.72,.41,.57,.26,.32][j]
		p.patch(x,8.978+edge*.5,.75,edge,"937a54",.012)
		if j%3!=0:p.box(x+.11,.013,9.24+edge,.17,.037,.14,"92806a",.32*j)
	for j in 8:
		var d=.29+j*.186
		p.patch(-.74+.51*j,4.03-d*.5,.51,d,"998657",.015)
	for a in [[-7.,-10.,0.,12],[-13.,-4.,90.,12],[-1.,-6.5,90.,7],[-1.,-.5,90.,5],[-11.,2.,0.,4],[-3.,2.,0.,4]]:
		p.frame=bench*Transform3D(Basis(Vector3.UP,deg_to_rad(a[2])),Vector3(a[0],0,a[1]))
		run(p,a[3])
	p.frame=bench
	# Cable ladder overhead with a clear path beneath.
	for x in [-4.82,-2.25]:
		p.box(x,1.49,-4.,.137,3.,.137,DARK)
		p.box(x,2.962,-4.,.153,.095,1.036,PIPE)
		p.wall(x,1.46,-4.,.174,2.98,.174)
	for i in 4:p.box(-2.01,3.056,-4.33+i*.22,7.98,.094,.103,"36343a")
	for i in 11:p.box(-5.94+i*.755,3.122,-4.,.086,.053,.91,PIPE)
	for x in [-9.,-5.]:
		p.box(x,.37,2.,.18,.74,.18,"d5a345")
		p.box(x,1.626,2.,.163,.116,.166,"b44829")
	p.box(-3.,1.16,2.105,1.32,.628,.065,"993e2a")
	p.box(-3.,1.162,2.142,1.219,.532,.026,"e6d2a3")
	# Stepped lightning slash against the ivory enamel.
	for j in 4:
		p.box(-3.015-.054*j,1.349-.054*j,2.163,.147,.054,.019,"863120")
		p.box(-2.862-.054*j,1.133-.054*j,2.163,.165,.054,.019,"863120")
	p.box(-3.,1.159,2.178,.41,.053,.017,"863120")
	for s in [-1,1]:
		p.box(-3.+s*.51,1.16,2.168,.046,.046,.028,DARK)
	# Pickup faces the clear turning area. Tool chest and folded ladder in bed.
	p.frame=bench.translated_local(Vector3(-5.33,.014,5.63))
	preload("mill_pickup.gd").pickup(p,"ca8d39")
	p.box(0,1.149,-.722,1.726,.422,.614,PIPE)
	p.box(0,1.381,-.722,1.792,.065,.66,"bbb9a9")
	for s in [-1,1]:
		p.box(.686*s,1.528,-1.484,.084,.924,.087,DARK)
		p.box(.686*s,1.528,-.721,.089,.924,.084,DARK)
	for z in [-1.484,-.721]:p.box(0,1.975,z,1.537,.09,.084,DARK)
	for x in [-.32,.32]:p.box(x,2.078,-.758,.081,.12,3.953,"c8b68a")
	for i in 12:p.box(0,2.078,-2.543+.318*i,.574,.062,.077,"a6aca6")
	p.frame=old

static func run(p,length):
	p.wall(0,.888,0,length,1.831,.11)
	for i in range(ceili(length/3.)+1):
		var x=length*(float(i)/ceili(length/3.)-.5)
		p.box(x,.973,0,.117,2.012,.119,PIPE)
		p.box(x,2.,0,.141,.061,.14,DARK)
	for y in [.173,1.84]:p.box(0,y,0,length,.076,.08,PIPE)
	for i in int(length*4):p.box(i*.25+.125-length*.5,1.,0,.025,1.63,.027,DARK)
	for j in 6:p.box(0,.348+j*.253,.027,length,.022,.023,PIPE)

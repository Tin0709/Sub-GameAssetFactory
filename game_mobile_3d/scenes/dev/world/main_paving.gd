extends RefCounted
## Main Street, south block. World metres, road centre z=24. Keep the shop
## stoops and the two existing traffic lanes. All parts use street_kit batches
## and the surveyed y=0 walking plane. No per-slab nodes or collision seams.
const CONCRETE=["c1b69f","c6bca8","bfb6a5","c9beaa","c3b8a4"]
const CURB="d7cbb1"
const PAINT="e5dcbf"
const GOLD="e4b357"
var p
var mortar=-.023
var wearing=.003

func build(plan):
	p=plan
	var saved=p.frame
	p.frame=Transform3D.IDENTITY
	storefront()
	customer_lot()
	receiving()
	opposite_walk()
	alder_stop()
	p.frame=saved

func slab(left,right,near_z,far_z,tint,top):
	p.patch((left+right)*.5,(near_z+far_z)*.5,right-left,far_z-near_z,tint,top)

func walk(left,right,near_z,far_z,along_z:=false):
	# The dark bedding appears only in the recessed expansion joints.
	slab(left,right,near_z,far_z,"817a6d",mortar)
	var length=far_z-near_z if along_z else right-left
	var count=ceili(length/2.12)
	var step=length/count
	for i in count:
		var a=i*step+.016
		var b=(i+1)*step-.016
		var tone=CONCRETE[i%CONCRETE.size()]
		if along_z:slab(left,right,near_z+a,near_z+b,tone,wearing)
		else:slab(left+a,left+b,near_z,far_z,tone,wearing)

func channel(left,right,side):
	# Narrow cast gutter beside the original asphalt, separate pale curb.
	var road=24.+4.25*side
	var edge=road+.38*side
	var back=road+.57*side
	slab(left,right,minf(road,edge),maxf(road,edge),"958e80",-.024)
	slab(left,right,minf(edge,back),maxf(edge,back),CURB,.035)

func cut(left,right,side):
	# Shear only the top grade. The vertical end faces meet the sidewalk
	# and the asphalt at their actual elevations, with no paint on the ramp.
	var run=.57
	var rise=.025*side
	var axes=Basis(Vector3.RIGHT*(right-left),Vector3.UP*.12,Vector3(0.,rise,run))
	var center=Vector3((left+right)*.5,-.0695,24.+side*(4.25+run*.5))
	p.batch(Transform3D(axes,center),Color("beb198"))

func inlet(x,side):
	var z=24.+side*4.44
	p.box(x,-.017,z,.96,.019,.359,"444543")
	for j in 7:p.box(x+(j-3)*.126,.001,z,.053,.018,.31,"71726b")
	p.box(x,.016,z+side*.205,.73,.029,.084,"494744")

func storefront():
	# Merchant paving starts at z=28.82. The two existing power poles sit
	# at -58 and -29.6, so land the diner crossing west of the first post.
	walk(-71.32,-59.,28.82,30.66)
	channel(-71.32,-60.20,1)
	cut(-60.20,-58.20,1)
	channel(-58.20,-28.8,1)
	for x in [-63.3,-51.38,-32.42]:inlet(x,1)
	for x in [-60.12,-58.28]:
		# Split both white lines around the double amber centre marking.
		for z in [21.90,26.10]:p.box(x,-.006,z,.167,.016,3.53,PAINT)
	# Flush returns across the 3.6 m delivery lane into Bluebird's walk.
	# Its existing pavement reaches the -23 zebra on this bank.
	slab(-29.,-28.8,28.82,31.83,"cbbfa9",.003)
	slab(-25.2,-24.79,28.25,30.825,"c8bba2",.003)
	for z in [28.99,30.62]:p.box(-27.,-.014,z,3.45,.019,.143,PAINT)

func bed(left,right,near_z,far_z):
	# Recess the sod between edging stones. Keep the insert flat for
	# planting and outside the swept path of the adjacent drive.
	slab(left+.18,right-.18,near_z+.18,far_z-.18,"87954b",.024)
	for x in [left+.09,right-.09]:p.patch(x,(near_z+far_z)*.5,.18,far_z-near_z,CURB,.088)
	for z in [near_z+.09,far_z-.09]:p.patch((left+right)*.5,z,right-left-.36,.18,CURB,.088)

func customer_lot():
	# Five nose-in spaces. Move the last stripe out of the rear lane, leave
	# six metres behind bumpers to turn into the side road at x=-72.
	slab(-72.,-66.,33.12,48.15,"807e78",-.032)
	slab(-66.,-60.84,30.66,47.37,"8a8880",-.032)
	bed(-71.32,-66.,30.66,33.12)
	# This corner wraps around Moonlight's outside wall at x=-59.16.
	slab(-60.84,-59.,30.66,31.83,"c7bba2",.003)
	walk(-60.84,-59.16,31.83,46.18,true)
	for i in 6:
		var z=33.12+2.85*i
		p.box(-63.42,-.016,z,5.16,.018,.11,GOLD)
		if i==5:continue
		# Low aggregate wheel blocks, behind the pedestrian clear width.
		p.box(-61.51,.044,z+1.425,.266,.152,1.74,"c7bda5")
		for s in [-1,1]:p.box(-61.51,.128,z+1.425+s*.57,.258,.016,.23,GOLD)
	# Hatched unloading aisle between the first bay and the corner landing.
	p.box(-63.42,-.016,31.2,5.16,.018,.11,GOLD)
	for j in 6:p.box(-65.45+j*.81,-.016,32.16,.1,.018,1.784,GOLD,-.48)

func receiving():
	# Merchants own the 1.317 m loading steps ending at z=47.4685.
	# Connect each offset staff door (+2.9 in world X) to the lane edge,
	# leaving the downpipes and the three refuse bins on the original pads.
	slab(-66.,-60.84,47.37,48.15,"88847a",-.032)
	slab(-60.84,-59.,46.18,48.15,"a99f8c",-.017)
	slab(-59.,-29.,47.4685,48.15,"88847a",-.032)
	for x in [-51.1,-41.1,-31.1]:
		p.patch(x,47.80925,2.72,.6815,"bdb19a",-.014)
		for side in [-1,1]:p.box(x+side*1.27,.001,47.81,.12,.017,.53,GOLD)

func drive_ramp(left,right):
	# The lot is 43 mm below Mill. Rise behind the parked bumpers, before
	# the old gutter at z=17.8, then stay flush with the road to z=19.75.
	var axes=Basis(Vector3.RIGHT*(right-left),Vector3.UP*.12,Vector3(0.,.043,.30))
	var center=Vector3((left+right)*.5,-.1035,17.65)
	p.batch(Transform3D(axes,center),Color("908778"))

func service_drive(left,joint,right):
	drive_ramp(left,right)
	# At Pike the sidewalk itself crosses the apron. A single line
	# of concrete pours leaves the old gutter free of street paint.
	for limits in [[left,joint],[joint,right]]:
		var n=ceili((limits[1]-limits[0])/2.35)
		var step=(limits[1]-limits[0])/n
		for i in n:
			var a=limits[0]+i*step
			slab(a,a+.032,17.80,19.18,"897f70",-.022)
			slab(a+.032,a+step,17.80,19.18,CONCRETE[(i+floori(a))%5],-.022)
	slab(left,right,19.18,19.75,"989184",-.022)

func june_drive(left,joint,right,x0,x1):
	drive_ramp(left,right)
	# Two pours, with a tar joint aligned to the original stall divider.
	# The lighter edges carry the walking route across each driveway.
	slab(left,right,17.80,17.93,"d2c7ae",-.022)
	slab(left,joint-.022,17.93,19.05,"afa899",-.022)
	slab(joint-.022,joint+.022,17.93,19.05,"766f63",-.022)
	slab(joint+.022,right,17.93,19.05,"b7ae9b",-.022)
	slab(left,right,19.05,19.18,"d2c7ae",-.022)
	slab(left,right,19.18,19.75,"918b80",-.022)
	# Broken tyre polish stops short of the bands, at the cars' axle gauge.
	for x in [x0,x1]:
		for side in [-1,1]:
			var turn=side if x==x0 else -side
			p.box(x+side*.775,-.018,18.52+turn*.091,.238,.014,.65+turn*.15,"9c9689" if x==x0 else "a69d8c")

func opposite_walk():
	# The public walk beside Station 1 faces Bell. Keep the engine apron
	# west of it open and carry the crossing over the staff drive only.
	walk(-79.672,-73.881,17.80,19.18)
	channel(-79.672,-73.881,-1)
	for z in [17.865,19.115]:p.box(-70.613,-.008,z,6.34,.016,.13,PAINT)
	walk(-67.345,-65.625,17.80,19.18)
	channel(-67.345,-65.625,-1)
	# The central 1.86 m walk meets June's front door at x=-58.5.
	# Protect its offset zebra landing, and keep the east wheel track
	# west of the County 6 stop sign base at x=-51.623.
	june_drive(-65.625,-62.775,-60.20,-64.20,-61.35)
	walk(-60.20,-59.43,17.80,19.18)
	cut(-60.20,-59.43,-1)
	walk(-57.57,-57.075,17.80,19.18)
	channel(-57.57,-57.075,-1)
	june_drive(-57.075,-54.225,-51.78,-55.64,-52.96)
	walk(-51.78,-50.352,17.80,19.18)
	channel(-51.78,-50.352,-1)
	inlet(-51.01,-1)
	for j in 8:p.box(-48.80+j*.84,-.006,18.91,.319,.016,1.33,PAINT)
	# Preserve the two-way driveway to Alder at x=-37.3 and its sight line.
	walk(-42.5,-39.525,17.80,19.18)
	channel(-42.5,-39.525,-1)
	for z in [17.96,19.09]:p.box(-37.3,-.014,z,4.21,.019,.14,PAINT)
	walk(-35.075,-23.23,17.80,19.18)
	walk(-23.23,-20.77,17.80,19.18)
	walk(-20.77,.70,17.80,19.18)
	channel(-35.075,-24.20,-1)
	cut(-24.20,-21.80,-1)
	channel(-21.80,.70,-1)
	inlet(-29.75,-1)
	bed(-34.98,-24.20,16.16,17.80)

func alder_stop():
	# Short walk from the marked shop aisle to the zebra, flaring into a
	# waiting area beside the community phone. The east return doubles as
	# the way home from the till on the other side of the row.
	walk(-23.23,-20.77,14.24,17.80,true)
	walk(-20.77,-2.12,14.24,16.16)
	walk(-2.12,-.29,11.05,17.8,true)
	walk(-11.04,-6.53,16.16,17.80)
	slab(-16.1,-11.1,13.,14.24,"ad9e89",-.05)
	slab(-11.1,-7.74,13.,14.24,"c2b499",.003)
	slab(-23.32,-20.68,11.05,14.24,"817d76",-.04)
	for i in 5:p.box(-22,-.007,11.77+i*.5,2.32,.012,.235,"e9e2cc")
	for z in [17.96,19.09]:p.box(3.5,-.014,z,5.36,.019,.142,PAINT)
	walk(6.3,10.6,17.80,19.18)
	channel(6.3,10.6,-1)
	bed(-6.53,-2.12,16.16,17.8)
	bed(-28.93,-25.48,11.8,13.67)
	bed(-7.31,-2.76,11.97,13.63)
	p.frame=Transform3D(Basis.IDENTITY,Vector3(-9.37,.003,13.834))
	preload("mill_sidewalk.gd").bench(p)
	p.frame=Transform3D.IDENTITY
	# Small county bus marker, readable from the opposite side of Mill.
	var x=-7.21
	p.wall(x,1.16,17.4,.103,2.32,.103)
	p.shade(x,17.4,.16,.16,.29,.82)
	p.box(x,1.16,17.4,.093,2.32,.093,"636859")
	p.box(x,2.07,17.5,.59,.745,.11,"ede0c2")
	p.box(x,2.071,17.56,.523,.658,.025,"265457")
	p.box(x,2.12,17.587,.375,.347,.033,PAINT)
	p.box(x,2.141,17.61,.306,.159,.021,"24454a")
	for side in [-1.,1.]:
		p.box(x+side*.114,1.917,17.59,.07,.092,.026,PAINT)
		p.box(x+side*.114,2.015,17.61,.061,.043,.014,"b5603a")

extends RefCounted
## Disused truck weighbridge on the bypass, one lane clear on either end.
static func build(p):
	var original=p.frame
	p.frame=Transform3D(Basis.IDENTITY,Vector3(681.5,2.,-184.5))
	p.box(0,.013,0,3.98,.116,13.92,"746f65")
	p.box(0,.071,0,3.53,.047,13.28,"3c3935")
	for i in 6:
		var z=(i-2.5)*2.19
		p.box(0,.089,z,3.38,.061,2.161,["797974","797468","706e64"][i%3])
		for side in [-1,1]:
			p.box(1.013*side,.121,z,.61,.012,2.155,"5c5953")
			p.box(1.552*side,.127,z,.119,.023,2.146,"965a39")
	p.wall(0,.051,0,3.42,.136,13.2)
	for side in [-1,1]:
		p.box(0,.009,side*7.,3.81,.103,.69,"968975")
		p.box(0,.073,side*6.696,3.46,.012,.126,"cab064")
		for edge in [-1,1]:
			p.box(1.864*edge,.139,side*2.72,.227,.198,5.32,"928677")
			for i in 3:
				var z=(.39+2.35*i)*side
				p.box(1.86*edge,.538,z,.141,.648,.141,"764331")
				p.box(1.86*edge,.737,z,.151,.139,.151,"d3a456")
				p.box(1.86*edge,.903,z,.167,.058,.176,"54473b")
			p.box(1.86*edge,.837,side*2.75,.123,.104,5.03,"9c5333")
		p.wall(1.851*side,.434,0,.227,.91,10.55)
		wheel_marks(p,side)
	# Driver-facing mechanical readout and broken ticket box.
	p.frame=p.frame*Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(2.36,0,1.33))
	p.box(0,.094,0,.858,.226,.736,"908b7d")
	p.box(0,.788,0,.369,1.193,.362,"416361")
	p.box(0,1.606,0,.882,.602,.402,"37534f")
	p.box(0,1.638,.21,.774,.384,.036,"222e2a")
	p.box(0,1.684,.234,.699,.179,.017,"d4bf94")
	for i in 15:p.box(-.316+i*.045,1.741,.247,.014,.056 if i%2==1 else .093,.014,"3f372f")
	p.box(-.126,1.652,.252,.024,.124,.025,"913c23")
	p.box(0,1.938,.054,.991,.077,.618,"854c37")
	p.box(.067,1.193,.185,.32,.196,.183,"8d8065")
	p.box(.067,1.211,.282,.26,.047,.022,"302e29")
	p.wall(0,.946,0,.643,1.94,.521)
	p.frame=original

# Quarter turns on opposite ends. Each wheel follows its own arc.
# Break up the edges before the central traffic lane swallows the tracks.
static func wheel_marks(p,side):
	for wheel in [-1,1]:
		var radius=5.1-wheel*1.013
		for i in 12:
			var t=(i+.5)*PI/24.
			var cx=5.1-radius*cos(t)
			var cz=side*(7.34+radius*sin(t))
			var tint=["766b5e","7f7261","807566","8b806d"][(i+wheel+1)%4]
			p.box(cx,-.019,cz,.49+.065*cos(i*7.),.061 if i%2 else .071,radius*.124,tint,side*t)
		for j in (4 if side<0 else 6):
			if (j+side+wheel)%5==2:continue
			p.box(5.75+j*1.13,-.017,side*(7.34+radius)+.07*cos(j),1.08,.054,.45,"968872" if j>3 else "857763")

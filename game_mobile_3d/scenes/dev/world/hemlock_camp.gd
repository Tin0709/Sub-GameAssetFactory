extends RefCounted
const HEARTH=Vector3(841.5,9.5,510.5)
const TABLE=Vector3(851.5,9.5,502.5)
const FIR="35574a"
const CUT="c49860"
const STEEL="4e5751"

static func build(p):
	var old=p.frame
	# Pebble washes on the sunny edge. Use the actual cell height for
	# every small block to keep them seated on half-step terraces.
	for mark in [[843,441],[846,439],[847,446],[844,451],[830,477],[829,489],[836,503],[844,506],[837,512],[843,515],[846,511],[849,504],[853,501]]:
		var x=mark[0]+.5
		var z=mark[1]+.5
		var y=p.terrain.ground(x,z)
		p.frame=Transform3D(Basis.IDENTITY,Vector3(x,y,z))
		p.box(0,-.023,0,.326,.106,.213,"ad976e",.16)
		p.box(.253,-.016,-.195,.121,.088,.137,"857551",.31)
		p.box(-.26,-.016,.164,.169,.082,.122,"95805b",-.54)
	if "old_hemlock_route" not in OS.get_cmdline_user_args():preload("hemlock_way.gd").install(p)
	preload("camp_portal.gd").new().install(p)
	p.frame=Transform3D(Basis.IDENTITY,HEARTH)
	preload("hemlock_circle.gd").build(p)
	p.frame=Transform3D(Basis(Vector3.UP,.4),TABLE)
	picnic(p)
	# On duty at the field kitchen. An insulated drinks urn and a tray of mugs.
	p.box(-.768,.817,0,.378,.085,.361,"ded1af")
	p.box(-.768,1.054,0,.362,.419,.341,"bd512a")
	p.box(-.768,1.291,0,.394,.072,.373,"e4d3ae")
	p.box(-.768,1.341,0,.152,.046,.052,STEEL)
	p.box(-.768,.923,-.208,.068,.072,.117,"e8dec9")
	p.box(-.768,.974,-.236,.084,.039,.056,"553c2f")
	for s in [-1,1]:p.box(-.768+s*.196,1.169,0,.052,.067,.139,"e2dbbc")
	p.box(.508,.809,.032,.643,.066,.419,FIR)
	for i in 4:
		var x=.369+(i%2)*.223
		var z=-.057+.174*(i>>1)
		p.box(x,.899,z,.114,.124,.115,"eee1c6" if i!=1 else "bd9b60")
		p.box(x,.965,z,.091,.012,.087,"614532")
		p.box(x+.069,.907,z,.042,.058,.037,"d6c7a0")
	# Camp pennant in the open, opposite the seating.
	p.frame=Transform3D(Basis.IDENTITY,HEARTH+Vector3(-5.65,0.,1.12))
	p.box(0,.169,0,.562,.4,.562,"938366")
	p.box(0,.437,0,.289,.158,.289,STEEL)
	p.box(0,3.406,0,.106,6.14,.106,"a8aba0")
	p.box(0,6.502,0,.17,.172,.17,"d99747")
	p.wall(0,1.38,0,.382,2.76,.382)
	p.box(-.091,3.673,0,.018,5.408,.021,"a07d56")
	p.box(-.091,1.155,0,.146,.054,.084,STEEL)
	for i in 7:
		var y=6.34-i*.13
		var w=1.72-abs(i-3)*.36
		p.box(w*.5,y,0,w,.13,.036,"cc8136" if i in [0,6] else FIR)
		if i in [1,2,3,4]:p.box(.393,y,-.027,.121+(i-1)*.144,.129,.022,"fbdda3")
	p.frame=old

static func picnic(p):
	var pad=p.frame
	for i in 5:p.box(0,.733,(i-2)*.172,2.521,.091,.164,"996034" if i%2 else "ab7242")
	for end in [-1,1]:
		p.box(0,.389,end*.769,2.521,.099,.317,"985c34")
		p.box(.0,.329,end*.769,2.348,.083,.127,"623d2c")
		p.box(end*.846,.261,0,.135,.134,1.823,"745036")
		for s in [-1,1]:
			p.frame=pad*Transform3D(Basis(Vector3.RIGHT,-s*.514),Vector3(end*.846,.329,.453*s))
			p.box(0,0,0,.148,.81,.133,"785034")
			p.frame=pad
			p.box(end*1.262,.392,s*.769,.015,.085,.311,CUT)
		p.box(end*.846,.629,0,.14,.119,.88,"6f422b")
	p.wall(0,.363,0,2.53,.741,1.84)

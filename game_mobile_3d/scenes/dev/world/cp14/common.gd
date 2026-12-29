extends "../fork_field.gd"

const Letter=preload("../slate_gate.gd")

func build(owner):
	p=owner
	p.frame=Transform3D(Basis.IDENTITY,Vector3(-235.,0.,-88.))
	for s in [-1,1]:
		p.box(s*12.932,.056,-12.932,.38,.109,.38,CHALK,PI/4)
		for x in [.314,1.42]:p.box(s*x,.019,-.35,.085,.032,1.72,CHALK)
		for z in [-1.177,.477]:p.box(s*.865,.019,z,1.147,.032,.081,CHALK)
		bleachers(s)
		backstop(Vector2(s*3.44,6.38),Vector2(s*9.16,2.35),3)
	backstop(Vector2(-3.44,6.38),Vector2(3.44,6.38),4)
	p.box(0,.056,-25.864,.38,.109,.38,CHALK,PI/4)
	p.box(0,.026,-.153,.43,.047,.237,CHALK)
	p.box(0,.026,-.061,.299,.046,.299,CHALK,PI/4)
	p.box(0,.056,-14.1,.61,.111,.153,CHALK)
	var prev=Vector2.ZERO
	for j in 21:
		var angle=(j-10)*PI/40.
		var point=Vector2(sin(angle),-cos(angle))*40.
		if j:
			section(prev,point,.78,1.49,.151,GREEN)
			section(prev,point,1.566,.096,.173,CAP,false)
		if j in [0,20]:p.box(point.x,2.35,point.y,.16,4.7,.16,CAP)
		else:p.box(point.x,.83,point.y,.145,1.65,.145,DARK)
		prev=point
	p.frame=p.frame.translated_local(Vector3(-10,0,-41.))
	for side in [-1,1]:p.box(side*2.6,2.56,0,.18,5.12,.234,DARK)
	p.box(0,4.,0,7.12,2.85,.29,GREEN)
	p.box(0,5.49,0,7.35,.136,.47,CHALK)
	p.box(0,4.92,.162,7.1,.853,.114,"914331")
	Letter.letter(p,"FORK FIELD",Vector3(0,4.963,.24),.016,CHALK)
	for i in [-1,1]:
		p.box(i*1.69,3.44,.169,1.11,.877,.1,"212922")
		Letter.letter(p,"HOME" if i<0 else "GUEST",Vector3(i*1.69,4.19,.17),.0085,CHALK)
		Letter.letter(p,"3" if i<0 else "2",Vector3(i*1.69,3.47,.24),.013,CAP)
	green()
	p.frame=Transform3D.IDENTITY

func green():
	# A narrow walk links the town hall drop-off and the backs of the shops.
	p.frame=Transform3D(Basis.IDENTITY,Vector3(-125,0,-45))
	p.box(0,.008,0,24.,.016,6.4,"77736b")
	p.box(0,.013,-4.62,4.,.026,3.05,"787675")
	for h in [-1.,1.]:
		p.box(12.85*h,.017,0,1.7,.034,10.4,"b8ad98")
		p.box(12.85*h,.017,-13.1,1.7,.034,15.8,"c5baa5")
		p.box(12.85*h,.017,8.7,1.7,.034,7.,"c5baa5")
	p.box(0,.017,4.225,24.,.034,2.05,"c7bca4")
	for k in 9:p.box(-11.+k*2.75,.037,4.225,.026,.009,2.05,"8c8472")
	for j in [-8.,-5.,5.,8.]:
		p.box(j,.021,-1.23,.111,.012,3.91,"d8d4be")
		p.box(j,.073,-3.03,1.94,.161,.22,"c6bea5")
	for pt in [Vector2(-15,1),Vector2(18,3),Vector2(21,-11),Vector2(-23,-7)]:
		p.frame=Transform3D(Basis(Vector3.UP,PI*.5 if pt.x<0 else -PI*.5),Vector3(pt.x-125,0,pt.y-45))
		for j in 4:p.box(0,.473,.134*j-.2,2.12,.099,.117,PLANK)
		for j in 3:p.box(0,.69+.128*j,-.242,2.12,.103,.068,"985f38")
		for s in [-1,1]:
			p.box(s*.786,.461,-.239,.096,.92,.081,DARK)
			p.box(s*.786,.21,.144,.096,.42,.081,DARK)
			p.box(s*.786,.405,0,.11,.096,.52,DARK)
		p.wall(0,.36,0,2.08,.72,.546)


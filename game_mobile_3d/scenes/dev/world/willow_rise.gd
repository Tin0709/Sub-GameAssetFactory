extends RefCounted
## The old stock lane. Real survey terraces support the feet and hive skids.
const PUMP=Vector3(-616.5,16.,400.5)
const BEES=Vector3(-599.,8.5,581.5)
const ZINC="9ca6a0"
const IRON="455657"
const OXIDE="a0442d"

static func clear_ground(x:float,z:float,margin:float)->bool:
	if z<500.:
		return (absf(x-PUMP.x)<1.41+margin and absf(z-PUMP.z)<1.46+margin) or (absf(x+614.65)<1.47+margin and absf(z-403.39)<1.65+margin)
	return absf(x-BEES.x)<.88+margin and absf(z-BEES.z)<2.03+margin

static func build(p):
	var old=p.frame
	p.frame=Transform3D(Basis(Vector3.UP,PI*.5),BEES)
	preload("willow_bees.gd").build(p)
	var ground=Transform3D(Basis.IDENTITY,PUMP)
	p.frame=ground
	for x in [-1,1]:
		for z in [-1,1]:
			p.frame=ground
			p.box(x*1.15,.088,z*1.15,.449,.288,.449,"90897a")
			p.wall(x*1.1,.9,z*1.1,.34,1.8,.34)
			strut(p,ground,Vector3(x*1.15,.219,z*1.15),Vector3(x*.29,6.97,z*.29),.117,"748480")
	# Open truss with opposing diagonals. A narrow service ledge supports the gear case.
	for i in 4:
		var foot=ground*Transform3D(Basis(Vector3.UP,i*PI*.5),Vector3.ZERO)
		for j in 4:
			var a=1.15-j*.215
			var b=a-.215
			var y=.219+j*1.683
			p.frame=foot
			p.box(0,y,a,2.*a,.085,.085,IRON)
			var side=1 if (j+i)%2 else -1
			strut(p,foot,Vector3(side*a,y,a),Vector3(-side*b,y+1.683,b),.064,"637171")
	p.frame=ground
	p.box(0,.141,0,.918,.315,.918,"827c6d")
	p.box(0,.635,0,.352,.821,.352,IRON)
	p.wall(0,.62,0,.49,1.24,.49)
	p.box(0,4.027,0,.076,6.25,.076,"695142")
	for y in [.41,.947,2.,3.584,5.268]:p.box(0,y,0,.405 if y<1. else .154,.081,.405 if y<1. else .154,ZINC)
	p.box(0,6.92,0,1.351,.127,1.351,"805835")
	p.box(0,7.333,0,.37,.756,.395,IRON)
	# Vane follows the wind axis. The blade ring faces down the approach.
	var head=ground*Transform3D(Basis(Vector3.UP,2.29),Vector3(0,7.64,0))
	p.frame=head
	p.box(0,0,0,.619,.522,.848,OXIDE)
	p.box(0,0,.687,.16,.16,.667,IRON)
	for y in [-.12,.12]:strut(p,head,Vector3(0,y,-.236),Vector3(0,y*3.,-2.71),.081,IRON)
	p.frame=head
	for i in 4:p.box(0,0,-1.787-i*.296,.082,.59+.161*i,.296,OXIDE if i!=2 else "edd6a7")
	for j in 16:
		var spoke=head*Transform3D(Basis(Vector3.BACK,TAU*j/16.),Vector3(0,0,.973))
		p.frame=spoke
		if j%2==0:p.box(0,.743,0,.061,1.421,.057,IRON)
		p.box(0,1.492,-.04,.603,.058,.057,IRON)
		p.frame=spoke*Transform3D(Basis(Vector3.UP,.24),Vector3.ZERO)
		p.box(0,1.068,.054,.296,.431,.059,"808e88")
		p.box(0,1.513,.054,.466,.466,.059,"babeb0" if j%3 else ZINC)
		p.box(0,1.791,.054,.466,.091,.059,OXIDE)
	p.frame=head
	p.box(0,0,1.025,.39,.39,.266,OXIDE)
	p.box(0,0,1.174,.169,.169,.069,"e1c597")
	p.frame=ground
	p.box(0,.718,1.02,.105,.102,2.04,IRON)
	p.box(.659,.718,2.,1.416,.102,.102,IRON)
	p.box(1.313,.668,2.194,.107,.216,.443,IRON)
	p.box(1.313,.883,2.,.292,.065,.092,OXIDE)
	p.box(1.313,.808,2.,.053,.146,.05,IRON)
	p.frame=ground.translated_local(Vector3(1.33,0.,2.923))
	p.wall(0,.308,0,1.174,.616,2.652)
	p.box(0,.211,0,1.139,.465,2.661,"586e70")
	p.box(0,.457,0,1.067,.048,2.534,"508990")
	for s in [-1,1]:
		p.box(s*.557,.356,0,.075,.411,2.664,"7b908b")
		p.box(0,.356,s*1.294,1.055,.412,.075,"708584")
		p.box(s*.558,.56,0,.091,.051,2.69,ZINC)
		p.box(0,.56,s*1.301,1.032,.051,.092,ZINC)
		for j in [-1,0,1]:p.box(.602*s,.29,j*.95,.036,.51,.083,IRON)
	# Hooves have worn a fan in the grass between the water and the lane.
	p.frame=ground
	for strip in [[.38,1.55,2.26,.88],[1.98,1.55,.94,.88],[1.93,2.4,2.84,.82],[2.14,3.29,3.26,.96],[1.88,4.06,2.75,.58],[2.51,4.58,1.77,.46]]:
		p.box(strip[0],-.024,strip[1],strip[2],.084,strip[3],"99805d")
	for foot in [[1.99,2.3],[2.37,2.57],[2.56,3.54],[3.11,3.65],[2.38,4.21],[2.92,2.06]]:
		p.box(foot[0],.012,foot[1],.242,.035,.172,"806946",.23)
	p.frame=old
	preload("willow_draw.gd").new().install(p,PUMP)

static func strut(p,t:Transform3D,a:Vector3,b:Vector3,w:float,tint:String):
	var arm=b-a
	p.frame=t*Transform3D(Basis(Quaternion(Vector3.UP,arm.normalized())),(a+b)*.5)
	p.box(0,0,0,w,arm.length(),w,tint)

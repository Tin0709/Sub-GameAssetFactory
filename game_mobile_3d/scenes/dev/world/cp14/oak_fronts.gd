extends RefCounted
## Mill Road's south side. East is positive X; Z measures from the road
## centre. Keep the existing path, driveway, mailbox and 1.83 m sidewalk.
const Beds=preload("../mill_beds.gd")
const PICKET="e8e2c9"
var p

func build(plan,buildings):
	p=plan
	var saved=p.frame
	p.frame=Transform3D.IDENTITY
	_bowen(buildings["Oak-1"].position.x)
	_hale(buildings["Oak-2"].position.x)
	_parrish(buildings["Oak-3"].position.x)
	p.frame=saved

# A stepped, overlapping crown with a dark foot and a lighter shoulder.
# These short shrubs share the opaque street batches and never take a
# separate collision body or interfere with grass occupancy at tile seams.
func _bush(x,z,r,h,tone=""):
	var turn=sin(2.13*x+z)
	var flip=1. if turn>0. else -1.
	p.shade(x,z,r*.93,r*.86,r*.6,.82)
	p.box(x,.23*h,z,r*1.33,h*.46,r*1.07,"32492c")
	p.box(x,.51*h,z,r*1.63,h*.61,r*1.42,"416132",turn*.25)
	p.box(x+.07*r,.61*h,z-.035*r,r*1.33,h*.54,r*1.86,"547638",turn*.14)
	p.box(x-flip*.18*r,.87*h,z+.066*r,r*1.08,h*.32,r*1.12,"698940" if turn>.2 else "73943e")
	p.box(x+flip*.69*r,.42*h,z-.19*r,r*.64,h*.49,r*1.17,"5e8036")
	if tone!="":
		p.box(x+flip*.35*r,h*.913,z-.31*r,.24,.195,.261,tone)
		var cx=x-flip*.32*r
		var cz=z+.22*r
		p.box(cx,h*1.05,cz,.34,.141,.139,tone)
		p.box(cx,h*1.065,cz,.153,.141,.329,tone)
		p.box(cx,h*1.065+.085,cz,.115,.079,.109,"f3cd73")
		p.box(x-flip*.12*r,h*.8,z-.774*r,.2,.212,.201,"fae9b0")

func _border(x,z,n,spacing,r,h,tone):
	for i in n:
		_bush(x+.135*sin(2.7*i),z+i*spacing,r*(1.+.12*cos(i*1.63)),h*(1.+.17*sin(i*2.45)),tone if i%3!=1 else "")

# Keep a low leafy crown in the earth strip. CP14's grass pass snaps
# one flower per square to the grid, so only seed fully supported roots.
func _bed(left,right,z,flower,phase):
	var n=ceili((right-left)/.61)
	var span=(right-left)/n
	p.patch((left+right)*.5,z,right-left,.69,"735338",.038)
	for i in n:
		var x=left+(i+.5)*span
		var turn=i*2.44+phase
		var height=.31+.086*sin(turn)
		p.box(x,.03+height*.5,z,span*.96,height,.52,"46642d")
		p.box(x-.04,height+.04,z+.054,span*.74,.16,.446,"658436" if i%2 else "7d973c",sin(turn)*.24)
		if i%2==0:
			p.box(x+.096,height+.161,z-.116,.165,.139,.147,["da7e6d","a287d7","ebc973"][flower])
			p.box(x-.08,height+.112,z-.178,.153,.111,.16,"f4dca0")
	for i in range(ceili(left-.26),floori(right-.74)+1):
		Beds.plant(p,i+.5,floorf(z)+.5,flower,.61+.081*sin(i*2.25),i*1.82,.038)

func _pickets(a,b,z):
	var w=b-a
	var n=roundi(w/.302)
	p.wall((a+b)*.5,.46,z,w,.92,.17)
	for y in [.28,.68]:p.box((a+b)*.5,y,z+.056,w,.113,.066,"c6bb9e")
	for i in n+1:
		var x=a+w*i/n
		if i==0 or i==n or i%8==0:
			p.box(x,.52,z,.174,1.04,.174,"d9d2b9")
			p.box(x,1.068,z,.224,.064,.224,"f9eed2")
			p.box(x,1.122,z,.138,.046,.138,PICKET)
		else:
			p.box(x,.517,z-.022,.147,.804,.084,PICKET)
			p.box(x,.956,z-.022,.105,.077,.081,"fff3d7")
	p.shade((a+b)*.5,z,w,.16,.33,.56)

func _bowen(x):
	# Cottage gardener. A gate folded back inside the bed; no collider
	# across the walk. The teal station wagon has its own path to the porch.
	_pickets(x-4.72,x-1.42,7.48)
	_pickets(x+.98,x+9.47,7.48)
	p.frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(x+1.08,0.,7.68))
	_pickets(0.,1.77,0.)
	p.frame=Transform3D.IDENTITY
	_bed(x-3.71,x-1.63,6.58,0,2.)
	_bed(x+1.2,x+4.67,6.58,0,.4)
	_bed(x+5.78,x+9.59,6.58,2,1.7)
	_bed(x+1.23,x+5.78,19.54,1,3.5)
	Beds.tree(p,x-10.57,12.64,7.66,.81,3,-.07)
	_border(x-9.64,7.34,9,1.37,.84,1.14,"")
	_border(x-2.12,8.52,8,1.15,.66,.66,"da6675")
	_border(x+9.6,10.55,6,1.49,.92,1.24,"")
	_bush(x-3.5,8.51,.94,.96,"ac88db")
	_bush(x+2.12,8.52,.91,1.07,"a58ade")
	_bush(x+3.46,8.82,.73,.73,"")
	_bush(x+7.86,8.62,.88,.99,"e88f76")
	_bush(x-3.94,16.43,.72,.83,"e67f86")
	_bush(x+1.73,16.48,.73,.77,"ae8bcf")
	_bush(x+1.97,17.51,.77,.88,"b280c2")
	for i in 5:
		p.patch(x-4.704+i*.805,18.27,.777,1.11,"bfaf95",.023)
	p.frame=Transform3D(Basis(Vector3.UP,PI),Vector3(x-6.68,.018,14.88))
	preload("../mill_cars.gd").wagon(p,"407d79",true)
	p.frame=Transform3D.IDENTITY
	# Small birdbath in a round island beside the flower border.
	var cx=x+5.6
	p.box(cx,.085,11.63,.64,.17,.64,"837d6a")
	p.box(cx,.49,11.63,.256,.68,.256,"b2a990")
	p.box(cx,.825,11.63,.6,.122,.6,"a69d83")
	p.box(cx,.936,11.63,.795,.128,.795,"ccc2aa")
	p.box(cx,1.006,11.63,.613,.018,.613,"67999e")
	p.wall(cx,.5,11.63,.64,1.,.64)
	for i in 7:
		_bush(cx+1.02*cos(i*TAU/7.),11.63+.92*sin(i*TAU/7.),.52,.47+.12*sin(i*1.77),"ecaf66" if i%2 else "")

func _hale(x):
	# Cut privet, pale coping and warm brick to match the Tudor house.
	# The family leaves a break in the hedge beside the open play lawn.
	for run in [[-6.24,-1.04],[1.51,6.76]]:
		var a=x+run[0]
		var b=x+run[1]
		var z=7.96
		p.wall((a+b)*.5,.5,z,b-a+.36,1.,.86)
		p.shade((a+b)*.5,z,b-a,.68,.5,.73)
		for u in [a,b]:
			p.box(u,.54,z,.423,1.08,.45,"a25f43")
			p.box(u,1.118,z,.546,.106,.56,"d2bfa2")
			p.box(u,.127,z,.506,.254,.52,"805042")
			for y in [.39,.63,.87]:p.box(u,y,z-.227,.42,.023,.016,"c99a78")
		for i in 7:
			var pitch=(b-a-.44)/7.
			var u=a+.22+pitch*(i+.5)
			var h=.81+.039*sin(i*3.)
			p.box(u,h*.5,z,pitch+.012,h,.73,"425e30" if i%3 else "526c34")
			p.box(u+.021,h,z,pitch-.019,.175,.672,"709039" if i%2 else "668939")
			Beds.plant(p,u,z-.434,Beds.SHRUB,.53,i,.01)
	# A short open grass verge here keeps the low brick pillars visible.
	Beds.tree(p,x+7.2,14.25,8.35,.88,2,-.07)
	_border(x-5.97,9.04,7,1.38,.82,.93,"")
	_border(x+8.34,7.39,8,1.5,.97,1.19,"")
	_bed(x-5.86,x-3.57,6.63,0,.44)
	_bush(x+6.2,9.04,.87,1.18,"e19c54")
	_bush(x+6.64,10.11,.68,.76,"")
	_bush(x+5.99,14.03,.79,.83,"")
	_bush(x+6.43,15.05,.66,.91,"e6aa58")
	_bush(x-1.73,9.12,.72,1.26,"")
	_bush(x+2.11,9.08,.78,1.31,"")
	_bush(x-3.47,18.78,.83,.94,"dc7355")
	_bush(x-2.29,18.71,.68,.65,"")
	_bush(x+2.3,18.75,.74,.76,"dc7355")
	# Child's wagon with a raised pull handle and two toy blocks.
	p.frame=Transform3D(Basis(Vector3.UP,.45),Vector3(x+3.4,0.,12.2))
	for a in [-.304,.304]:
		for b in [-.283,.283]:
			p.box(a,.126,b,.222,.252,.106,"332f30")
			p.box(a,.126,b*1.19,.113,.139,.027,"d9d2be")
	p.box(0,.275,0,.93,.14,.524,"9a3129")
	for s in [-1,1]:
		p.box(0,.405,s*.245,.93,.144,.05,"ce4831")
		p.box(s*.439,.405,0,.055,.143,.425,"ba422d")
	p.box(-.148,.442,.04,.163,.192,.18,"daa23b")
	p.box(.083,.436,-.063,.19,.18,.18,"56859d")
	p.box(-.47,.559,0,.038,.701,.049,"423f37")
	p.box(-.47,.916,0,.058,.06,.253,"363435")
	p.frame=Transform3D.IDENTITY

func _parrish(x):
	# Open front garden. Timber boxes frame the path and turn towards a
	# reading bench. Shallow stepping stones link the drive and porch.
	Beds.tree(p,x-11.56,13.69,7.94,.79,4,-.065)
	_border(x-9.93,7.52,9,1.42,.84,1.33,"")
	# A staggered border instead of a second full run of privet.
	for i in [0,1,4,5]:
		_bush(x-4.25+.24*sin(i*2.),8.22+1.24*i,.72,.71+.19*cos(i),"bd9ae9")
	_bed(x-4.82,x-3.39,11.42,1,2.)
	_border(x+8.36,10.23,6,1.4,.84,.95,"")
	_bush(x-2.8,8.62,.84,1.05,"ac8adb")
	_bush(x-1.68,8.48,.61,.76,"")
	_bush(x+2.38,8.63,.98,1.21,"9e8cde")
	_bush(x+3.92,8.85,.84,.98,"")
	_bush(x+5.51,8.67,.81,.89,"bca7eb")
	_bush(x+7.21,9.63,.78,.95,"")
	_bush(x-1.98,14.87,.93,.82,"c795ce")
	_bush(x+2.06,15.45,.89,.71,"a68dda")
	_bush(x+3.28,15.62,.78,.96,"")
	for i in 5:p.patch(x-4.86+i*.78,16.86,.633,.87,"af9e84",.043)
	for box in [[-3.73,-1.08,7.51],[1.74,5.44,7.43],[6.36,8.82,8.49]]:
		var a=x+box[0]
		var b=x+box[1]
		var z=box[2]
		_bed(a,b,z,1,1.72*z)
		for side in [-1,1]:
			p.box((a+b)*.5,.144,z+side*.374,b-a,.289,.092,"976443")
			p.box((a+b)*.5,.296,z+side*.374,b-a,.033,.102,"c9945d")
			p.box(a if side<0 else b,.154,z,.122,.31,.886,"855339")
		p.wall((a+b)*.5,.164,z,b-a,.328,.8)
	_bed(x+3.25,x+7.61,14.43,0,2.)
	p.patch(x+4.02,12.58,5.97,1.55,"b1a087",.032)
	p.frame=Transform3D(Basis(Vector3.UP,PI),Vector3(x+5.41,.032,12.94))
	preload("../mill_sidewalk.gd").bench(p)
	p.frame=Transform3D.IDENTITY
	for xx in [x+3.9,x+6.82]:
		p.box(xx,.218,12.98,.44,.372,.44,"aa5131")
		p.box(xx,.409,12.98,.528,.089,.528,"d3824e")
		p.box(xx,.565,12.98,.581,.262,.51,"44652c")
		p.box(xx+.035,.724,13.04,.433,.184,.382,"748c36")
		for side in [-1,1]:
			p.box(xx+side*.159,.816+side*.044,12.88,.216,.191,.205,"b098e6")
		p.box(xx,.87,13.09,.188,.172,.176,"e0cced")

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
	for i in 6:
		Beds.plant(p,x-1.57,9.04+i*1.53,Beds.SHRUB,.85+.16*sin(i),i,.005)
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
	for i in 8:
		Beds.plant(p,cx+.64*cos(i*PI/4),11.63+.64*sin(i*PI/4),Beds.SHRUB,.76,i,.01)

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
	_bed(x+2.19,x+4.94,6.64,2,1.)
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

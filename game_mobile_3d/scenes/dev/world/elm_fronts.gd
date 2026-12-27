extends RefCounted
## The south side of Elm Road, looking out over the fields. Survey coordinates
## keep each driveway centred on its garage. The long walks meet the existing
## porch finish at local +11 m, and the sidewalk at world z=147.855.
const Paving=preload("main_paving.gd")
const Beds=preload("mill_beds.gd")
const FAMILIES=["Elm-5","Elm-6","Elm-7"]
const ORIGINS=[Vector2(-64,182),Vector2(-20,174),Vector2(22,178)]
var p
var path=Paving.new()

func lay(plan,house):
	p=plan
	path.p=p
	var saved=p.frame
	var idx=FAMILIES.find(house.address)
	var center=ORIGINS[idx]
	assert(Vector2(saved.origin.x,saved.origin.z).is_equal_approx(center))
	p.frame=Transform3D.IDENTITY
	var walk=center.x-house.entrance
	var drive=center.x-house.width+(-1.79 if house.spec[7]=="car" else .58)
	match idx:
		0:mann(walk,drive)
		1:webb(walk,drive)
		2:boyd(walk,drive)
	p.frame=saved

func apron(x,w,extra):
	path.slab(x-w,x+w,146.,146.305,"a6a093",.009)
	path.slab(x-w,x+w,147.855,149.82,"b5ab95",.008)
	for s in [-1,1]:
		for j in 3:
			var span=extra*(3-j)/3.
			p.patch(x+s*(w+span*.5),148.1825+.655*j,span,.655,"b5ab95",.008)

func mann(x,d):
	# Flagstone at the screened porch. A wider landing halfway along
	# takes the kids from the front door to a chalked concrete key.
	apron(d,1.625,.71)
	path.slab(x-.842,x+.842,147.855,171.,"756e60",.001)
	for i in 21:
		var z=147.855+(i+.5)*23.145/21.
		var split=[-.04,.32,-.31,.12,-.24,.23][i%6]
		var tint=["afa490","b8b099","a39885","b3a791","a89f90"]
		path.slab(x-.835,x+split-.017,z-.534,z+.534,tint[i%5],.007)
		path.slab(x+split+.017,x+.835,z-.534,z+.534,tint[(i+2)%5],.007)
	path.slab(d-1.625,d+1.625,149.82,157.4,"908b7e",.004)
	path.slab(d-1.625,d+1.625,165.6,173.35,"969186",.004)
	path.walk(-67.22,x-.842,162.27,163.78)
	path.slab(-74.64,-67.22,157.4,165.6,"7d7665",.002)
	for i in 3:
		for j in 3:
			var width=7.42/3.
			var step=8.2/3.
			p.patch(-74.64+width*(i+.5),157.4+step*(j+.5),width-.031,step-.031,
				["b6ad98","b3aa97","aea894","b2a993"][(i+j*3)%4],.009)
	p.place(-74.07,161.5,90)
	p.frame.origin.y=.009
	preload("mann_hoop.gd").build(p)
	for side in [-1,1]:
		for pen in [[1.78,2.52],[4.22,2.16]]:
			p.box(side*1.64,.005,pen[0],.054,.01,pen[1],"d9d0af")
	p.box(0,.005,5.3,3.32,.01,.051,"e1d8b8")
	for i in 9:
		var t=(i-4)*.31
		p.box(1.14*sin(t),.005,5.3+1.14*cos(t),.331,.01,.053,"d7cda8",t)
	p.frame=Transform3D.IDENTITY

func webb(x,d):
	apron(d,1.79,.51)
	path.slab(d-1.79,d+1.79,149.82,162.92,"78736b",.007)
	path.slab(d-1.17,d+.29,157.29,158.58,"6d6962",.013)
	path.walk(x-.825,x+.825,147.855,163.,true)
	path.walk(d+1.79,x-.825,157.37,158.67)
	# Keep the money box away from the mailbox at -17.68,148.485.
	# The gravel shoulder connects to the sidewalk on two sides.
	path.slab(-16.44,-11.15,147.855,151.77,"b49d78",.001)
	path.slab(-15.41,-11.15,151.77,152.63,"a4916b",.001)
	path.walk(-19.175,-16.44,150.02,151.42)
	p.patch(-13.68,151.,3.12,1.54,"9d815d",.01)
	p.place(-13.68,151.,180.)
	p.frame.origin.y=.01
	preload("webb_stand.gd").build(p)
	p.frame=Transform3D.IDENTITY
	fence(-10.46,149.2,4,0.)
	fence(-10.46,149.2,1,-90.)
	flowers(-16.4,153.19,5,3)
	flowers(-24.62,159.67,4,1)

func boyd(x,d):
	apron(d,1.625,1.04)
	# Local stone, one extra turnout for the wagon. A dry walk links
	# the passenger side of the drive with the sewing-room bay.
	path.slab(d-1.625,d+1.625,149.82,171.1,"9d8d73",.003)
	for s in [-1,1]:
		for i in 4:
			p.patch(d+s*.799,152.48+5.32*i,.44,5.23,["8c7c66","8f806a","97856b","8f806a"][i],.009)
	path.slab(10.59,d-1.625,155.92,165.33,"98856b",.003)
	for i in 6:
		var edge=13.02-.48*i
		path.slab(edge,d-1.625,152.32+.6*i,152.92+.6*i,"9c8b71",.003)
	path.walk(d+1.625,x-.75,163.65,165.07)
	path.walk(x-.75,x+.75,147.855,167.,true)
	p.place(12.16,161.83,181.)
	p.frame.origin.y=.003
	# The town contact atlas stops at z=112. Darken the sheltered
	# gravel between the wheels, with four individual contact patches.
	p.box(0,.005,0,1.64,.01,3.95,"786249")
	p.box(0,.014,0,1.48,.01,3.69,"534633")
	for side in [-1,1]:
		for end in [-1,1]:p.box(.766*side,.009,1.361*end,.293,.018,.61,"423932")
	preload("mill_cars.gd").wagon(p,"7b3730",true)
	p.frame=Transform3D.IDENTITY
	fence(28.47,151.64,6,0.)
	fence(28.47,151.64,2,-90.)
	flowers(25.03,152.36,5,0)
	flowers(26.41,153.23,3,0)
	if p.street_canopy.is_valid() and "open_gardens" not in OS.get_cmdline_user_args():
		for i in 8:
			var z=164.26-1.12*i
			Beds.plant(p,9.91-.19*cos(i),z,-2,.74+.21*sin(i*1.72),i)
			Beds.tuft(p,9.69,z+.29,i*.68,1 if i in [1,4,5] else -1)

func fence(x,z,n,turn):
	p.place(x,z,turn)
	var first=1 if turn!=0. else 0
	for i in range(first,n+1):
		p.box(0,.491,i*2.13,.181,1.16,.169,"886243")
		p.box(0,1.087,i*2.13,.193,.032,.178,"af8057")
	for i in n:
		for h in [.39,.814]:
			p.box(.068,h,1.065+i*2.13,.105,.143,2.13,"af865d" if h>.5 else "a07854")
	p.wall(.03,.48,n*1.065,.216,.971,n*2.13+.154)
	p.frame=Transform3D.IDENTITY

func flowers(x,z,n,family):
	if not p.street_canopy.is_valid() or "open_gardens" in OS.get_cmdline_user_args():return
	Beds.mulch(p,x+n*.33,z,(n-1)*.66,.82)
	Beds.mulch(p,x,z,.66,.59)
	for i in n:
		var u=x+.66*i
		if i: Beds.plant(p,u,z+.094*sin(i),-2,.68+.163*sin(2*i+family),i)
		Beds.tuft(p,u,z-.14-.13*sin(i),1.367*i,family if i%2==0 else -1)

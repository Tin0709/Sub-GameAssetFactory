extends RefCounted
## Local metres, +Z down to the public walk. The established paths end at
## 11 m, the garage slab at 11.08 m. Each side entrance has its own plan.
# Finish, walk pattern, connection centre, joint family, extra sidewalk flare.
const LOTS={
	"Elm-0":["dust","side",14.3,"brick",.34],
	"Elm-1":["cement","side",15.45,"brick",.75],
	"Elm-2":["chips","straight",0.,"stone",.32],
	"Elm-3":["tar","shift",18.3,"cast",.53],
	"Elm-4":["tar","side",12.3,"stone",.77],
	"Elm-8":["cement","play",12.56,"cast",.68],
	"Elm-9":["dust","straight",0.,"cast",.37],
	"Laurel-0":["tar","side",13.75,"brick",.6],
	"Laurel-1":["cement","straight",0.,"brick",.75],
	"Laurel-2":["chips","straight",0.,"cast",.58],
	"Laurel-3":["dust","straight",0.,"stone",.41],
	"Laurel-4":["tar","side",14.28,"cast",.74]}
# County highway. No public walk here. The short footpaths turn onto
# the drive before the parked vehicle, keeping one opening on the road.
# Finish, half width, link centre, pedestrian finish, shoulder flare.
const ROAD={
	"Mill-0":["chips",1.75,13.67,"cast",.83],
	"Mill-1":["cement",1.69,12.08,"cast",.54],
	"Mill-2":["tar",1.79,14.42,"brick",.94],
	"Mill-3":["dust",1.61,12.35,"stone",.49],
	"Mill-4":["chips",1.88,14.86,"stone",.67]}
var p
var path=preload("main_paving.gd").new()

func build(plan,b,dist,lot):
	p=plan
	path.p=p
	# Unlike the recessed commercial sidewalk these lawns are at grade.
	path.mortar=.002
	path.wearing=.009
	var home=p.frame
	var recipe=LOTS[b.address]
	var car=b.spec[7]=="car"
	var half=1.79 if car else 1.625 if int(lot[4])%2 else 1.93
	var drive=b.width+(1.79 if car else -.58)
	var start=11.08 if car else b.depth+b.spec[6][2]+.62
	var verge=dist-1.855
	driveway(drive,half,start,verge,recipe[0],recipe[4])
	footway(b.entrance,drive-half,verge,recipe)
	match b.address:
		"Elm-1":
			p.frame=home.translated_local(Vector3(-3.54,0,9.86)).rotated_local(Vector3.UP,.183)
			p.shade(0,0,2.91,.53,.35,.73)
			preload("quilt_rail.gd").build(p)
		"Elm-3":
			picket(-8.47,1.59,verge-1.78)
		"Elm-8":
			p.frame=home.translated_local(Vector3(2.49,.008,11.93)).rotated_local(Vector3.UP,.79)
			preload("reeves_trike.gd").build(p)
	p.frame=home

func roadside(plan,b,dist):
	p=plan
	path.p=p
	path.mortar=.002
	path.wearing=.01
	var recipe=ROAD[b.address]
	var garage=b.spec[7]=="car"
	var drive=b.width+(1.79 if garage else -.58)
	var start=11.08 if garage else b.depth+b.spec[6][2]+.57
	var r=recipe[1]
	var elbow=recipe[2]
	driveway(drive,r,start,dist,recipe[0],recipe[4],false,b.address=="Mill-0")
	run(b.entrance,11.,elbow+.735,recipe[3])
	if b.address=="Mill-4":
		# A separate foot route carries on past the side link to the mailbox.
		run(b.entrance,elbow+.735,dist,"stone")
	if b.address=="Mill-2":
		# The reversing pocket sits inside the mown strip. The brick
		# route terminates on its west edge, away from the garage door.
		var edge=drive-r-4.81
		path.slab(edge,drive-r,elbow-1.91,elbow+1.91,"797671",.006)
		path.slab(b.entrance+.75,edge,elbow-.735,elbow+.735,"ae6949",.01)
	else:
		path.walk(b.entrance+.75,drive-r,elbow-.735,elbow+.735)
	if b.address=="Mill-1":
		picket(-10.92,-1.55,dist-3.08)
	if b.address=="Mill-3":
		# Three rail panels mark the front of the farm cottage.
		for i in 4:
			var x=-11.+2.58*i
			p.box(x,.51,11.7,.18,1.06,.18,"77513a")
			p.box(x,1.05,11.7,.179,.028,.18,"ad8562")
			if i==3:break
			for y in [.36,.78]:
				p.box(x+1.29,y,11.7,2.4,.119,.107,"a17952" if i==0 else "94704b")
		p.wall(-7.13,.47,11.7,7.92,.94,.18)
	if b.address=="Mill-0":
		# Second bay for Baker's work truck. Its passenger door opens
		# toward the grass. Keep the entire through drive available.
		var edge=drive+r
		var z=start+3.34
		path.slab(edge,edge+3.42,start,start+7.94,"a79a86",.006)
		for s in [-1,1]:
			p.patch(edge+1.7+s*.82,z+.45,.44,6.94,"968b7a",.012)
		# Taper the gravel back into the drive under the outside wheel.
		path.slab(edge,edge+1.52,start+7.94,start+8.99,"a79a86",.006)
		path.slab(edge,edge+.64,start+8.99,start+10.04,"a79a86",.006)
		var home=p.frame
		p.frame=home.translated_local(Vector3(edge+1.7,.012,z))
		preload("mill_pickup.gd").pickup(p,"476859")
		p.frame=home

func driveway(x,r,start,end,finish,flare,sidewalk:=true,extra_bay:=false):
	# Where the driveway crosses the walk the original shared slabs stay
	# continuous. Stop the flare exactly at the inner edge of those slabs.
	if sidewalk:path.slab(x-r,x+r,end+1.55,end+1.855,"aa9f8a",.008)
	path.slab(x-r,x+r,end-1.89,end,"bdb29b",.008)
	for side in [-1,1]:
		for j in 3:
			var w=flare*(3-j)/3.
			p.patch(x+side*(r+w*.5),end-.315-.63*j,w,.63,"bdb29b",.008)
	var reach=end-1.89-start
	var mid=start+reach*.5
	match finish:
		"cement":
			p.patch(x,mid,r*2,reach,"867b69",.002)
			var n=ceili(reach/3.34)
			for i in n:
				p.patch(x,start+(i+.5)*reach/n,r*2-.04,reach/n-.034,
					["b7af9e","b1a995","aea894"][i%3],.011)
		"tar":
			p.patch(x,mid,r*2,reach,"77736c",.006)
			p.patch(x+r*.32,mid-1.754,r*.82,1.208,"6c6962",.011)
			p.patch(x+r*.54,mid-1.031,r*.38,.238,"6c6962",.011)
		_:
			var stone=finish=="chips"
			p.patch(x,mid,r*2,reach,"a9a090" if stone else "a88c67",.004)
			for side in [-1,1]:
				p.patch(x+.821*side,mid,.51,reach-.14,"978f82" if stone else "987d58",.011)
				for j in 7:
					if not sidewalk and (side<0 or extra_bay):continue
					var w=.19+.17*sin(x+j)
					p.patch(x+side*(r+w*.35),mid+(j-3)*reach/8.,w,.43+.16*cos(x+2*j),
						"aaa08b" if stone else "af9168",.002)

func footway(x,edge,verge,recipe):
	var kind=recipe[3]
	var elbow=recipe[2]
	match recipe[1]:
		"side":
			run(x,11.,elbow+.735,kind)
			path.walk(x+.75,edge,elbow-.735,elbow+.735)
		"shift":
			# Offset the street half into the strip beside the drive.
			var second=minf(x+2.59,edge-.91)
			run(x,11.,elbow-.745,kind)
			path.walk(x-.75,second+.75,elbow-.745,elbow+.745)
			run(second,elbow+.745,verge,kind)
		"play":
			path.slab(x-.75,edge,11.,14.12,"bdb098",.008)
			p.box(1.48,.012,12.58,.021,.008,3.013,"8c8171")
			run(x,14.12,verge,kind)
		_:run(x,11.,verge,kind)

func run(x,start,end,kind):
	if kind=="cast":
		path.walk(x-.75,x+.75,start,end,true)
		return
	var span=end-start
	p.patch(x,(start+end)*.5,1.5,span,"756452",.002)
	if kind=="brick":
		for side in [-1,1]:p.patch(x+.704*side,(start+end)*.5,.116,span,"904f3a",.015)
	var count=ceili(span/(.54 if kind=="brick" else 1.17))
	var step=span/count
	for i in count:
		var z=start+(i+.5)*step
		if kind=="brick":
			p.patch(x,z,1.27,step-.026,"bb7851" if i%3 else "b06a48",.011)
		else:
			var cut=.284*cos(2.17*i+x)
			path.slab(x-.75,x+cut-.013,z-step*.5+.013,z+step*.5-.013,"aaa18d",.011)
			path.slab(x+cut+.013,x+.75,z-step*.5+.013,z+step*.5-.013,"9c9a8d",.011)

# The old whitewashed boundary stops just before the garden path. Four
# scallops between capped posts, one solid collision bar for the lot.
func picket(left,right,z):
	var step=(right-left)/4.
	for i in 5:
		var x=left+step*i
		p.box(x,.508,z,.155,1.016,.155,"cec5ac")
		p.box(x,1.031,z,.19,.062,.19,"ede1c1")
		p.box(x,.083,z,.165,.166,.165,"989071")
		if i==4:continue
		for y in [.246,.64]:p.box(x+step*.5,y,z-.023,step-.15,.088,.067,"b8ae94")
		for j in 11:
			var at=(j+1)/12.
			var high=.77+.143*pow(2.*at-1.,2)
			p.box(x+step*at,.065+high*.5,z+.039,.129,high,.058,"e0d6bb" if j%3 else "d5cbb2")
	p.wall((left+right)*.5,.478,z,right-left+.155,.956,.154)

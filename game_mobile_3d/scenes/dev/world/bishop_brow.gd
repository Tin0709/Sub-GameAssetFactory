extends RefCounted
## Bishop Brow. Follow the contour to three natural notches. Positions
## mark cell centres so that the actual stone steps stay walkable.
const PATH=[
	[-40.5,-568.5],[-35.5,-571.5],[-29.5,-574.5],[-26.5,-568.5],[-24.5,-561.5],
	[-23.5,-558.5],[-14.5,-558.5],[-12.5,-552.5],[-11.5,-541.5],[-9.5,-533.5],
	[-10.5,-525.5],[-7.5,-518.5],[-6.5,-507.5],[-4.5,-502.5],[4.5,-502.5],
	[9.5,-506.5],[10.5,-517.5],[15.5,-530.5],[17.5,-540.5],[26.5,-540.5],
	[30.5,-547.5],[38.5,-551.5],[47.5,-545.5],[52.5,-530.5],[48.5,-521.5],
	[52.5,-509.5],[62.5,-505.5],[71.5,-494.5],[83.5,-492.5],[89.5,-483.5],
	[98.5,-480.5],[100.5,-479.5]]
static func tread(v):
	for i in range(1,PATH.size()):
		var a=Vector2(PATH[i-1][0],PATH[i-1][1])
		var b=Vector2(PATH[i][0],PATH[i][1])
		var radius=1.22 if i in [6,14,19,21,22] else .89
		for z in range(floori(minf(a.y,b.y))-2,ceili(maxf(a.y,b.y))+2):
			for x in range(floori(minf(a.x,b.x))-2,ceili(maxf(a.x,b.x))+2):
				var q=Vector2(x+.5,z+.5)
				if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,a,b))>radius*radius:continue
				var at=v.index(x,z)*3
				if v.land[at]>2:continue
				v.land[at]=9
				v.land[at+1]=0
				v.land[at+2]=0

const BLAZES=[[-39.5,-567.5,-80,"BISHOP BROW"],[-29.5,-572.5,-45,""],
	[-16.5,-557.5,-65,""],[-6.5,-501.5,170,""],[16.5,-542.5,0,""],
	[97.5,-478.5,152,"COUNTY 6"]]
const ROCKS=[[21,-557,1.18,1],[22,-554,.74,2],[22,-547,1.17,0],[20,-536,.81,1],[21,-532,.72,3]]

static func on_path(t:Vector3,radius:float):
	var q=Vector2(t.x,t.z)
	for j in range(1,PATH.size()):
		var a=Vector2(PATH[j-1][0],PATH[j-1][1])
		var b=Vector2(PATH[j][0],PATH[j][1])
		if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,a,b))<radius*radius:return true
	return false

static func vista(groups,trunks):
	# Frame the Bishop porch between the trees down the western slope.
	for i in range(trunks.size()-1,-1,-1):
		var stem=trunks[i]
		var t=stem.origin
		var reach=38.5-t.x
		var clear=reach>=-2. and reach<=52. and absf(t.z+551.5+reach*.18)<3.8+reach*.12
		var q=Vector2(t.x,t.z)
		if q.distance_squared_to(Vector2(39.,-551.))<42.:clear=true
		for mark in BLAZES:
			if q.distance_squared_to(Vector2(mark[0],mark[1]))<5.:clear=true
		if not clear and not on_path(t,1.7):continue
		for trees in groups.values():trees.erase(stem)
		trunks.remove_at(i)
	for id in groups.keys():
		if groups[id].is_empty():groups.erase(id)

# A brass survey tablet set in a local fieldstone monument. Its cross
# marks the summit. Date belongs to the fictional prewar county survey.
const BENCH=Vector2(39.5,-554.5)
static func monument(county):
	var p=county.p
	p.place(BENCH.x,BENCH.y,0.)
	p.frame.origin.y=county.land.ground(BENCH.x,BENCH.y)
	p.box(0,.051,0,.954,.19,.884,"676359")
	p.box(.014,.188,-.011,.776,.128,.708,"827d70")
	p.box(.019,.469,-.018,.644,.472,.571,"544e46")
	for row in 3:
		var split=[-.107,.112,-.043][row]
		var y=.327+.152*row
		p.box((split-.345)*.5,y,0,.339+split,.143,.619,"847e70" if row==1 else "918c7b")
		p.box((split+.345)*.5,y,-.012,.339-split,.143,.609,"777769" if row==0 else "888677")
	p.box(0,.753,0,.812,.108,.734,"aaa18d")
	p.wall(0,.417,0,.837,.834,.759)
	p.box(0,.817,0,.286,.024,.286,"655231")
	p.box(0,.836,0,.241,.021,.241,"c69a4c")
	p.box(0,.851,0,.177,.011,.027,"55402c")
	p.box(0,.851,0,.027,.011,.177,"55402c")
	p.box(0,.473,.329,.45,.221,.055,"453e31")
	p.box(0,.478,.36,.421,.196,.021,"756442")
	var year=county.road_label("1936",Vector3(0,.479,.374),.00365)
	year.shaded=true
	year.modulate=Color("ffe4a6")
	year.visibility_range_end=18.

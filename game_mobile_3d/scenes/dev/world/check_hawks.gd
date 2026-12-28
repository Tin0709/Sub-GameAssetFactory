extends "check_trail.gd"
## Park-S. Pose is the REAR axle and its tangent in the school frame, not
## the chord between consecutive body centres (which cuts corners).
const Bus=preload("hawks_bus.gd")
const Grounds=preload("school_grounds.gd")
const BERTH=Vector2(20.68,7.72)
const HALF=Vector2(1.19,3.78)
const BASE=Bus.AXLES[1]-Bus.AXLES[0]

# Reuse the actual shuttle slabs and non-collidable kerbs, even headless.
class Pavement:
	var drive:Array[Rect2]=[]
	var fixed=[]
	func patch(x,z,w,d,color,_level):
		var size=Vector2(w,d)
		if color=="73716a":drive.append(Rect2(Vector2(x,z)-size*.5,size))
		if color=="748344":fixed.append([Vector2(x,z),size*.5,0.])

	func box(x,y,z,w,h,d,_color,angle:=0.):
		if y+h*.5>.075 and y-h*.5<3.14:
			fixed.append([Vector2(x,z),Vector2(w,d)*.5,angle])

	func wall(_x,_y,_z,_w,_h,_d):
		pass # Tested against actual collision shapes instead.

	func supports(q:Vector2)->bool:
		for panel in drive:
			if panel.has_point(q):return true
		return false

	# Four separating axes, including the nose swing past shelter and island.
	func obstructs(center:Vector2,heading:Vector2):
		for item in fixed:
			var offset=(center-item[0]).rotated(item[2])
			var f=heading.rotated(item[2])
			var side=Vector2(f.y,-f.x)
			var span:Vector2=item[1]
			var reach=span+f.abs()*HALF.y+side.abs()*HALF.x
			if absf(offset.x)>=reach.x or absf(offset.y)>=reach.y:continue
			if absf(offset.dot(f))>=HALF.y+span.dot(f.abs()):continue
			if absf(offset.dot(side))>=HALF.x+span.dot(side.abs()):continue
			return item[0]
		return null

# Smooth lateral shifts with straight tangents at both ends.
static func shift(path,start,advance,change,n):
	for i in range(1,n+1):
		var t=float(i)/n
		path.append([start+advance*t+change*smoothstep(0.,1.,t),
			(advance+change*6.*t*(1.-t)).normalized()])

static func bend(path,pivot:Vector2,arm:Vector2,n:int,turn:=1.):
	for i in range(1,n+1):
		var radial=arm.rotated(turn*i*PI/360.)
		path.append([pivot+radial,turn*Vector2(-radial.y,radial.x).normalized()])

static func route():
	# Right turns. Take the centre of empty Park St briefly while entering
	# and leaving the loop. A full-size coach or oncoming traffic isn't tested.
	var path=[[Vector2(47.,22.5),Vector2.LEFT]]
	shift(path,Vector2(47.,22.5),Vector2(-8.,0.),Vector2(0.,.8),100)
	bend(path,Vector2(39.,16.8),Vector2(0.,6.5),180)
	shift(path,Vector2(32.5,16.8),Vector2(0.,-16.25),Vector2.ZERO,204)
	bend(path,Vector2(26.59,.55),Vector2(5.91,0.),360,-1.)
	var stop=BERTH+Vector2(0.,Bus.AXLES[0])
	shift(path,Vector2(BERTH.x,.55),Vector2(0.,stop.y-.55),Vector2.ZERO,66)
	shift(path,stop,Vector2(0.,16.8-stop.y),Vector2(21.42-stop.x,0.),138)
	bend(path,Vector2(14.92,16.8),Vector2(6.5,0.),180)
	shift(path,Vector2(14.92,23.3),Vector2(-14.,0.),Vector2(0.,-.8),175)
	return path

# Returns (pose count, failure count) for the county-wide road check too.
static func sweep(world,school)->Vector2i:
	var paving=Pavement.new()
	Grounds.shuttle(paving)
	# Park Street is survey terrain, not a patch in school_grounds.
	for road in world.valley.survey.roads:
		if road[1]!=road[3] or road[1]!=84.:continue
		var a=school.to_local(Vector3(road[0],0.,road[1]))
		var b=school.to_local(Vector3(road[2],0.,road[3]))
		paving.drive.append(Rect2(minf(a.x,b.x),a.z-road[4]*.5,absf(a.x-b.x),road[4]).grow(.0001))
	var query=PhysicsShapeQueryParameters3D.new()
	var hull=BoxShape3D.new()
	hull.size=Vector3(HALF.x*2.,2.99,HALF.y*2.)
	query.shape=hull
	query.collision_mask=1
	query.exclude=[world.street.player.get_rid()]
	var space=world.get_world_3d().direct_space_state
	var samples=route()
	# Verify tangent continuity and maximum step length in metres.
	for index in range(1,samples.size()):
		var prev=samples[index-1]
		var delta=samples[index][0]-prev[0]
		if delta.length()>.09 or delta.normalized().dot(prev[1])<.998:
			push_error("Broken bus trajectory at sample "+str(index))
			return Vector2i(index,1)
	var missing=0
	var clipped=0
	var blocked=0
	var parked={}
	for pose in samples:
		var rear:Vector2=pose[0]
		var f:Vector2=pose[1]
		var center=rear-f*Bus.AXLES[0]
		var side=Vector2(f.y,-f.x)
		for axle in [rear,rear+BASE*f]:
			for edge in [-1.1145,-.946,-.7775,.7775,.946,1.1145]:
				var wheel=axle+edge*side
				if paving.supports(wheel):continue
				if missing==0:print("HAWKS tyre off asphalt ",wheel," rear ",rear)
				missing+=1
		var obstacle=paving.obstructs(center,f)
		if obstacle!=null:
			if clipped==0:print("HAWKS kerb/shelter overlap ",obstacle," rear ",rear)
			clipped+=1
		query.transform=school.global_transform*Transform3D(Basis(Vector3.UP,atan2(f.x,f.y)),
			Vector3(center.x,1.645,center.y))
		for hit in space.intersect_shape(query,32):
			var body=hit.collider
			var owner=body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
			# All parked vehicles share a body with other street obstacles.
			if owner.get_meta("school_slot",-2)==-1:
				parked[owner]=true
				continue
			if blocked==0:print("HAWKS obstacle ",owner.global_position," rear ",rear)
			blocked+=1
			break
	# Verify both parked colliders and the +Z heading at the loading stop.
	var aligned=0
	for item in parked:
		var local=school.global_transform.affine_inverse()*item.global_transform
		if local.basis.z.dot(Vector3.BACK)<.9999:continue
		var delta=Vector2(local.origin.x,local.origin.z)-BERTH
		if delta.distance_to(Vector2(0.,-.79))<.02:aligned|=1
		if delta.distance_to(Vector2(0.,2.99))<.02:aligned|=2
	var bad_stop=aligned!=3 and "old_hawks" not in OS.get_cmdline_user_args()
	if bad_stop:print("HAWKS berth misaligned or missing, shape mask ",aligned)
	print("HAWKS poses ",samples.size()," tyre gaps ",missing,"/",12*samples.size(),
		" kerb/shelter ",clipped," obstructions ",blocked," parked ",parked.size())
	return Vector2i(samples.size(),int(missing>0)+int(clipped>0)+int(blocked>0)+int(bad_stop))

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var plan=world.street.plan
	var school=plan.yards.filter(func(row):return row[0]=="Park-S").front()[2]
	var failed=0
	for aged in [false,true]:
		if plan.market.aged!=aged:world.cycle_state()
		world.teleport(59.,95.)
		for i in 12:await physics_frame
		failed+=sweep(world,school).y
		# Actual Jade in both directions. Folding door, seat, front hall,
		# then the separate zebra crossing to the opposite walk.
		var guide=[]
		var stops=[Vector2(18.99,BERTH.y+1.65),Vector2(17.61,9.37),Vector2(17.61,6.53),
			Vector2(16.22,6.53),Vector2(17.61,6.53),Vector2(17.61,12.23),Vector2(0.,12.23),
			Vector2(0.,2.62),Vector2(0.,12.23),Vector2(17.,12.23),Vector2(17.,28.08)]
		for i in range(1,stops.size()):
			var a=stops[i-1]
			var b=stops[i]
			var steps=ceili(a.distance_to(b)/4.)
			for j in range(0 if i==1 else 1,steps+1):
				var q=a.lerp(b,float(j)/steps)
				var dest=school.to_global(Vector3(q.x,0.,q.y))
				guide.append([dest.x,dest.z])
		if await walk_trail(world,world.street.player,"HAWKS aged="+str(aged),guide):failed+=1
	print("HAWKS failures ",failed)
	quit(int(failed>0))

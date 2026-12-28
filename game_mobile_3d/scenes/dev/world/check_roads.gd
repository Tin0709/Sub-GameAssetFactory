extends SceneTree
## Check static clearance in the built scene. Samples swept boxes, not vehicle physics.
var world
var probe=PhysicsShapeQueryParameters3D.new()
var hull=BoxShape3D.new()
var count=0
var failed=0

func _initialize():
	run.call_deferred()

func section(label:String,points:Array,width:float,length:float,height:float,datum:=0.,slot:=-1):
	hull.size=Vector3(width,height,length)
	var first=null
	var hits=0
	for i in range(1,points.size()):
		var a=points[i-1]
		var b=points[i]
		var steps=ceili(a.distance_to(b)/.45)
		for n in steps+1:
			var p=a.lerp(b,float(n)/steps)
			probe.transform=Transform3D(Basis(Vector3.UP,-(b-a).angle()-PI*.5),Vector3(p.x,datum+height*.5+.16,p.y))
			var collisions=world.get_world_3d().direct_space_state.intersect_shape(probe,1 if slot<0 else 32)
			# Sweep the vehicle using this bay. Keep neighbouring cars and
			# all other street shapes enabled, even on the same StaticBody.
			if slot>=0:
				for hit in collisions.duplicate():
					var body=hit.collider
					var owner=body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
					if owner.get_meta("school_slot",-2)==slot:collisions.erase(hit)
			count+=1
			if collisions.is_empty():continue
			hits+=1
			if first==null:
				var result=collisions[0]
				var collider=result.collider
				var shape=collider.shape_owner_get_owner(collider.shape_find_owner(result.shape))
				first=[p,collider.get_parent().name,shape.global_position]
	if first!=null:
		failed+=1
		print("BLOCKED ",label," ",hits," ",first)

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	world.teleport(-22.,2.)
	for i in 10:await physics_frame
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	for r in world.street.plan.map_roads:
		var seg=r[1]-r[0]
		if seg.length()<12:continue
		var inset=seg.normalized()*2.5
		for side in [-1,1]:
			var offset=seg.normalized().orthogonal()*side*r[2]*.25 if r[2]>=6 else Vector2.ZERO
			section(str(r[0])+" / "+str(r[1])+" "+str(side),[r[0]+inset+offset,r[1]-inset+offset],2.15,5.25,2.)
	for x in [-92.15,-86.05]:
		var path=[Vector2(x,11),Vector2(x,16)]
		for i in range(1,20):
			path.append(Vector2(x+10,16)+Vector2.from_angle(PI-i*PI/38.)*10)
		path.append(Vector2(-49,26))
		section("Engine 1 "+str(x),path,2.55,8.4,3.35)
	for x in [-107.323,-104.633]:
		section("Sheriff "+str(x),[Vector2(x,23.),Vector2(x,12.31)],2.03,4.79,1.94)
	for x in [-37.3,3.5]:
		section("Customer "+str(x),[Vector2(x,22),Vector2(x,13),Vector2(x,2)],2.,4.7,1.85)
	section("Freight",[Vector2(-27,-49),Vector2(-27,-31)],2.44,7.4,3.2)
	world.teleport(34,-43.5)
	for frame in 6:await physics_frame
	section("Postal dispatch",[Vector2(51,-49),Vector2(51,-29),Vector2(48,-24.4),Vector2(39,-24.4)],2.14,4.86,2.45)
	section("Motel",[Vector2(86,-49),Vector2(86,-39)],2.,4.7,1.85)
	# Sweep both wheel lanes in bounded sections so trees and terrain are
	# actually loaded around each test. This includes the three paved joins.
	for route in world.valley.survey.roads:
		var a=Vector2(route[0],route[1])
		var b=Vector2(route[2],route[3])
		var steps=ceili(a.distance_to(b)/138.)
		var tangent=a.direction_to(b)
		for i in steps:
			var start=a.lerp(b,float(i)/steps)
			var end=a.lerp(b,float(i+1)/steps)
			var mid=(start+end)*.5
			world.teleport(mid.x,mid.y)
			for frame in 2:await physics_frame
			for side in [-1,1]:
				var d=tangent.orthogonal()*route[4]*.25*side
				section(str(a)+" toward "+str(b)+" lane "+str(side),[start+d,end+d],2.18,5.12,2.42)
	for row in [[654,24,1,0],[-46,-189,0,1],[214,-138,0,1]]:
		var center=Vector2(row[0],row[1])
		var along=Vector2(row[2],row[3])
		world.teleport(center.x,center.y)
		for frame in 5:await physics_frame
		for lane in ([0] if row[0]==214 else [-1.86,1.86]):
			var q=center+along.orthogonal()*lane
			section("Bridge "+str(center)+" lane "+str(lane),[q-16.*along,q+16.*along],2.55,8.4,3.35,1.5 if row[0]==214 else 0.)
	world.teleport(-94.,-116.)
	for frame in 5:await physics_frame
	section("Ballpark parking",[Vector2(-46,-126),Vector2(-89,-126),Vector2(-93,-125),Vector2(-95,-121),Vector2(-95,-103)],2.17,5.22,2.37)
	world.teleport(141.,-32.)
	for i in 5:await physics_frame
	for z in [-41.,-35.,-29.]:
		section("Orchard "+str(z),[Vector2(120,z),Vector2(151,z)],2.16,4.35,2.21)
	section("Mill to barn",[Vector2(152.,22.24),Vector2(154.,21.15),Vector2(155.,18.81),Vector2(157.,7.),Vector2(176.,2.),Vector2(176.,-10.)],2.28,4.73,2.91)
	section("Barn to Mill",[Vector2(176.,-10.),Vector2(176.,1.),Vector2(158.,6.5),Vector2(156.65,9.),Vector2(155.56,18.7),Vector2(156.3,20.86),Vector2(159.,22.)],2.28,4.73,2.91)
	section("Paddock",[Vector2(138,-22.),Vector2(138,-11.)],2.08,4.02,2.)
	world.teleport(72.,8.5)
	for i in 10:await physics_frame
	for x in [78.47,85.25]:
		section("Pike bay "+str(x),[Vector2(x,21.5),Vector2(x,-3.)],2.18,5.25,2.29)
	for row in world.street.plan.yards:
		var shed=row[2]
		if not shed.address.begins_with("Farm-"):continue
		var threshold=shed.to_global(Vector3(0,0,.9))
		var turn=shed.to_global(Vector3(0,0,11.))
		world.teleport(turn.x,turn.z)
		for frame in 4:await physics_frame
		if shed.address=="Farm-C":
			section("Egg handcart",[Vector2(151.4,-5.24),Vector2(151.72,-6.38),Vector2(152.97,-8.08),Vector2(153.8,-9.92),Vector2(153.8,-21.77)],.706,1.125,1.364)
			continue
		if shed.address=="Farm-G":
			# Deliver flats from the orchard headland. Pickups reverse out;
			# only the narrow plant trolley enters the twin growing aisles.
			var lane=[Vector2(151,-29),Vector2(124,-29),Vector2(121.5,-28.24),Vector2(120,-26.8),Vector2(119.8,-23.)]
			section("Farm-G unloading",lane,2.15,4.62,2.28)
			lane.reverse()
			section("Farm-G reverse",lane,2.15,4.62,2.28)
			section("Farm-G nursery cart",[Vector2(120,-25),Vector2(113.76,-25),Vector2(113.76,-26.55),Vector2(106.76,-26.55),Vector2(106.76,-23.45),Vector2(113.76,-23.45),Vector2(113.76,-25),Vector2(120,-25)],.69,1.055,1.33)
			continue
		section(shed.address+" yard",[Vector2(turn.x,turn.z),Vector2(threshold.x,threshold.z)],2.15,4.62,2.28)
	world.teleport(234.,311.)
	for frame in 4:await physics_frame
	section("Price bypass",[Vector2(228.,314.),Vector2(235.,310.7),Vector2(240.,308.)],2.12,4.77,2.3)
	world.teleport(81.,94.)
	for frame in 12:await physics_frame
	var school=world.street.plan.yards.filter(func(row):return row[0]=="Park-S").front()[2]
	var shuttle=preload("check_hawks.gd").sweep(world,school)
	count+=shuttle.x
	failed+=shuttle.y
	for j in 5:
		var x=97.1+2.617*j
		section("Faculty "+str(j),[Vector2(119.,104.23),Vector2(x,104.23),Vector2(x,110.98)],2.,4.7,1.85,0.,j)
	world.teleport(-673.6,1.5)
	for frame in 10:await physics_frame
	var rig=[Vector2(-689.,24.),Vector2(-689.,-19.5)]
	for x in [-682.,-650.]:
		for t in 17:
			var angle=PI+(0. if x< -666. else PI*.5)+PI*t/32.
			rig.append(Vector2(x,-19.5)+Vector2.from_angle(angle)*7.)
	rig.append(Vector2(-643.,24.))
	for i in range(1,rig.size()):
		if rig[i].distance_to(rig[i-1])<.001:continue
		section("Hardwood truck",[rig[i-1],rig[i]],2.59,9.25,3.91)
	var homes=preload("homestead.gd")
	var curb={}
	for row in homes.BLOCKS:curb[row[0]]=row[4]
	for row in world.street.plan.yards:
		var b=row[2]
		if not b.address in homes.LOTS:continue
		var street_z=143. if b.address.begins_with("Elm") else 84. if b.address.begins_with("Laurel") else 24.
		var end=curb.get(b.address,28.5 if absf(b.global_basis.z.x)>.9 else absf(row[1].y-street_z)-3.5)
		var car=b.spec[7]=="car"
		var x=b.width+(1.79 if car else -.58)
		var start=b.depth-3.11 if car else b.depth+b.spec[6][2]+3.11
		var dest=b.to_global(Vector3(x,0,start))
		var road=b.to_global(Vector3(x,0,end+1.55))
		world.teleport(road.x,road.z)
		for frame in 4:await physics_frame
		section(b.address+" driveway",[Vector2(dest.x,dest.z),Vector2(road.x,road.z)],2.12,4.89,1.96)
	print("ROAD CHECK ",count," collisions on ",failed," routes")
	quit(1 if failed else 0)

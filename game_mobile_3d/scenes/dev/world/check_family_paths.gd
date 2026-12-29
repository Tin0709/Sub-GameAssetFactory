extends "check_mill_block.gd"
## Test centre lines from the public sidewalk through each turn and onto
## the existing porch path. Drive a separate vehicle envelope to the pad.
const Fronts=preload("family_paths.gd")

func path_to(house,x,z):
	var pos=house.to_global(Vector3(x,0,z))
	return Vector2(pos.x,pos.z)

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	var visits=0
	var plan=world.street.plan
	for turn in 2:
		if plan.market.aged!=(turn==1):world.cycle_state()
		for row in plan.yards:
			var house=row[2]
			var key=house.address
			if key in Fronts.ROAD:
				await roadside(row)
				visits+=1
				continue
			if not Fronts.LOTS.has(key):continue
			var data=Fronts.LOTS[key]
			var road=143. if key.begins_with("Elm") else 84.
			var distance=absf(row[1].y-road)-3.
			var drive=house.width+(1.79 if house.spec[7]=="car" else -.58)
			var door=house.entrance
			var x=drive if data[1]=="side" else door+2.59 if data[1]=="shift" else door
			var route=[path_to(house,x,distance-1.08)]
			if data[1] in ["side","shift"]:
				route.append(path_to(house,x,data[2]))
				route.append(path_to(house,door,data[2]))
			route.append(path_to(house,door,house.depth+house.spec[6][2]+1.25))
			await walk(route)
			section(key+" walk",route,1.04,.54,1.9)
			section(key+" drive",[path_to(house,drive,distance+1.),path_to(house,drive,house.depth+house.spec[6][2]+3.4)],2.11,4.8,1.9)
			visits+=1
	if visits!=2*(Fronts.LOTS.size()+Fronts.ROAD.size()):failed+=1
	print("MILL west ",visits," front walks, ",count," swept positions, ",failed," failures")
	quit(int(failed>0))

func roadside(row):
	var b=row[2]
	var key=b.address
	var data=Fronts.ROAD[key]
	var end=absf(row[1].y-24.)-4.
	var garage=b.spec[7]=="car"
	var drive=b.width+(1.79 if garage else -.58)
	var elbow=data[2]
	var start=b.depth+b.spec[6][2]+.57
	var route=[path_to(b,drive,end+.4),path_to(b,drive,elbow),path_to(b,b.entrance,elbow),path_to(b,b.entrance,start-.23)]
	await walk(route)
	section(key+" link",route,1.04,.54,1.9)
	section(key+" vehicle",[path_to(b,drive,end+1.),path_to(b,drive,b.depth-2.83 if garage else start+2.55)],2.11,4.8,1.9)
	if garage:
		section(key+" pull-off",[path_to(b,drive,elbow),path_to(b,drive-4.,elbow)],2.11,4.8,1.9)
	if key=="Mill-0":tyres(b)
	if key=="Mill-4":
		await walk([path_to(b,b.entrance,end),path_to(b,b.entrance,elbow)])

# Check the actual rendered street batch, not just the level collision plane.
# Advance the rear axle along a 10 m S bend from Baker's parked pickup.
# Follow the front axle by wheelbase and sample both outer tread edges.
func tyres(b):
	var pads:Array[AABB]=[]
	if DisplayServer.get_name()=="headless":
		# The dummy renderer returns identity for get_instance_transform().
		# Rebuild just the Baker apron and read the original batch inputs.
		var kit=preload("../architecture/street_kit.gd").new()
		kit.add_child(kit.solid)
		Fronts.new().roadside(kit,b,absf(b.position.z-24.)-4.)
		var unit=AABB(-Vector3.ONE*.5,Vector3.ONE)
		for sector in kit.sectors.values():
			for i in range(0,sector.size(),2):
				var box=sector[i]*unit
				if box.size.y>=.195 and box.size.y<=.205 and box.end.y>=.001 and box.end.y<=.019:pads.append(box)
		kit.free()
	else:
		var local=b.global_transform.affine_inverse()
		for node in world.street.plan.get_children():
			if node is not MultiMeshInstance3D:continue
			var mesh=node.multimesh
			var basis=local*node.global_transform
			for i in mesh.instance_count:
				var box=basis*mesh.get_instance_transform(i)*mesh.mesh.get_aabb()
				if box.size.y<.195 or box.size.y>.205 or box.end.y<.001 or box.end.y>.019:continue
				if box.end.x>=4. and box.position.x<=12. and box.end.z>=8. and box.position.z<=21.:pads.append(box)
	var misses=0
	var tested=0
	for i in 201:
		var t=i/200.
		var rear=Vector2(9.52-3.45*smoothstep(0.,1.,t),9.07+10.*t)
		var heading=Vector2(-20.7*t*(1.-t),10.).normalized()
		for off in [-.907,.907]:
			for axle in [0.,2.78]:
				var track=rear+heading*axle+heading.orthogonal()*off
				if track.y>21.:continue
				tested+=1
				var hit=false
				for pad in pads:
					if track.x>=pad.position.x-.001 and track.x<=pad.end.x+.001 and track.y>=pad.position.z-.001 and track.y<=pad.end.z+.001:
						hit=true
						break
				if not hit:
					if misses==0:print("MILL bare wheel ",track)
					misses+=1
	if misses>0:failed+=1
	print("MILL Baker ",tested," tread samples, ",misses," off paving")

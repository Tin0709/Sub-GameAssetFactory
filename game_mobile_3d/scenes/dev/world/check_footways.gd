extends SceneTree
## Inspect visible street batches as well as physical collision. A mailbox or a
## sign that lets Jade pass straight through it still breaks the pedestrian route.
const PATHS={
	"Elm":[-311.,147.08,110.,147.08],
	"Park":[-315.,88.08,98.,88.08],
	"Oak north":[-41.,-53.26,77.,-53.26],
	"Oak south":[-39.,-44.83,80.,-44.83],
	"County":[-50.63,-87.,-50.63,-6.],
	"June":[-49.704,-5.,-49.704,19.5],
	"Awning":[-57.36,10.117,-50.11,10.117],
	"Church":[31.28,40.,31.28,139.],
	"West":[-80.16,31.,-80.16,139.]}
# At a crossing sample the gaps between paint too. Markings are 0.35 m
# wide at 0.85 m intervals. A full missing stripe fails the continuous check.
const CROSSINGS={"Elm":[37.],"Park":[-75.,37.],"Church":[84.],"West":[84.],"Oak south":[14.,60.]}

func _initialize():
	run.call_deferred()

func run():
	if DisplayServer.get_name()=="headless":quit(2);return
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	for j in 6:await physics_frame
	var plan=current_scene.street.plan
	var geometry=[]
	for n in plan.get_children():
		if n is MultiMeshInstance3D:
			var mm=n.multimesh
			for i in mm.instance_count:
				var t=n.global_transform*mm.get_instance_transform(i)
				var b=t*mm.mesh.get_aabb()
				if b.position.y<2.05 and b.end.y>-.003:geometry.append(b)
	var conflicts=0
	for key in PATHS:
		var r=PATHS[key]
		var start=Vector3(r[0],0.,r[1])
		var end=Vector3(r[2],0.,r[3])
		var dir=start.direction_to(end)
		var cut=AABB(start+Vector3.UP*.23,end-start+Vector3.UP*1.84)
		for axis in [0,2]:
			if dir[axis]==0:
				cut.position[axis]-=.571
				cut.size[axis]=1.142
		var missed=[]
		var found=[]
		var samples=PackedByteArray()
		samples.resize(ceili(start.distance_to(end)*4))
		for b in geometry:
			if b.intersects(cut):
				var center=b.get_center()
				var mark=Vector2(center.x,center.z).snapped(Vector2.ONE*.5)
				if not mark in found:found.append(mark)
			elif b.end.y<.12 and b.end.y>=.01:
				var first=(b.position-start).dot(dir)*4
				var last=(b.end-start).dot(dir)*4
				for i in range(maxi(0,ceili(first)),mini(samples.size(),floori(last)+1)):
					var u=start+dir*(i*.25)
					if b.grow(.025).has_point(Vector3(u.x,b.end.y,u.z)):samples[i]=1
		var gap=0
		for i in samples.size():
			if samples[i]:
				gap=0
				continue
			gap+=1
			var pos=start.dot(dir)+i*.25
			var paint=false
			for q in CROSSINGS.get(key,[]):
				if absf(q-pos)<4.1:paint=true
			if gap==(4 if paint else 2):missed.append(pos)
		print(key," intrusions ",found.size()," ",found.slice(0,18)," slab breaks ",missed.slice(0,11))
		conflicts+=found.size()+missed.size()
	print("FOOTWAYS ",geometry.size()," instances, conflicts ",conflicts)
	quit(int(conflicts>0))

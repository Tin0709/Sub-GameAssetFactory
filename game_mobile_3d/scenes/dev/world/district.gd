extends "res://scenes/dev/architecture/street_plans.gd"
var terrain
var tractor
var clinic
var yards=[]
var outbreak=Node3D.new()
var pool=[]
var streetlamps=[]
var trial=false
# Record the authored CP10 street segments and building footprints for the 2D map.
var map_roads=[]
var map_roofs=[]
var map_tracks=[]
func road(x,z,u,v,width:=8.5,kind:="main",lines:=true)->void:
	map_roads.append([Vector2(x,z),Vector2(u,v),width])
	super.road(x,z,u,v,width,kind,lines)

func mass(x,z,w,d,h,angle,kind:String,paint,accent,style:=0)->void:
	map_roofs.append([Vector2(x,z),Vector2(w,d),-deg_to_rad(angle)])
	super.mass(x,z,w,d,h,angle,kind,paint,accent,style)

func brook_reserve()->void:
	if trial:
		super.brook_reserve()
		return
	# Keep the open easement behind Church Hill without the prototype water walls.
	reserve(0,62,200,14,0.)

func build(_index:int)->void:
	east_exit=true
	rural_exit=true
	rng.seed=429
	add_child(solid)
	fork(true)
	street_lights=true
	preload("../architecture/creek/holloway_site.gd").new().build(self)
	var mercer=preload("../architecture/creek/mercer.gd").new()
	add_child(mercer)
	mercer.position=Vector3(364,6,-98)
	mercer.build(homes.size())
	homes.append(mercer)
	buildings+=1
	tractor=preload("../architecture/creek/farm_kit.gd").new()
	add_child(tractor)
	tractor.position=Vector3(181.6,0,-8)
	tractor.joint_span=24
	tractor.joint_origin=Vector3(12,1,12)
	tractor.add_child(tractor.glass_above)
	tractor.begin()
	preload("../architecture/creek/fieldmaster.gd").new().build(tractor)
	tractor.finish()
	tractor.mat.set_shader_parameter("tenant",6)
	tractor.rotation.y=.36
	for i in 36:
		var x=223.+2.6*i
		if i in [11,12,13]:continue
		var y=terrain.ground(x,13.)
		box(x,y+.576,13.,.18,1.34,.18,"684626")
		if i not in [10,35]:
			for h in [.45,.94]:box(x+1.3,y+h,13.,2.61,.16,.098,"91683f")
	if trial:
		add_child(outbreak)
		# Non-playable underlay for the retained CP10 district behind the west edge.
		box(-20,-1.116,0,240,2,300,"667944")
		for i in 26:tree(-116+8*i,114,9.+rng.randf()*8.,0.,false)
	if not trial:
		# Bridge the gap between the old town pad and Laurel.
		road(-109,84,-75,84,6.,"side")
		preload("county.gd").new().build(self)
	finish()
	clay.set_shader_parameter("rural_finish",true)
func patch(x,z,w,d,color,level:float)->void:
	if color=="869449" and w==118:return
	if color=="ac9268" and d>=1.5:
		var left=frame*Vector3(x-w*.5,0,z)
		var right=frame*Vector3(x+w*.5,0,z)
		map_tracks.append([Vector2(left.x,left.z),Vector2(right.x,right.z),d])
	super.patch(x,z,w,d,color,level)


func update_houses(point:Vector3,eye:Vector3,follow:bool):
	if trial:return
	var p=Vector2(point.x,point.z)
	if clinic:
		var inside=clinic.to_local(point)
		clinic.set_cutaway(follow and absf(inside.x)<24 and inside.z<3 and inside.z> -40)
	var night=market.mat.get_shader_parameter("night")
	for row in yards:
		var b=row[2]
		var distance=p.distance_squared_to(row[1])
		# Separate activation/deactivation radii avoid LOD churn at lot boundaries.
		b.stream(distance<(1444. if b.active else 1024.))
		if b.aged!=market.aged:b.condition(market.aged)
		if b.dusk!=night:b.param("night",night)
		if b.active:b.observe(point,follow,false,false,point.distance_to(eye),true,eye)

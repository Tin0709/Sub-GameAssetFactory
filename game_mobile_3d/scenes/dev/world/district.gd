extends "res://scenes/dev/architecture/street_plans.gd"
var terrain
var tractor
var clinic
var trial=false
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
	finish()
	clay.set_shader_parameter("rural_finish",true)
func patch(x,z,w,d,color,level:float)->void:
	if color=="869449" and w==118:return
	super.patch(x,z,w,d,color,level)

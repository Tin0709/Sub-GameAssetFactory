extends Node3D
## Take one standing pose from Wilderness. Retain only the local skin, never
## the player controller, its input, collisions or the prototype meshes.
const Hero=preload("res://scenes/dev/greyford_v2/jade_actor.gd")
const Appearance=preload("res://scripts/mechanic_lab_player_skin.gd")
var ready_to_show:=false
var attempted:=false

func prepare()->bool:
	if attempted:return ready_to_show
	attempted=true
	if not Appearance.source_available("Jade"):return false
	var actor:=Hero.new()
	actor.process_mode=Node.PROCESS_MODE_DISABLED
	add_child(actor)
	var skin:=Appearance.new()
	if not actor.primary_ready or not skin.setup(actor,"Jade"):
		skin.free()
		actor.free()
		return false
	skin.show_skin(true)
	skin.set_process(false)
	var pose:=skin.global_transform
	skin.top_level=false
	skin.reparent(self,false)
	skin.transform=pose
	# Lowest vertex in the starting pose is 12 mm below the rig origin.
	skin.position.y+=.01235
	actor.free()
	ready_to_show=true
	return true

func beside(box:AABB,angle:float)->void:
	rotation.y=angle
	var right:=basis.x
	var reach:=box.size.dot(right.abs())*.5
	global_position=box.get_center()+right*(reach+.76)
	global_position.y=box.position.y

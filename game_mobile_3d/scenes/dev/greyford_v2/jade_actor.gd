extends "res://scenes/dev/actions_stuff_research/md2_sabre_prototype_v001/world_map_actor.gd"
## Greyford only. The actor origin stays on the sole plane; world units remain metres.
const STATURE:=.83

class LocalStride extends HybridMotion:
	func period(speed:float,weight:float)->float:
		return super.period(speed,weight)*STATURE

func _create_hybrid_motion()->RefCounted:
	return LocalStride.new()

func _ready()->void:
	super._ready()
	if not primary_ready:return
	visual.scale=Vector3.ONE*STATURE
	var body:CollisionShape3D=$BodyCollision
	var capsule:CapsuleShape3D=body.shape
	capsule.height=1.70
	body.position.y=capsule.height*.5
	# Keep shoulder clearance and follow the stair stringer without a falling pose.
	floor_snap_length=.16
	render_presenter.reset_history()


extends "res://scenes/dev/actions_stuff_research/md2_sabre_prototype_v001/world_map_actor.gd"
## Greyford only. The actor origin stays on the sole plane; world units remain metres.
const STATURE:=.83
var mira_contacts := false

# Only one skeleton reports walking contacts. Physics still owns all landings.
func _emit_surface_contact(soles: Array, landed: bool) -> void:
	if not mira_contacts or landed:
		super._emit_surface_contact(soles, landed)

func mira_step(point: Vector3) -> void:
	if not mira_contacts or not _grounded or current_speed <= 0.4 or not review_clip.is_empty(): return
	if simulation_clock - _last_surface_contact <= _surface_step_min_interval: return
	_last_surface_contact = simulation_clock
	_surface_step_min_interval = SURFACE_STEP_MIN_INTERVAL
	surface_contact.emit(point, false)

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

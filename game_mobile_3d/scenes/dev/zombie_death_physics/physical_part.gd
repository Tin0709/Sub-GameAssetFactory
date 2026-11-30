extends PhysicalBone3D
## Numerical guardrails, not pose tracking: physics still owns every corpse transform.

class PoseCorrectionGate extends RefCounted:
	var frame := -1
	var correct: Callable

@export var maximum_linear_speed := 24.0
@export var maximum_angular_speed := 8.0
var peak_linear_speed := 0.0
var peak_angular_speed := 0.0
var pose_correction: Callable
var shared_pose_correction: PoseCorrectionGate

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if shared_pose_correction != null:
		var frame := Engine.get_physics_frames()
		if shared_pose_correction.frame != frame:
			shared_pose_correction.frame = frame
			shared_pose_correction.correct.call()
	elif pose_correction.is_valid():
		pose_correction.call()
	peak_linear_speed = maxf(peak_linear_speed, state.linear_velocity.length())
	peak_angular_speed = maxf(peak_angular_speed, state.angular_velocity.length())
	state.linear_velocity = state.linear_velocity.limit_length(maximum_linear_speed)
	state.angular_velocity = state.angular_velocity.limit_length(maximum_angular_speed)

extends "res://scripts/smooth_step_up.gd"
## Keeps slow analog movement grounded while the capsule crosses the step lip.

const MIN_ENTRY_INPUT := 0.18
const MIN_HELD_INPUT := 0.12
const TRANSFER_INWARD_SPEED := 0.48
const TRANSFER_START_HEIGHT := 0.34
const TRANSFER_FULL_HEIGHT := 0.07
const TRANSFER_FADE_DISTANCE := 0.11

func before_move(body: CharacterBody3D, intent: Vector3, delta: float, enabled: bool,
		minimum: float, maximum: float, duration: float) -> bool:
	# A slightly softer stick should not interrupt a step already in progress.
	var threshold := MIN_HELD_INPUT if active else MIN_ENTRY_INPUT
	var has_step_intent := enabled and intent.length_squared() >= threshold * threshold
	var incoming := body.velocity
	if active and has_step_intent:
		_assist_step_transfer(body, intent.normalized())
	var stepping := super.before_move(body, intent, delta, has_step_intent, minimum, maximum, duration)
	if not stepping:
		# Let the parent stop lifting without retaining a cancelled inward nudge.
		body.velocity.x = incoming.x
		body.velocity.z = incoming.z
	return stepping

func _assist_step_transfer(body: CharacterBody3D, heading: Vector3) -> void:
	var approach := -heading.dot(_front_normal)
	var remaining_height := _target_y - body.global_position.y
	var speed_needed := TRANSFER_INWARD_SPEED + body.velocity.dot(_front_normal)
	if remaining_height >= TRANSFER_START_HEIGHT or speed_needed <= 0.0 or approach <= 0.25:
		return

	var rise_weight := 1.0 - smoothstep(TRANSFER_FULL_HEIGHT, TRANSFER_START_HEIGHT, remaining_height)
	var distance := (body.global_position - _front_point).dot(_front_normal)
	var edge_weight := smoothstep(-0.01, TRANSFER_FADE_DISTANCE, distance)
	var inward_speed := speed_needed * rise_weight * edge_weight

	# Near a corner the validated landing is along the entry heading.
	# Otherwise preserve movement parallel to the face and assist only inward.
	var correction := heading / approach if _diagonal_landing else -_front_normal
	body.velocity += correction * inward_speed

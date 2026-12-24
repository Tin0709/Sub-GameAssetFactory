extends "res://scenes/dev/greyford_v2/jade_actor.gd"

var steps:=preload("res://scripts/mechanic_lab_step_up.gd").new(^"BodyCollision",.5,.075,true)

func _move_actor(delta:float,intent:Vector2,allow_step:bool)->bool:
	var stepping:=steps.before_move(self,Vector3(intent.x,0.,intent.y),delta,allow_step,.11,.51,.153)
	move_and_slide()
	steps.after_move(self,stepping)
	return stepping and steps.active

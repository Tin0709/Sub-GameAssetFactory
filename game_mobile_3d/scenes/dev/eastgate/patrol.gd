extends "res://scenes/dev/greyford_v2/mart_encounter.gd"
func surface(_point:Vector3) -> String:
	return "stone"

func restart() -> void:
	var active:=enabled
	enabled=false
	super.restart()
	enabled=active
	if not enabled or not is_instance_valid(health_bars):return
	var route:Array=host.ROUTES[host.stage]
	for pt:Vector2 in route[5]:
		var p:=Vector3(pt.x,(5.4 if route[1].y>4. else 0.)+.035,pt.y)
		_spawn_at(p,Vector3(route[1].x,p.y,route[1].z),_attacker,fx,true)
		get_child(-1).set_collision_mask_value(2,false)
	refresh()

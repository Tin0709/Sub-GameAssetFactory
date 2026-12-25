extends "res://scenes/dev/first_morning/clock.gd"

func _place()->void:
	var viewport:=get_viewport_rect().size
	scale=Vector2.ONE*clampf(minf(viewport.x/1200.,viewport.y/720.),.66,1.16)
	position=(viewport-(size+Vector2(20,18))*scale).round()

func nudge(minutes:int)->void:
	var target:=roundi(slider.value)+minutes
	slider.value=wrapi(target,0,1440) if target<0 or target>1440 else target

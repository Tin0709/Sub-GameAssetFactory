extends "check_trail.gd"
## Walk both ways on high ground and on the bar above the plunge pool.
## Survey heights alone miss trunks, ledges and streaming boundaries.
const BANKS={
	"south":[[-600.3,-289.2],[-567.1,-266.9]],
	"north":[[-584.1,-313.3],[-550.9,-290.9]],
	"bar":[[-594.5,-287.5],[-588.5,-284.5],[-583.5,-280.5],[-577.5,-276.5],[-571.5,-274.5]]}

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var land=world.valley
	var bad=false
	for key in BANKS:
		var waypoints=[]
		var corners=BANKS[key]
		for j in range(1,corners.size()):
			var a=Vector2(corners[j-1][0],corners[j-1][1])
			var b=Vector2(corners[j][0],corners[j][1])
			var segments=ceili(a.distance_to(b)/4.5)
			for i in segments:
				var at=a.lerp(b,float(i)/segments)
				if land.kind(at.x,at.y)==4:
					print("Wet ",at)
					bad=true
				waypoints.append([at.x,at.y])
		waypoints.append(corners.back())
		if await walk_trail(world,world.street.player,"Twin "+key,waypoints):bad=true
	quit(int(bad))

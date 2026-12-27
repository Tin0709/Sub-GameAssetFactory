extends SceneTree
## Run with --rendering-method mobile --fixed-fps 60 --script .../check_step_support.gd
## Requires The Creek's local survey and Jade rig.
var failures:=0

func _initialize():
	run.call_deferred()

func check(ok:bool,label:String):
	if ok:return
	failures+=1
	push_error(label)

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 18:await process_frame
	var a=w.street.player
	var fit=w.step_support
	if not a or not fit or not fit.sample.is_valid():
		push_error("Missing player, rig or step adapter")
		quit(1)
		return
	var presenter=a.render_presenter
	for spot in [[276.5,-80.5],[885.,-35.],[617.,422.],[835.,645.],[217.,-120.],[214.,-138.],[654.,24.],[157.,14.]]:
		w.teleport(spot[0],spot[1])
		check(fit.offset==Vector3.ZERO,"Previous shelf carried through teleport")
		for i in 96:await physics_frame
		var p:Vector3=a.global_position
		check(a.is_on_floor() and presenter.current.actor==p,"Capsule or actor mismatch at "+str(p))
		var shift:Vector3=fit.offset
		check(shift.is_finite() and absf(shift.y)<=w.step_fit and Vector2(shift.x,shift.z).length()<=.065,"Excessive shift")
		var snap=presenter.current
		check((snap.rig.origin-a.skeleton.global_position).distance_to(shift)<.0002,"Rig displacement")
		for i in snap.world.size():
			var body=a.skeleton.global_transform*a.skeleton.get_bone_global_pose(i)
			check((snap.world[i].origin-body.origin).distance_to(shift)<.0003,"Non-rigid bone "+str(i))
		if spot[0] in [214.,654.,157.]:
			check(shift==Vector3.ZERO,"Bridge or farm lane moved")
			if spot[0]!=157.:check(not fit.on_field(a),"Bridge mistaken for height field")
			continue
		var gap:=INF
		for boot in fit.points:
			for e in boot:
				var pt:Vector3=snap.world[e[0]]*e[1]
				gap=minf(gap,pt.y-w.valley.visible_ground(pt.x,pt.z))
		print("STEP ",p," shift ",shift," gap ",gap)
		check(absf(gap)<.012,"Missed resting shelf at "+str(p))
	print("STEP failures=",failures)
	quit(int(failures>0))

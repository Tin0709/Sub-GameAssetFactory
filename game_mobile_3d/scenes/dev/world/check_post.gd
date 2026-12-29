extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	for key in preload("homestead.gd").CIVIC:
		if key=="Mill-M" and not w.street.plan.community:continue
		if "--select" in OS.get_cmdline_user_args() and not key in OS.get_cmdline_user_args():continue
		await tour(w,key)
		if failed:
			quit(1)
			return
		if w.street.plan.market.aged:w.cycle_state()
	quit()

var failed=false
func tour(w,key):
	var b=w.street.plan.yards.filter(func(row):return row[0]==key).front()[2]
	var player=w.street.player
	w.set_hour(1260)
	var route=[Vector2(0,10.5),Vector2(0,3.25),Vector2(2.5,2.88),Vector2(-3.8,2.91),Vector2(-.32,2.86),Vector2(-.32,-1.58),Vector2(-3.45,-1.58),Vector2(-3.45,-7.82)]
	if key.begins_with("Farm-"):
		route=[Vector2(0,11.),Vector2(0,2.8),Vector2(0,.3),Vector2(-1.18,0),Vector2(1.18,0),Vector2(0,-.73),Vector2(0,-2.35)]
	if key=="Farm-C":
		route=[Vector2(.11,16.41),Vector2(.42,15.27),Vector2(1.67,13.57),Vector2(2.5,11.73),Vector2(2.5,4.44),Vector2(2.5,1.77),Vector2(2.56,.5),Vector2(2.4,-.83),Vector2(.36,-.53),Vector2(-1.88,-.23),Vector2(-.49,.66),Vector2(2.4,.71),Vector2(2.5,4.11),Vector2(-1.,4.12),Vector2(-5.4,4.21)]
	if key=="Farm-G":
		route=[Vector2(0,10.5),Vector2(0,3.83),Vector2(-1.51,3.83),Vector2(-1.51,-3.32),Vector2(1.51,-3.32),Vector2(1.51,3.83),Vector2(0,3.83),Vector2(0,7.)]
	if key=="Six-P":
		route=[Vector2(0,10.5),Vector2(0,4.6),Vector2(-2.84,4.6),Vector2(2.84,4.6),Vector2(0,4.6),Vector2(0,.18),Vector2(-3.46,.18),Vector2(-3.46,-1.47),Vector2(-3.46,.18),Vector2(2.14,.18),Vector2(2.14,-1.47),Vector2(3.58,-1.47),Vector2(3.58,1.29),Vector2(3.58,.18),Vector2(0,.18),Vector2(0,6.45)]
	if key=="Farm-S":
		route=[Vector2(0,10.5),Vector2(0,3.2),Vector2(0,.91),Vector2(-2.5,.66),Vector2(-2.5,-.71),Vector2(0,-.74),Vector2(2.43,-.64),Vector2(2.43,.85),Vector2(0,.85),Vector2(0,5.)]
	if key=="Park-S":
		route=[Vector2(0,20.),Vector2(0,10.22),Vector2(0,2.62)]
		for s in [-1,1]:
			for door in [4.51,9.54]:
				route.append_array([Vector2(s*door,2.62),Vector2(s*door,4.53),Vector2(s*door,2.62)])
			route.append_array([Vector2(0,2.62),Vector2(0,.06),Vector2(6.89*s,.06),
				Vector2(6.89*s,-5.35),Vector2(2.994*s,-5.35),Vector2(2.994*s,.06),Vector2(0,.06),Vector2(0,2.62)])
		route.append_array([Vector2(0,-5.21),Vector2(0,-12.3)])
	if key=="Park-L":
		route=[Vector2(0,11.),Vector2(0,3.22),Vector2(-3.53,3.22),Vector2(-1.23,3.22),Vector2(-1.23,.81),Vector2(-6.56,.81),Vector2(-6.56,-1.2),Vector2(-1.14,-1.3),Vector2(-1.14,-3.04),Vector2(-4.14,-3.04),Vector2(0,-3.04),Vector2(0,-7.85),Vector2(0,-1.),Vector2(3.17,-1.),Vector2(3.22,-2.33),Vector2(5.52,-2.33),Vector2(5.52,.34),Vector2(2.,.34),Vector2(2.,3.26),Vector2(0,3.25),Vector2(0,8.9)]
	if key=="Mill-B":
		route=[Vector2(0,11.),Vector2(0,5.),Vector2(0,2.33),Vector2(-2.71,1.3),Vector2(-2.71,-1.),Vector2(-2.71,-2.6),Vector2(1.89,-2.6),Vector2(-2.71,-2.6),Vector2(-2.71,-.4),Vector2(2.44,-.4),Vector2(2.44,1.73),Vector2(0,1.73),Vector2(0,5.)]
	if key=="Six-W":
		route=[Vector2(0,13.),Vector2(0,1.62),Vector2(-2.28,1.62),Vector2(-1.65,.05),Vector2(1.47,.05),Vector2(1.63,1.06),Vector2(0,1.12),Vector2(0,5.6),Vector2(5.36,5.62),Vector2(5.36,-8.68),Vector2(1.3,-8.68),Vector2(.87,-10.27),Vector2(-1.2,-10.18),Vector2(-1.55,-5.52)]
	if key=="Mill-Y":
		route=[Vector2(-7.6,31.),Vector2(-7.6,22.),Vector2(-7.6,11.),Vector2(-7.6,3.58),Vector2(-5.58,3.58),Vector2(-3.12,3.58),Vector2(4.,3.58),Vector2(8.51,3.47),Vector2(8.51,-4.64),Vector2(-2.8,-4.64),Vector2(-8.52,-4.64),Vector2(-8.52,-2.4),Vector2(-2.81,-2.42),Vector2(8.59,-2.46),Vector2(8.61,4.),Vector2(.3,4.),Vector2(.3,8.5)]
	if key=="Pond-F":
		route=[Vector2(0,10.5),Vector2(0,4.32),Vector2(0,1.31),Vector2(-1.68,1.22),Vector2(-1.55,-1.37),Vector2(1.75,-1.43),Vector2(1.18,.28),Vector2(1.62,1.23),Vector2(0,.68),Vector2(0,-1.63),Vector2(0,-4.76),Vector2(0,-9.68),Vector2(0,-15.5),Vector2(-1.62,-15.56),Vector2(0,-15.5)]
	if key=="Camp-A":
		route=[Vector2(0,13),Vector2(0,6.5),Vector2(0,4.2),Vector2(0,2),Vector2.ZERO,Vector2(-1.2,0),Vector2(-1.85,-1.35),Vector2(-1.2,0),Vector2.ZERO,Vector2(1.4,0),Vector2(2.8,0),Vector2(2.8,1.65),Vector2(1.4,1.65),Vector2(0,2),Vector2(0,6.5)]
	if key=="Camp-W":
		route=[Vector2(0,13),Vector2(0,6),Vector2(0,2.55),Vector2.ZERO]
		for x in [-3.11,-1.21,1.59,3.11]:
			route.append_array([Vector2(x,0),Vector2(x,-1.89 if x<0 else -1.29),Vector2(x,0)])
		route.append_array([Vector2(1.8,1.46),Vector2(0,1.46),Vector2(-1.8,1.46),Vector2(0,1.46),Vector2(0,6)])
	if key=="Camp-S":
		route=[Vector2(-21.5,0),Vector2(-15.,0),Vector2(-10.,0),Vector2(-6.,0),Vector2(-4.77,0),Vector2(-4.77,2.33),Vector2(-3.18,2.67),Vector2(-2.,2.33),Vector2(-1.51,-2.21),Vector2(-3.18,-2.67),Vector2(-4.77,-2.21),Vector2(-1.53,-2.21),Vector2(0,-2.43),Vector2(1.62,-1.06),Vector2(4.96,-1.04),Vector2(1.56,-1.06),Vector2(1.52,1.37),Vector2(3.68,2.38),Vector2(0,2.41),Vector2(0,5.77),Vector2(-1.15,13.)]
	if key=="Camp-H":
		route=[Vector2(1,26),Vector2(1,22),Vector2(-1,18),Vector2(-1,14),Vector2(0,9.5),Vector2(0,6.4),Vector2(0,3.13),Vector2(0,-1.45),Vector2(1.88,-1.43),Vector2(1.88,1.25),Vector2(5.98,1.25),Vector2(5.98,-3.54),Vector2(0,-3.54),Vector2(-5.98,-3.54),Vector2(-5.98,1.25),Vector2(0,1.25),Vector2(-1.94,1.25),Vector2(-1.94,-1.23),Vector2(0,-1.23),Vector2(0,6.3),Vector2(0,9.5)]
	if key=="Camp-L":
		route=[Vector2(-2.,16.),Vector2(-1.,12.),Vector2(0,7.5),Vector2(0,4.79),Vector2(0,1.69),Vector2(-2.68,1.86),Vector2(-2.68,0),Vector2(-2.68,-1.38),Vector2(0,-1.38),Vector2(0,-2.29),Vector2(2.67,-1.41),Vector2(2.67,0),Vector2(2.39,1.74),Vector2(0,1.69),Vector2(0,4.79),Vector2(0,7.5),Vector2(-1.,12.),Vector2(-2.,16.)]
	if key=="Slate-P":
		route=[Vector2(0,7.5),Vector2(0,3.),Vector2(0,1.74),Vector2(-1.51,1.06),Vector2(-1.51,-1.39),Vector2(-3.43,-1.39),Vector2(-3.51,-.48),Vector2(-3.43,-1.39),Vector2(2.69,-1.58),Vector2(3.76,-1.67),Vector2(3.67,.83),Vector2(3.67,2.64),Vector2(4.52,2.64),Vector2(4.52,5.69),Vector2(4.52,7.5)]
	if key=="Slate-Q":
		route=[Vector2(0,6.45),Vector2(0,4.91),Vector2(0,2.04),Vector2(0,.04),Vector2(-1.17,.04),Vector2(-1.17,-.85),Vector2(-3.44,-.85),Vector2(0,-.85),Vector2(3.32,-1.287),Vector2(1.42,-.95),Vector2(1.42,.82),Vector2(0,.82),Vector2(0,5.83)]
	if key=="Pine-R":
		route=[Vector2(0,11.),Vector2(0,4.9),Vector2(0,2.9),Vector2(-2.11,2.12),Vector2(-1.6,.27),Vector2(.15,-1.83),Vector2(1.91,-1.81),Vector2(1.71,1.98),Vector2(0,2.73)]
	if key=="Mill-L":
		route=[Vector2(2.4,20.),Vector2(2.35,10.73),Vector2(2.29,4.17),Vector2(-2.59,4.21),Vector2(-1.55,2.99),Vector2(2.36,3.11),Vector2(2.36,.71),Vector2(-.97,.59),Vector2(-1.46,-1.65),Vector2(2.38,-1.65),Vector2(2.37,-3.99),Vector2(2.38,-1.65),Vector2(0,-1.65),Vector2(0,-4.42),Vector2(-2.31,-4.43),Vector2(0,-4.32),Vector2(0,-8.15)]
	if key=="Main-B":
		route=[Vector2(0,7.67),Vector2(0,3.4),Vector2(1.5,3.41),Vector2(1.59,1.35),Vector2(.155,1.28),Vector2(0,.74),Vector2(-2.347,.74),Vector2(0,.74),Vector2(0,-1.41),Vector2(2.26,-1.41),Vector2(2.26,-2.85),Vector2(2.26,-1.41),Vector2(0,-1.41),Vector2(0,-3.34),Vector2(-1.34,-3.5),Vector2(0,-3.34),Vector2(0,-7.29)]
	if key=="Main-W":
		route=[Vector2(0,10.6),Vector2(0,4.1),Vector2(-4.52,4.1),Vector2(-4.52,-1.88),Vector2(.0,-1.88),Vector2(4.39,-1.88),Vector2(4.39,4.1),Vector2(0,4.1),Vector2(0,-4.71),Vector2(0,-8.61)]
	if key=="Mill-D":
		route=[Vector2(0,12.2),Vector2(0,2.),Vector2(-4.64,2.),Vector2(-6.16,2.),Vector2(-6.16,-2.21),Vector2(-6.16,2.),Vector2(-4.63,2.),Vector2(1.12,2.),Vector2(1.12,-2.21),Vector2(4.72,-2.21),Vector2(1.41,-2.21),Vector2(1.41,-7.82)]
	if key=="Maple-H":
		route=[Vector2(0,9.7),Vector2(0,3.22),Vector2(-3.43,3.22),Vector2(-3.43,1.97),Vector2(0,1.97),Vector2(0,3.22),Vector2(4.19,3.22),Vector2(6.,3.22),Vector2(6.,-2.37),Vector2(6.,3.22),Vector2(0,3.22),Vector2(0,-2.8),Vector2(-2.76,-2.8),Vector2(0,-2.8),Vector2(0,-6.48)]
	if key=="Mill-G":
		route=[Vector2(-7,11.5),Vector2(-7,3.3),Vector2(-5.67,3.3),Vector2(-5.67,-3.2),Vector2(-5.67,3.3),Vector2(-.53,3.3),Vector2(-.53,9.),Vector2(-.53,-3.6),Vector2(6.25,-3.6),Vector2(6.25,9.5),Vector2(6.25,2.7),Vector2(3.,2.7),Vector2(3.,-8.7)]
	var paths=b.walk_routes() if b.has_method("walk_routes") else [route]
	for i in paths.size():
		await round_trip(w,b,player,key,paths[i],i)
		if failed:return

func round_trip(w,b,player,key,route,index_route):
	for phase in 2:
		if w.street.plan.market.aged!=(phase==1):w.cycle_state()
		var start=b.to_global(Vector3(route[0].x,0.,route[0].y))
		w.teleport(start.x,start.z)
		for i in 12:await physics_frame
		player.scripted_input=true
		player.requested_run=true
		var view=OS.get_cmdline_user_args()
		var record="--photos" in view and DisplayServer.get_name()!="headless"
		if record:
			w.set_hour(1260 if phase else 1050)
			w.street.zoom=.49
			w.street.orbit=b.rotation.y+.41+(0. if "--same-angle" in view else phase*PI)
		var index=index_route*100
		var tread_mask=0
		var wet=0
		var max_gap=0.
		for v in route:
			var dest=b.to_global(Vector3(v.x,0,v.y))
			var arrived=false
			# A 30 m factory aisle exceeds the former 205-frame budget.
			var distance=Vector2(dest.x-player.position.x,dest.z-player.position.z).length()
			for step in maxi(205,ceili(distance*19.)+50):
				var diff=dest-player.position
				var d=Vector2(diff.x,diff.z)
				if d.length()<.16:
					arrived=true
					break
				player.requested_direction=d.normalized()
				await physics_frame
				if key=="Pond-F":
					var dock=preload("pond_walk.gd")
					var feet=player.position
					var run=feet.z-dock.CENTER.y
					if run>=3.904 and run<dock.HEAD:
						tread_mask|=1<<floori((run-3.904)/dock.RUN)
					if run>=3.904:
						var gap=absf(feet.y-w.spawn_height(feet.x,feet.z))
						max_gap=maxf(max_gap,gap)
						if w.wading.active or w.submerged(feet.x,feet.z):wet+=1
			if not arrived:
				print(key," BLOCKED ",phase," ",v," from ",b.to_local(player.position))
				failed=true
				return
			player.requested_direction=Vector2.ZERO
			for i in 6:await physics_frame
			if record:
				for i in 10:await process_frame
				await RenderingServer.frame_post_draw
				var img=root.get_texture().get_image()
				assert(img.save_jpg(view[0].path_join("%s-%d-%02d.jpg"%[key,phase,index]),.92)==OK)
				if key=="Slate-P" and v==Vector2(2.69,-1.58) and "--press-orbit" in view:
					var start_angle=w.street.orbit
					for step in range(1,13):
						w.street.orbit=start_angle+TAU*step/12.
						for settle in 12:await process_frame
						await RenderingServer.frame_post_draw
						var frame=root.get_texture().get_image()
						assert(frame.save_jpg(view[0].path_join("bay-%d-%02d.jpg"%[phase,step]),.92)==OK)
					w.street.orbit=start_angle
				index+=1
			if key=="Pine-T" and v.y<3.4 and absf(b.to_local(player.position).y-10.5)>.095:
				print("BLOCKED missing deck ",phase," ",v," ",player.position)
				failed=true
				return
			if key=="SV-T" and index_route==3:
				var expected=6. if v.y>7.79 else 0.
				if absf(b.to_local(player.position).y-expected)>.18:
					print("BLOCKED stair height ",phase," ",v," ",b.to_local(player.position))
					failed=true
					return
			if key=="Pond-F" and v.y< -10.:
				if absf(player.position.y+1.35)>.08:
					print(key," BELOW DECK ",phase," ",v," ",player.position)
					failed=true
					return
			# Side exits can be near z=0 yet outside a wide industrial building.
			var interior=absf(v.x)<b.width-.3 and absf(v.y)<b.depth-.3
			if (interior and not b.cut) or b.aged!=(phase==1):
				print(key," visibility mismatch ",phase," at ",v)
				failed=true
				return
		player.scripted_input=false
		if key=="Pond-F":
			print("DOCK ",phase," treads ",tread_mask," wet frames ",wet," peak height difference ",max_gap)
			if wet!=0 or tread_mask!=(1<<preload("pond_walk.gd").LENGTH)-1 or max_gap>.42:
				failed=true
				return
		print(key," WALK ",phase," ",route.size()," points")
		route.reverse()

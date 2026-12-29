extends "check_glade.gd"
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var plot=w.street.plan.get_node("Hale family plot")
	var v=w.valley
	for row in plot.ROWS:
		var center=plot.position+Vector3(row[0],0,row[1])
		for dx in [-.24,.24]:
			for dz in [-.44,.44]:
				if v.ground(center.x+dx,center.z+dz)!=v.ground(center.x,center.z):
					print("HALE uneven marker ",center)
					quit(1)
					return
	if v.ground(-697.5,713.5)!=v.ground(-695.5,713.5):
		print("HALE uneven doorway")
		quit(1)
		return
	var full="town" in OS.get_cmdline_user_args()
	var lane=[]
	for road in v.survey.lanes:
		if road[-2]==-700 and road[-1]==706:
			for i in range(0,road.size(),2):
				if full or road[i+1]>=420:lane.append([road[i],road[i+1]])
	if lane.size()<50:
		print("HALE survey missing")
		quit(1)
		return
	lane.pop_back()
	lane.append_array([[-696.5,709.],[-696.5,714.],[-696.5,717.5],[-697.4,719.],[-697.5,722.]])
	var span=0.
	for i in range(1,lane.size()):
		span+=Vector2(lane[i][0]-lane[i-1][0],lane[i][1]-lane[i-1][1]).length()
	if full and span<825.:
		print("HALE shortened road ",span)
		quit(1)
		return
	print("HALE metres ",span)
	if "short" in OS.get_cmdline_user_args():lane=lane.slice(-10)
	w.teleport(lane[0][0],lane[0][1])
	for j in 15:await physics_frame
	var p=w.street.player
	p.scripted_input=true
	for phase in 2:
		if plot.layers.story.visible!=(phase==0):
			print("HALE flowers out of phase")
			quit(1)
			return
		if not await traverse(w,p,lane,false,"HALE "+str(phase)):
			quit(1)
			return
		p.requested_direction=Vector2.ZERO
		lane.reverse()
		if phase==0:
			w.cycle_state()
			w.set_hour(1260)
			for j in 15:await physics_frame
	print("HALE PASS")
	quit()

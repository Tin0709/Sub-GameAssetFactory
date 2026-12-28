extends "check_glade.gd"
## High Meadow ford to the east woods. Use -- cells for just the survey
## and the generated stands. The default adds a continuous Jade round trip.
const FORD=[
	Vector2(665.5,390.5),Vector2(675.5,390.5),Vector2(682.5,390.5),
	Vector2(688.5,391.5),Vector2(691.5,391.5),Vector2(697.5,391.5)]
const END_X=826

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var v=world.valley
	var ok=check_ford(v)
	var trail=soil_line(v)
	if trail.is_empty():
		quit(1)
		return
	var ford=FORD.duplicate()
	if not check_verge(v,ford+trail.slice(1)):ok=false
	if "cells" not in OS.get_cmdline_user_args():
		var jade=world.street.player
		world.teleport(ford.front().x,ford.front().y)
		for i in 12:await physics_frame
		jade.scripted_input=true
		# Deerlick checks collision residency and sole height every frame.
		# Require a wet crossing each way, and dry feet on the climb.
		for back in [false,true]:
			var leg="Hemlock west" if back else "Hemlock east"
			var reached=true
			for wet in ([false,true] if back else [true,false]):
				if not await traverse(world,jade,ford if wet else trail,wet,leg+(" ford" if wet else " trail")):
					reached=false
					break
			jade.requested_direction=Vector2.ZERO
			jade.requested_run=false
			for i in 10:await physics_frame
			var end=ford.back() if back else trail.back()
			var here=Vector2(jade.position.x,jade.position.z)
			if not reached or here.distance_to(end)>.5 or not jade.is_on_floor() or v.kind(here.x,here.y)!=9:
				print(leg," arrival ",jade.position," expected ",end," grounded ",jade.is_on_floor())
				ok=false
				break
			ford.reverse()
			trail.reverse()
		jade.scripted_input=false
	quit(int(not ok))

func check_ford(v):
	# Test all six east-west profiles, including the middle of the ford
	# where Jade turns slightly downstream before stepping up onto dirt.
	var ok=true
	var worst=0.
	for z in range(387,393):
		var banks=0
		var previous=9
		for x in range(660,704):
			var k=v.kind(x,z)
			var y=v.ground(x,z)
			var rise=absf(y-v.ground(x-1,z))
			worst=maxf(worst,rise)
			if rise>.501 or k not in [4,9]:
				print("HEMLOCK ford ",Vector2i(x,z)," step ",rise," kind ",k)
				ok=false
			if k!=previous:banks+=1
			previous=k
			if k==4:
				var px=3*v.index(x,z)
				var depth=roundf((v.land[px+2]-128.)/34.)*.5-.05
				if v.land[px+1]==0 or depth<=0. or depth>.5:
					print("HEMLOCK unexpected water ",Vector2i(x,z)," depth ",depth)
					ok=false
		if banks!=2 or v.kind(682,z)!=4 or v.kind(673,z)!=9 or previous!=9:
			print("HEMLOCK disconnected ford z ",z," bank changes ",banks)
			ok=false
	print("HEMLOCK six ford rows max step ",worst)
	return ok

func soil_line(v):
	# The narrow walking path is absent from survey.lanes. Take the last
	# row above the wide ford apron, then follow the actual raster. Where
	# the shoulder widens, aim halfway between the two grass edges.
	var path=[FORD.back(),Vector2(700.5,393.5),Vector2(701.5,393.5)]
	for x in range(702,END_X+1):
		var rows=[]
		for z in range(394,435):
			if v.kind(x,z)==9:rows.append(z)
		if rows.is_empty() or rows.size()>3 or rows.back()-rows.front()+1!=rows.size():
			print("HEMLOCK missing or split dirt at x ",x," rows ",rows)
			return []
		# A shoulder can widen on the outside of a turn. Keep walking
		# on dry soil instead of following the new edge out and back.
		var mid=(rows.front()+rows.back()+1)*.5
		var prev=path.back().y
		var next=Vector2(x+.5,clampf(mid,prev-1.,prev+1.))
		if next.y<rows.front()+.5 or next.y>rows.back()+.5:
			print("HEMLOCK lost trail ",path.back()," to ",next)
			return []
		path.append(next)
	for p in path:
		if v.kind(p.x,p.y)!=9:
			print("HEMLOCK missing dry approach ",p)
			return []
	print("HEMLOCK path ",path.front()," to ",path.back()," stations ",path.size())
	return path

func check_verge(v,path):
	var nearest=INF
	var ok=true
	for x in range(650,850,50):
		for z in [350,400]:
			var key=Vector2i(x,z)
			if not v.flora.stands.has(key):
				print("HEMLOCK missing stand ",key)
				ok=false
				continue
			for tree in v.flora.stands[key]:
				var at=Vector2(tree.origin.x,tree.origin.z)
				var gap=INF
				for i in range(1,path.size()):
					var foot=Geometry2D.get_closest_point_to_segment(at,path[i-1],path[i])
					gap=minf(gap,at.distance_to(foot))
				nearest=minf(nearest,gap)
				if gap<2.999:
					print("HEMLOCK root ",at," distance ",gap)
					ok=false
			for rock in v.flora.outcrops.get(key,[]):
				if rock_on_path(v,rock):ok=false
	print("HEMLOCK nearest root to centreline ",nearest)
	return ok

func rock_on_path(v,t):
	# Project the rotated 2.18 x 1.66 m collision used by grove.trunks_for.
	# A ledge rooted beyond the shoulder can still overlap a dirt cell.
	var hull=PackedVector2Array()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var p=t*Vector3(1.09*corner.x,0.,.83*corner.y)
		hull.append(Vector2(p.x,p.z))
	var bounds=Rect2(hull[0],Vector2.ZERO)
	for pt in hull:bounds=bounds.expand(pt)
	for x in range(maxi(660,floori(bounds.position.x)),mini(END_X+1,ceili(bounds.end.x))):
		for z in range(maxi(387,floori(bounds.position.y)),mini(435,ceili(bounds.end.y))):
			if v.kind(x,z)!=9 and not (x<704 and z<=392):continue
			var tile=PackedVector2Array([Vector2(x,z),Vector2(x+1,z),Vector2(x+1,z+1),Vector2(x,z+1)])
			if not Geometry2D.intersect_polygons(hull,tile).is_empty():
				print("HEMLOCK ledge ",t.origin," on ",Vector2i(x,z))
				return true
	return false

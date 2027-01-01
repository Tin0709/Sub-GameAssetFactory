extends "check_swing.gd"
## Layout QA only. A second wagon with a pivoting front axle follows a
## compact tractor past the parked bin. No player or vehicle simulation.
const TURN=preload("mercer_turn.gd")
const R=TURN.RADIUS
const AIM=.52
const HUB=TURN.HUB
var space
var terrain
var query=PhysicsShapeQueryParameters3D.new()
var crop={}
var bumps={}
var obstacles={}
var poses=0
var peak_draw=0.
var peak_steer=0.

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	w.teleport(239.,-303.)
	for j in 18:await physics_frame
	space=w.get_world_3d().direct_space_state
	terrain=w.valley
	query.exclude=[w.street.player.get_rid()]
	query.collision_mask=1
	if not w.street.plan.has_node("Mercer grain wagon"):
		print("MERCER missing wagon")
		quit(1)
		return
	for hand in [-1,1]:passage(hand)
	print("MERCER poses ",poses," draw/steer deg ",rad_to_deg(peak_draw)," ",rad_to_deg(peak_steer)," crop ",crop.size()," ",crop.keys().slice(0,24)," uneven ",bumps.size()," ",bumps.keys().slice(0,5)," collisions ",obstacles)
	var ok=crop.is_empty() and bumps.is_empty() and obstacles.is_empty() and poses>1200
	quit(0 if ok else 1)

func passage(hand):
	var a=AIM
	var f=Vector2.UP.rotated(a)
	var axle=HUB-f*(R*sqrt(3.)+2.)
	var steer=axle-f*3.78
	var rear=steer-f*2.46
	# Two 60-degree reverse curves bring the path back onto the same lane.
	for arc in [[2.,0.],[R*PI/3.,-hand*PI/3.],[R*5.*PI/3.,hand*5.*PI/3.],[R*PI/3.,-hand*PI/3.],[9.,0.]]:
		var n=ceili(arc[0]/.06)
		for i in n:
			var da=arc[1]/n
			axle+=Vector2.UP.rotated(a+da*.5)*arc[0]/n
			a+=da
			f=Vector2.UP.rotated(a)
			var hitch=axle-f*1.6
			var bar=(hitch-steer).normalized()
			steer=hitch-2.18*bar
			var axis=(steer-rear).normalized()
			rear=steer-2.46*axis
			var center=(steer+rear)*.5
			peak_draw=maxf(peak_draw,absf(f.angle_to(bar)))
			peak_steer=maxf(peak_steer,absf(axis.angle_to(bar)))
			envelope("tractor",axle+f*.95,f,1.22,2.4,2.9)
			envelope("wagon",center,axis,1.25,2.07,2.5)
			envelope("chute",center+axis.orthogonal()*1.36,axis,.29,.57,1.54)
			envelope("tongue",(hitch+steer)*.5,bar,.43,1.1,.8)
			envelope("steering",steer,bar,1.14,.45,.92)
			poses+=1

func envelope(id,c,f,width,length,height):
	var box=BoxShape3D.new()
	box.size=Vector3(width*2.,height,length*2.)
	query.shape=box
	var side=-f.orthogonal()
	query.transform=Transform3D(Basis(Vector3.UP,atan2(-f.x,-f.y)),Vector3(c.x,height*.5-.39,c.y))
	if not space.intersect_shape(query,1).is_empty():obstacles[id]=c
	# Visit each metre cell touched by the oriented rectangle (four SAT axes).
	var ext=side.abs()*width+f.abs()*length
	for x in range(floori(c.x-ext.x),ceili(c.x+ext.x)):
		for z in range(floori(c.y-ext.y),ceili(c.y+ext.y)):
			var d=Vector2(x+.5,z+.5)-c
			if absf(d.dot(side))>width+.5*(absf(side.x)+absf(side.y)):continue
			if absf(d.dot(f))>length+.5*(absf(f.x)+absf(f.y)):continue
			if terrain.kind(x,z) not in [9,10]:crop[Vector2i(x,z)]=id
			if terrain.ground(x,z)!=-.5:bumps[Vector2i(x,z)]=id

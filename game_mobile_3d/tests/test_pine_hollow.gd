extends SceneTree
## --headless --audio-driver Dummy --fixed-fps 60 --script res://tests/test_pine_hollow.gd
const Plan=preload("res://scenes/dev/map_and_gameplay/hollow_layout.gd")
var app
var actor
var failures:=0
var crossings:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	if ok:return
	failures+=1
	push_error(msg)

func ticks(n:int)->void:
	for i in n:await physics_frame

func travel(route:Array,label:String)->void:
	var start:Vector2=route[0]
	actor._reset_map_actor_at(Vector3(start.x,.003,start.y),0.)
	actor.scripted_input=true
	actor.requested_run=true
	actor.requested_direction=Vector2.ZERO
	await ticks(6)
	for goal:Vector2 in route.slice(1):
		var gap:=goal-Vector2(actor.position.x,actor.position.z)
		var budget:=ceili(gap.length()*60./7.)+24
		while budget>0 and gap.length()>.18:
			actor.requested_direction=gap.normalized()
			await physics_frame
			if absf(actor.position.y)>.09 or actor.active_clip.begins_with("Jump"):
				check(false,label+" lost ground "+str(actor.position))
				return
			gap=goal-Vector2(actor.position.x,actor.position.z)
			budget-=1
		if gap.length()>.18:
			check(false,label+" blocked "+str(actor.position)+" to "+str(goal))
			return
	actor.requested_direction=Vector2.ZERO
	crossings+=1

func run()->void:
	app=load("res://scenes/dev/map_and_gameplay/MapAndGameplay.tscn").instantiate()
	app.include_town=true
	root.add_child(app)
	current_scene=app
	await ticks(18)
	actor=app.player
	check(app.loaded and app.town.ready and app.town.pieces>=75,"Town sources")
	check(app.town.rooms.size()==14 and app.town.doors.size()==30,"Town layout")
	for mesh:MeshInstance3D in app.town.world.find_children("*","MeshInstance3D",true,false):
		var aabb:AABB=mesh.global_transform*mesh.get_aabb()
		check(aabb.position.x>78.,"Town mesh extends into the forest "+str(mesh.get_path()))
	var mobs=app.get_node("Zombies")
	check(mobs.living()==0,"No automatic wave")
	await travel([Vector2.ZERO,Vector2(19,3),Vector2(36,0),Vector2(50,4)]+Plan.HIGHWAY.slice(0,7),"Highway")
	await travel([Vector2.ZERO,Vector2(19,3),Vector2(15,17),Vector2(24,30),Vector2(43,39)]+Plan.TRAIL.slice(0,7),"Back road")
	for room in app.town.rooms:
		if not room.has("name"):continue
		var r:Rect2=room.rect
		var mid:=r.get_center()
		app.town.reveal(Vector3(mid.x,0,mid.y),app.ARM,false)
		check(not room.top.visible,"Inside cutaway "+room.name)
		app.town.reveal(Vector3.ZERO,app.ARM,false)
		check(room.top.visible,"Restored exterior "+room.name)
		for door in app.town.doors:
			var at:=Vector2(door.x,door.z)
			if not r.grow(.02).has_point(at):continue
			var offset:=Vector2(1.15,0) if absf(at.x-mid.x)>r.size.x*.5-.01 else Vector2(0,1.15)
			await travel([at-offset,at+offset],room.name)
	actor.scripted_input=false
	app.town_button.pressed.emit()
	await ticks(10)
	check(actor.position.distance_to(Plan.ARRIVAL)<.15,"Street shortcut")
	app._start_wave()
	await ticks(115)
	check(mobs.living()==8,"Town wave")
	for zombie in mobs.get_children():
		for box in app.town.bounds:
			check(not box.has_point(zombie.position+Vector3.UP*.4),"Embedded zombie")
	var trigger:=InputEventMouseButton.new()
	trigger.button_index=MOUSE_BUTTON_LEFT
	trigger.pressed=true
	trigger.position=root.get_visible_rect().size*.5
	root.push_input(trigger,true)
	await ticks(95)
	trigger.pressed=false
	root.push_input(trigger,true)
	print("HOLLOW shots ",actor.rifle.shots," remaining ",mobs.living())
	check(actor.rifle.shots>0 and mobs.living()<8,"Street firefight")
	app._restart()
	await ticks(10)
	check(mobs.living()==0 and actor.position.length()<.1,"Clear and return to the woods")
	app.queue_free()
	await ticks(6)
	print("HOLLOW routes=",crossings," failures=",failures)
	quit(1 if failures else 0)

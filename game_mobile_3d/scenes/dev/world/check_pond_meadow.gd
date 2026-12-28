extends "check_trail.gd"
## West Pond. Exercise the real Jade controller, including the turn at the
## far end of each route. Only the east crossing may enter shallow water.
const WEST=[
	Vector2(-501.5,312.5),Vector2(-514.5,315.5),Vector2(-523.5,321.5),
	Vector2(-532.5,327.5),Vector2(-537.5,334.5),Vector2(-532.5,340.5),
	Vector2(-522.5,344.5),Vector2(-513.5,349.5),Vector2(-501.5,355.5),
	Vector2(-489.5,360.5)]
const EAST=[
	Vector2(-448.5,308.5),Vector2(-448.5,317.5),Vector2(-448.5,320.5),
	Vector2(-448.5,327.5),Vector2(-444.5,333.5)]

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var world=current_scene
	var jade=world.street.player
	var failed=false
	for east in [false,true]:
		var route=(EAST if east else WEST).duplicate()
		var shore="east" if east else "west"
		world.teleport(route[0].x,route[0].y)
		for i in 12:await physics_frame
		jade.scripted_input=true
		for way in ["out","back"]:
			if not await travel(world.valley,jade,route,east,shore+" "+way):
				failed=true
				break
			route.reverse()
		jade.requested_direction=Vector2.ZERO
		jade.requested_run=false
		jade.scripted_input=false
	quit(int(failed))

# Read both live collision grids as Jade crosses the tile boundary.
# The visual voxel top can differ from the averaged physics corners.
func seam(v):
	for key in [Vector2i(-550,300),Vector2i(-550,350)]:
		var body=v.hits.get(key)
		if not is_instance_valid(body) or body.get_child_count()==0:
			print("POND missing seam tile ",key)
			return false
		var grid=body.get_child(0).shape
		if not grid is HeightMapShape3D or grid.map_width!=51 or grid.map_depth!=51:
			print("POND invalid height grid ",key)
			return false
		var samples=grid.map_data
		for x in range(-515,-508):
			var expected=0.
			for dx in [-.5,.5]:
				for dz in [-.5,.5]:expected+=.25*v.ground(x+dx,350.+dz)
			var actual=samples[(350-key.y)*51+x-key.x]
			if not is_equal_approx(actual,expected):
				print("POND seam ",key," x ",x," collision ",actual," survey ",expected)
				return false
	return true

func travel(v,jade,route,east,label):
	var here=Vector2(jade.position.x,jade.position.z)
	var frames=0
	var worst=0.
	var wet_frames=0
	var crossed=false
	for dest in route:
		var budget=60+ceili(here.distance_to(dest)*22.)
		while here.distance_to(dest)>=.2:
			jade.requested_run=true
			jade.requested_direction=here.direction_to(dest)
			var previous=here
			await physics_frame
			frames+=1
			budget-=1
			here=Vector2(jade.position.x,jade.position.z)
			var key=Vector2i((here/50.).floor())*50
			var ground=v.ground(here.x,here.y)
			var gap=absf(jade.position.y-ground)
			worst=maxf(worst,gap)
			# Allow a full block of step smoothing. Detect a missing floor,
			# stalled player or reset to the last safe point independently.
			if budget<=0 or gap>1.05 or here.distance_to(previous)>1.5 or not v.hits.has(key):
				print("POND ",label," blocked ",jade.position," toward ",dest," loaded ",v.hits.has(key),
					" ground ",ground," worst ",worst," budget ",budget)
				return false
			if not east and not crossed and ((previous.y<350.)!=(here.y<350.)):
				if not seam(v):return false
				crossed=true
			if v.kind(here.x,here.y)==4:
				wet_frames+=1
				var i=3*v.index(here.x,here.y)
				var face=ground+.5*roundf((v.land[i+2]-128.)/34.)
				if not east or v.land[i+1]!=0 or not is_equal_approx(ground,-2.5) or not is_equal_approx(face,-2.):
					print("POND ",label," unexpected water ",jade.position," bed ",ground," face ",face," worst ",worst)
					return false
				if floori(here.x)==-449 and here.y>=319. and here.y<322.:crossed=true
	jade.requested_direction=Vector2.ZERO
	jade.requested_run=false
	for i in 10:await physics_frame
	here=Vector2(jade.position.x,jade.position.z)
	var dry=v.kind(here.x,here.y)!=4
	var arrived=here.distance_to(route.back())<.5 and jade.is_on_floor()
	print("POND ",label," frames ",frames," worst ",worst," wet ",wet_frames," crossed ",crossed,
		" end ",jade.position," dry ",dry," grounded ",jade.is_on_floor())
	return arrived and dry and crossed

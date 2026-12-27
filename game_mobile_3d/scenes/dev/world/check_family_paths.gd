extends "check_mill_block.gd"
## Test centre lines from the public sidewalk through each turn and onto
## the existing porch path. Drive a separate vehicle envelope to the pad.
const Fronts=preload("family_paths.gd")

func path_to(house,x,z):
	var pos=house.to_global(Vector3(x,0,z))
	return Vector2(pos.x,pos.z)

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	world=current_scene
	probe.shape=hull
	probe.collision_mask=1
	probe.exclude=[world.street.player.get_rid()]
	var visits=0
	var plan=world.street.plan
	for turn in 2:
		if plan.market.aged!=(turn==1):world.cycle_state()
		for row in plan.yards:
			var house=row[2]
			var key=house.address
			if not Fronts.LOTS.has(key):continue
			var data=Fronts.LOTS[key]
			var road=143. if key.begins_with("Elm") else 84.
			var distance=absf(row[1].y-road)-3.
			var drive=house.width+(1.79 if house.spec[7]=="car" else -.58)
			var door=house.entrance
			var x=drive if data[1]=="side" else door+2.59 if data[1]=="shift" else door
			var route=[path_to(house,x,distance-1.08)]
			if data[1] in ["side","shift"]:
				route.append(path_to(house,x,data[2]))
				route.append(path_to(house,door,data[2]))
			route.append(path_to(house,door,house.depth+house.spec[6][2]+1.25))
			await walk(route)
			section(key+" walk",route,1.04,.54,1.9)
			section(key+" drive",[path_to(house,drive,distance+1.),path_to(house,drive,house.depth+house.spec[6][2]+3.4)],2.11,4.8,1.9)
			visits+=1
	if visits!=2*Fronts.LOTS.size():failed+=1
	print("MILL west ",visits," front walks, ",count," swept positions, ",failed," failures")
	quit(int(failed>0))

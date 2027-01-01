extends SceneTree
## A survey page without Creek's terrain, streets or a private asset bundle.
## Exercise real placement and page settlement under two independent profiles.
const Cereal=preload("cereal.gd")
const Grove=preload("grove.gd")

func _initialize():
	var grove=Grove.new()
	grove.add_child(grove.overview)
	grove.sedge=3
	var land=PackedByteArray()
	land.resize(7500)
	var top=PackedFloat32Array()
	top.resize(2500)
	var key=Vector2i(-50,-50)
	for i in 2500:
		land[3*i]=4
		land[3*i+1]=1 if i%3==0 else 0
		land[3*i+2]=[158,162,192][i%3]
		top[i]=5.-[.45,.5,1.][i%3]
	var profile=preload("res://assets/graphics/biomes/creek_meadow.tres").duplicate()
	grove.map={"land":land,"top":top,"offset":key,"span":Vector2i(50,50),"mode":"Survey","compact_world":false,"cover_profile":profile}
	var failures=0
	var original={}
	var baseline=profile.cattail_height
	for trial in 2:
		if trial:
			profile.cattail_height=1.12
			profile.rush_tilt=0.
		var mesh=Cereal.rushes(true,profile.rush_tilt,profile.rush_fold)
		var folded=mesh.surface_get_arrays(0)
		var plain=Cereal.rushes(true,profile.rush_tilt).surface_get_arrays(0)
		if folded[Mesh.ARRAY_INDEX].size()!=plain[Mesh.ARRAY_INDEX].size():failures+=1
		if folded[Mesh.ARRAY_VERTEX].size()>=plain[Mesh.ARRAY_VERTEX].size():failures+=1
		if profile.rush_tilt>0. and folded[Mesh.ARRAY_NORMAL][0].is_equal_approx(folded[Mesh.ARRAY_NORMAL][1]):failures+=1
		print("RUSH vertices ",plain[Mesh.ARRAY_VERTEX].size()," -> ",folded[Mesh.ARRAY_VERTEX].size())
		var tallest=mesh.get_aabb().end.y
		var state=[{},0,0]
		for part in (5 if trial else 1):
			grove.seed_strip(key,state,10 if trial else 50)
		var counts=[0,0,0]
		for tr:Transform3D in state[0].get(17,[]):
			var p=tr.origin
			var h=p.y+tallest*tr.basis.y.length()-5.
			if absf(h-profile.cattail_height)>.071:failures+=1
			var i=floori(p.x)-key.x+50*(floori(p.z)-key.y)
			counts[i%3]+=1
			if trial:
				if not original.has(i) or absf(original[i]-h-(baseline-profile.cattail_height))>.001:failures+=1
			else:original[i]=h
		if counts.min()==0 or original.size()!=counts[0]+counts[1]+counts[2]:failures+=1
		print("RUSH trial ",trial," counts ",counts," errors ",failures)
	grove.free()
	quit(int(failures>0))

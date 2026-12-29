extends SceneTree
## Standalone CP14 survey and fixture regression. Run with --headless --audio-driver Dummy.
const ROOT="res://scenes/dev/world/cp14/"
const Asset=preload("landmarks.gd")
const County=preload("../../architecture/street_kit.gd")
const Valley=preload("../valley.gd")

func _init():
	call_deferred("check")

func check():
	var t=Valley.new()
	t.add_child(t.flora)
	t.flora.add_child(t.flora.overview)
	t.compact_world=true
	t.offset=Vector2i(-600,-450)
	t.span=Vector2i(1200,900)
	t.layout=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"layout.json"))
	t.file=FileAccess.open(ROOT+"land.bin",FileAccess.READ)
	t.land=t.read()
	t.top=t.read().to_float32_array()
	for chunk in 432:
		assert(t.read().size()==100*48)
		assert(t.read().size()>200*48)
		assert(t.read().size()==51*51*4)
	t.water_height=t.read().to_float32_array()
	t.deck=t.read().to_float32_array()
	t.plot_index=t.read()
	assert(t.file.get_position()==t.file.get_length())
	assert(t.layout.buildings.size()==92)
	for b in t.layout.buildings:
		var u=b.x-600.
		var v=b.z-450.
		var w=b.w*.5 if b.front in ["N","S"] else b.d*.5
		var d=b.d*.5 if b.front in ["N","S"] else b.w*.5
		for x in range(floori(u-w),ceili(u+w)):
			for z in range(floori(v-d),ceili(v+d)):
				assert(t.ground(x,z)==t.ground(u,v),str(b.id))
	for k in 40:assert(t.plot_index.has(k+1))
	var traces=0
	for category in ["asphalt","gravel","trail"]:
		for route in t.layout.roads[category]:
			var previous=NAN
			for j in range(1,route.points.size()):
				var a=Vector2(route.points[j-1][0]-600.,route.points[j-1][1]-450.)
				var b=Vector2(route.points[j][0]-600.,route.points[j][1]-450.)
				var steps=ceili(a.distance_to(b)*5.)
				for k in steps:
					var at=a.lerp(b,float(k)/steps)
					var idx=t.index(at.x,at.y)
					var level=t.top[idx] if is_nan(t.deck[idx]) else t.deck[idx]
					assert(is_nan(previous) or absf(previous-level)<=.5,str(at))
					previous=level
			traces+=1
	var p=County.new()
	p.add_child(p.solid)
	Asset.new().build(p,t)
	assert(p.frame==Transform3D.IDENTITY)
	var count=0
	for data in p.sectors.values():
		for i in range(0,data.size(),2):
			var at=data[i].origin
			assert(at.is_finite() and absf(at.x)<600. and absf(at.z)<450.)
			count+=1
	assert(count>500 and p.solid.get_child_count()>20)
	print("CP14 landmark check OK 92 pads / 40 plots / ",traces," paths / ",count," box parts / ",p.sectors.size()," sector bins / ",p.solid.get_child_count()," colliders")
	p.free()
	t.free()
	quit()


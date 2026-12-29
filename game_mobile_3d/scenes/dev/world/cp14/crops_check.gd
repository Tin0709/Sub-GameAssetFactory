extends SceneTree
## Godot --headless --audio-driver Dummy --script res://scenes/dev/world/cp14/crops_check.gd
## Validate the packed source rather than relying on Dummy GPU readback.
func _initialize():
	run.call_deferred()

func run():
	if not preload("places.gd").prepare_cache():
		push_error("CP14 land cache unavailable")
		quit(1)
		return
	var land=preload("../valley.gd").new()
	root.add_child(land)
	land.compact_world=true
	land.setup("World")
	var crops=preload("crops.gd").new()
	root.add_child(crops)
	var started=Time.get_ticks_usec()
	crops.build(null,land)
	var preparation=Time.get_ticks_usec()-started
	land.flora.finish_street_trees()
	var failures=0
	var kinds={}
	var roots=0
	var memory=0
	var bales=0
	var wake=0
	for id in land.layout.fieldsOrder:
		if crops.counts.get(id,0)==0:failures+=1
		var strip=land.layout.plots[id]
		kinds[strip.crop]=true
		var anchor=Vector3(strip.cx+land.offset.x,0.,strip.cz+land.offset.y)
		for aged in [false,true]:
			for step in crops.plots.size()+1:
				started=Time.get_ticks_usec()
				crops.refresh(anchor,aged,false)
				wake=maxi(wake,Time.get_ticks_usec()-started)
				if crops.waiting.is_empty():break
			if not crops.waiting.is_empty():failures+=1
			for patch in crops.plots:
				if patch.near and patch.far.visible:failures+=1
	for patch in crops.plots:
		var buffers=[patch.drill,patch.lodged] if patch.key=="corn" else [patch.drill]
		roots+=patch.drill.size()/16
		for data:PackedFloat32Array in buffers:
			memory+=data.size()*4
			for i in range(0,data.size(),16):
				var x=data[i+3]
				var z=data[i+11]
				if not anchored(land,x,data[i+7],z,[patch.key]):failures+=1
	for p in crops.orchards:
		if not anchored(land,p.x,p.y,p.z,["apple","pear"]):failures+=1
	for tile in land.flora.harvest.rolls.values():
		for bale in tile:
			bales+=1
			var p=bale.origin
			if not anchored(land,p.x,p.y,p.z,["hay"]):failures+=1
	crops.refresh(Vector3.ZERO,false,true)
	if not crops.plots.all(func(p):return p.far.visible and not p.near):failures+=1
	if crops.counts.size()!=40 or kinds.size()!=16 or crops.orchards.is_empty() or bales==0:failures+=1
	print("CP14 FIELD CHECK strips=",crops.counts.size()," kinds=",kinds.size()," sectors=",crops.plots.size(),
		" roots=",roots," trees=",crops.orchards.size()," rolls=",bales," bytes=",memory,
		" preparation_us=",preparation," max_refresh_us=",wake," failures=",failures)
	crops.queue_free()
	land.queue_free()
	await process_frame
	quit(0 if not failures else 1)

func anchored(land,x,y,z,expected):
	var index=land.index(x,z)
	var n=land.plot_index[index]
	if n==0 or land.top[index]!=y:return false
	return land.layout.plots[land.layout.fieldsOrder[n-1]].crop in expected

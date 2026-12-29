extends SceneTree
## Run --headless --audio-driver Dummy --script .../check_headlands.gd -- study
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	w.manual=true
	var v=w.valley
	var atlas:Image=v.mat.get_shader_parameter("survey").get_image()
	var pixels=atlas.get_data()
	var stems={}
	var bounds=Rect2i(Vector2i.ZERO,v.span)
	var width:int=v.span.x
	var height:PackedFloat32Array=v.top
	for group in v.flora.catalog.values():
		for species in [2,3]:
			for tree:Transform3D in group.get(species,[]):
				var pos=Vector2(tree.origin.x,tree.origin.z)-Vector2(v.offset)
				if not bounds.has_point(Vector2i(pos.floor())):continue
				var index=floori(pos.y)*width+floori(pos.x)
				if pixels[index*4]==19 and (pos-pos.floor()).distance_to(Vector2(.5,.5))<.0001:
					stems[index]=true
	var faults=0
	if v.mat.shader.code.contains("#define SEED_ROWS"):
		var soils=v.mat.get_shader_parameter("soil_tiles")
		for layer in [15,16]:
			var tile=soils.get_layer_data(layer)
			if tile.get_size()!=Vector2i(16,16):faults+=1
			for t in 16:
				if tile.get_pixel(0,t)!=tile.get_pixel(15,t):faults+=1
				if tile.get_pixel(t,0)!=tile.get_pixel(t,15):faults+=1
		var drills=[0,0]
		for i in height.size():
			if v.land[3*i]!=7:continue
			var along_x=v.land[3*i+2]>127
			drills[int(along_x)]+=1
			if pixels[i*4]!=7 or (pixels[i*4+2]>127)!=along_x:faults+=1
		if 0 in drills:faults+=1
		print("FIELDS maize Z/X ",drills," faults ",faults)
	var tested=0
	var edges=0
	var corners=0
	var roots=0
	for i in height.size():
		if pixels[4*i]!=19:continue
		tested+=1
		var cell=Vector2i(i%width,i/width)
		var code=int(pixels[i*4+3])
		if code==255:code=0
		if code>=160:
			faults+=1
			continue
		if (code&16)!=0:roots+=1
		if ((code&16)!=0)!=stems.has(i):faults+=1
		var mask=(code&15) if code>=32 else 0
		var tips=(code&15) if code<32 else [0,9,6,15][(code>>5)-1]
		var sides=0
		for side in 4:
			var direction=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN][side]
			var neighbor=cell+direction
			if bounds.has_point(neighbor):
				var index=neighbor.x+neighbor.y*width
				var kind=pixels[4*index]
				if height[i]==height[index] and kind in [0,1,7]:sides|=1<<side
		if sides!=mask:faults+=1
		if sides:edges+=1
		for c in 4:
			var x=c%2
			var y=c>>1
			if (sides&(1<<x)) or (sides&(4<<y)):continue
			var neighbor=cell+Vector2i(2*x-1,2*y-1)
			var expected=false
			if bounds.has_point(neighbor):
				var index=neighbor.x+neighbor.y*width
				expected=height[i]==height[index] and pixels[4*index] in [0,1,7]
			if expected:corners+=1
			if expected!=((tips&(1<<c))!=0):faults+=1
	print("FIELDS ",tested," tiles ",edges," edges ",corners," corners ",roots," trunks ",faults," faults")
	quit(int(faults!=0 or edges==0 or corners==0 or roots==0))

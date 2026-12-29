extends SceneTree
## Recover the ground pivot from the exact Evergreen packed transform.
## Exercise both sides of each terrain edge and both streaming schedules.
func _initialize():
	run.call_deferred()

# Changing a bloom belt may replace a blade exactly where a flower wins
# the cell. Everywhere else the non-flower records must remain identical.
func planting_delta(layer,a,b):
	var sites={}
	for groups in [a,b]:
		for id in groups:
			if layer.flower_stamp(id)<0:continue
			var buf=groups[id]
			var pivot=layer._bounds[id].get_center()
			for i in range(0,buf.size(),16):
				var x=buf[i+3]+buf[i]*pivot.x+buf[i+2]*pivot.z
				var z=buf[i+11]+buf[i+8]*pivot.x+buf[i+10]*pivot.z
				sites[Vector2i(floori(x),floori(z))]=true
	var other={}
	for groups in [a,b]:
		var seen={}
		for id in groups:
			if layer.flower_stamp(id)>=0:continue
			var buf=groups[id]
			for i in range(0,buf.size(),16):
				var tile=Vector2i(floori(buf[i+3]),floori(buf[i+11]))
				if id>=3 and id<=8 and sites.has(tile):continue
				seen[Vector3i(tile.x,tile.y,id)]=hash(buf.slice(i,i+16))
		if not other.is_empty() and seen!=other:return false
		other=seen
	return true

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	await process_frame
	var valley=w.valley
	var woods=valley.flora
	var layer=woods.viewer
	if not layer or not layer.blades:
		print("Requires private viewer, use -- study")
		quit(2)
		return
	var failed=0
	if layer.cover_profile and layer.cover_profile.block_planting and layer.cover_profile.flower_cast>0.:
		if not layer.print_flowers or not layer.tuft_map:
			quit(1)
			return
		for mat in [valley.mat,valley.park]:
			if not is_equal_approx(mat.get_shader_parameter("flower_cast"),layer.cover_profile.flower_cast):failed+=1
		for kind in 4:
			var stamp=layer.tuft_map.get_layer_data(49+kind)
			var area=0
			for y in 50:
				for x in 50:
					if stamp.get_pixel(x,y).b>.5:area+=1
			print("PETAL stamp ",kind," upper silhouette ",area)
			if area==0 or area==2500:failed+=1
	var cells=0
	var counts=[0,0,0,0]
	var cover={}
	var flowers={}
	var samples=0
	for x in range(500,700,50):
		for z in range(300,550,50):
			var cell=Vector2i(x,z)
			var before=[{},0,0]
			var whole=[{},0,0]
			var slices=[{},0,0]
			var recipe=layer.bloom_style
			layer.bloom_style=0
			woods.seed_strip(cell,before,50)
			layer.bloom_style=recipe
			woods.seed_strip(cell,whole,50)
			while slices[1]<50:woods.seed_strip(cell,slices,5)
			if hash(slices)!=hash(whole) or before[2]!=whole[2] or hash(before[0])!=hash(whole[0]):failed+=1
			cells+=1
			if whole.size()<4:continue
			var exclusive=layer.cover_profile and layer.cover_profile.block_planting
			if exclusive and not planting_delta(layer,before[3],whole[3]):failed+=1
			for id in whole[3]:
				var buf=whole[3][id]
				var idx=layer.flower_stamp(id)
				if idx<0 or idx>3:
					if not exclusive and hash(buf)!=hash(before[3].get(id,[])):failed+=1
					continue
				var b=layer._bounds[id]
				var anchor=b.get_center()
				anchor.y=b.position.y
				for i in range(0,buf.size(),16):
					counts[idx]+=1
					var pos=Vector3.ZERO
					for axis in 3:
						var j=i+4*axis
						pos[axis]=buf[j+3]+anchor.dot(Vector3(buf[j],buf[j+1],buf[j+2]))
					var k=valley.kind(pos.x,pos.z)
					cover[k]=cover.get(k,0)+1
					var gap=absf(pos.y-valley.ground(pos.x,pos.z))
					if not pos.is_finite() or gap>.002 or k in [9,10,11,12,13,15,4]:
						if failed<5:print("Root ",pos," land ",k," gap ",gap)
						failed+=1
					var meter=Vector2i(floori(pos.x),floori(pos.z))
					flowers[meter]=flowers.get(meter,0)+1
					if flowers[meter]>(1 if exclusive else 2):failed+=1
					samples+=1
	for count in counts:
		if count==0:failed+=1
	if "petal_hours" in OS.get_cmdline_user_args():
		var flowers_lit=layer._lighting._flower_materials
		if flowers_lit.is_empty():failed+=1
		var probe=0
		for east in [false,true]:
			w.lighting.east_west=east
			for m in range(0,1440,15):
				w.set_hour(m)
				var sun=w.lighting.sun
				var h=float(m)/60.
				var fade=smoothstep(8.,11.,h)*(1.-smoothstep(14.,17.5,h))
				for mat in flowers_lit:
					var ray=mat.get_shader_parameter("petal_sun")
					var tint=mat.get_shader_parameter("petal_sky_tint")
					var shade=mat.get_shader_parameter("petal_shadow_return")
					var broad=mat.get_shader_parameter("petal_open_return")
					var active=fade>0. and layer.petals!=layer.Petals.PLAIN
					var expected=Vector4.ZERO
					if active and ray.w>0. and w.look and w.look.active and w.camera.environment.sky==w.look.forest_sky and layer.cover_profile:
						var center=w.look.sky_key
						var weight=layer.Forest.flower_petal_sky_tint.x*layer.cover_profile.flower_sky_return
						if weight>0.:expected=Vector4(center.x,center.y,center.z,weight)
					if not tint.is_equal_approx(expected):failed+=1
					if not active:
						if ray!=Vector4.ZERO or shade!=0. or broad!=0.:failed+=1
					else:
						if not Vector3(ray.x,ray.y,ray.z).is_equal_approx(sun.global_basis.z):failed+=1
						if absf(shade-layer.Forest.flower_shadow_return*fade)>.0001:failed+=1
						if layer.petals==layer.Petals.SOFT:
							if absf(ray.w-layer.Forest.flower_sun_softness*fade*.52)>.0001:failed+=1
							if absf(broad-layer.Forest.flower_open_return)>.0001:failed+=1
					probe+=1
		w.set_hour(720)
		layer.sync_petals(w.lighting,0.)
		for mat in flowers_lit:
			if mat.get_shader_parameter("petal_sun")!=Vector4.ZERO:failed+=1
			if mat.get_shader_parameter("petal_sky_tint")!=Vector4.ZERO:failed+=1
		print("PETAL hours ",probe," response ",layer.petals," errors ",failed)
	print("BLOOMS ",counts," roots ",samples," surfaces ",cover," cells ",cells," errors ",failed)
	quit(int(failed!=0 or samples==0))

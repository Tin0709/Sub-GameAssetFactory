extends SceneTree
## Run with --headless --audio-driver Dummy and optionally -- study.
## Check the live survey, including terrain anchors in negative quadrants.
func _initialize():
	run.call_deferred()

# Exercise every sector with the real renderer. Check the bounds that
# Godot reports, independently of the batch centre estimated at stream-in.
func check_ranges(woods):
	var seen={}
	var batches=0
	var roots=0
	var failures=0
	var room=INF
	for z in range(-600,601,400):
		for x in range(-700,901,400):
			woods.stream(Vector2(x,z),true,450.)
			for key in woods.active:
				if seen.has(key):continue
				seen[key]=true
				for tree in woods.active[key].get_children():
					if not tree is MultiMeshInstance3D or not tree.multimesh.mesh in woods.variants:continue
					if tree.multimesh.mesh==woods.variants[woods.OUTCROP]:continue
					var mm=tree.multimesh
					var box=mm.get_aabb()
					if not box.has_volume():
						failures+=1
						continue
					var center=box.get_center()
					var reach=tree.visibility_range_end-tree.visibility_range_end_margin
					for i in mm.instance_count:
						var space=reach-center.distance_to(mm.get_instance_transform(i).origin)-249.
						room=minf(space,room)
						if space<0.:failures+=1
						roots+=1
					batches+=1
	for key in woods.catalog:
		if not woods.catalog[key].is_empty() and not seen.has(key):failures+=1
	print("Stand ranges ",batches," roots ",roots," margin ",room," failures ",failures)
	return failures+int(batches==0)

# Prove bank variation is confined to steep grass. Compare actual uploaded
# data on both sides of the creek seam and the eastern meadow.
func check_banks(woods):
	var layer=woods.viewer
	if not layer or not layer.blades:return 1
	var enabled=layer.hummocks
	var failed=0
	var tested=0
	var moved=0
	var blooms=0
	for code in 243:
		var sides=0
		for step in [1,3,9,27]:sides|=(code/step)%3
		if layer.on_shelf(code)!=(sides==3):failed+=1
	for key in [Vector2i(200,-150),Vector2i(250,-150),Vector2i(600,400),Vector2i(550,400),Vector2i(-450,-550)]:
		var old=[{},0,0]
		var new_strip=[{},0,0]
		layer.hummocks=false
		woods.seed_strip(key,old,50)
		layer.hummocks=true
		while new_strip[1]<50:woods.seed_strip(key,new_strip,5)
		if old[2]!=new_strip[2] or hash(old[0])!=hash(new_strip[0]):failed+=1
		if old.size()!=4 or new_strip.size()!=4 or old[3].size()!=new_strip[3].size():failed+=1;continue
		for id in old[3]:
			var a:PackedFloat32Array=old[3][id]
			var b:PackedFloat32Array=new_strip[3].get(id,PackedFloat32Array())
			if id<3 or id>8:
				if id>=layer.FIRST_FLOWER and id<layer.FIRST_FLOWER+4:blooms+=a.size()/16
				if a!=b:failed+=1
				continue
			if a.size()!=b.size():failed+=1;continue
			for i in range(0,a.size(),16):
				tested+=1
				if b[i+5]==a[i+5]:continue
				moved+=1
				var x=b[i+3]
				var z=b[i+11]
				var margin=maxf(absf(x-floorf(x)-.5),absf(z-floorf(z)-.5))
				var r=b[i+13]*Vector2(b[i],b[i+2]).length()
				if r<=0. or r+margin>.451 or b[i+7]!=a[i+7]:failed+=1
				if floori(x)!=floori(a[i+3]) or floori(z)!=floori(a[i+11]):failed+=1
				if not layer.on_shelf(woods.map.land[3*woods.map.index(x,z)+1]):failed+=1
	layer.hummocks=enabled
	print("Sloping fans ",moved," of ",tested," blooms ",blooms," failures ",failed)
	return failed+int(moved==0 or blooms==0)

# Compare the placement stream and packed transforms independently of
# renderer timings. Replay the same itinerary in uninterrupted and sliced jobs.
func cover_timing(woods,baseline:Dictionary={}):
	var errors=0
	var zones={"pasture":Vector2i(300,400),"woods":Vector2i(-550,-550),
		"farm":Vector2i(50,0),"creek":Vector2i(200,-200)}
	for unit in zones:
		var origin:Vector2i=zones[unit]
		var fixture={}
		var times=[]
		var parts=[]
		for span in [50,5,5]:
			for j in 3:
				for i in 8:
					var key=origin+50*Vector2i(i,j)
					var state=[{},0,0]
					var total=0
					while state[1]<50:
						var tick=Time.get_ticks_usec()
						woods.seed_strip(key,state,span)
						var cost=Time.get_ticks_usec()-tick
						total+=cost
						if span==5:parts.append(cost)
					if span==50:
						fixture[key]=hash(state)
						if baseline.has(key):
							if baseline[key]!=state:errors+=1
						else:baseline[key]=state
					else:
						times.append(total)
						if fixture[key]!=hash(state):errors+=1
		times.sort()
		parts.sort()
		print("GROW ",unit," checksum ",hash(fixture)," us mid ",times[times.size()>>1]," p95 ",times[ceili(times.size()*.95)-1],
			" strip ",parts[parts.size()>>1],"/",parts[ceili(parts.size()*.95)-1]," errors ",errors)
	return errors

func check_imprints(v)->int:
	var viewer=v.flora.viewer
	if not viewer or not viewer.tuft_map:return 1
	var failed=0
	for layer in [1,2,0]:
		v.show_nature(layer)
		for surface in [v.mat,v.park]:
			if (surface.get_shader_parameter("leaf_bed")>0.)!=(layer==0):failed+=1
	if DisplayServer.get_name()=="headless":return failed
	var atlas=viewer.tuft_map
	if viewer.print_shrubs:
		var profile=viewer.cover_profile
		for ground in [v.mat,v.park]:
			if ground.get_shader_parameter("shrub_bed")!=Vector2(profile.shrub_block,profile.shrub_contact):failed+=1
	if viewer.bushes and viewer.cover_profile and viewer.cover_profile.shrub_wrap>0.:
		for mat in viewer._plants:
			var value=mat.get_shader_parameter("shrub_wrap")
			if mat.has_meta("plains_shrub"):
				if value==null or not is_equal_approx(value,viewer.cover_profile.shrub_wrap):failed+=1
			elif value!=null:failed+=1
	var stride:=4 if viewer.print_flowers else 2
	var bloom_hits:=0
	var shrub_hits:=0
	if viewer.print_flowers:
		if atlas.get_layers()!=53:return 1
		for i in 4:
			var shape=atlas.get_layer_data(49+i)
			if shape.get_pixel(0,0).r>0. or not shape.get_data().has(255):failed+=1
	var count=0
	var hits=0
	var visited={}
	var grades={}
	var worst=0.
	for point in [Vector3(617,8,422),Vector3(-426,12,-514),Vector3(258,3,-132),Vector3(617,8,422)]:
		v.refresh(point,true)
		var slots={}
		for key in v.near:
			var tile:Vector2i=key/50
			var slot=posmod(tile.x,7)+7*posmod(tile.y,7)
			if slots.has(slot):failed+=1
			slots[slot]=key
			visited[key]=true
			var roots={}
			var flowers={}
			var shrubs={}
			var owner=1+posmod(floori(tile.x/7.),7)+7*posmod(floori(tile.y/7.),7)
			for node in v.near[key].get_children():
				if not node is MultiMeshInstance3D:continue
				var mm=node.multimesh
				var species=viewer._meshes.find(mm.mesh)
				var bloom=viewer.print_flowers and viewer.flower_stamp(species)>=0
				if viewer.print_shrubs and species in [viewer.shrub_start,viewer.shrub_start+1]:
					for i in mm.instance_count:
						var tr=mm.get_instance_transform(i)
						var foot=tr*viewer._bounds[species].get_center()
						var x=floori(foot.x)-key.x
						var z=floori(foot.z)-key.y
						if x<1 or x>48 or z<1 or z>48:failed+=1
						var shape=0
						if species!=viewer.shrub_start:
							var step=Vector2i(Vector2(tr.basis.x.x,tr.basis.x.z).normalized().round())
							shape=1+[Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN].find(step)
							if shape==0:failed+=1
						for part in 9:
							var at=x+part%3-1+50*(z+part/3-1)
							if shrubs.has(at):failed+=1
							shrubs[at]=[50+part,owner+50*shape]
					continue
				if species<0 or (species>=viewer.FIRST_FLOWER and not viewer.is_fern(species) and not bloom):continue
				for i in mm.instance_count:
					var tr=mm.get_instance_transform(i)
					var anchor=tr.origin
					if bloom or species<3 or viewer.is_fern(species):
						var bounds=viewer._bounds[species]
						var at=bounds.get_center()
						at.y=bounds.position.y
						anchor=tr*at
					var p=Vector2(anchor.x,anchor.z)-Vector2(key)
					if p.x<0 or p.y<0 or p.x>=50 or p.y>=50:continue
					var idx=floori(p.x)+50*floori(p.y)
					if bloom:
						if not flowers.has(idx):flowers[idx]=[]
						var yaw=atan2(tr.basis.z.x,tr.basis.x.x)
						var height=tr.basis.y.length()*viewer._bounds[species].size.y
						if viewer.cover_profile.block_planting:
							if roots.has(idx):failed+=1
							roots[idx]=[[p-p.floor(),0]]
						flowers[idx].append([p-p.floor(),yaw,height,viewer.flower_stamp(species)])
						continue
					if not roots.has(idx):roots[idx]=[]
					var alpha=mm.get_instance_custom_data(i).a
					var code=roundi(3.*(1.-alpha)) if species>=3 and species<=8 else 0
					roots[idx].append([p-p.floor(),code])
			var data=atlas.get_layer_data(slot).get_data()
			for j in 2500:
				if shrubs.has(j):
					if [data[stride*j+1],data[stride*j]]!=shrubs[j] or roots.has(j):failed+=1
					if stride==4 and data[stride*j+2]!=0:failed+=1
					shrub_hits+=1
					continue
				if stride==4 and data[stride*j+2]!=0:
					var xy=data[stride*j+2]
					var flags=data[stride*j+3]
					var center=Vector2((xy&15)+.5,(xy>>4)+.5)/16.
					var matched=false
					for sample in flowers.get(j,[]):
						if sample[3]!=flags>>6 or center.distance_to(sample[0])>.045:continue
						if absf(angle_difference(sample[1],TAU*(flags&15)/16.))>PI/16.+.001:continue
						if absf(clampf(sample[2],.48,.90)-(.48+.14*((flags>>4)&3)))>.071:continue
						matched=true
					if not matched or not roots.has(j):failed+=1
					bloom_hits+=1
				if (data[stride*j+1]>0)!=roots.has(j):
					failed+=1
					continue
				if not roots.has(j):continue
				if (data[stride*j+1]&63)!=owner:failed+=1
				var code=data[stride*j+1]>>6
				grades[code]=true
				var r=data[stride*j]
				var pos=Vector2((r&15)+.5,(r>>4)+.5)/16.
				var distance=INF
				for sample in roots[j]:
					if code==sample[1]:distance=minf(distance,pos.distance_to(sample[0]))
				worst=maxf(distance,worst)
				hits+=1
			count+=1
		for id in 49:
			if slots.has(id):continue
			if atlas.get_layer_data(id).get_data().count(0)!=2500*stride:failed+=1
	if viewer.print_flowers and bloom_hits==0:failed+=1
	if viewer.print_shrubs and shrub_hits==0:failed+=1
	print("IMPRINT shrub cells ",shrub_hits)
	print("IMPRINT blooms ",bloom_hits," roots ",hits," grades ",grades.keys()," max offset ",worst," active ",count," unique ",visited.size()," errors ",failed)
	return failed+int(hits==0 or worst>.045 or visited.size()<=49)

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	await process_frame
	var valley=w.valley
	var woods=valley.flora
	var failed=0
	if "imprints" in OS.get_cmdline_user_args():failed+=check_imprints(valley)
	if "row_pair" in OS.get_cmdline_user_args():
		var original=woods.viewer.reuse_row
		var baseline={}
		for enabled in [false,true,true,false]:
			woods.viewer.reuse_row=enabled
			print("GROW reuse ",enabled)
			failed+=cover_timing(woods,baseline)
		woods.viewer.reuse_row=original
		quit(int(failed!=0))
		return
	if "sow" in OS.get_cmdline_user_args():failed+=cover_timing(woods)
	var data=valley.land.duplicate()
	var count=valley.place_roots(data)
	if valley.mat.shader.code.contains("#define ROOT_CHANNEL"):
		# Verify actual RGB against the raw earth under every tree and
		# alpha against the independent, legacy three-channel encoding.
		var fresh=FileAccess.open(valley.file.get_path(),FileAccess.READ)
		var length=fresh.get_32()
		var base=fresh.get_buffer(fresh.get_32()).decompress(length,FileAccess.COMPRESSION_DEFLATE)
		var sheet:Image=valley.mat.get_shader_parameter("survey").get_image()
		if sheet==null or sheet.get_format()!=Image.FORMAT_RGBA8:failed+=1
		else:
			var pixels=sheet.get_data()
			var wet=0
			var rock=0
			var mismatch=0
			var ring=valley.mat.shader.code.contains("#define ROOT_RING")
			var marked=PackedByteArray()
			if ring:marked.resize(valley.span.x*valley.span.y)
			for batch in woods.stands.values():
				for tx:Transform3D in batch:
					var index=valley.index(tx.origin.x,tx.origin.z)
					var i=index*3
					if data[i]>2:continue
					var j=index*4
					if 255-pixels[j+3]!=data[i+2]:mismatch+=1
					if pixels[j]!=base[i] or pixels[j+1]!=base[i+1] or pixels[j+2]!=base[i+2]:mismatch+=1
					if ring:
						for side in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
							marked[valley.index(tx.origin.x+side.x,tx.origin.z+side.y)]=1
						marked[index]=1
					if base[i+2]>=189:rock+=1
					elif base[i+2]>0:wet+=1
			# Each of the 15 centres has four independently addressable
			# corners. No orchard tag can overlap a forest tree or path.
			if "clean_grove" not in OS.get_cmdline_user_args():
				var pads=0
				for row in 3:
					for col in 5:
						for dz in 2:
							for dx in 2:
								var slot=valley.index(123+6*col-dx,-44+6*row-dz)
								if pixels[4*slot+3]!=16+dx+2*dz or data[3*slot]!=13:mismatch+=1
								if ring:marked[slot]=1
								pads+=1
				print("Orchard corners ",pads)
			if ring:
				for cell in marked.size():
					if (marked[cell]!=0)!=(pixels[cell*4+3]!=255):mismatch+=1
				print("SOIL ring ",marked.count(1)," of ",marked.size())
			print("SOIL ",count," moisture ",wet," scree ",rock," mismatch ",mismatch)
			failed+=mismatch
	var checked=0
	var worst=0.
	for batch in woods.stands.values():
		for tx:Transform3D in batch:
			var at=tx.origin
			var i=valley.index(at.x,at.z)*3
			if absf(valley.ground(at.x,at.z)-.08-at.y)>.001:
				print("Root elevation ",at," expected ",valley.ground(at.x,at.z)-.08)
				failed+=1
			if data[i]>2:continue
			if valley.land[i+2]!=255 or data[i+2]<240:failed+=1
			var code=data[i+2]-240
			var dx=absf(at.x-floorf(at.x)-float(code&3)*.25-.125)
			var dz=absf(at.z-floorf(at.z)-float(code>>2)*.25-.125)
			worst=maxf(maxf(dx,dz),worst)
			checked+=1
	if checked!=count or count==0 or worst>.12501:failed+=1
	if valley.mat.get_shader_parameter("duff"):
		var map=valley.mat.get_shader_parameter("needle_map")
		if map==null or map!=valley.park.get_shader_parameter("needle_map"):failed+=1
		else:
			var mask=map.get_image()
			var found=0
			var used={}
			for group in woods.catalog.values():
				for species in [0,1]:
					for tree in group.get(species,[]):
						var p=tree.origin
						var slot=(Vector2i(floori(p.x),floori(p.z))-valley.offset)/8
						if mask.get_pixelv(slot).r<.36:failed+=1
						used[slot]=true
						found+=1
			if mask.get_data().count(0)+used.size()!=mask.get_data().size():failed+=1
			print("Needle canopy ",found," occupied ",used.size()," errors ",failed)
	if valley.mat.get_shader_parameter("catchment"):
		var mass=valley.mat.get_shader_parameter("thicket")
		if mass==null or valley.park.get_shader_parameter("thicket")!=mass:failed+=1
		if woods.viewer and woods.viewer.blades:
			var linked=0
			for material in woods.viewer._plants:
				if material.get_shader_parameter("creek_wash")==null:continue
				if material.get_shader_parameter("pasture")!=mass:failed+=1
				if material.get_shader_parameter("catchment")!=valley.mat.get_shader_parameter("catchment"):failed+=1
				linked+=1
			if linked==0 and "flat_blades" not in OS.get_cmdline_user_args():failed+=1
		if DisplayServer.get_name()!="headless":
			var field=mass.get_image()
			var canopy=valley.mat.get_shader_parameter("sky_block")>0.
			if field.get_size()!=valley.span/4 or field.get_format()!=(Image.FORMAT_RGBA8 if canopy else Image.FORMAT_RG8):failed+=1
			if canopy:
				var cover=field.get_pixelv((Vector2i(331,-69)-valley.offset)/4).b
				var opening=field.get_pixelv((Vector2i(617,422)-valley.offset)/4).b
				print("Crown field ",cover," opening ",opening)
				if cover<.15 or opening>.035:failed+=1
			# All three ponds and the main stream should be greener than the hay meadow.
			for point in [Vector2i(399,319),Vector2i(285,90),Vector2i(-486,335),Vector2i(214,-136)]:
				if field.get_pixelv((point-valley.offset)/4).g>.48:failed+=1
			if field.get_pixelv((Vector2i(586,429)-valley.offset)/4).g<.52:failed+=1
	var paired=0
	for cell in woods.stands:
		if cell.y> -350:continue
		var slots={}
		for tree in woods.stands[cell]:slots[tree.origin]=tree.basis
		for species in [0,1]:
			for tr in woods.catalog[cell].get(species,[]):
				var prev=failed
				var pt=tr.origin
				if not slots.has(pt) or slots[pt]!=tr.basis:failed+=1
				if absf(valley.ground(pt.x,pt.z)-.08-pt.y)>.001:failed+=1
				if pt.x<cell.x or pt.x>=cell.x+50 or pt.z<cell.y or pt.z>=cell.y+50:failed+=1
				if valley.kind(pt.x,pt.z) in [9,10,11,12,13,14]:failed+=1
				if prev!=failed:print("Stem mismatch ",cell," ",pt," ",valley.kind(pt.x,pt.z)," ",valley.ground(pt.x,pt.z)," ",slots.get(pt))
				paired+=1
	if woods.resettled>paired or paired==0:failed+=1
	print("Highland stems matched ",paired," moved ",woods.resettled)
	var n=0
	var anchored=0
	var placed={}
	var with_local="study" in OS.get_cmdline_user_args()
	if with_local and (not woods.viewer or not woods.viewer.blades or not woods.viewer.pine_ok):failed+=1
	if with_local and woods.viewer and woods.viewer.blades and woods.mowing>0:
		var trimmed=0
		for key in woods.yard_cuts:
			var stamps=woods.yard_cuts[key]
			for i in stamps.size():
				if stamps[i]==0:continue
				var idx=valley.index(key.x+i%50,key.y+i/50)*3
				var k=valley.land[idx]
				if k not in [0,2,13] or (k==13 and valley.land[idx+2]==0):failed+=1
				if k!=13 and valley.land[idx+2]>=189:failed+=1
				trimmed+=1
		if trimmed==0:failed+=1
		print("Yard margins ",trimmed," tiles ",woods.yard_cuts.size())
	for cell in valley.sizes:
		if posmod(hash(cell),17)!=0:continue
		var slices=[{},0,0]
		var whole=[{},0,0]
		while slices[1]<50:woods.seed_strip(cell,slices,5)
		woods.seed_strip(cell,whole,50)
		if hash(slices)!=hash(whole):
			failed+=1
			print("Stream mismatch ",cell)
		n+=1
		if slices.size()==4:
			for kind in slices[3]:
				var buf=slices[3][kind]
				placed[kind]=placed.get(kind,0)+buf.size()/16
				if buf.size()%16!=0:failed+=1
				for j in range(0,buf.size(),16):
					var pt=Vector3(buf[j+3],buf[j+7],buf[j+11])
					if not pt.is_finite() or buf[j+5]<=0.:failed+=1
					if buf[j+13]>0:
						var radius=buf[j+13]*Vector2(buf[j],buf[j+2]).length()
						var gap=maxf(absf(pt.x-floor(pt.x)-.5),absf(pt.z-floor(pt.z)-.5))
						if radius+gap>.451:failed+=1
						anchored+=1
	if with_local and woods.viewer:
		if woods.viewer.fringe>0 and not anchored:failed+=1
		var required=[3,4,5,6,7,8,9,10,11,12,woods.viewer.fern_index]
		if woods.viewer.bushes:required.append_array([woods.viewer.shrub_start,woods.viewer.shrub_start+1])
		for kind in required:
			if kind>=0 and not placed.has(kind):failed+=1
	if "oak" in OS.get_cmdline_user_args() and (not woods.viewer or not woods.viewer.oak_ok):failed+=1
	if woods.viewer and woods.viewer.oak_ok:
		var layer=woods.viewer
		var kinds={}
		var roots=0
		for mark in [Vector2(-425,-525),Vector2(153,-283),Vector2(-531,-224),Vector2(-721,-182),Vector2(982,-653),Vector2(-18,12)]:
			woods.stream(mark,true)
			for batch in layer.batches_by_tree:
				var entry=layer.batches_by_tree[batch]
				if entry[3]<5 or not batch.material_override:continue
				var idx=entry[3]-5
				kinds[idx]=true
				if batch.multimesh.mesh!=layer.oaks.meshes[idx] or batch.material_override!=layer.oaks.canopy:failed+=1
				if batch.multimesh.instance_count!=entry[1].size():failed+=1
				var shift=layer.oaks.offsets[idx]
				var revert=shift.affine_inverse()
				var size=shift*batch.multimesh.mesh.get_aabb()
				for i in batch.multimesh.instance_count:
					var control=entry[1][i]
					# The dummy renderer returns identity for every instance.
					# Validate the CPU pose there and the real buffer on Mobile.
					var pose=batch.multimesh.get_instance_transform(i)
					if DisplayServer.get_name()=="headless":
						pose=layer.tree_pose(control,6.84/maxf(size.size.x,size.size.z),11.11/size.size.y,shift)
					var t=pose*revert
					if t.origin.distance_to(control.origin)>.001:failed+=1
					if absf(t.basis.y.length()*size.size.y-11.11*control.basis.y.length())>.002:failed+=1
					roots+=1
		print("Oak groups ",kinds.keys()," anchors ",roots," display ",DisplayServer.get_name())
		if kinds.size()!=4:failed+=1
	if woods.viewer and woods.viewer.pine_ok:
		var layer=woods.viewer
		woods.stream(Vector2(-425,-525),true)
		if layer.batches_by_tree.is_empty():failed+=1
		else:
			var batch=layer.batches_by_tree.keys()[0]
			var entry=layer.batches_by_tree[batch]
			var center=entry[2]
			if layer.height_lod:
				layer.trees(center,true,56.)
				if not batch.material_override:failed+=1
				layer.trees(center,false,213.)
				if batch.material_override:failed+=1
				layer.trees(center,true,300.)
				for other in layer.batches_by_tree:
					if other.material_override:failed+=1
				if not layer.stands_in_flight.is_empty():failed+=1
			layer.trees(center,true)
			layer.trees(center+Vector2(73,0),false)
			if not batch.material_override:failed+=1
			layer.trees(center+Vector2(73,0),true)
			if batch.material_override or batch.multimesh!=entry[0] or not layer.stands_in_flight.is_empty():failed+=1
			layer.trees(center,false)
			layer.trees(center+Vector2(86,0),true)
			if batch.get_child_count()!=0 or batch.multimesh!=entry[0]:failed+=1
	if "hills" in OS.get_cmdline_user_args():failed+=check_banks(woods)
	if "ranges" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":failed+=check_ranges(woods)
	print("Roots ",count," worst axis ",worst," strips ",n," failures ",failed," terrace fans ",anchored," batches ",placed)
	w.queue_free()
	await process_frame
	quit(int(failed>0 or n==0))

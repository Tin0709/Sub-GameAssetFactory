extends SceneTree
## Audit the actual packed buffers for every survey cell, including negative
## coordinates and seams, without retaining the map's ground meshes in RAM.
func _initialize():
	run.call_deferred()

# A valid centre can still put the outer stems through a planter wall.
# Check the rendered instance transform, including quantization and burial.
func tray_cells(world)->Dictionary:
	var cells:={}
	for row in world.street.plan.yards:
		var house=row[2]
		if house.tray_planting.is_empty():continue
		for tray in house.furniture_rows:
			if tray.id!="creek.front_border":continue
			var inverse:Transform3D=(house.transform*tray.frame).affine_inverse()
			var half_length=house.width-.51-absf(tray.frame.origin.x)-.116
			for plant in house.tray_planting:
				if plant[1]<0:continue
				var p:Vector3=house.transform*plant[0]
				cells[Vector2i(floori(p.x),floori(p.z))]=[inverse,half_length,house.address,.3705]
	return cells

# Read the actual rectangular soil tops after the walkway has been widened.
func clinic_cells(world,cells,bad):
	var clinic=world.street.plan.clinic
	if not clinic or not world.meadow_profile.planted_beds:return
	var part=clinic.find_child("Planters - growing medium",true,false)
	if not part:
		bad["clinic soil"]=1
		return
	var arrays=part.mesh.surface_get_arrays(0)
	var vertices=arrays[Mesh.ARRAY_VERTEX]
	var indices=arrays[Mesh.ARRAY_INDEX]
	var tops=[]
	for i in range(0,indices.size(),3):
		var a=part.global_transform*vertices[indices[i]]
		var b=part.global_transform*vertices[indices[i+1]]
		var c=part.global_transform*vertices[indices[i+2]]
		if a.y<.20 or absf(a.y-b.y)+absf(a.y-c.y)>.002:continue
		tops.append(AABB(a,Vector3.ZERO).expand(b).expand(c))
	var beds=world.valley.flora.borders
	beds.resolve_beds()
	for sites in beds.bed_sites.values():
		for bed in sites.values():
			if not bed or bed[1]<0 or absf(bed[0].y-.265)>.001:continue
			var p:Vector3=bed[0]
			var slot=Vector2i(floori(p.x),floori(p.z))
			for top in tops:
				if not top.grow(.001).has_point(p):continue
				var offset=Vector3.UP*.039-top.get_center()
				cells[slot]=[Transform3D(Basis.IDENTITY,offset),top.size.x*.5,"Clinic "+str(slot),top.size.z*.5]
				break
			if not cells.has(slot):bad["clinic root"]=p

func check_stems(tray,viewer,kind,b:PackedFloat32Array,i:int,bad:Dictionary)->int:
	var local:Transform3D=tray[0]*Transform3D(
		Vector3(b[i],b[i+4],b[i+8]),Vector3(b[i+1],b[i+5],b[i+9]),
		Vector3(b[i+2],b[i+6],b[i+10]),Vector3(b[i+3],b[i+7],b[i+11]))
	var mesh:Mesh=viewer._meshes[kind]
	var feet:=0
	for surface in mesh.get_surface_count():
		for v:Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			if v.y>viewer._bounds[kind].position.y+.02:continue
			var p:=local*v
			if absf(p.x)>tray[1]+.001 or absf(p.z)>tray[3]+.001 or absf(p.y-.03)>.012:
				bad["stem outside "+tray[2]]=p
			feet+=1
	if feet==0:bad["missing stem"]=tray[2]
	return feet

func run():
	var world=preload("World.tscn").instantiate()
	root.add_child(world)
	await process_frame
	world.process_mode=Node.PROCESS_MODE_DISABLED
	var valley=world.valley
	var woods=valley.flora
	var viewer=woods.viewer
	if not viewer or not viewer.blades or not viewer.bushes or not world.meadow_profile.block_planting:
		push_error("This survey needs the local Creek planting bundle")
		quit(1)
		return
	var kinds={}
	var crops={}
	var tags={}
	var bad:={}
	var timings=[]
	var planted={}
	var bed_count=0
	var trays:=tray_cells(world)
	clinic_cells(world,trays,bad)
	var feet:=0
	var count:=0
	var occupied:=PackedByteArray()
	occupied.resize(valley.span.x*valley.span.y)
	for trees in woods.stands.values():
		for tree:Transform3D in trees:
			var p:=tree.origin
			var index:int=valley.index(p.x,p.z)
			if absf(p.x-floorf(p.x)-.5)>.001 or absf(p.z-floorf(p.z)-.5)>.001:
				bad["tree center"]=bad.get("tree center",0)+1
			if occupied[index]:bad["tree duplicate"]=bad.get("tree duplicate",0)+1
			occupied[index]=1
	for key:Vector2i in valley.sizes:
		var state=[{},0,0]
		var start=Time.get_ticks_usec()
		woods.seed_strip(key,state,50)
		timings.append(Time.get_ticks_usec()-start)
		count+=1
		if count%60==0:await process_frame
		var sites:Dictionary=woods.borders.bed_sites.get(key,{})
		var seen={}
		for kind in [0,1,2,3,4,5,6,7,8,11,14,17]:
			if not state[0].has(kind):continue
			for tr:Transform3D in state[0][kind]:
				var p:=tr.origin
				var index:int=valley.index(p.x,p.z)
				var slot=woods.borders.slot(p,key)
				if sites.has(slot):
					var bed=sites[slot]
					if bed.is_empty() or kind!=11 or bed[1]!=-2 or not p.is_equal_approx(bed[0]):
						bad["hedge attachment"]=p
					if absf(tr.basis.x.length()-.78)>.001 or absf(tr.basis.z.length()-.78)>.001 or absf(tr.basis.y.length()-.83)>.001:
						bad["hedge size"]=p
					seen[slot]=true
				elif absf(p.x-floorf(p.x)-.5)>.001 or absf(p.z-floorf(p.z)-.5)>.001:
					bad["crop center "+str(kind)]=bad.get("crop center "+str(kind),0)+1
				if occupied[index]:
					bad["crop overlap "+str(kind)]=bad.get("crop overlap "+str(kind),0)+1
				occupied[index]=4
			crops[kind]=crops.get(kind,0)+state[0][kind].size()
		for slot in woods.street_feet.get(key,[]):
			var tree_at=valley.index(key.x+slot%50,key.y+slot/50)
			if occupied[tree_at]==4:bad["street crop"]=tree_at
			occupied[tree_at]=1
		if state.size()<4:continue
		for kind:int in state[3]:
			var packed:PackedFloat32Array=state[3][kind]
			var fan:=kind>=3 and kind<=8
			var shrub:bool=kind==viewer.shrub_start or kind==viewer.shrub_start+1
			var pivot:Vector3=Vector3.ZERO if fan else viewer._bounds[kind].get_center()
			kinds[kind]=kinds.get(kind,0)+packed.size()/16
			for i in range(0,packed.size(),16):
				var px:=packed[i+3]+packed[i]*pivot.x+packed[i+2]*pivot.z
				var pz:=packed[i+11]+packed[i+8]*pivot.x+packed[i+10]*pivot.z
				var x:=floori(px)
				var z:=floori(pz)
				var at:int=valley.index(x,z)
				var slot=x-key.x+50*(z-key.y)
				if sites.has(slot):
					var bed=sites[slot]
					var y=packed[i+7]+packed[i+5]*viewer._bounds[kind].position.y+.018
					var base=Vector3(px,y,pz)
					if bed.is_empty() or not base.is_equal_approx(bed[0]):
						bad["bed attachment"]=base
					elif bed[1]==-1:
						if not viewer.is_fern(kind):bad["bed frond"]=base
					elif viewer.flower_stamp(kind)!=bed[1] or absf(packed[i+5]*viewer._bounds[kind].size.y-(.72 if bed[1]<2 else .59))>.001:
						bad["bed flower"]=base
					elif trays.has(Vector2i(x,z)):
						feet+=check_stems(trays[Vector2i(x,z)],viewer,kind,packed,i,bad)
					seen[slot]=true
				elif absf(px-x-.5)>.001 or absf(pz-z-.5)>.001:
					bad["center"]=bad.get("center",0)+1
				if fan:
					var tag:=floori(packed[i+14])
					var surface:int=valley.land[3*at]
					var expected:=1 if surface<=2 or surface==13 else 2 if surface==16 else 3 if surface==18 else 4 if surface==19 else 0
					tags[tag]=tags.get(tag,0)+1
					if tag!=expected:bad[Vector2i(surface,tag)]=bad.get(Vector2i(surface,tag),0)+1
					if packed[i+5]<.959 or packed[i+5]>1.041:bad["scale"]=bad.get("scale",0)+1
				if shrub:
					var unit:float=world.meadow_profile.shrub_block
					if not viewer.shrub_site(valley,x,z) or absf(packed[i+5]-unit)>.001 or absf(Vector2(packed[i],packed[i+2]).length()-unit)>.001:
						bad["bush"]=bad.get("bush",0)+1
					if absf(packed[i+7]+.025-valley.top[at])>.001:bad["height"]=bad.get("height",0)+1
				if shrub or kind==viewer.broad_fern:
					for dz in range(-1,2):
						for dx in range(-1,2):
							var index:int=at+dz*valley.span.x+dx
							if occupied[index]:bad["overlap"]=bad.get("overlap",0)+1
							occupied[index]=2
				else:
					if occupied[at]:bad["overlap"]=bad.get("overlap",0)+1
					occupied[at]=3
		for slot in sites:
			var bed=sites[slot]
			if bed.is_empty() or slot in woods.street_feet.get(key,[]):continue
			if not seen.has(slot):bad["missing bed"]=bed
			var p:Vector3=bed[0]
			var root=Vector2i(floori(p.x),floori(p.z))
			for dx in range(-1,2):
				for dz in range(-1,2):
					var other=planted.get(root+Vector2i(dx,dz))
					if other and p.distance_to(other[0])<(.74 if other[1]==-2 and bed[1]==-2 else .56):
						bad["bed overlap"]=bed
			planted[root]=bed
			bed_count+=1
	if world.meadow_profile.planted_beds and bed_count==0:bad["empty beds"]=1
	if not trays.is_empty() and feet==0:bad["no tray flowers"]=1
	print("BEDS ",bed_count," roots in ",woods.borders.bed_sites.size()," tiles, ",feet," stem vertices")
	for kind in [viewer.shrub_start,viewer.shrub_start+1,viewer.orange_tulip,viewer.short_fern,viewer.broad_fern]:
		if kind>=0 and not kinds.has(kind):bad["missing "+str(kind)]=1
	timings.sort()
	print("CROPS ",crops)
	print("SURVEY ",count," tiles ",kinds," grass ",tags," bad ",bad," seed us median ",timings[count/2]," p95 ",timings[int(.95*count)])
	quit(int(not bad.is_empty() or count==0 or tags.size()<4))

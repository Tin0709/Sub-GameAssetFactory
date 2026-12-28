extends RefCounted
## Resolve a complete survey tile once, before uploading its MultiMeshes
## and contact page. Never consult a neighbour's streaming or LOD state.
const SIDE:=50

static func settle(viewer,groups:Dictionary,key:Vector2i,trees:Array,props:Dictionary,terrain,street,beds:Dictionary={}):
	var taken:=PackedByteArray()
	taken.resize(SIDE*SIDE)
	for slot in street:taken[slot]=1
	for tree:Transform3D in trees:
		var x:=floori(tree.origin.x)-key.x
		var z:=floori(tree.origin.z)-key.y
		if x>=0 and x<SIDE and z>=0 and z<SIDE:taken[z*SIDE+x]=1
	# Keep the complete fallen trunk clear instead of crushing whatever
	# grows at its ends. Reserve rocks, stumps and other undergrowth too.
	for id in [12,13,15,16]:
		if not props.has(id):continue
		for tr:Transform3D in props[id]:
			var reach:=1 if id==13 else 0
			for j in range(-reach,reach+1):
				var pt:=tr.origin+tr.basis.x*j
				var x:=floori(pt.x)-key.x
				var z:=floori(pt.z)-key.y
				if x>=0 and x<SIDE and z>=0 and z<SIDE:taken[z*SIDE+x]=1
	# Shore and yard plants are regular transforms, separate from the
	# private viewer. Their roots still compete for the same squares.
	for id in [3,4,5,17]:
		if not props.has(id):continue
		var row:Array=props[id]
		var kept:=0
		for tr:Transform3D in row:
			var x:=floori(tr.origin.x)-key.x
			var z:=floori(tr.origin.z)-key.y
			if x<0 or x>=SIDE or z<0 or z>=SIDE:continue
			var at:=z*SIDE+x
			if taken[at]:continue
			taken[at]=1
			row[kept]=tr
			kept+=1
		if kept==0:props.erase(id)
		else:row.resize(kept)
	# Reserve authored plots before the surrounding meadow is compacted.
	# Occupied roots and street furniture keep priority over the planters.
	if beds.is_empty():
		if not groups.is_empty():compact(viewer,groups,key,taken,terrain)
		return
	var chosen:Array=[]
	for at:int in beds:
		if taken[at]:continue
		taken[at]=1
		if not beds[at].is_empty():chosen.append(beds[at])
	if not groups.is_empty():compact(viewer,groups,key,taken,terrain)
	for point in chosen:
		var role:int=point[1]
		var pos:Vector3=point[0]
		var yaw:float=point[3]
		if role==-2 or not viewer or not viewer.blades:
			var kind:=11 if role==-2 else 4 if role==-1 else 2 if role==1 else 0
			if not props.has(kind):props[kind]=[]
			var turn:=roundf(yaw*2./PI)*PI*.5
			var scale:=Vector3(.78,.83,.78) if role==-2 else Vector3.ONE
			props[kind].append(Transform3D(Basis(Vector3.UP,turn).scaled(scale),pos))
		else:
			viewer.bed_plant(groups,pos,role,yaw)

static func compact(viewer,groups:Dictionary,key:Vector2i,taken:PackedByteArray,terrain):
	var order:Array[int]=[]
	var first:int=viewer.shrub_start
	if first>=0:order.append_array([first,first+1])
	for kind:int in groups:
		if viewer.flower_stamp(kind)>=0:order.append(kind)
	for kind:int in groups:
		if viewer.is_fern(kind):order.append(kind)
	for kind in range(9):order.append(kind)
	for kind in order:
		if not groups.has(kind):continue
		var crown:=first>=0 and (kind==first or kind==first+1)
		var fan:=kind>=3 and kind<=8
		var wide:bool=crown or kind==viewer.broad_fern
		# Evergreen's patch builder subtracts the rotated bounding-box
		# pivot. Native grass uploads its actual root instead.
		var pivot:Vector3=Vector3.ZERO if fan else viewer._bounds[kind].get_center()
		var buf:PackedFloat32Array=groups[kind]
		groups.erase(kind)
		var write:=0
		for i in range(0,buf.size(),16):
			var px:=buf[i+3]
			var pz:=buf[i+11]
			if not fan:
				px+=buf[i]*pivot.x+buf[i+2]*pivot.z
				pz+=buf[i+8]*pivot.x+buf[i+10]*pivot.z
			var x:=floori(px)-key.x
			var z:=floori(pz)-key.y
			if x<0 or x>=SIDE or z<0 or z>=SIDE:continue
			var at:=z*SIDE+x
			if taken[at]:continue
			if wide:
				# A full 3x3 crown must fit on this page, even at a seam.
				if x==0 or z==0 or x==SIDE-1 or z==SIDE-1:continue
				if not reserve_crown(taken,at):continue
			else:taken[at]=1
			if write!=i:
				for lane in 16:buf[write+lane]=buf[i+lane]
			buf[write+3]+=key.x+x+.5-px
			buf[write+11]+=key.y+z+.5-pz
			if fan and buf[write+14]==0.:
				# Hand-planted borders may use the same mesh on bare soil.
				var surface:int=terrain.kind(key.x+x,key.y+z)
				buf[write+14]=viewer.grass_family(surface)
			write+=16
		if write>0:
			buf.resize(write)
			groups[kind]=buf

static func reserve_crown(taken:PackedByteArray,at:int)->bool:
	for dz in range(-1,2):
		var row:=at+dz*SIDE
		if taken[row-1] or taken[row] or taken[row+1]:return false
	for dz in range(-1,2):
		var row:=at+dz*SIDE
		taken[row-1]=1
		taken[row]=1
		taken[row+1]=1
	return true

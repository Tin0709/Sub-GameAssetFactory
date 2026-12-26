extends RefCounted
## Preview only. Keep the built street and the registry immutable, even for shared batches.
const Factory=preload("creek/living.gd")
var muted={}
var temporary=[]
var previews=[]
var owner_kit
var selection=1
var costs={}

func restore():
	for node in muted:node.visible=muted[node]
	for key in previews:owner_kit.batch_nodes.erase(key)
	for node in temporary:node.free()
	temporary.clear()
	muted.clear()
	previews.clear()
	owner_kit=null
	selection=1

func build(r,version):
	var scratch=Factory.new()
	scratch.add_child(scratch.solid)
	scratch.frame=r.frame
	scratch.layer=r.bins.values()[0][3]
	scratch.tagged={"bins":{},"recipe":r.recipe}
	var args=r.recipe.duplicate()
	var method=args.pop_front()
	args.push_front(version)
	scratch.callv(method,args)
	return scratch

func baseline(c,r):
	if not costs.has(r.uid):
		var sample=build(r,0)
		var counts=[0,0]
		for span in sample.tagged.bins.values():
			c.add_mesh(r.b.shape(span[2]),span[1]-span[0],counts)
		costs[r.uid]=counts[0]
		sample.free()
	return costs[r.uid]

func draw(template,mesh,count):
	var node=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=count
	node.multimesh=mm
	node.material_override=template.material_override
	node.cast_shadow=template.cast_shadow
	template.get_parent().add_child(node)
	temporary.append(node)
	return node

func display(r,version):
	restore()
	selection=version
	if version==1:return r
	owner_kit=r.b
	var drop={}
	for span in r.bins.values():
		var node=r.b.batch_nodes[span[4]]
		if not drop.has(node):drop[node]={}
		for i in range(span[0],span[1]):drop[node][i]=true
	for node in drop:
		muted[node]=node.visible
		node.hide()
		var mm=node.multimesh
		var kept=mm.instance_count-drop[node].size()
		if kept==0:continue
		var other=draw(node,mm.mesh,kept).multimesh
		var dest=0
		for i in mm.instance_count:
			if drop[node].has(i):continue
			other.set_instance_transform(dest,mm.get_instance_transform(i))
			other.set_instance_color(dest,mm.get_instance_color(i))
			other.set_instance_custom_data(dest,mm.get_instance_custom_data(i))
			dest+=1
	var sample=build(r,1 if version==3 else version)
	var result=r.duplicate()
	result.bins=sample.tagged.bins
	result.parts=[]
	var measured
	result.preview=version
	for group in sample.batches:
		for k in sample.batches[group]:
			var raw=sample.batches[group][k]
			var node=draw(drop.keys()[0],r.b.shape(k.y),raw.size()/3)
			var mm=node.multimesh
			for i in mm.instance_count:
				var bounds=r.frame.affine_inverse()*raw[i*3]*AABB(-Vector3.ONE*.5,Vector3.ONE)
				measured=bounds if measured==null else measured.merge(bounds)
				mm.set_instance_transform(i,raw[i*3])
				mm.set_instance_color(i,raw[i*3+1])
				var spec=raw[i*3+2]
				if version==3 and spec.g>=320.:spec.g+=1024.
				mm.set_instance_custom_data(i,spec)
			var id="compare/"+str(group,"/",k)
			r.b.batch_nodes[id]=node
			previews.append(id)
	for span in result.bins.values():
		span[4]="compare/"+span[4]
		if span[5]!="" and not span[5] in result.parts:result.parts.append(span[5])
	result.measured=measured
	sample.free()
	return result

extends RefCounted
## One local batch for items taken after evacuation. Keep the fixture,
## road closures, minimap markers and colliders entirely independent.
static func fresh(p,label:String,reach:float,paint:Callable):
	season(p,label,reach,paint,false)

static func season(p,label:String,reach:float,paint:Callable,after:bool):
	var street=p.sectors
	var frame=p.frame
	p.sectors={}
	paint.call()
	var pieces=[]
	for batch in p.sectors.values():pieces.append_array(batch)
	p.sectors=street
	p.frame=frame
	var mesh=MultiMesh.new()
	mesh.mesh=BoxMesh.new()
	mesh.mesh.material=p.clay
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.instance_count=pieces.size()/2
	for i in mesh.instance_count:
		mesh.set_instance_transform(i,pieces[i*2])
		mesh.set_instance_color(i,pieces[i*2+1])
	var node=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=mesh
	node.visibility_range_end=reach
	p.add_child(node)
	node.visible=p.outbreak.visible==after
	p.outbreak.visibility_changed.connect(func():node.visible=p.outbreak.visible==after)

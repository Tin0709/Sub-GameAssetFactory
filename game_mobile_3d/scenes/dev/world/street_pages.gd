extends RefCounted
## Preserve the original 32 m culling and shadow granularity near the viewer.
## The distant copy uses the same packed transforms and linear colour/material IDs.
const MAX_BOXES=120
const BUDGET=360
var groups=[]
var last=Vector2.INF

func build(plan,start:int):
	# Only the street kit finish pass owns these nodes. Other assets (ladders,
	# cars and outage layers) can use the same material on different meshes.
	var members={}
	for i in range(start,plan.get_child_count()):
		var node=plan.get_child(i)
		if not node is MultiMeshInstance3D or not node.multimesh or node in plan.roofs:continue
		var mm=node.multimesh
		if not mm.mesh is BoxMesh or mm.mesh.material!=plan.clay or mm.instance_count<1 or mm.instance_count>MAX_BOXES:continue
		if not node.transform.is_equal_approx(Transform3D.IDENTITY) or not node.visible:continue
		var pos=mm.get_instance_transform(0).origin
		var cell=Vector3i(floori(pos.x/32.),0,floori(pos.z/32.))
		if members.has(cell):continue
		members[cell]=[node,mm.instance_count]
	for items in combine_nodes(members):
		if items.size()<2:continue
		var packed=PackedFloat32Array()
		for child in items:packed.append_array(child.multimesh.buffer)
		var page=MultiMesh.new()
		page.mesh=items[0].multimesh.mesh
		page.transform_format=MultiMesh.TRANSFORM_3D
		page.use_colors=true
		page.instance_count=packed.size()/16
		page.buffer=packed
		var proxy=MultiMeshInstance3D.new()
		proxy.multimesh=page
		proxy.hide()
		plan.add_child(proxy)
		var bounds=items[0].get_aabb()
		for child in items:bounds=bounds.merge(child.get_aabb())
		var c=bounds.get_center()
		var radius=Vector2(bounds.size.x,bounds.size.z).length()*.5
		groups.append([Vector2(c.x,c.z),radius,proxy,items])

static func combine_nodes(members):
	var pages={}
	var result=[]
	for key in members:
		var pair=members[key]
		var page=Vector2i(floori(key.x/3.),floori(key.z/3.))
		if not pages.has(page) or pages[page][1]+pair[1]>BUDGET:
			pages[page]=[[],0]
			result.append(pages[page][0])
		pages[page][0].append(pair[0])
		pages[page][1]+=pair[1]
	return result

func update(point:Vector2):
	if last.distance_squared_to(point)<64.:return
	last=point
	for group in groups:
		var proxy=group[2]
		var reach=group[1]+(128. if proxy.visible else 148.)
		var far=point.distance_squared_to(group[0])>reach*reach
		if proxy.visible==far:continue
		proxy.visible=far
		for node in group[3]:node.visible=not far

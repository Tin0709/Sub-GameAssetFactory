extends RefCounted
## World fly lens only. Collapse static box batches within each original
## visibility layer. Glass, hinged parts, fit-outs and outbreak props stay live.
const Kit=preload("../architecture/creek/kit.gd")
const GROUPS=["yard","roof","walls","shell","outside","up","crown","ceiling","sign","canopy","court"]
var sites=[]

func build(plan):
	for site in [plan.market,plan.station]+plan.homes:
		var pages=[]
		var radius=0.
		for key in GROUPS:
			if not site.layers.has(key):continue
			var holder=site.layers[key]
			var sources=[]
			var total=0
			for node in holder.get_children():
				if not node is MultiMeshInstance3D or not node.visible or node.layers!=1:continue
				if node.material_override!=site.mat or node.visibility_range_end!=0. or node.visibility_range_begin!=0.:continue
				if node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON or node.transform!=Transform3D.IDENTITY:continue
				var mm=node.multimesh
				if not mm or mm.mesh not in [Kit.cube,Kit.chamfer]:continue
				if not mm.use_colors or not mm.use_custom_data or mm.visible_instance_count!=-1:continue
				total+=mm.instance_count
				sources.append(node)
			if sources.size()<2:continue
			var packed=PackedFloat32Array()
			for node in sources:
				var data=node.multimesh.buffer
				# A flat unit cube must not inset its faces and open seams.
				for i in range(16,data.size(),20):data[i]=0.
				packed.append_array(data)
			var joined=MultiMesh.new()
			joined.mesh=Kit.cube
			joined.transform_format=MultiMesh.TRANSFORM_3D
			joined.use_custom_data=true
			joined.use_colors=true
			joined.instance_count=total
			joined.buffer=packed
			var far=MultiMeshInstance3D.new()
			far.name="RidgeProxy"
			far.multimesh=joined
			far.material_override=site.mat
			far.hide()
			holder.add_child(far)
			var bounds=far.get_aabb()
			radius=maxf(radius,bounds.get_center().length()+bounds.size.length()*.5)
			pages.append([far,sources])
		if not pages.is_empty():sites.append([site,radius,pages,false])

func update(eye:Vector3,sight:Vector3):
	var scale=sight.length()
	for entry in sites:
		var projected=(entry[0].position-eye).dot(sight)-entry[1]*scale
		# sight is zero for Jade, the map and orthographic review.
		# Keep bevels until a pixel spans at least 44 cm at the near bound.
		var distant=projected>.44
		if entry[3]==distant:continue
		entry[3]=distant
		for pair in entry[2]:
			pair[0].visible=distant
			for node in pair[1]:node.layers=0 if distant else 1

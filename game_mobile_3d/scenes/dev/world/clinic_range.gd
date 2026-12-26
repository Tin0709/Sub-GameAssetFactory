extends MeshInstance3D
## Keep the source GLB and its authored cutaway, material overrides and
## collision hierarchy intact. Merge only the street-facing groups in memory.
const EXTERIOR=["Roof","Shell","Site","Parking","UpperWalls","Doors"]
const OUTER_DOORS=["entrance","service-exit","west-exit","ambulance","lobby"]
var source:Node3D
var anchor:Vector3

func build(clinic)->bool:
	source=clinic.get_child(0)
	var surfaces={}
	for key in EXTERIOR:
		var group=source.find_child(key,true,false)
		if not group:return false
		for n in group.find_children("*","MeshInstance3D",true,false):
			if not n.is_visible_in_tree() or not n.mesh:continue
			if key=="UpperWalls" and ("plaque" in n.name or "sign" in n.name or "Lintel" in n.name):continue
			if key=="Doors":
				var door=n
				while door.get_parent()!=group:door=door.get_parent()
				if door.name.begins_with("DoorAssembly__") and door.name.trim_prefix("DoorAssembly__") not in OUTER_DOORS:continue
			var tr=clinic.global_transform.affine_inverse()*n.global_transform
			for i in n.mesh.get_surface_count():
				var m=n.get_active_material(i)
				var signature=[m,n.mesh.surface_get_format(i)]
				if not surfaces.has(signature):
					var batch=SurfaceTool.new()
					batch.begin(Mesh.PRIMITIVE_TRIANGLES)
					batch.set_material(m)
					surfaces[signature]=batch
				surfaces[signature].append_from(n.mesh,i,tr)
	if surfaces.is_empty():return false
	var combined=ArrayMesh.new()
	for batch in surfaces.values():batch.commit(combined)
	mesh=combined
	name="ClinicExterior"
	visible=false
	clinic.add_child(self)
	anchor=clinic.to_global(get_aabb().get_center())
	return true

func observe(eye:Vector3,inside:bool):
	var radius=86. if visible else 98.
	var distant=not inside and eye.distance_squared_to(anchor)>radius*radius
	if distant==visible:return
	source.visible=not distant
	visible=distant

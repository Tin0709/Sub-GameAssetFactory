extends MeshInstance3D
## Keep the source GLB and its authored cutaway, material overrides and
## collision hierarchy intact. Merge only the street-facing groups in memory.
const EXTERIOR=["Roof","Shell","Site","Parking","UpperWalls","Doors"]
const OUTER_DOORS=["entrance","service-exit","west-exit","ambulance","lobby"]
var source:Node3D
var anchor:Vector3
var tracking=false
var masks={}
var lights={}
var court

func setup_view():
	# Build the distant mesh first with its native materials. The matching
	# close shader only needs two booleans when changing mode or circuit.
	for group in ["Roof","UpperWalls","Ceilings","Shell"]:
		for part in source.find_child(group,true,false).find_children("*","MeshInstance3D",true,false):
			if not part.mesh:continue
			for i in part.mesh.get_surface_count():
				var m=part.get_active_material(i)
				if not m is StandardMaterial3D or m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA:continue
				if not masks.has(m):
					var mat=ShaderMaterial.new()
					mat.shader=preload("clinic_view.gdshader")
					mat.set_shader_parameter("tint",m.albedo_color)
					var clip=m.alpha_scissor_threshold if m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.
					mat.set_shader_parameter("properties",Vector3(m.roughness,m.metallic_specular,clip))
					if m.albedo_texture:mat.set_shader_parameter("exterior",m.albedo_texture)
					if m.emission_enabled:
						lights[m]=mat
						emission(m,mat)
					masks[m]=mat
				part.set_surface_override_material(i,masks[m])

func emission(original,mat):
	var light:Color=original.emission.srgb_to_linear()*original.emission_energy_multiplier
	mat.set_shader_parameter("lamp",Vector3(light.r,light.g,light.b))

func sync_power():
	for m in lights:emission(m,lights[m])


func build(clinic)->bool:
	source=clinic.get_child(0)
	if preload("clinic_pools.gd").enabled() and clinic.get_parent().mill_block:
		court=preload("clinic_pools.gd").new()
		court.build(source)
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
	var args=OS.get_cmdline_user_args()
	if "plain_clinic" not in args and "fixed_parapet" not in args:setup_view()
	return true

func observe(eye:Vector3,inside:bool,follow:=false):
	var active=follow and not inside and eye.distance_squared_to(anchor)<54.*54.
	if tracking!=active:
		tracking=active
		for mat in masks.values():mat.set_shader_parameter("tracking",active)
	var radius=86. if visible else 98.
	var distant=not inside and eye.distance_squared_to(anchor)>radius*radius
	if distant==visible:return
	source.visible=not distant
	visible=distant

extends "res://scenes/dev/greyford_v2/cover.gd"

# Use the original building's planting points with Wilderness' shared wind/interaction field.
func plant_yard(path:String,site:Transform3D)->void:
	if not FileAccess.file_exists(path):return
	var layout:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not layout is Dictionary or layout.get("schema")!=1:return
	_batches.clear()
	for i in _meshes.size():_batches.append(PackedFloat32Array())
	_random.seed=404
	for row in layout.get("roots",[]):
		var at:=site*Vector3(row[0],row[1],row[2])
		var size:=Vector2(.87,.43) if row[3]=="lawn" else (Vector2(1.23,.90) if row[3]=="tall" else Vector2(1.18,.66))
		var yaw:=_random.randf_range(0.,TAU)
		for k in 2:
			var kind:=2 if row[3]=="tall" else (3 if _meshes.size()>3 else k)
			_layout._add_patch(_batches[kind],_bounds[kind],at,yaw+k*1.57,size*site.basis.y.length(),_random.randf_range(0.,TAU),.0)
	for i in _meshes.size():
		if not _batches[i].is_empty():add_child(_batch(_meshes[i],_batches[i],true))
	_batches.clear()

## ForestA1 cards, wind and the Evergreen reaction field remain shared.
## Lower the tall shoots near the path for the eye-level camera.
func _scatter(x:float,z:float,h:float,tall:bool)->void:
	var verge:=smoothstep(.85,3.45,town.track(x,z))
	var drift:=sin(.43*x+.8*sin(z*.52))*cos(.54*z)
	var blade:=clampf(h*.89+.053*drift,.153,.371)
	var keep_tall:=tall and drift>.24 and verge>.95 and Vector2(x,z).length()>17.
	if town.summer_house and z>22. and z<35. and minf(absf(x),absf(x-30.))<4.:
		keep_tall=false
		blade*=.68
	super._scatter(x,z,blade*(.65+.35*verge),keep_tall)

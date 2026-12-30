extends RefCounted
## The compact world's cart tracks follow the collision surface. Only the
## near render record changes. Survey, distance mesh and physics stay live.
const Terrain=preload("terrain_proof.gd")
var _file:FileAccess
var _pages:Dictionary={}
var _valley

func bind(w):
	if not w.compact or w.mode!="World" or "cp16-stepped-paths" in w.args:return
	# The authentic CP15 capture mounts its own older terrain reader.
	if not w.valley.has_method("surface_points"):return
	var folder:=ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var local:=folder.path_join("shoulder16.bin")
	var signature:String
	if w.valley.get("terrain_proof"):
		var trial:=Terrain.selected(w.valley)
		if trial not in [5,6,7,8] or "cp16-stepped-pit" in w.args:return
		local=folder.path_join(["quarryLane16.bin","saddleLane16.bin","copseLane16.bin","coveLane16.bin"][trial-5])
		var check_source:=FileAccess.open(Terrain.local_path(trial),FileAccess.READ)
		if not check_source:return
		check_source.seek(32)
		signature=check_source.get_buffer(32).hex_encode()
	elif "cp16-narrow" in w.args or not FileAccess.file_exists(local):
		local=folder.path_join("treads16.bin")
	if not FileAccess.file_exists(local):return
	var f:=FileAccess.open(local,FileAccess.READ)
	if not f or f.get_length()<68 or f.get_length()>16*1024*1024:return
	if signature.is_empty():signature=FileAccess.get_sha256(Terrain.SOURCE)
	if f.get_buffer(32).hex_encode()!=signature:return
	var expected:=f.get_buffer(32)
	var check:=HashingContext.new()
	check.start(HashingContext.HASH_SHA256)
	while f.get_position()<f.get_length():
		check.update(f.get_buffer(mini(262144,f.get_length()-f.get_position())))
	if check.finish()!=expected:return
	f.seek(64)
	var count:=f.get_32()
	if count<1 or count>w.valley.sizes.size():return
	var pages:Dictionary={}
	for i in count:
		if f.get_length()-f.get_position()<16:return
		var key:=f.get_buffer(8).to_int32_array()
		var tile:=Vector2i(key[0],key[1])
		var size:=f.get_32()
		var compressed:=f.get_32()
		if not w.valley.sizes.has(tile) or pages.has(tile):return
		if size%48!=0 or size<=w.valley.SIDE_VERTS*48 or size>4*1024*1024:return
		if compressed<1 or compressed>f.get_length()-f.get_position():return
		pages[tile]=f.get_position()-8
		f.seek(f.get_position()+compressed)
	if f.get_length()!=f.get_position():return
	_file=f
	_pages=pages
	_valley=w.valley

func record(key:Vector2i):
	if not _pages.has(key):return null
	_file.seek(_pages[key])
	return _file

func set_enabled(on:bool):
	if not is_instance_valid(_valley) or on==(_valley.trail_finish==self):return
	_valley.trail_finish=self if on else null
	# A comparison can be requested with pages already streamed. Re-read
	# only their drawing data. The collider and all child nodes survive.
	var pos:int=_valley.file.get_position()
	for key in _valley.near:
		if not _pages.has(key):continue
		_valley.file.seek(_valley.sizes[key])
		var data:PackedVector3Array=_valley.surface_points(key,true)
		_valley.near[key].mesh=_valley.panels(data)
	_valley.file.seek(pos)
	_valley.refresh_rim()

func clear():
	if is_instance_valid(_valley) and _valley.trail_finish==self:
		_valley.trail_finish=null
	_valley=null
	_pages.clear()
	_file=null

extends SceneTree
## Pack only the original GAF authoring result, never a proprietary reference dump.
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size() not in [1, 2]:quit(2);return
	var folder:=args[0];var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("metadata.json")))
	if not meta is Dictionary or meta.get("scope","")!="Original GAF static diffuse transport; not native Lumen":quit(2);return
	var portable: bool = meta.get("receiver_encoding", "") == "portable-sky-transfer/1"
	if portable and args.size() != 2:quit(2);return
	var output := args[1] if args.size() == 2 else "res://assets/graphics/world_map_terrain_transport_v001/transport.res"
	if output.get_extension() != "res" or (args.size() == 2 and FileAccess.file_exists(output)):quit(2);return
	var resource:=Resource.new()
	for key in meta:resource.set_meta(key,meta[key])
	for key in (["sky"] if portable else ["sky","sun"]):
		var data:=FileAccess.get_file_as_bytes(folder.path_join(key+".bin")).to_float32_array()
		if data.size()!=int(meta.count)*3:quit(2);return
		resource.set_meta(key,data)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output).get_base_dir())
	quit(ResourceSaver.save(resource,output,ResourceSaver.FLAG_COMPRESS))

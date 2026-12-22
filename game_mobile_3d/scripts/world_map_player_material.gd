extends RefCounted
## Strict PBR adapter. No source assets or native bytecode are embedded here.
const SHADER=preload("res://materials/world_map_player_pbr.gdshader")
const CB_PATH="godot_lab/world_map_unified_showcase_v001/player_light_audit_v001/hero_draws/event856_PIX_GENERIC_PIPELINE_STAGE_PS_r3.bin"
const CB_SHA="e364754a2009f38b96e60362eb9a6b8fcd6315a3f6d816570333ff1dc46e3d71"
const SKIN_RGBA_SHA="a08cb0963081657956181ca610a383b1384b101ee3129f95d5166226c7ec2025"
const ORM_RGBA_SHA="99d8ff9d3c111806dbdd7c85cda9ba3def9620aa56cae793fd9cd8a2572b0c9b"
const PHASE_PROOF="godot_lab/world_map_unified_showcase_v001/player_material_phases_v001/phase-proof.private.json"
const PHASE_SHA="328a90e94088ee3b5143ff3d778dd67d13fbf9613ad7caf8d3237e4cf414ffb4"
var variants:Dictionary={}
var profile:Dictionary={}
var skin_mask:Texture2D
var phase_verified:=false

func _init()->void:
	if not OS.has_feature("editor"):return
	var research:=OS.get_environment("MD2_RESEARCH_ROOT")
	if research.is_empty():research="C:/Users/ADMIN/Desktop/MD2 Research"
	var path:=research.path_join(CB_PATH)
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=CB_SHA:return
	var values:=FileAccess.get_file_as_bytes(path).to_float32_array()
	if values.size()<40:return
	profile={"roughness":Vector3(values[35],values[36],values[37]),"self_light":values[28]}
	_load_phase_proof(research)
	var mask_path:=research.path_join("extracted/2026-10-25 19-26-25/Game/Spicewood/Art/Characters/Player/Skins/Valorie/T_Valorie_MRES.png")
	if FileAccess.file_exists(mask_path):
		var image:=Image.load_from_file(mask_path)
		if image!=null and image.get_size()==Vector2i(64,64):
			image.convert(Image.FORMAT_RGBA8)
			var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(image.get_data())
			if digest.finish().hex_encode()=="26e10dc3da0acbb9e319b5e0e2fc7a476fcdfe51dace0c0dc10eb0ed69938abc":
				var alpha:=PackedByteArray();var bytes:=image.get_data()
				for i in 4096:alpha.append(bytes[i*4+3])
				skin_mask=ImageTexture.create_from_image(Image.create_from_data(64,64,false,Image.FORMAT_R8,alpha))

func _load_phase_proof(research:String)->void:
	phase_verified=false
	var path:=research.path_join(PHASE_PROOF)
	if not FileAccess.file_exists(path)or FileAccess.get_sha256(path)!=PHASE_SHA:return
	var proof=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not proof is Dictionary or proof.get("schema")!="private-valorie-phase-material-proof/1"or proof.get("prefix_bytes")!=160:return
	if proof.get("skin_rgba_sha256")!=SKIN_RGBA_SHA or proof.get("mres_rgba_sha256")!="26e10dc3da0acbb9e319b5e0e2fc7a476fcdfe51dace0c0dc10eb0ed69938abc":return
	var rows=proof.get("samples")
	if not rows is Array or rows.size()!=9:return
	for i in 9:
		var row=rows[i]
		if not row is Dictionary or row.get("frame")!=i+1:return
		for key in ["shader_sha256","skin_rgba_sha256","mres_rgba_sha256","prefix_sha256"]:
			if row.get(key)!=proof.get(key):return
		var relative=row.get("cb")
		if not relative is String or relative.is_absolute_path()or relative.contains("..")or not relative.begins_with("godot_lab/world_map_unified_showcase_v001/player_material_phases_v001/frame_"):return
		var file:=FileAccess.open(research.path_join(relative),FileAccess.READ)
		if file==null:return
		var bytes:=file.get_buffer(160)
		var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(bytes)
		if bytes.size()!=160 or digest.finish().hex_encode()!=proof.prefix_sha256:return
		var values:=bytes.to_float32_array()
		if Vector3(values[35],values[36],values[37])!=profile.roughness or values[28]!=profile.self_light:return
	phase_verified=true

func available()->bool:
	return RenderingServer.get_current_rendering_method()=="mobile" and RenderingServer.get_rendering_device()!=null \
		and not ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_vertex_shading") \
		and not ProjectSettings.get_setting("rendering/lights_and_shadows/use_physical_light_units",false)

func source_skin(node:MeshInstance3D,source:BaseMaterial3D)->bool:
	if profile.is_empty() or not str(node.name) in ["SabrePrototypeBody","SabrePrototypeFace"]:return false
	return texture_matches(source.albedo_texture,SKIN_RGBA_SHA) and texture_matches(source.roughness_texture,ORM_RGBA_SHA) \
		and source.roughness_texture==source.metallic_texture and source.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN \
		and source.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE and source.roughness==1.0

const SABRE_ORM_SHA := "fb1416515d537bd45f0ceba2f94bb18ffe6b0ac7f6dfcd23b404c924506b56ba"
var sabre: ShaderMaterial

func texture_matches(texture:Texture2D,sha:String,size:=64)->bool:
	if texture==null:return false
	var image:=texture.get_image()
	if image==null or image.get_size()!=Vector2i(size,size):return false
	image.convert(Image.FORMAT_RGBA8)
	var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(image.get_data())
	return digest.finish().hex_encode()==sha

func supports(node:MeshInstance3D,source:BaseMaterial3D,kai_surface:=false)->bool:
	if not source is StandardMaterial3D:return false
	if node.material_override!=null or source.next_pass!=null:return false
	if not kai_surface and (source.albedo_texture==null or source.texture_repeat):return false
	if source.cull_mode!=BaseMaterial3D.CULL_DISABLED and not (kai_surface and source.cull_mode==BaseMaterial3D.CULL_BACK):return false
	if ((source.texture_filter!=BaseMaterial3D.TEXTURE_FILTER_NEAREST and source.albedo_texture!=null)
		or not source.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED,BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]
		or source.shading_mode!=BaseMaterial3D.SHADING_MODE_PER_PIXEL
		or source.diffuse_mode!=BaseMaterial3D.DIFFUSE_BURLEY or source.specular_mode!=BaseMaterial3D.SPECULAR_SCHLICK_GGX
		or source.depth_draw_mode!=BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		or source.uv1_scale!=Vector3.ONE or source.uv1_offset!=Vector3.ZERO
		or source.vertex_color_use_as_albedo or source.disable_ambient_light or source.disable_receive_shadows or source.disable_fog):return false
	if source.alpha_antialiasing_mode!=BaseMaterial3D.ALPHA_ANTIALIASING_OFF or source.billboard_mode!=BaseMaterial3D.BILLBOARD_DISABLED \
		or source.grow or source.proximity_fade_enabled or source.distance_fade_mode!=BaseMaterial3D.DISTANCE_FADE_DISABLED:return false
	# These two inert flags are allowed only because vertex color and height mapping
	# have already been excluded. All other non-feature behavior needs a new adapter.
	for flag in BaseMaterial3D.FLAG_MAX:
		if kai_surface and flag==BaseMaterial3D.FLAG_USE_TEXTURE_REPEAT:continue
		if source.get_flag(flag) and not flag in [BaseMaterial3D.FLAG_SRGB_VERTEX_COLOR,BaseMaterial3D.FLAG_INVERT_HEIGHTMAP]:return false
	for feature in BaseMaterial3D.FEATURE_MAX:
		if feature!=BaseMaterial3D.FEATURE_EMISSION and source.get_feature(feature):return false
	return true

func variant(cutout:bool,direct:bool,sky:bool,cull_back:=false,repeat_uv:=false,portable:=false,shade_return:=false)->Shader:
	var key:=str([cutout,direct,sky,cull_back,repeat_uv,portable,shade_return])
	if not variants.has(key):
		var header:="shader_type spatial;"
		if portable:header+="\n#define GAF_PORTABLE_PLAYER"
		if direct and shade_return:header+="\n#define GAF_ACTOR_SHADE_RETURN"
		if cutout:header+="\n#define GAF_PLAYER_CUTOUT"
		if direct:header+="\n#define GAF_PLAYER_DIRECT"
		if sky:header+="\n#define GAF_PLAYER_SKY"
		var code:=SHADER.code.replace("shader_type spatial;",header)
		if cull_back:code=code.replace("render_mode cull_disabled", "render_mode cull_back")
		if repeat_uv:code=code.replace("repeat_disable", "repeat_enable")
		if ProjectSettings.get_setting_with_override("rendering/shading/overrides/force_lambert_over_burley"):
			code=code.replace("diffuse_burley","diffuse_lambert").replace(header,header+"\n#define GAF_WORLD_FORCE_LAMBERT")
		var shader:=Shader.new();shader.code=code;variants[key]=shader
	return variants[key]

func channel(value:int)->Vector4:
	if value==BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE:return Vector4(1./3.,1./3.,1./3.,0)
	var result:=Vector4.ZERO;result[value]=1.;return result

func create(node:MeshInstance3D,source:BaseMaterial3D,tint:Color,kai_surface:=false)->ShaderMaterial:
	if not available() or not supports(node,source,kai_surface):return null
	var m:=ShaderMaterial.new()
	m.shader=variant(source.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,false,false,
		source.cull_mode==BaseMaterial3D.CULL_BACK,source.texture_repeat)
	m.render_priority=source.render_priority
	for pair:Array in [["atlas",source.albedo_texture],["albedo_tint",tint],["metal_map",source.metallic_texture],["rough_map",source.roughness_texture],
		["metal_channel",channel(source.metallic_texture_channel)],["rough_channel",channel(source.roughness_texture_channel)],
		["native_metallic",source.metallic],["native_roughness",source.roughness],["native_specular",source.metallic_specular],
		["cutout",source.alpha_scissor_threshold],["glow_map",source.emission_texture],["glow_tint",source.emission],
		["glow_energy",source.emission_energy_multiplier],["glow_enabled",source.emission_enabled],["glow_add",source.emission_operator==BaseMaterial3D.EMISSION_OP_ADD]]:
		m.set_shader_parameter(pair[0],pair[1])
	if node.name == &"SabrePrototypeSabre" and source.roughness_texture == source.metallic_texture \
			and source.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN \
			and source.metallic_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_BLUE \
			and texture_matches(source.roughness_texture, SABRE_ORM_SHA, 32):
		sabre = m
	var verified:=not kai_surface and source_skin(node,source);m.set_meta("verified_valorie",verified)
	if kai_surface and source.metallic == 0. and not source.emission_enabled:
		m.set_meta("kai_matte_lighting", true)
		# Only the verified skin's raised gear uses this atlas. Keep the face,
		# base cloth and the light fixture on their original response.
		if source.albedo_texture != null and source.albedo_texture.resource_name == "Kai_Gear_Lightly_Dusted_Wraps_64x64":
			m.set_meta("kai_gear", true)
		m.set_shader_parameter("gaf_matte_opening", true)
	if verified:
		m.set_shader_parameter("roughness_transform",profile.roughness);m.set_shader_parameter("self_light_scale",profile.self_light)
		if skin_mask!=null:m.set_shader_parameter("skin_profile_mask",skin_mask);m.set_meta("has_profile_mask",true)
	return m

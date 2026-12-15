extends CompositorEffect
## Integrates one original participating medium before any surface is shaded.
var texture:=Texture3DRD.new()
var _mutex:=Mutex.new()
const DepthMapping := preload("res://materials/world_map_mist_depth.gdshaderinc")
const LEGACY_PATH_SOURCE_BYTES := 32
const PATH_SOURCE_BYTES := 48
const GPU_PARAMETER_BYTES := 224 + PATH_SOURCE_BYTES
const DIRECTIONAL_PARAMETER_BYTES := 64
const DIRECTIONAL_REGION_BYTES := 32
const EAST_DIRECTIONAL_BYTES := 48
const LOCAL_MIST_BYTES := 48
const DEPTH_SCATTER_BYTES := 32
const GROUND_HAZE_BYTES := 32
const REAR_AMBIENT_BYTES := 32
const SKY_AIR_BYTES := 48
const NEAR_CLEARANCE_BYTES := 16
const LANTERN_GRID_BYTES := 16 + 36 * 16
const MAX_NEAR_CLEARANCE := .85
const MAX_DEPTH_SCATTER_GAIN := 6.0
const MAX_DEPTH_OPTICAL_GAIN := .85
const DEPTH_SCATTER_START_M := 2.0
const DEPTH_SCATTER_RAMP_M := 6.0
var sky_grid: Texture3D
var directional_grid: ImageTexture3D
var east_directional_grid: ImageTexture3D
var directional_region := false
var directional_ambient_limit := false
var directional_provider: Callable
var directional_response_provider: Callable
var _directional_parameters := PackedByteArray()
var _directional_response_parameters := PackedByteArray()
var _parameters:=PackedByteArray()
var _path_parameters := PackedByteArray()
var _local_mist_parameters := PackedByteArray()
var _additional_mist_parameters := PackedByteArray()
var _overlap_mist_parameters := PackedByteArray()
var _lantern_grid := PackedByteArray()
# Set once before allocation on multilevel maps. A stationary fixture keeps
# its own snapshot so a moving player's grid never controls its visibility.
var path_blockers: Callable
var _path_grid := PackedByteArray()
var _path_origin := Vector3.INF
var _empty_lantern_header := PackedFloat32Array([0., 0., 0., 0.]).to_byte_array()
var _depth_scatter_parameters := PackedByteArray()
var _ground_haze_parameters := PackedByteArray()
var _rear_ambient_parameters := PackedByteArray()
var _sky_parameters := PackedByteArray()
var _near_clearance_parameters := PackedByteArray()
var _size:=Vector2i.ZERO
var _noise:=RID()
var _light:=RID()
var _allocated_light:=RID()
var _state:={"ready":false,"error":"","frames":0,"rebuilds":0,"bytes":0,"local_mist_gain":0.,"additional_mist_gain":0.,"overlap_mist_gain":0.}
var _resources:Array[RID]=[]
var _allocated:=Vector2i.ZERO
var _buffer:=RID()
var _shader := RID()
var _pipeline := RID()
var _pipeline_defines := ""
var _uniform:=RID()
func _init():effect_callback_type=EFFECT_CALLBACK_TYPE_PRE_OPAQUE
func configure(parameters:PackedByteArray,size:Vector2i,noise:RID,light:RID=RID())->void:
	configure_path_light(parameters,size,noise,light,PackedFloat32Array())

func _prepare_path_grid(path: PackedFloat32Array) -> PackedByteArray:
	if path_blockers.is_null() or path.size() < 8 or path[7] <= 0.:
		return _path_grid
	var source := Vector3(path[0], path[1], path[2])
	if source == _path_origin:
		return _path_grid
	_path_origin = source
	var grid: PackedByteArray = path_blockers.call(source, 1.) if path_blockers.is_valid() else PackedByteArray()
	return grid if grid.size() == LANTERN_GRID_BYTES else PackedByteArray()

func configure_path_light(parameters: PackedByteArray, size: Vector2i, noise: RID, light: RID, path_light: PackedFloat32Array) -> void:
	configure_with_local_mist(parameters,size,noise,light,path_light,PackedFloat32Array())

func configure_with_local_mist(parameters: PackedByteArray, size: Vector2i, noise: RID, light: RID,
		path_light: PackedFloat32Array, local_mist: PackedFloat32Array) -> void:
	configure_with_mist_regions(parameters, size, noise, light, path_light, local_mist, PackedFloat32Array())

func configure_with_mist_regions(parameters: PackedByteArray, size: Vector2i, noise: RID, light: RID,
		path_light: PackedFloat32Array, local_mist: PackedFloat32Array, additional_mist: PackedFloat32Array) -> void:
	configure_with_depth_scatter(parameters, size, noise, light, path_light, local_mist, additional_mist, 0.0)

func configure_with_depth_scatter(parameters: PackedByteArray, size: Vector2i, noise: RID, light: RID,
		path_light: PackedFloat32Array, local_mist: PackedFloat32Array, additional_mist: PackedFloat32Array,
		depth_scatter: float, depth_color: Vector3 = Vector3.ZERO, depth_optical: float = 0.0,
		depth_scatter_offset: float = DEPTH_SCATTER_START_M, morning_optical: float = 0.0,
		depth_scatter_ramp: float = DEPTH_SCATTER_RAMP_M, ground_haze := PackedFloat32Array(),
		entry_scatter_gain: float = 0., sky_air := PackedFloat32Array(), entry_depth_balance := 0.,
		rear_ambient := PackedFloat32Array(), near_clearance := 0., depth_schedule := Vector3.ZERO,
		overlap_mist := PackedFloat32Array(), lantern_grid := PackedByteArray()) -> void:
	var path_bytes := path_light.to_byte_array()
	var path_grid := _prepare_path_grid(path_light)
	if path_bytes.size() == LEGACY_PATH_SOURCE_BYTES:
		path_bytes.resize(PATH_SOURCE_BYTES)
	elif path_bytes.size() != PATH_SOURCE_BYTES:
		path_bytes.resize(PATH_SOURCE_BYTES)
		path_bytes.fill(0)
	var directional_bytes := PackedByteArray()
	var directional_response_bytes := PackedByteArray()
	if directional_grid != null:
		if directional_provider.is_valid():
			var values: PackedFloat32Array = directional_provider.call()
			directional_bytes = values.to_byte_array()
		var expected := _directional_byte_count()
		if directional_bytes.size() != expected:
			directional_bytes.resize(expected)
			directional_bytes.fill(0)
		if directional_response_provider.is_valid():
			var response: Vector2 = directional_response_provider.call()
			directional_response_bytes = PackedFloat32Array([response.x, response.y, 0., 0.]).to_byte_array()
	var local_bytes := local_mist.to_byte_array()
	if local_bytes.size() != LOCAL_MIST_BYTES:
		local_bytes.resize(LOCAL_MIST_BYTES)
		local_bytes.fill(0)
	var additional_bytes := additional_mist.to_byte_array()
	if additional_bytes.size() != LOCAL_MIST_BYTES:
		additional_bytes.resize(LOCAL_MIST_BYTES)
		additional_bytes.fill(0)
	var overlap_bytes := overlap_mist.to_byte_array() if overlap_mist.size() == 12 else PackedByteArray()
	overlap_bytes.resize(LOCAL_MIST_BYTES)
	var entry := parameters.decode_float(12) if parameters.size() >= 16 else 0.0
	var gain := clampf(depth_scatter, 0.0, MAX_DEPTH_SCATTER_GAIN) if entry > 0.0 and is_finite(depth_scatter) else 0.0
	var color := depth_color if gain > 0.0 and depth_color.is_finite() else Vector3.ZERO
	var optical_gain := clampf(depth_optical, 0.0, MAX_DEPTH_OPTICAL_GAIN) if entry > 0.0 and is_finite(depth_optical) else 0.0
	# The morning and twilight windows are disjoint. Negative gain selects the bounded morning band.
	if optical_gain == 0.0 and entry > 0.0 and is_finite(morning_optical):
		optical_gain = -clampf(morning_optical, 0.0, MAX_DEPTH_OPTICAL_GAIN)
	var offset := maxf(0.0, depth_scatter_offset) if is_finite(depth_scatter_offset) else DEPTH_SCATTER_START_M
	var ramp := maxf(depth_scatter_ramp, 0.001) if is_finite(depth_scatter_ramp) else DEPTH_SCATTER_RAMP_M
	var balance := clampf(entry_depth_balance, 0., 1.) if entry > 0. and is_finite(entry_depth_balance) else 0.
	var depth_bytes := PackedFloat32Array([entry + offset, entry + offset + ramp,
		gain, optical_gain, color.x, color.y, color.z, balance]).to_byte_array()
	var ground_haze_bytes := ground_haze.to_byte_array() if ground_haze.size() == 8 else PackedByteArray()
	ground_haze_bytes.resize(GROUND_HAZE_BYTES)
	ground_haze_bytes.encode_float(28, clampf(entry_scatter_gain, 0., 4.) if entry > 0. and is_finite(entry_scatter_gain) else 0.)
	var rear_ambient_bytes := rear_ambient.to_byte_array() if entry > 0. and rear_ambient.size() == 8 else PackedByteArray()
	rear_ambient_bytes.resize(REAR_AMBIENT_BYTES)
	var sky_bytes := PackedByteArray()
	if sky_grid != null:
		sky_bytes = sky_air.to_byte_array()
		if sky_bytes.size() != SKY_AIR_BYTES:
			sky_bytes.resize(SKY_AIR_BYTES)
			sky_bytes.fill(0)
	_mutex.lock()
	_parameters=parameters.duplicate()
	_path_parameters = path_bytes
	_path_grid = path_grid
	_directional_parameters = directional_bytes
	_directional_response_parameters = directional_response_bytes
	_local_mist_parameters = local_bytes
	_additional_mist_parameters = additional_bytes
	_overlap_mist_parameters = overlap_bytes
	_lantern_grid = lantern_grid if lantern_grid.size() == LANTERN_GRID_BYTES else PackedByteArray()
	_depth_scatter_parameters = depth_bytes
	_ground_haze_parameters = ground_haze_bytes
	_rear_ambient_parameters = rear_ambient_bytes
	_sky_parameters = sky_bytes
	var clearance := clampf(near_clearance, 0., MAX_NEAR_CLEARANCE) if entry > 0. and is_finite(near_clearance) else 0.
	_near_clearance_parameters = PackedFloat32Array([clearance, depth_schedule.x, depth_schedule.y, depth_schedule.z]).to_byte_array()
	if _parameters.size()==176:_parameters.resize(224) # Legacy fixtures: neutral new-light branch.
	_state.point_kernel=_parameters.size()==224 and _parameters.decode_float(172)>.5
	var needs_allocation: bool = _state.error.is_empty() and (size != _allocated or light != _allocated_light)
	_size=size;_noise=noise;_light=light
	if needs_allocation:
		_state.ready = false
	_mutex.unlock()
	if needs_allocation:
		# Rebind the volume before the frame records draw commands using it.
		RenderingServer.call_on_render_thread(_prepare_allocation)
func snapshot()->Dictionary:
	_mutex.lock();var copy:=_state.duplicate();_mutex.unlock()
	if not enabled:
		copy.local_mist_gain=0.
		copy.additional_mist_gain=0.
		copy.overlap_mist_gain=0.
		copy.sky_air_gain=0.
	return copy
func near_entry_m() -> float:
	_mutex.lock()
	var entry := _parameters.decode_float(12) if _parameters.size() >= 16 else 0.0
	_mutex.unlock()
	return entry
func _report(key:String,value:Variant):
	_mutex.lock();_state[key]=value;_mutex.unlock()
func _keep(rid:RID)->RID:
	if rid.is_valid():_resources.append(rid)
	return rid

func _directional_byte_count() -> int:
	if directional_grid == null:
		return 0
	return DIRECTIONAL_PARAMETER_BYTES + (DIRECTIONAL_REGION_BYTES if directional_region else 0) \
		+ (EAST_DIRECTIONAL_BYTES if east_directional_grid != null else 0)

func _ensure_pipeline(rd: RenderingDevice) -> bool:
	var defines := "\n#define GAF_SKY_AIR" if sky_grid != null else ""
	if not path_blockers.is_null():
		defines += "\n#define GAF_PATH_TERRAIN"
	if directional_grid != null:
		defines += "\n#define GAF_DIRECTIONAL_AIR"
		if east_directional_grid != null:
			defines += "\n#define GAF_EAST_DIRECTIONAL_AIR"
		if directional_region:
			defines += "\n#define GAF_DIRECTIONAL_REGION"
		if directional_response_provider.is_valid():
			defines += "\n#define GAF_DIRECTIONAL_RESPONSE"
		elif directional_ambient_limit:
			defines += "\n#define GAF_DIRECTIONAL_AMBIENT_LIMIT"
	# Dimensions affect the volume storage. The shader only depends on the input layout.
	if _pipeline.is_valid() and defines == _pipeline_defines:
		return true

	_release_pipeline(rd)
	var kernel := FileAccess.get_file_as_string("res://materials/world_map_mist_field.glsl")
	if kernel.is_empty():
		_report("error", "Missing mist kernel source")
		return false
	var source := RDShaderSource.new()
	source.source_compute = kernel.replace("#[compute]", "").replace("// GAF_MIST_DEPTH_MAPPING",
		"#define GAF_RUNTIME_MIST_DEPTH\n" + DepthMapping.code)
	if not defines.is_empty():
		source.source_compute = source.source_compute.replace("#version 450", "#version 450" + defines)
	var spirv := rd.shader_compile_spirv_from_source(source)
	var error := spirv.get_stage_compile_error(RenderingDevice.SHADER_STAGE_COMPUTE)
	if not error.is_empty():
		_report("error", error)
		return false
	_shader = rd.shader_create_from_spirv(spirv)
	if not _shader.is_valid():
		return false
	_pipeline = rd.compute_pipeline_create(_shader)
	if not _pipeline.is_valid():
		_release_pipeline(rd)
		return false
	_pipeline_defines = defines
	return true

func _build(rd:RenderingDevice,size:Vector2i,noise:RID,light:RID)->bool:
	var shape:=RDTextureFormat.new();shape.texture_type=RenderingDevice.TEXTURE_TYPE_3D
	shape.width=size.x;shape.height=size.y;shape.depth=32;shape.format=RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	shape.usage_bits=RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT|RenderingDevice.TEXTURE_USAGE_STORAGE_BIT|RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	if not rd.texture_is_format_supported_for_usage(shape.format,shape.usage_bits):_report("error","RGBA16F volume storage unavailable");return false
	var volume:=_keep(rd.texture_create(shape,RDTextureView.new()))
	if not _ensure_pipeline(rd):
		return false
	var parameter_size := GPU_PARAMETER_BYTES + 3 * LOCAL_MIST_BYTES + DEPTH_SCATTER_BYTES + GROUND_HAZE_BYTES + REAR_AMBIENT_BYTES \
		+ _directional_byte_count() + NEAR_CLEARANCE_BYTES + LANTERN_GRID_BYTES
	if not path_blockers.is_null():
		parameter_size += LANTERN_GRID_BYTES
	if directional_grid != null and directional_response_provider.is_valid():
		parameter_size += 16
	if sky_grid != null:
		parameter_size += SKY_AIR_BYTES
	_buffer=_keep(rd.uniform_buffer_create(parameter_size))
	var sampler_state:=RDSamplerState.new();sampler_state.min_filter=RenderingDevice.SAMPLER_FILTER_LINEAR;sampler_state.mag_filter=RenderingDevice.SAMPLER_FILTER_LINEAR
	var sampler:=_keep(rd.sampler_create(sampler_state));var noise_rd:=RenderingServer.texture_get_rd_texture(noise)
	if not volume.is_valid() or not noise_rd.is_valid():return false
	var image:=RDUniform.new();image.uniform_type=RenderingDevice.UNIFORM_TYPE_IMAGE;image.binding=0;image.add_id(volume)
	var sample:=RDUniform.new();sample.uniform_type=RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE;sample.binding=1;sample.add_id(sampler);sample.add_id(noise_rd)
	var settings:=RDUniform.new();settings.uniform_type=RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER;settings.binding=2;settings.add_id(_buffer)
	var light_rd:=RenderingServer.texture_get_rd_texture(light)if light.is_valid()else RID()
	if not light_rd.is_valid():
		var white:=RDTextureFormat.new();white.texture_type=RenderingDevice.TEXTURE_TYPE_3D;white.width=1;white.height=1;white.depth=1;white.format=RenderingDevice.DATA_FORMAT_R8_UNORM;white.usage_bits=RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
		light_rd=_keep(rd.texture_create(white,RDTextureView.new(),[PackedByteArray([255])]))
	var lighting:=RDUniform.new();lighting.uniform_type=RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE;lighting.binding=3;lighting.add_id(sampler);lighting.add_id(light_rd)
	var bindings: Array[RDUniform] = [image, sample, settings, lighting]
	if directional_grid != null:
		var direction_rd := RenderingServer.texture_get_rd_texture(directional_grid.get_rid())
		if not direction_rd.is_valid(): return false
		var direction := RDUniform.new()
		direction.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		direction.binding = 4
		direction.add_id(sampler)
		direction.add_id(direction_rd)
		bindings.append(direction)
		if east_directional_grid != null:
			var east_rd := RenderingServer.texture_get_rd_texture(east_directional_grid.get_rid())
			if not east_rd.is_valid():
				return false
			var east := RDUniform.new()
			east.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
			east.binding = 6
			east.add_id(sampler)
			east.add_id(east_rd)
			bindings.append(east)
	if sky_grid != null:
		var sky_rd := RenderingServer.texture_get_rd_texture(sky_grid.get_rid())
		if not sky_rd.is_valid():
			return false
		var sky_light := RDUniform.new()
		sky_light.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		sky_light.binding = 5
		sky_light.add_id(sampler)
		sky_light.add_id(sky_rd)
		bindings.append(sky_light)
	_uniform=_keep(rd.uniform_set_create(bindings,_shader,0))
	if not _uniform.is_valid():return false
	texture.texture_rd_rid=volume
	_mutex.lock();_allocated=size;_allocated_light=light;_state.bytes=size.x*size.y*32*8;_state.rebuilds+=1;_mutex.unlock()
	return true

func _prepare_allocation() -> void:
	_mutex.lock()
	var size := _size
	var noise := _noise
	var light := _light
	var failed: bool = not _state.error.is_empty()
	_mutex.unlock()
	var rd := RenderingServer.get_rendering_device()
	if rd == null or size.x <= 0 or failed or (size == _allocated and light == _allocated_light):
		return
	_release_grid(rd)
	if not _build(rd, size, noise, light) and snapshot().error.is_empty():
		_report("error", "Could not create mist field")

func _render_callback(kind:int,data:RenderData)->void:
	if kind!=effect_callback_type:return
	_mutex.lock()
	var parameters := _parameters.duplicate()
	var path_parameters := _path_parameters
	var directional_parameters := _directional_parameters
	var directional_response_parameters := _directional_response_parameters
	var local_parameters := _local_mist_parameters
	var additional_parameters := _additional_mist_parameters
	var overlap_parameters := _overlap_mist_parameters
	var lantern_grid := _lantern_grid
	var path_grid := _path_grid
	var depth_scatter_parameters := _depth_scatter_parameters
	var ground_haze_parameters := _ground_haze_parameters
	var rear_ambient_parameters := _rear_ambient_parameters
	var sky_parameters := _sky_parameters
	var near_clearance_parameters := _near_clearance_parameters
	var size := _size
	var light := _light
	var error: String = _state.error
	_mutex.unlock()
	if parameters.size()!=224 or size.x<=0 or not error.is_empty():return
	var rd:=RenderingServer.get_rendering_device();var buffers:=data.get_render_scene_buffers() as RenderSceneBuffersRD
	if rd==null or buffers==null or buffers.get_view_count()!=1:return
	if size != _allocated or light != _allocated_light:
		return
	parameters.append_array(path_parameters)
	parameters.append_array(directional_parameters)
	parameters.append_array(directional_response_parameters)
	parameters.append_array(local_parameters)
	parameters.append_array(additional_parameters)
	parameters.append_array(depth_scatter_parameters)
	parameters.append_array(ground_haze_parameters)
	parameters.append_array(rear_ambient_parameters)
	parameters.append_array(sky_parameters)
	parameters.append_array(near_clearance_parameters)
	parameters.append_array(overlap_parameters)
	if not path_blockers.is_null():
		if path_grid.is_empty():
			parameters.append_array(_empty_lantern_header)
			parameters.resize(parameters.size() + LANTERN_GRID_BYTES - _empty_lantern_header.size())
		else:
			parameters.append_array(path_grid)
	if lantern_grid.is_empty():
		# Zero the enable flag even after a previously lit frame.
		parameters.append_array(_empty_lantern_header)
	else:
		parameters.append_array(lantern_grid)
	rd.buffer_update(_buffer,0,parameters.size(),parameters)
	var list:=rd.compute_list_begin();rd.compute_list_bind_compute_pipeline(list,_pipeline);rd.compute_list_bind_uniform_set(list,_uniform,0)
	rd.compute_list_dispatch(list,ceili(size.x/8.),ceili(size.y/8.),1);rd.compute_list_end()
	_mutex.lock()
	_state.ready=true
	_state.frames+=1
	_state.depth_schedule = Vector3(near_clearance_parameters.decode_float(4),
		near_clearance_parameters.decode_float(8), near_clearance_parameters.decode_float(12))
	_state.local_mist_gain=local_parameters.decode_float(12)
	_state.additional_mist_gain=additional_parameters.decode_float(12)
	_state.overlap_mist_gain=overlap_parameters.decode_float(12)
	_state.sky_air_gain=sky_parameters.decode_float(12) if not sky_parameters.is_empty() else 0.
	_mutex.unlock()
func release_frame_resources_on_render_thread() -> void:
	var rd := RenderingServer.get_rendering_device()
	if rd != null:
		_release_grid(rd)


func release_on_render_thread():
	var rd:=RenderingServer.get_rendering_device()
	if rd!=null:_release(rd)
func _release(rd: RenderingDevice) -> void:
	_release_grid(rd)
	_release_pipeline(rd)

func _release_pipeline(rd: RenderingDevice) -> void:
	if _pipeline.is_valid():
		rd.free_rid(_pipeline)
		_pipeline = RID()
	if _shader.is_valid():
		rd.free_rid(_shader)
		_shader = RID()
	_pipeline_defines = ""

func _release_grid(rd: RenderingDevice) -> void:
	texture.texture_rd_rid=RID()
	_resources.reverse()
	for rid in _resources:rd.free_rid(rid)
	_resources.clear();_mutex.lock();_allocated=Vector2i.ZERO;_allocated_light=RID();_state.ready=false;_state.bytes=0;_mutex.unlock()

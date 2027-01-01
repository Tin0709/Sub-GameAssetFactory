extends Node
## ArchitectureLab shares the gameplay pass only while walking a live
## street. Keep the studio WorldEnvironment out of the camera override.
const Finish=preload("forest_finish.gd")
class CameraAir extends Node:
	var environment:Environment
var look=Finish.new()
var presentation=look
var valley=null
var grove=null
const mode="Street"
# Match the CP14 surface shadow switch when returning to Jade in the Lab.
const compact=true
var view_mode="gameplay"
var biome_graphics=preload("res://assets/graphics/biomes/forest_reference.tres")
var street
var lighting
var camera
var lens_id=0
var args=OS.get_cmdline_user_args()
var day=0.
var original=[]
var prior_msaa
var choice=0

static func supported(view):
	if not OS.has_feature("editor") or not OS.has_feature("pc"):return false
	if view.compositor or view.get_viewport().screen_space_aa!=Viewport.SCREEN_SPACE_AA_DISABLED:return false
	if RenderingServer.get_current_rendering_method()!="mobile":return false
	var device=RenderingServer.get_rendering_device()
	var flags=RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT|RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	return device!=null and device.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,flags)

func bind(s):
	street=s
	camera=s.view
	lighting=s.lab.lighting
	var air=CameraAir.new()
	air.name="WorldEnvironment"
	air.environment=lighting.env
	add_child(air)
	add_child(look)
	look.setup(self)
	if look.phase:
		look.pockets.valley=self
		look.mist.lantern_blockers=look.pockets.blockers
		if "wet_floor" in args:select(1)

func ground(x,z):
	var land=street.plan.country
	if land and x>100.:
		var point=land.to_local(Vector3(x,0,z))
		if not land.v.old(point.x,point.z):return land.v.elevation(point.x,point.z)
	return 0.

func select(index):
	choice=index
	look.enabled=index!=2
	look.pockets.stronger=index==1

func prepare(walking):
	lens_id=1 if street.eyes else 0
	if not look.active:return
	if walking and lighting.lit and look.enabled:
		look.prepare()
	else:
		reset()

func apply():
	if not look.wanted():return
	if not look.active:
		original=Finish.Track.read_values(lighting.sun,Finish.Track.LIGHT)
		look.cached_sun=Finish.Track.read_values(lighting.sun,Finish.Clock.SHADOW)
		look.original_hdr=get_viewport().use_hdr_2d
		prior_msaa=get_viewport().msaa_3d
		get_viewport().msaa_3d=Viewport.MSAA_2X
	day=camera.environment.sky.sky_material.get_shader_parameter("day")
	look.sync()

func reset():
	if not look.active:return
	look.leave()
	get_viewport().msaa_3d=prior_msaa
	Finish.Track.write_values(lighting.sun,Finish.Track.LIGHT,original)
	lighting.set_minutes(lighting.minutes)

func _exit_tree():
	if look.active:get_viewport().msaa_3d=prior_msaa
	look.close()

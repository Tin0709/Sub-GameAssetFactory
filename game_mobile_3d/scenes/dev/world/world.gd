extends Node3D
var lighting=preload("../architecture/study_light.gd").new()
var street=preload("explore.gd").new()
var valley=preload("valley.gd").new()
var mill={"paused":false}
var panel=Label.new()
var workbench=null
var args=OS.get_cmdline_user_args()
var mode="B"
var camera
var manual=false
var started=Time.get_ticks_msec()
func _ready():
	Engine.max_fps=120
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	lighting.setup($Atmosphere,$Daylight)
	$Interface.add_child(panel)
	add_child(street)
	street.terrain=valley
	street.add_child(valley)
	for a in args:
		if a.begins_with("terrain="):mode=a.split("=")[1]
	valley.setup(mode)
	street.prepare(self)
	camera=street.view
	teleport(157,14)
	print("READY ",Time.get_ticks_msec()-started)
	for a in args:
		if a.begins_with("review="):
			manual=true
			$Interface.hide()
			await preload("proof.gd").new().run(self,a.substr(7))
			get_tree().quit()
func teleport(x,z):
	var pos=Vector3(x,valley.ground(x,z)+.26,z)
	valley.refresh(pos,true)
	street.player._reset_map_actor_at(pos,.19)
	street.player.set_physics_process(true)
	street.lens=3
	street.eyes=false
	street.actor.show()
	street.target=pos
	street.cam_y=pos.y
	street.orbit=.54
	street.pitch=.65
	street.zoom=.88
	street.lighting()
	street.frame_view()
func _process(dt):
	if manual or not camera:return
	var pos=street.player.showcase_display_position()
	valley.refresh(pos)
	street.target=pos
	street.cam_y=lerpf(street.cam_y,pos.y,1.-exp(-dt*17.))
	street.target.y=street.cam_y
	street.frame_view()
	valley.flora.mat.set_shader_parameter("hero",pos)
	valley.flora.mat.set_shader_parameter("follow",true)

extends Node3D
var lighting=preload("../architecture/study_light.gd").new()
var street=preload("explore.gd").new()
var valley=preload("valley.gd").new()
var lots=preload("lot_finish.gd").new()
var mill={"paused":false}
var panel=Label.new()
var workbench=null
var args=OS.get_cmdline_user_args()
var mode="World"
var camera
var manual=false
var wading=preload("wading.gd").new()
var sparks=preload("fireflies.gd").new()
var wash=preload("washday.gd").new()
var started=Time.get_ticks_msec()
func on_focus(active:bool):
	if active or args.is_empty():Engine.max_fps=120 if active else 30

# Share the gameplay phase-finish interface without loading another level.
var look
var daylight
const LightProfile=preload("res://scripts/landscape_light/day_profile.gd")
@export var daylight_profile:LightProfile=preload("res://assets/graphics/biomes/sycamore_day.tres")
var presentation
var grove=null
var view_mode="gameplay"
var biome_graphics=preload("res://assets/graphics/biomes/forest_reference.tres")
## Extra optical depth for the valley, independent of phase, zoom and ground cover.
@export_range(0.,1.,.01) var mist_lift:=.46
## Cool the added valley haze during the handoff to moonlight.
@export_range(0.,1.,.01) var dusk_sky_balance:=.72
@export_range(0.,1.,.01) var grass_shade:=.86
@export var grass_shade_enabled:=true
## Additional open-sky return on sheltered tips and woodland soil.
@export_range(0.,1.,.01) var understory_sky:=.65
## Project small, tree-relative gaps through overlapping layers of leaves.
@export_range(0.,.25,.01) var canopy_sun_gaps:=.11
## Flight only. Leave room for the fade before distant tree cards take over.
@export_range(100.,210.,1.) var flight_shadow_distance:=168.
## Compensate for larger shadow texels on low or distant gameplay views.
@export_range(0.,1.,.01) var shadow_span_compensation:=1.
## Narrow the high-sun filter on compact views, retaining the wide-view floor.
@export_range(0.,.3,.01) var high_sun_definition:=.18
## Ease long moving shadows across grass before moonrise.
@export_range(0.,.5,.01) var sunset_softness:=.4
## Smooth low morning shadows without widening the noon filter.
@export_range(0.,.5,.01) var sunrise_softness:=.35
const MeadowProfile=preload("res://scripts/meadow_cover_profile.gd")
@export var meadow_profile:MeadowProfile=preload("res://assets/graphics/biomes/creek_meadow.tres")
## Metres of render-only adjustment on stepped terrain. Zero opts out.
@export_range(0.,.65,.01) var step_fit:=.60
var step_support
func step_surface(x:float,z:float)->float:
	if compact:
		var y=valley.deck[valley.index(x,z)]
		if not is_nan(y):return y+.021
	var kind=valley.kind(x,z)
	# A dry mud or shingle ledge stands above the averaged shore collider.
	# Keep bridge decks first and leave submerged ground to the water system.
	if compact and kind in [3,5] and is_nan(valley.water_height[valley.index(x,z)]):
		return valley.visible_ground(x,z)
	return valley.visible_ground(x,z) if kind<=2 or kind==15 else NAN

var meadow_opening:=0.
var grass_panel
var air_menu:OptionButton
func set_meadow_opening(amount:float):
	meadow_opening=clampf(amount,0.,1.)
	var viewer=valley.flora.viewer
	if not viewer or viewer.shade_receivers.is_empty():return
	var contrast=valley.cover_profile.clearing_contrast if valley.cover_profile else 0.
	for surface in viewer.shade_receivers+[valley.mat,valley.park]:
		if not surface.shader:continue
		surface.set_shader_parameter("meadow_opening",meadow_opening)
		surface.set_shader_parameter("meadow_contrast",contrast)
		surface.set_shader_parameter("block_planting",valley.cover_profile!=null and valley.cover_profile.block_planting)
	if viewer.print_flowers and viewer.tuft_map:
		for ground in [valley.mat,valley.park]:
			if ground.shader:
				ground.set_shader_parameter("flower_contact",valley.cover_profile.flower_contact)
				ground.set_shader_parameter("flower_cast",valley.cover_profile.flower_cast if valley.cover_profile.block_planting else 0.)

func air_choice(index:int):
	if not look or not look.phase:return
	if index==3 and grass_panel:
		air_menu.select(2 if not look.enabled else 1 if look.pockets.stronger else 0)
		grass_panel.open()
		return
	look.enabled=index!=2
	look.pockets.stronger=index==1
	if air_menu:air_menu.select(index)
	set_hour(lighting.minutes)
	tick=1.

var terrain_sight
var restore_culling=false
var fly_fov=59.
var meter=preload("valley_meter.gd").new()
func _exit_tree():
	if daylight:daylight.clear()
	if restore_culling:get_viewport().use_occlusion_culling=false
	if look:look.close()
	meter.close()
	if camera:
		get_viewport().positional_shadow_atlas_size=street.old_atlas
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),false)

const FinchCover=preload("finch_cover.gd")
const CP14_DEFAULT_SPEED := 1.25
var jade_base_speed:Vector2
var speed_panel:PanelContainer
var speed_slider:HSlider
var speed_value:Label
var compact:=false
var cameras=VIEWS

func _ready():
	compact=get_tree().get_meta("cp14",false)
	valley.compact_world=compact
	Engine.max_fps=120
	# One-pixel canopy pans alternate coverage at 2x on Windows Vulkan.
	# Keep the phone and D3D12 budgets unchanged. Allow low-power PCs to opt out.
	var stable_edges:=OS.get_name()=="Windows" and RenderingServer.get_current_rendering_driver_name()=="vulkan" and "--creek-msaa2" not in args
	get_viewport().msaa_3d=Viewport.MSAA_4X if stable_edges else Viewport.MSAA_2X
	get_window().focus_entered.connect(on_focus.bind(true))
	get_window().focus_exited.connect(on_focus.bind(false))
	RenderingServer.directional_shadow_atlas_set_size(4096,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	lighting.setup($WorldEnvironment,$Daylight)
	if "--cp15-portable" in args:lighting.active=false
	lighting.east_west="--east-west" in args
	$Interface.add_child(panel)
	add_child(street)
	street.terrain=valley
	street.add_child(valley)
	for a in args:
		if a.begins_with("terrain="):mode=a.split("=")[1]
	if get_tree().has_meta("survey"):mode=get_tree().get_meta("survey")
	var path="res://scenes/dev/world/"
	if compact:
		mode="World"
		if not preload("cp14/places.gd").prepare_cache():
			panel.text="CP14 · Không tạo được địa hình. Kiểm tra Python, numpy, scipy và shapely."
			push_error(panel.text)
			return
	else:
		var cells=valley.cell_path(mode)
		var rebuild=not FileAccess.file_exists(cells)
		if OS.has_feature("editor") and not rebuild:
			var stamp=FileAccess.get_modified_time(cells)
			for script in ["survey.py","tiles.py","parcels.py","alder_run.py","twin_ledges.py","pine_glade.py","oxbow.py","hemlock.py","west_pond.py","station_pad.py","slate_run.py","camp_track.py","lookout_track.py","ledge_track.py","radio_track.py"]:
				if FileAccess.get_modified_time(path+script)>stamp:rebuild=true
		if rebuild:
			var builder=ProjectSettings.globalize_path(path+"tiles.py")
			if not OS.has_feature("editor") or OS.execute("py",["-3",builder]+([] if mode=="World" else ["--trial"]))!=0:
				panel.text="CP12 · Build cache first. See scenes/dev/world/README.md"
				push_error(panel.text)
				return
	valley.cover_profile=meadow_profile if mode=="World" else null
	valley.setup(mode)
	if not compact and mode=="World" and "ridge_screen" in args:
		restore_culling=not get_viewport().use_occlusion_culling
		preload("ridge_screen.gd").install(valley)
		get_viewport().use_occlusion_culling=true
	street.prepare(self)
	if compact and street.player:
		jade_base_speed=Vector2(street.player.walk_speed,street.player.run_speed)
	if not compact and mode=="World" and DisplayServer.get_name()!="headless" and "open_sight" not in args and "ridge_screen" not in args:
		terrain_sight=preload("valley_sight.gd").new()
		terrain_sight.build(valley,street.plan)
		terrain_sight.trace="reach_load" in args
	if mode=="World" and street.player and step_fit>0. and "smooth_capsule" not in args:
		step_support=preload("res://scripts/stepped_pose_support.gd").new()
		step_support.setup(street.player,step_surface,step_fit)
	if valley.mat.get_shader_parameter("ground_motifs"):
		for key in ["ground_motifs","painted_ground"]:
			street.plan.clay.set_shader_parameter(key,valley.mat.get_shader_parameter(key))
	if street.plan.street_daylight:lots.collect(street.plan,valley.mat,valley.cover_profile)
	valley.flora.private_preview(street.player)
	if valley.cover_profile:set_meadow_opening(valley.cover_profile.opening)
	camera=street.view
	if mode=="World":
		if street.plan.station and "finch_fixed" not in args:
			FinchCover.new().bind(street.plan.station,camera)
		meter.install(camera,args)
		meter.index_trees(valley)
		if meter.halo and not "legacy_meter" in args and not "--flat-air" in args and not "old_moon" in args and not "no_print" in args:
			look=preload("forest_finish.gd").new()
			presentation=look
			add_child(look)
			look.setup(self)
		valley.flora.canopy_mat.set_shader_parameter("low_boughs","high_lens" not in args)
		wash.setup(street.plan.yards,args)
		sparks.quality=2 if "still_air" in args else 1 if "few_flies" in args else 0
		wading.setup(valley,street.player,args)
	if "tight_walk" in args:
		for mat in valley.flora.leaf_materials():mat.set_shader_parameter("tight_walk",true)
		if valley.flora.viewer and valley.flora.viewer.pine_ok:valley.flora.viewer.forest.canopy.set_shader_parameter("tight_walk",true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	DisplayServer.window_set_title("The Creek   ·   Sycamore Fork    /    1996    ·    CP13+" if mode=="World" else "The Creek   ·   Terrain "+mode)
	var requested=get_tree().get_meta("cp12_lot","")
	get_tree().remove_meta("cp12_lot")
	if not compact and mode=="World":
		for key in ["SV-Y","SV-C"]:
			var title=key+(" · Sân vận hành" if key=="SV-Y" else " · Phòng điều khiển")
			PLACES[title]=[-768.,-88.] if key=="SV-Y" else [-768.,-108.4]
			if key==requested:initial=title
		var destinations=valley.survey.lots+preload("homestead.gd").BLOCKS+preload("homestead.gd").CIVIC_SITES
		if street.plan.community:destinations.append(preload("homestead.gd").MEDICAL_SITE)
		for lot in destinations:
			var spec=preload("homestead.gd").recipe(lot[0])
			var entry=Vector2(spec[13],12.5 if lot[0]=="Pine-T" else 6.5 if lot[0] in ["Camp-S","Camp-A","Camp-W","Gap-R"] else 9.5 if lot[0]=="Camp-H" else 7.5 if lot[0] in ["Slate-P","Camp-L"] else 6.45 if lot[0]=="Slate-Q" else 21.64 if lot[0]=="Mill-M" else spec[3]+3.5 if lot[0].begins_with("SV-") else 10.5).rotated(-deg_to_rad(lot[3]))+Vector2(lot[1],lot[2])
			var title=lot[0]+" · "+spec[0]
			PLACES[title]=[entry.x,entry.y]
			fronts[title]=deg_to_rad(lot[3])
			if lot[0]==requested:initial=title
	if not compact and mode=="World":
		PLACES["Ngô · Mercer Upland"]=[438.5,-304.5]
		PLACES["Ngô · Mill Road"]=[383.,10.]
		if valley.flora.corn_mat:PLACES["Ngô · Xem mẫu"]=[443.5,-304.5]
		if valley.survey.has("ledge_trail"):
			PLACES["Twin Ledges · Cầu kiểm lâm"]=[-564.,-277.5]
		if valley.redbud:
			PLACES["Camp Hemlock · Cầu Redbud"]=[770.,540.]
			fronts["Camp Hemlock · Cầu Redbud"]=-1.3254
		if valley.survey.has("canoe_trail"):
			PLACES["Camp Hemlock · Bến canoe"]=[696.5,455.5]
			fronts["Camp Hemlock · Bến canoe"]=1.14
		if valley.survey.has("camp_trail"):
			PLACES["Camp Hemlock · Cổng"]=[845.5,435.5]
			PLACES["Camp Hemlock · Bếp lửa"]=[840.5,508.5]
			fronts["Camp Hemlock · Cổng"]=PI-.54
			fronts["Camp Hemlock · Bếp lửa"]=-3.22
		if valley.survey.has("quarry"):
			PLACES["Slate Run · Sân cân"]=[697.5,-188.5]
			PLACES["Slate Run · Dốc xe"]=[712.5,-338.5]
			PLACES["Slate Run · Vành mỏ"]=[849.5,-308.5]
			fronts["Slate Run · Sân cân"]=-1.
			fronts["Slate Run · Dốc xe"]=-3.04
			fronts["Slate Run · Vành mỏ"]=1.28
	if compact:
		DisplayServer.window_set_title("The Creek   ·   A Living Countryside   /   1996   ·   CP14")
		preload("cp14/places.gd").setup(self,requested)
	if mode=="World" and (compact or "--cp15" in args or "--cp15-portable" in args):
		daylight=preload("daylight.gd").new(daylight_profile)
		daylight.enabled="--cp14-light" not in args
		if look:look.air_filter=daylight.shape_air
	ui()
	if not street.actor:DisplayServer.window_set_title("The Creek   ·   Khảo sát ánh sáng   /   Thiếu dữ liệu Jade")
	var spawn=PLACES[initial]
	teleport(spawn[0],spawn[1])
	var dial=get_tree().get_meta("cp12_clock",[])
	get_tree().remove_meta("cp12_clock")
	if dial.size()==3:
		lighting.east_west=dial[1]
		if street.plan.market.aged!=dial[2]:cycle_state()
	if compact and "--cp15-fixed" in args:set_fixed_jade(true)
	set_hour(dial[0] if dial.size()==3 else 930)
	print("READY ",Time.get_ticks_msec()-started)
	for a in args:
		if a.begins_with("review="):
			if "postcard" in args or "audit" in args or "gallery" in args or "perf" in args or "walk" in args:
				await preload("inspection.gd").new().run(self,a.substr(7))
				get_tree().quit()
				return
			manual=true
			$Interface.hide()
			await preload("proof.gd").new().run(self,a.substr(7))
			get_tree().quit()
var PLACES={
	"Holloway Farm":[157,14],"Red Barn · H-72":[176,-6],"Mill Road":[238,24],
	"Sandstone · Đỉnh đồi":[276.5,-80.5],"Sycamore Creek":[217,-120],"Cầu gỗ":[214,-123],
	"Mercer Barn":[364,-88],"Pine Ridge":[334,-69],"Đồng lúa":[256,13],"Ao Holloway":[266,75],
	"Main Street":[-43,28],"Alder Foods":[-22,2],"Red Finch":[48,15],"Creek Clinic":[-150,2],
	"Station 1":[-81,10],"Community Church":[14,30],"Pine Hollow Motel":[70,-31],
	"Nhà Miller":[55,32],"Elm Street":[-180,159],"Laurel":[-254,90],
	"Cầu Mill":[654,24],"Cầu County 6":[-46,-189],"High Meadow":[602,456],
	"Rừng thông":[-211,-420],"Bishop Trail":[-176,-314],"Bishop Overlook":[-243,-464],"West Ridge":[-399,-118],"Đường mòn phía tây":[-379,171],
	"Fork Field":[-159,-77],"Oxbow Lane":[405,283],"West Pond":[-478,305],
	"Đường ra phía đông":[1023,24],"Đồi phía bắc":[-105,-543],"Đồng cỏ phía nam":[249,576],"Mill Green":[-36,62],"Maple Street":[14,-21],"Oak Lane":[35,-49],"Alder · Giao hàng":[-27,-35],
	"Miller & Sons Hardware":[-34,30],"Hollow Creek Pharmacy":[-44,30],"Moonlight Video":[-54,30],
	"Alder Run":[-626.5,-217.5],"Twin Ledges":[-578.5,-279.5],"Deerlick Glade":[-374.,-493.],"Bến Reed":[655.43,50.33],
	"Khe Oxbow":[366.5,353.5],"Đồi Hemlock":[741.5,405.5],
	"Lạch West Pond":[-448.5,316.5],"Đá ven hồ":[-532.5,340.5],
	"Sân Sheriff":[-99.3,14.8],"June · Giao sữa":[-57.09,-6.7]}
var fronts={"Lạch West Pond":-.91,"Đá ven hồ":.5072,"Khe Oxbow":-1.47,"Đồi Hemlock":-1.84,"Sân Sheriff":-1.08,"June · Giao sữa":2.05}
var initial="Holloway Farm"
var lens_id=0
var hud
var dock
var readout
var fly=Vector3.ZERO
var rate=14.
var minimap
var before_map=0
var map_origin=Vector3.ZERO
var map_pitch=0.
var map_zoom=1.
var atlas_zoom=1.
func header_bottom():
	if dock and not readout.visible:return hud.get_parent().get_global_rect().end.y
	return readout.position.y+readout.size.y*readout.scale.y

func atlas_span()->float:
	var screen=get_viewport().get_visible_rect().size
	# Fit the compact county between the real HUD and the route caption.
	# Keep the chart at its native size for an unobstructed capture.
	if compact and atlas_zoom==1. and hud and hud.is_visible_in_tree():
		var inset=header_bottom()+12.
		var available=maxf(screen.y*.55,screen.y-inset-50.)
		return maxf(valley.span.y*screen.y/available,valley.span.x/screen.aspect()*1.05)
	return maxf(valley.span.y,valley.span.x/screen.aspect())*1.05/atlas_zoom

func move_chart(delta:Vector2):
	var screen=get_viewport().get_visible_rect().size
	var center=Vector2(valley.offset)+Vector2(valley.span)*.5
	var half=(Vector2(valley.span)*1.05-screen*atlas_span()/screen.y).max(Vector2.ZERO)*.5
	var point=(Vector2(fly.x,fly.z)+delta).clamp(center-half,center+half)
	fly=Vector3(point.x,0.,point.y)
	labels.active=""
	labels.queue_redraw()

func zoom_chart(mouse:Vector2,step:float):
	var prev=atlas_span()
	atlas_zoom=clampf(atlas_zoom*step,1.,16.)
	var screen=get_viewport().get_visible_rect().size
	move_chart((mouse-screen*.5)*(prev-atlas_span())/screen.y)

var labels
var focus=Vector3.ZERO
var marker=Vector3.INF
var waypoint=Vector2.INF
var waypoint_name=""

func mark_route(target:Vector2,title:=""):
	waypoint=target
	waypoint_name=title
	labels.queue_redraw()
	minimap.route_changed()
	tick=1.

# Lens menu bookmarks. Keep the chosen lighting model and outbreak
# state so I and N compare the exact same sightline. Air views leave
# Jade where she was. The walking views use real landing checks.
const VIEWS=[
	["Bến West Pond",390,[-470.,1.25,311.,-480.,-1.65,333.]],
	["Ven rừng",930,[331.,-69.,.64]],
	["Đồng cỏ",1050,[617.,422.,.64]],
	["Phố lên đèn",1180,[-68.,32.,14.,-1.,3.,-81.]],
	["Dãy nhà ven đồi",1180,[-85.,31.,26.,5.,4.,110.]],
	["Bến cạn",1210,[682.,390.,1.1]],
	["Rừng thông",1210,[-426.,-514.,1.44]],
	["Đêm ở Mill Road",0,[64.,46.,-89.,7.,1.,46.]],
	["Mạch nước Alder Run",930,[-648.,35.,-184.,-612.,0.,-232.]],
	["Bờ cạn Alder Run",930,[-626.5,-217.5,2.51]],
	["Phố chính từ nhà kho",930,[-69.,24.,-14.,-37.,1.,22.]],
	["Xưởng Pike và Red Finch",930,[98.,27.,37.,61.,.8,3.]],
	["Sân sau bưu điện",930,[53.,5.1,-18.7,37.,.9,-25.7]],
	["Sạp rau nhà Webb",930,[-15.8,149.85,2.51]],
	["Chiều trên phố Elm",1060,[-22.,31.,118.,-17.,1.,168.]],
	["Cổng nhà Sloan",930,[-143.4,1.59,146.61,-140.,1.45,167.]],
	["Nhà Wells phơi chăn",930,[-226.,5.,151.,-217.,1.,171.]],
	["Ghềnh Twin Ledges",930,[-554.,19.,-267.,-582.,-1.,-292.]],
	["Bãi sỏi Twin Ledges",930,[-578.5,-279.5,-.53]],
	["Trảng Deerlick",930,[-312.,57.,-486.,-379.,43.,-509.]],
	["Laurel Bend · Thung lũng",480,[-684.21,27.64,328.48,-553.,11.,289.]],
	["Winding Gap · Tháp sóng",1030,[-777.,73.,497.,-822.,64.,456.]],
	["Winding Gap · Ca đêm",1260,[-798.,50.,471.,-810.,49.,458.]],
	["Pine Knob · Tháp canh",990,[-565.,65.,-489.,-578.5,64.,-507.5]],
	["Pine Knob · Ban công",390,[-575.3,67.62,-504.2,-538.,52.,-441.]],
	["Đường mòn Pine Knob",480,[-253.,50.6,-512.,-289.,47.,-506.]],
	["Hồ trên đèo",1050,[-373.,45.62,-493.,-388.,43.,-511.]],
	["Bãi lội Deerlick",930,[-362.5,-497.,2.51]],
	["Sân gỗ Briar Run",930,[-690.,21.,-42.,-666.,.8,-7.]],
	["Xuất hàng khoang 2",930,[-663.35,-15.8,2.51]],
	["Sân nghỉ Pine Hollow",1180,[96.,10.,-57.,76.,2.,-29.]],
	["Chuyến câu phòng 102",930,[78.27,-32.90,2.51]],
	["Tiệm câu Reed lên đèn",1180,[684.8,5.35,30.98,674.8,1.31,39.]],
	["Lối xuống bến Reed",930,[655.43,50.33,1.38]],
	["Vịnh Oxbow",930,[354.,12.,369.,370.,0.,343.]],
	["Doi sỏi Oxbow",930,[374.5,347.5,-.76]],
	["Bến cạn Hemlock",930,[614.,46.,437.,747.,0.,408.]],
	["Lối qua đồng Hemlock",930,[779.,5.14,415.,731.,1.5,432.]],
	["Station 1 · Dọc phố",930,[-109.,20.,36.,-84.,2.,0.]],
	["Xe tuần tra",930,[-93.86,1.61,16.55,-97.38,.96,11.35]],
	["June · Lối giao hàng",930,[-47.,1.54,-13.,-64.,1.,-9.]],
	["June · Xe sữa",480,[-66.,1.67,-9.,-62.,1.,-5.]],
	["West Pond · Sườn thông",1050,[-564.,11.,337.,-488.,2.,330.]],
	["West Pond · Lạch cạn",480,[-426.,1.8,311.,-463.,-1.,326.]],
	["West Pond · Nhìn từ đồng",930,[-375.,30.,293.,-458.,1.,331.]],
	["Slate Run · Mỏ đá ngập nước",930,[667.,80.,-206.,752.,0.,-284.]],
	["Bishop Brow · Đầu đường mòn",930,[-48.,-570.,-1.72]],
	["Bishop Brow · Mốc 1936",930,[38.5,-551.5,-.29]],
	["Bishop Brow · Nhìn về nhà",930,[38.5,37.62,-551.5,-46.,6.,-568.]],
	["Mercer · Đầu đường mòn",480,[331.5,-406.5,-.92]],
	["Mercer · Mốc đá",930,[425.45,-519.5,.46]],
	["Mercer · Nhìn về thị trấn",990,[187.,104.,-196.,-14.,1.,-5.]],
	["Camp Hemlock · Cổng",930,[845.5,5.58,435.5,845.5,5.85,442.5]],
	["Camp Hemlock · Bến canoe",930,[705.,-.12,462.5,698.,-3.48,455.5]],
	["Camp Hemlock · Juniper",580,[846.,6.17,449.,857.5,6.,452.5]],
	["Camp Hemlock · Willow",930,[838.,7.15,473.,826.5,7.,469.5]],
	["Camp Hemlock · Sycamore",970,[842.5,10.38,495.5,850.5,10.,489.5]],
	["Camp Hemlock · Hickory",960,[824.,11.22,506.2,812.5,11.8,510.5]],
	["Camp Hemlock · Laurel",750,[845.5,7.64,469.5,857.5,7.8,469.5]],
	["Camp Hemlock · Vòng ghế",1050,[847.5,11.08,506.5,841.5,10.45,510.5]],
	["Willow · Bơm nước",930,[-611.,16.58,393.,-616.5,20.45,400.5]],
	["Willow · Vườn ong",930,[-595.,9.58,584.,-599.,9.4,581.5]],
	["Redbud · Qua khe suối",930,[792.,9.,562.,770.,10.,540.]],
	["Redbud · Đường vào trại",1050,[745.,12.13,565.,760.,12.,550.]]
]
var free_jade_view:=Vector3(.54,.65,.726)

func set_fixed_jade(enabled:bool):
	if not compact:return
	if enabled and not street.fixed_jade and lens_id==0:
		free_jade_view=Vector3(street.orbit,street.pitch,street.zoom)
	street.fixed_jade=enabled
	bank_tilt=0.
	set_camera(0)
	if not enabled:
		street.orbit=free_jade_view.x
		street.pitch=free_jade_view.y
		street.zoom=free_jade_view.z
	street.frame_view()

func choose_lens(index:int):
	if compact and (index==5 or (index==0 and street.fixed_jade)):
		set_fixed_jade(index==5)
		return
	if index<5:
		set_camera(index)
		return
	if index<6 or index>=cameras.size()+6:return
	var target=cameras[index-6]
	var v=target[2]
	if v.size()==3:
		street.fixed_jade=false
		teleport(v[0],v[1])
		street.zoom=1.
		street.pitch=asin(.6)
		street.orbit=v[2]
		street.frame_view()
	else:
		set_camera(2)
		fly=Vector3(v[0],v[1],v[2])
		var axis=Vector3(v[3],v[4],v[5])-fly
		street.orbit=atan2(-axis.x,-axis.z)
		street.pitch=-asin(axis.normalized().y)
		valley.refresh(fly,true)
	set_hour(target[1])

var lens_menu
var dropdown
var arrival_slot=-1
var arrival_point=Vector2.ZERO
var clock
var outbreak_button
var hour_label
var stats=false
var tick=0.
var last_ok=Vector3.ZERO

func spawn_height(x,z):
	var y=valley.ground(x,z)
	if compact:
		var floor_y=valley.deck[valley.index(x,z)]
		return y if is_nan(floor_y) else floor_y
	if mode=="World":
		if (abs(x-654)<14 and abs(z-24)<4) or (abs(x+46)<4 and abs(z+189)<14):y=0.
		if abs(x-214)<1.9 and abs(z+138)<16:y=1.55
		if abs(x+150)<36 and abs(z+16)<35:y=.28
		if x>=695. and x<=704.3 and valley.survey.has("canoe_trail"):
			y=preload("hemlock_pier.gd").floor_at(x,z,y)
		if absf(x+564.)<7. and valley.survey.has("ledge_trail"):y=preload("ledge_span.gd").floor_at(x,z,y)
		if valley.split_walk and absf(x+434.)<1.:y=preload("willow_split.gd").floor_at(x,z,y)
		if valley.redbud and absf(x-770.)<24.:y=preload("swing.gd").floor_at(x,z,y)
		if absf(x+474.)<3.:y=preload("pond_walk.gd").deck_height(x,z,y)
	return y

func submerged(x,z):
	if compact:
		var idx=valley.index(x,z)
		return not is_nan(valley.water_height[idx]) and is_nan(valley.deck[idx])
	if valley.kind(x,z)!=4:return false
	if mode=="World":
		if absf(x-682.)<10. and absf(z-390.)<2.:return false
		if spawn_height(x,z)>valley.ground(x,z)+.5:return false
	return true

func landing(x,z):
	var at=Vector2(x,z)
	var query=PhysicsShapeQueryParameters3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=.34
	capsule.height=1.65
	query.shape=capsule
	query.collision_mask=1
	query.exclude=[street.player.get_rid()]
	# Keep arbitrary clicks and fly-to-Jade landings on the nearest bank.
	# Bridge decks and the intentionally shallow ford remain valid.
	var radius=46. if submerged(x,z) else 10.6
	for i in ceili(radius*radius/1.1449):
		var step=at+Vector2.from_angle(i*2.4)*sqrt(float(i))*1.07
		if submerged(step.x,step.y):continue
		if radius>11.:
			# Leave room to turn without one foot over the wet edge.
			if submerged(step.x-1.,step.y) or submerged(step.x+1.,step.y):continue
			if submerged(step.x,step.y-1.) or submerged(step.x,step.y+1.):continue
		var g=spawn_height(step.x,step.y)
		if mode=="World" and at.distance_squared_to(Vector2(-768.,-108.4))<.01 and i==0:g+=6.
		var pos=Vector3(step.x,g+.31,step.y)
		if not safe(pos):continue
		var key=Vector2i((step/50.).floor())*50
		if not valley.hits.has(key):continue
		var blocked=false
		for t in valley.flora.stands[key]:
			if step.distance_squared_to(Vector2(t.origin.x,t.origin.z))<1.65:
				blocked=true
				break
		if blocked:continue
		query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*.86)
		if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return pos
	return last_ok

var specimen
func clear_specimen():
	if is_instance_valid(specimen):specimen.free()
	specimen=null

func show_specimen():
	clear_specimen()
	# A temporary specimen in the meadow, never written to the survey.
	# Match the production plant at this root, angle its ear toward Jade.
	var grove=valley.flora
	var at=Vector3(441.5,valley.ground(441.5,-304.5),-304.5)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=grove.herbs[7]
	mm.use_custom_data=grove.corn_style!="old"
	mm.instance_count=1
	mm.set_instance_transform(0,Transform3D(Basis.IDENTITY,at))
	if mm.use_custom_data:mm.set_instance_custom_data(0,Color(.63,.72 if grove.corn_aged else .08,1.,0.))
	specimen=MultiMeshInstance3D.new()
	specimen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	specimen.multimesh=mm
	add_child(specimen)
	specimen.visible=valley.nature_layer==0

func teleport(x,z):
	bank_tilt=0.
	clear_specimen()
	wading.reset()
	if dropdown:
		arrival_point=Vector2(x,z)
		arrival_slot=PLACES.values().slice(0,dropdown.item_count).find_custom(func(v):return Vector2(v[0],v[1])==arrival_point)
	var pos=Vector3(x,spawn_height(x,z),z)
	valley.refresh(pos,true)
	street.plan.update_houses(pos,pos,false)
	pos=landing(x,z)
	street.player._reset_map_actor_at(pos,.19)
	street.target=pos
	street.cam_y=pos.y
	var place=dropdown.get_item_text(arrival_slot) if arrival_slot>=0 else ""
	street.orbit=fronts.get(place,PI if place in labels.ROW else 0.)+.54
	street.pitch=.65
	set_camera(0)
	if place=="Ngô · Xem mẫu":
		street.orbit=.2
		street.pitch=.64
		street.zoom=.38
		show_specimen()
	elif place=="Ngô · Mercer Upland":
		street.orbit=.39
		street.pitch=asin(.6)
		street.zoom=1.
	last_ok=pos
	street.plan.update_houses(pos,camera.position,true)
	street.frame_view()
	tick=1.

# The destination belongs to Jade. The minimap follows the lens independently.
func sync_destination():
	if not dropdown:return
	var slot=arrival_slot if lens_id<2 else -1
	dropdown.select(slot)
	if slot<0:dropdown.text="Đến địa điểm"

func set_camera(which):
	shadow_height_anchor=INF
	if which==4 and lens_id!=4:
		atlas_zoom=1.
		labels.active=""
		before_map=lens_id
		map_origin=fly if lens_id>=2 else street.player.position
		map_pitch=street.pitch
		map_zoom=street.zoom
	lens_id=which
	sync_destination()
	if air_menu and not dock:air_menu.visible=which<3
	tick=1.
	if minimap:minimap.visible=which!=4
	if dock:dock.refresh()
	if compact and street.plan.station and street.plan.station.cover is FinchCover:
		street.plan.station.cover.fixed_follow=which==0 and street.fixed_jade
	if lens_menu:lens_menu.select(5 if which==0 and street.fixed_jade else which)
	street.player.set_physics_process(which<2)
	if street.actor:street.actor.visible=which==0
	street.eyes=which==1
	valley.flora.canopy_mat.set_shader_parameter("clear_lens",mode=="World" and which==2 and "fly_grid" not in args)
	var viewer=valley.flora.viewer
	if viewer:
		for source in [viewer.forest if viewer.pine_ok else null,viewer.oaks if viewer.oak_ok else null]:
			if source:source.canopy.set_shader_parameter("eye_level",street.eyes and "fly_dither" not in args)
	street.lens=[3,3,2,0,0][which]
	street.pitch=[.65,.061,.20,PI*.5,PI*.5][which]
	street.zoom=.726 if which==0 else 1.
	street.target=street.player.position
	if which==0 and street.fixed_jade:
		street.cam_y=street.target.y
		street.frame_view()
	if which==2:fly=street.target+Vector3.UP*5
	if which==3:fly=street.target
	if which==4:
		fly=Vector3(valley.offset.x+valley.span.x*.5,0,valley.offset.y+valley.span.y*.5)
	# Walking uses the local stands. The overview is for long lenses.
	valley.flora.overview.visible=which!=0
	if valley.backdrop and valley.backdrop.visible!=(which<3):
		valley.backdrop.visible=which<3
		valley.rim_dirty=true
		valley.refresh_rim()
	valley.flora.skyline.set_shader_parameter("atlas",which==4)
	if labels:labels.visible=which==4
	street.lighting()
	if which==4 or which==3:camera.environment.fog_enabled=false
	for material in valley.flora.leaf_materials():material.set_shader_parameter("follow",which==0)
	street.update_cover()

func toggle_map():
	if lens_id!=4:
		set_camera(4)
		return
	set_camera(before_map)
	if before_map in [2,3]:fly=map_origin
	street.pitch=map_pitch
	street.zoom=map_zoom

func back_to_lab():
	var tree=get_tree()
	tree.remove_meta("survey")
	tree.remove_meta("cp14")
	if tree.change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")!=OK:
		push_error("Không mở được Architecture Lab")

func cycle_state():
	street.command("age")
	var aged=street.plan.market.aged
	street.plan.outbreak.visible=aged
	street.plan.clinic_power(not aged)
	valley.mat.set_shader_parameter("aged",aged)
	if valley.backdrop:valley.backdrop.ground_material.set_shader_parameter("aged",aged)
	if valley.park.shader:valley.park.set_shader_parameter("aged",aged)
	for material in valley.flora.leaf_materials():material.set_shader_parameter("aged",aged)
	valley.flora.season(aged)
	if specimen:show_specimen()
	outbreak_button.text="Hậu dịch" if aged else "1996"
	set_hour(lighting.minutes)
func sunpath():
	lighting.east_west=not lighting.east_west
	set_hour(lighting.minutes)
func set_hour(value):
	var mins=int(value)
	if daylight:daylight.clear()
	lighting.set_minutes(mins)
	street.lighting()
	if lens_id>=3:camera.environment.fog_enabled=false
	hour_label.text="%02d:%02d  ·  %s"%[mins/60,mins%60,"Đông–Tây" if lighting.east_west else "Trục F5"]
	clock.set_value_no_signal(value)
	if dock:dock.time_button.text=hour_label.text.left(5)
func field():
	var f=StyleBoxFlat.new()
	f.bg_color=Color("102729ed")
	f.set_corner_radius_all(10)
	f.content_margin_left=13
	f.content_margin_right=13
	f.content_margin_top=9
	f.content_margin_bottom=9
	return f
func tool(row,control):
	row.add_child(control)
	control.focus_mode=Control.FOCUS_NONE
	return control
func set_jade_speed(factor:float):
	# Always scale the original controller values, even after repeated scrubbing.
	street.player.walk_speed=jade_base_speed.x*factor
	street.player.run_speed=jade_base_speed.y*factor
	speed_value.text=("%.2f×"%factor).replace(".",",")
	speed_slider.tooltip_text=("Đi bộ %.2f m/s   ·   Chạy %.2f m/s"%[street.player.walk_speed,street.player.run_speed]).replace(".",",")

func add_speed_control():
	speed_panel=PanelContainer.new()
	speed_panel.name="JadeSpeed"
	speed_panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var row=HBoxContainer.new()
	speed_panel.add_child(row)
	row.add_theme_constant_override("separation",12)
	var title=tool(row,Label.new())
	title.text="Tốc độ Jade"
	title.add_theme_font_size_override("font_size",15)
	speed_slider=tool(row,HSlider.new())
	speed_slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	speed_slider.custom_minimum_size=Vector2(144,32)
	speed_slider.min_value=1.
	speed_slider.max_value=1.5
	speed_slider.step=.05
	speed_slider.tick_count=11
	speed_slider.ticks_on_borders=true
	speed_slider.mouse_force_pass_scroll_events=false
	speed_value=tool(row,Label.new())
	speed_value.custom_minimum_size.x=54
	speed_value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	speed_value.add_theme_color_override("font_color",Color("a6e4b9"))
	speed_slider.value_changed.connect(set_jade_speed)
	speed_slider.set_value_no_signal(CP14_DEFAULT_SPEED)
	set_jade_speed(speed_slider.value)

func ui():
	var wrap=PanelContainer.new()
	$Interface.add_child(wrap)
	wrap.position=Vector2(14,12)
	wrap.add_theme_stylebox_override("panel",field())
	hud=HBoxContainer.new()
	hud.add_theme_constant_override("separation",9)
	wrap.add_child(hud)
	var back=tool(hud,Button.new())
	back.text="‹  Architecture Lab"
	back.tooltip_text="Quay lại góc xem đã lưu"
	back.add_theme_color_override("font_color",Color("a6e4b9"))
	back.pressed.connect(back_to_lab)
	if compact:preload("cp14/catalog.gd").install(self)
	dropdown=tool(hud,OptionButton.new())
	if compact:
		dropdown.fit_to_longest_item=false
		dropdown.custom_minimum_size.x=165
	for k in PLACES.keys().slice(0,PLACES.size() if mode=="World" else 10):
		# Keep the original pin for comparisons and separate it from the
		# new accessible entrance in the destination list.
		dropdown.add_item("Clinic · Bãi xe" if k=="Creek Clinic" and street.plan.community else k)
	dropdown.tooltip_text="Đưa Jade tới một địa điểm"
	dropdown.item_selected.connect(func(i):
		var loc=PLACES.values()[i]
		teleport(loc[0],loc[1]))
	lens_menu=tool(hud,OptionButton.new())
	for n in ["Jade","Tầm mắt","Bay tự do","Từ trên","Bản đồ"]:lens_menu.add_item(n)
	if compact:
		lens_menu.add_item("MD2 cố định")
		lens_menu.set_item_tooltip(5,"C · Khóa góc nhìn và thu phóng, bám theo Jade")
	if mode=="World":
		lens_menu.fit_to_longest_item=false
		lens_menu.custom_minimum_size.x=142 if compact else 110
		lens_menu.add_separator("Góc ngắm · giữ chế độ ánh sáng")
		for spot in cameras:
			lens_menu.add_item("%02d:%02d   %s"%[spot[1]/60,spot[1]%60,spot[0]])
			lens_menu.set_item_tooltip(lens_menu.item_count-1,"Đưa Jade tới đây" if spot[2].size()==3 else "Bay tự do · Esc về Jade")
		lens_menu.tooltip_text="Máy quay và góc ngắm theo giờ · I đổi ánh sáng"
	# Bookmarks use the same indices as the existing CP13 camera scripts.
	lens_menu.item_selected.connect(func(i):choose_lens(i-1 if compact and i>5 else i))
	if look and look.phase:
		air_menu=tool(hud,OptionButton.new())
		for nameplate in ["WorldMap","Sương đêm +","Creek cũ"]:air_menu.add_item("I · "+nameplate)
		air_menu.tooltip_text="I · Ánh sáng Jade, góc mắt và bay. WorldMap dùng hệ thống gameplay. Sương đêm + nhấn mạnh sương thấp ở rừng và bờ suối. Creek cũ để đối chiếu."
		if not look.baseline.get("current",false):
			air_menu.set_item_text(0,"I · WorldMap · cũ")
			air_menu.tooltip_text+="\nBản lưu chưa đối chiếu với WorldMap hiện tại. Chạy check_worldmap.gd với -- sample để cập nhật."
		air_menu.select(2 if not look.enabled else 1 if look.pockets.stronger else 0)
		var blades=valley.flora.viewer and not valley.flora.viewer.shade_receivers.is_empty()
		if blades or valley.mat.get_shader_parameter("ground_motifs")!=null:
			grass_panel=preload("meadow_controls.gd").new()
			$Interface.add_child(grass_panel)
			grass_panel.setup(self,blades)
			if not compact:air_menu.add_item("Mặt đất · F6")
			air_menu.tooltip_text+="\nF6 · Họa tiết nền, độ thưa, bóng cỏ và ánh đèn."
		air_menu.item_selected.connect(air_choice)
	outbreak_button=tool(hud,Button.new())
	outbreak_button.text="1996"
	outbreak_button.pressed.connect(cycle_state)
	clock=tool(hud,HSlider.new())
	clock.custom_minimum_size.x=121
	clock.max_value=1439
	clock.value_changed.connect(set_hour)
	hour_label=tool(hud,Button.new())
	hour_label.custom_minimum_size.x=156
	hour_label.tooltip_text="G · Đổi hướng nắng WorldMap / Đông → Tây"
	hour_label.pressed.connect(sunpath)
	var terrain_menu=tool(hud,OptionButton.new())
	for n in ["CP13+ · 3 km²","A · Classic","B · Detailed","C · Hybrid","CP14 · 1,08 km²"]:terrain_menu.add_item(n)
	terrain_menu.select(4 if compact else ["World","A","B","C"].find(mode))
	terrain_menu.item_selected.connect(func(i):
		get_tree().set_meta("survey",["World","A","B","C","World"][i])
		get_tree().set_meta("cp14",i==4)
		get_tree().set_meta("cp12_clock",[lighting.minutes,lighting.east_west,street.plan.market.aged])
		get_tree().call_deferred("reload_current_scene"))
	readout=Label.new()
	$Interface.add_child(readout)
	readout.add_theme_stylebox_override("normal",field())
	readout.position=Vector2(14,73)
	readout.add_theme_font_size_override("font_size",14)
	readout.modulate=Color("d6ecdb")
	labels=preload("atlas.gd").new()
	labels.w=self
	labels.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$Interface.add_child(labels)
	$Interface.move_child(labels,0)
	labels.hide()
	minimap=preload("minimap.gd").new()
	$Interface.add_child(minimap)
	minimap.setup(self)
	if compact:
		add_speed_control()
		dock=preload("cp14/world_menu.gd").new()
		$Interface.add_child(dock)
		dock.setup(self,terrain_menu)
	get_viewport().size_changed.connect(fit_hud)
	fit_hud()

func fit_hud():
	if dock:dock.fit()
	if lens_id==4:move_chart(Vector2.ZERO)
	if dock:return
	var ratio=clampf((get_viewport().get_visible_rect().size.x-28.)/maxf(1.,hud.get_parent().get_combined_minimum_size().x),.5,1.)
	hud.get_parent().scale=Vector2.ONE*ratio
	readout.scale=Vector2.ONE*ratio
	readout.position.y=12.+61.*ratio

func command(code):
	if compact and lens_id==4 and code==KEY_Q:
		labels.next_route()
		return
	if lens_id==4 and code>=KEY_1 and code<=KEY_9:
		labels.chapter(code-KEY_1)
		return
	match code:
		KEY_HOME:
			if lens_id==4:
				atlas_zoom=1.
				move_chart(Vector2.ZERO)
		KEY_F8:
			if daylight and daylight.review and lens_id==0:daylight.review.toggle_panel()
		KEY_F10:
			if daylight and daylight.review and lens_id==0:daylight.review.matrix(0 if daylight.review.quality>=2 else 3)
		KEY_F9:
			if daylight and lens_id==0 and not (look and look.phase and not look.enabled):
				if daylight.review:daylight.review.choose(0 if daylight.enabled else 1,false)
				else:
					daylight.enabled=not daylight.enabled
					set_hour(lighting.minutes)
				if dock:dock.refresh()
		KEY_F7:
			if mode=="World" and lens_id<3:
				valley.flora.cycle_corn()
				if specimen:show_specimen()
				tick=1.
		KEY_F6:
			if grass_panel and lens_id<3:grass_panel.open()
		KEY_I:
			if air_menu and lens_id<3:air_choice((air_menu.selected+1)%3)
		KEY_Y:
			if lens_id<2:
				street.trail_light.enabled=not street.trail_light.enabled
				street.trail_light.sync(lighting,street.walk_lighting())
				if daylight and daylight.bound:set_hour(lighting.minutes)
				elif look and look.active:look.light_guide()
				tick=1.
		KEY_H:$Interface.visible=not $Interface.visible
		KEY_TAB:set_camera((lens_id+1)%5)
		KEY_C:
			if compact:set_fixed_jade(lens_id!=0 or not street.fixed_jade)
		KEY_F:set_camera(0 if lens_id==2 else 2)
		KEY_M:toggle_map()
		KEY_L:
			if lens_id==4:
				labels.layer=(labels.layer+1)%3
				labels.queue_redraw()
		KEY_N:cycle_state()
		KEY_G:sunpath()
		KEY_V:
			if mode=="World" and lens_id!=4:
				valley.show_nature(valley.nature_layer+1)
				tick=1.
		KEY_U:
			if wading.nearby:
				wading.quality=(wading.quality+1)%3
				tick=1.
		KEY_O:
			if sparks.nearby:
				sparks.quality=(sparks.quality+1)%3
				tick=1.
		KEY_K:
			if mode=="World":wash.quality=(wash.quality+1)%3
		KEY_P:stats=not stats
		KEY_T:set_hour((lighting.minutes+90)%1440)
		KEY_X:mark_route(Vector2.INF)
		KEY_R:marker=focus if marker==Vector3.INF else Vector3.INF
		KEY_J:
			if lens_id in [2,3]:teleport(fly.x,fly.z)
		KEY_B:
			street.covered=not street.covered
			street.update_cover()
		KEY_ESCAPE:set_camera(0)

func _unhandled_input(e):
	if manual or (dock and dock.typing()):return
	if dock and dock.consume(e):return
	if e is InputEventKey and e.pressed and not e.echo:
		command(e.keycode)
	if lens_id==0 and street.fixed_jade:return
	if e is InputEventMouseMotion and lens_id==4:
		labels.hover_chapter(e.position)
	if e is InputEventMouseMotion and lens_id==4 and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		move_chart(-e.relative*atlas_span()/get_viewport().get_visible_rect().size.y)
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and lens_id<3:
		street.orbit-=e.relative.x*.005
		street.pitch=clamp(street.pitch+e.relative.y*.005,.23 if lens_id==0 else -1.38,1.48)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and lens_id==4:
			var pos=camera.project_position(e.position,840)
			if labels.is_visible_in_tree():
				for rect in labels.regions:
					if rect.has_point(e.position):
						labels.chapter(labels.regions.keys().find(rect))
						return
				for rect in labels.targets:
					if rect.has_point(e.position):
						var pin=labels.targets[rect]
						if e.shift_pressed:mark_route(pin,labels.names[rect])
						else:teleport(pin.x,pin.y)
						return
			if safe(pos):
				if e.shift_pressed:mark_route(Vector2(pos.x,pos.z),"Điểm ghim")
				else:teleport(pos.x,pos.z)
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			var factor=1.13 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else .89
			if lens_id==4:zoom_chart(e.position,1.28 if factor<1. else 1./1.28)
			elif lens_id==2:rate=clampf(rate/factor,2.,150.)
			else:street.zoom=clampf(street.zoom*factor,.34,2.7)
func safe(v):
	return Rect2(Vector2(valley.offset),Vector2(valley.span)).grow(-.73).has_point(Vector2(v.x,v.z))
func _physics_process(_dt):
	if not camera or manual:return
	var p=street.player
	if safe(p.position) and p.position.y> (-50 if compact else -9):
		if p.is_on_floor():last_ok=p.position
	else:p._reset_map_actor_at(last_ok,.19)

func track_walk(pos):
	var show=lens_id==0 and valley.nature_layer!=2
	meter.track(pos,sight_lead,show)
	if look and look.active and look.canopy_filter:
		look.canopy_filter.follow(camera,pos,sight_lead,show and meter.tracking,look.pockets.stronger)

# Keep the shadow projection stable over small changes in walk height.
# The maximum lag uses 1.25 m of the existing 4 m ground clearance.
func low_sun_filter(hour:float)->float:
	var morning:=smoothstep(4.5,5.5,hour)*(1.-smoothstep(7.,8.5,hour))
	var evening:=smoothstep(17.,18.5,hour)*(1.-smoothstep(19.,20.5,hour))
	return 1.+sunrise_softness*morning+sunset_softness*evening

var shadow_height_anchor:=INF

# Ignore small gait motion. On slopes slide the anchor by the excess only,
# so a threshold crossing cannot resize the entire directional shadow map.
func follow_shadow_height(height:float)->float:
	if is_inf(shadow_height_anchor):return height
	return clampf(shadow_height_anchor,height-.35,height+.35)

var shadow_floors:Dictionary[Vector2i,float]={}
@export var local_shadow_floor:=true

# In an orthographic view, once the entire slice is below solid ground,
# nothing behind it is visible. Never shorten a view over an open drop.
func shadow_depth(full:float,dip:float)->float:
	if not local_shadow_floor or full<=56. or dip<.48 or camera.size>24.:return full
	var cam:Camera3D=camera
	var rect:=cam.get_viewport().get_visible_rect().size
	if rect.y<=0.:return full
	var aspect:=rect.x/rect.y
	if aspect<.5 or aspect>3.:return full
	var half_y:=.5*cam.size
	if cam.keep_aspect==Camera3D.KEEP_WIDTH:half_y/=aspect
	var axes:=cam.global_basis
	var extent:=axes.x.abs()*half_y*aspect+axes.y.abs()*half_y
	var mid:=cam.global_position-axes.z*56.
	var threshold:=mid.y+extent.y+3.
	var weight:=smoothstep(.48,.57,dip)*(1.-smoothstep(19.,24.,cam.size))
	# Include a feathered guard band so entering a new tile cannot pop shadows.
	var pad:=11.
	var lo:=Vector2(mid.x-extent.x,mid.z-extent.z)-Vector2(valley.offset)-Vector2.ONE*pad
	var hi:=Vector2(mid.x+extent.x,mid.z+extent.z)-Vector2(valley.offset)+Vector2.ONE*pad
	var first:=Vector2i((lo/8.).floor())
	var last:=Vector2i((hi/8.).floor())
	var size:Vector2i=valley.span
	# Treat unknown terrain like a drop. Return to the full projection
	# before the padded footprint leaves the last complete survey tile.
	var end:=Vector2(size/8*8)
	var border:=minf(minf(lo.x,lo.y),minf(end.x-hi.x,end.y-hi.y))
	if border<=0.:return full
	weight=minf(weight,smoothstep(0.,8.,border))
	var top:PackedFloat32Array=valley.top
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var tile:=Vector2i(x,z)
			if not shadow_floors.has(tile):
				var low:=INF
				for row in range(z*8,z*8+8):
					var start:=row*size.x+x*8
					for at in range(start,start+8):low=minf(low,top[at])
				shadow_floors[tile]=low
			var clearance:=shadow_floors[tile]-threshold
			if clearance>=5.:continue
			var margin:=minf(minf(hi.x-x*8.,hi.y-z*8.),minf(x*8.+8.-lo.x,z*8.+8.-lo.y))
			weight=minf(weight,maxf(smoothstep(0.,5.,clearance),1.-smoothstep(0.,8.,margin)))
			if weight<=0.:return full
	return lerpf(full,56.,weight)
# Tilt the exploration lens over the highwall, leaving the requested
# pitch and Jade's controls untouched. Sample only inside the quarry.
var bank_tilt:=0.
func quarry_lens(pos:Vector3,dt:float)->float:
	var pitch:float=street.pitch
	var need:=0.
	var in_pit=Rect2(278.,-409.,263.,245.).has_point(Vector2(pos.x,pos.z)) if compact else pos.x>608. and pos.x<890. and pos.z< -129. and pos.z> -420.
	if lens_id==0 and mode=="World" and in_pit:
		var axis:=Vector2(sin(street.orbit),cos(street.orbit))
		for i in range(2,51):
			var point:=Vector2(pos.x,pos.z)+axis*i
			need=maxf(need,(valley.ground(point.x,point.y)-pos.y+.42)/float(i))
		need=clampf(atan(need)+.08-pitch,0.,maxf(0.,1.32-pitch))
	bank_tilt=lerpf(bank_tilt,need,1.-exp(-dt*(18. if need>bank_tilt else 6.)))
	return minf(1.42,pitch+bank_tilt) if lens_id==0 and bank_tilt>.001 else pitch

var sight_lead:=Vector3.ZERO
func _process(dt):
	if manual or not camera:return
	var pos=street.player.showcase_display_position()
	if lens_id<2:
		focus=pos
		street.target=pos
		street.cam_y=lerpf(street.cam_y,pos.y,1.-exp(-dt*17.))
		if lens_id==0:street.target.y=street.cam_y
		var requested_pitch=street.pitch
		if not street.fixed_jade:street.pitch=quarry_lens(pos,dt)
		street.frame_view()
		if daylight:daylight.frame(self,dt)
		street.pitch=requested_pitch
		if lens_id==0 and not street.fixed_jade and "short_near" not in args:
			# Watch the lower edge of the orthographic frame. An elevated
			# bank can put tree tops behind the eye without occluding Jade.
			var height=15.65+2.6*smoothstep(11.,24.,camera.size)
			var run=height+.5*camera.size*cos(street.pitch)
			camera.near=clampf(25.-run/maxf(.21,sin(street.pitch)),-132.,-8.)
	else:
		if lens_id!=4 and not (dock and dock.typing()):
			var v=Input.get_vector("move_left","move_right","move_forward","move_backward")
			var up=Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E)
			var down=Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_Q)
			var axis=Vector3(v.x,0,v.y)
			if lens_id==2:
				axis=axis.rotated(Vector3.UP,street.orbit)
				axis.y=float(up)-float(down)
			var next=fly+axis*rate*dt*(4. if Input.is_key_pressed(KEY_CTRL) else 1.)
			# Slide along the playable boundary without losing altitude control.
			next.x=clampf(next.x,valley.offset.x+.75,valley.offset.x+valley.span.x-.75)
			next.z=clampf(next.z,valley.offset.y+.75,valley.offset.y+valley.span.y-.75)
			next.y=clampf(next.y,valley.ground(next.x,next.z)+.62,590.) if lens_id==2 else 0.
			fly=next
		focus=fly
		street.target=fly
		if lens_id==2:
			var rise=street.flight_air(fly.y)
			camera.set_perspective(fly_fov,.065+rise*.0013,710.+rise*(1.43 if street.lift_horizon and mode=="World" else .76))
			camera.transform=Transform3D(Basis(Vector3.UP,street.orbit)*Basis(Vector3.RIGHT,-street.pitch),fly)
		else:
			var scale=atlas_span() if lens_id==4 else street.zoom*168.
			if compact and lens_id==4 and atlas_zoom==1.:
				var inset=header_bottom()+12.
				fly.z=(50.-inset)*.5*scale/get_viewport().get_visible_rect().size.y if hud.is_visible_in_tree() else 0.
			camera.set_orthogonal(scale,.2,1200.)
			camera.transform=Transform3D(Basis(Vector3.RIGHT,-PI/2.),fly+Vector3.UP*(840. if lens_id==4 else 175.))
			if lens_id==4:labels.sync()
		street.update_cover()
	if compact and street.plan.crops:
		street.plan.crops.visible=valley.nature_layer==0
		street.plan.crops.refresh(focus,street.plan.market.aged,lens_id>=3)
	if terrain_sight:terrain_sight.update(camera)
	if lens_id!=4:
		valley.refresh(focus,false,lens_id<2)
		if minimap.is_visible_in_tree():minimap.track(focus,camera.global_basis.z)
	if lens_id==0:
		var motion:Vector3=street.player.velocity
		motion.y=0.
		# A reversal can move the leading edge by two metres. Bound only
		# the extension, leaving the spine mask locked to the visible pose.
		var next_lead:=sight_lead.lerp((motion*.29).limit_length(1.06),1.-exp(-dt*10.))
		sight_lead=sight_lead.move_toward(next_lead,6.*dt)
		street.plan.clay.set_shader_parameter("stride_room",smoothstep(.05,1.,sight_lead.length()))
	else:sight_lead=Vector3.ZERO
	if look and look.active:
		if lens_id==0:
			# Orthographic directional shadows cover the camera depth span.
			# Fit the upper screen edge below the lowest surveyed ground,
			# keeping the original long view for shallow ridge shots.
			var dip:=maxf(.01,camera.global_basis.z.y)
			var height_now:float=street.cam_y
			shadow_height_anchor=follow_shadow_height(height_now)
			var eye_height:float=shadow_height_anchor+snappedf(camera.global_position.y-height_now,.001)
			var drop:float=eye_height-float(valley.survey.heights[0])+4.
			var rim:float=.5*camera.size*absf(camera.global_basis.y.y)
			camera.far=shadow_depth(clampf((drop+rim)/dip,56.,180.),dip)
			# Always start from the clock sample, never last frame's filtered value.
			# Keep the existing wide-view floor to protect fine foliage.
			var span:float=camera.far-camera.near
			var daylight:=smoothstep(7.,11.,look.hour)*(1.-smoothstep(14.,17.,look.hour))
			var scale:=clampf(72./span,.68,1.)
			var factor:=lerpf(1.,maxf(.68,scale*(1.-high_sun_definition*daylight)),shadow_span_compensation)
			var blur:float=look.clock_shadow_blur*factor
			blur*=low_sun_filter(look.hour)
			if not is_equal_approx(lighting.sun.shadow_blur,blur):lighting.sun.shadow_blur=blur
		look.update_fog(dt)
	track_walk(pos)
	if valley.flora.viewer:valley.flora.viewer.sync_camera(pos,lens_id==0,sight_lead)
	var sight=Vector3.ZERO
	if lens_id==2:
		var screen=get_viewport().get_visible_rect().size
		var pixel=2.*tan(deg_to_rad(camera.fov)*.5)/screen.y
		# At the corners a receding segment is enlarged by sec(ray).
		# Use the most conservative footprint across the whole viewport.
		var slope_sq=screen.length_squared()*.25*pixel*pixel
		sight=-camera.global_basis.z*(pixel/sqrt(1.+slope_sq))
	street.plan.update_houses(focus,camera.position,lens_id==0,lens_id>=3,true,sight)
	wading.update(pos,lens_id<2,dt)
	if look:sparks.update(self,dt)
	if wash.banner or not wash.lines.is_empty():wash.update(dt,camera.position,-camera.global_basis.z,lens_id>=3)
	for material in valley.flora.leaf_materials():
		material.set_shader_parameter("hero",pos)
		material.set_shader_parameter("sight_lead",sight_lead)
	tick+=dt
	if tick>.2:
		meter.inspect()
		if arrival_slot>=0 and Vector2(pos.x,pos.z).distance_squared_to(arrival_point)>25.*25.:
			arrival_slot=-1
			sync_destination()
		tick=0.
		var suffix="" if marker==Vector3.INF else "    Δ %.1f m"%focus.distance_to(marker)
		if lens_id!=4 and minimap.is_visible_in_tree():minimap.area_name()
		if specimen:
			if focus.distance_to(specimen.multimesh.get_instance_transform(0).origin)>18.:clear_specimen()
			elif specimen:specimen.visible=valley.nature_layer==0
		var hint=""
		if dock:
			dock.refresh()
			hint=dock.status()
			readout.visible=stats or not suffix.is_empty() or not hint.is_empty()
		else:hint=survey_hint()
		readout.text=(hint+suffix).strip_edges()
		if stats:
			readout.text+=("\n" if readout.text else "")+"X %.1f    Y %.1f    Z %.1f     ·     %d FPS    %d ô gần / %d chờ    %d draws    %d tris"%[focus.x,focus.y,focus.z,Engine.get_frames_per_second(),valley.near.size(),valley.queue.size(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]

func survey_hint():
	var hint="WASD · Shift   /   Chuột phải xoay   /   F Bay   M Bản đồ   R Đo   P FPS   H Ẩn"
	if lens_id<2 and street.trail_light.strength>.001:
		hint+="   Y Đèn · "+("bật" if street.trail_light.enabled else "tắt")
	if lens_id==2:
		hint="WASD   Ctrl tăng tốc   Space lên   Shift xuống   /   J đưa Jade tới đây   F về Jade   M bản đồ   ·   %.0f m/s"%(rate*(4. if Input.is_key_pressed(KEY_CTRL) else 1.))
	elif lens_id==3:hint="WASD   Ctrl tăng tốc   /   J đưa Jade tới đây   M bản đồ   Esc về Jade"
	elif lens_id==4:
		hint="Vàng · Jade   /   Xanh · Camera" if before_map in [2,3] else "Vàng · Jade"
		hint+="   /   Lăn zoom · Kéo phải · 1–9 khu · Home toàn vùng · L %s · Nhấp đến · Shift + nhấp ghim · X xóa · M về"%["tất cả","địa danh","ẩn nhãn"][labels.layer]
	if mode=="World" and lens_id!=4:
		hint+="   /   V "+["Thiên nhiên","Ẩn lớp sát đất","Nền trống · vẫn có va chạm"][valley.nature_layer]
	if wading.nearby:hint+="    U Gợn nước · "+["theo bước","nhẹ","tắt"][wading.quality]
	if sparks.nearby:hint+="    O Đom đóm · "+["đầy đủ","ít","tắt"][sparks.quality]
	if wash.nearby:hint+="    K Vải · "+["gió","nhẹ","tĩnh"][wash.quality]
	if lens_id<3 and valley.flora.corn_mat and (specimen or valley.kind(focus.x,focus.z)==7 or valley.kind(focus.x-7.,focus.z)==7 or valley.kind(focus.x,focus.z-9.)==7):
		hint+="    F7 Ngô · "+{"old":"Gốc","A":"A Khối","B":"B Kết hợp","C":"C Pixel"}[valley.flora.corn_style]
	return hint

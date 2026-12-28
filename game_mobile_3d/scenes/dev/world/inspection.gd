extends RefCounted
const HallHouse=preload("hall_house.gd")
const WASH_SHOTS={"face":[-10,2.8,18,-18,2.,34],"entry":[-21.3,1.66,28,-18,1.55,34],"joint":[-7,29,3,-30,0,38],"rear":[-32,4,53,-19,2,44],"drums":[-17.7,1.6,35.5,-22.,1.17,40],"fold":[-19,1.59,40.7,-15,1.21,37.],"plant":[-17,1.61,42.86,-23,1.,44.]}
const GARAGE_SHOTS={"face":[68,3.6,21,79,2,0],"entry":[71,1.69,9,72,1.6,3],"joint":[105,56,42,71,0,-5],"rear":[94,4,-14,79,2,-6],"office":[72.,1.62,2.89,70.4,1.3,-4],"lift":[80.7,1.74,2.6,78,1.49,-4],"tools":[78,1.69,-4.35,86,1.22,-6],"tires":[92,1.68,6.5,88,1.1,2]}
const DINER_SHOTS={"face":[-52,2.3,21,-58,2.,7],"entry":[-59.7,1.65,13,-58.25,1.6,7],"joint":[-28,42,57,-48,1,5],"rear":[-65,5,-12,-58,2,5],"seats":[-58.7,1.58,7.9,-65,1.1,5.1],"bar":[-59.4,1.6,6,-53,1.2,4],"kitchen":[-58.7,1.6,1.7,-52,1.2,.5]}
const SKYLINE={"slope":[-560,142,-520,-517,29,-441],"rim":[-187,38,-373,-388,17,-518],"ridge":[-4,67,-67,-221,34,-482],"lawn":[664,35,421,650,17,654],"knob":[-305,208,-85,-249,18,-507],"lookout":[100,376,0,143,0,-110]}
const MILL_WALK={"west":[162.,1.49,24.,74.,2.97,24.],"east":[114.,1.67,25.,152.,3.8,37.],
			"south":[154.,1.7,28.,149.,3.,52.],"drive":[119.,1.61,36.,135.,3.6,43.],
			"porch":[145.,2.14,13.,149.,3.7,43.],"silo":[190.,9.,-26.,158.,4.,-49.],
			"hay":[183.,2.6,54.,151.,3.6,42.],"fence":[142.,2.,-38.,133.,3.,-52.],
			"lot":[162.,81.,11.,162.,0.,11.1],"verge":[201.,4.,35.,165.,1.8,39.],
			"foot":[130.6,1.45,38.7,130.2,.43,40.8],"base":[170.,1.43,50.,174.,.6,52.6],
			"shadow":[166.,2.65,39.,175.,.23,46.],"north":[155.,1.7,-49.,160.,2.2,-54.]}
const MERCURY={"driver":SPOTS.driver,"mill":[-129,1.61,21.,-252.,3.5,25.],"route":[-107.,1.65,143.5,-299.,2.3,143.5],
			"walk":[-215.,1.74,29.,-200.,4.72,26.],"high":[-165.,102.,99.,-148.,.22,26.],"station":[-53.,1.598,20.,-11.,3.18,29.],
			"corner":[20.,2.16,21.6,-9.,2.48,26.],"east":[162.,1.49,24.,74.,2.97,24.],"porch":[-234.,1.62,162.,-227.,3.38,139.],
			"junction":[4.,2.1,-48.,8.,6.29,-44.],"walkway":[-40.,1.612,-35.14,-39.,3.26,-47.],"ridge":[-235.,58.,-36.,-158.,1.58,23.],"alder":[-38.,2.11,15.,-7.,3.765,2.]}
const BLUE_HOUR={
	"oak_lit":[-36.,3.24,-47.,-20.,1.1,-63.],
	"oak_red":[9.,1.56,-54.,6.,.7,-60.],
	"oak_up":[-7.,21.,-63.,-6.,1.,-63.],
	"park_lit":[-50.,2.46,86.,-24.,1.,99.],
	"park_lip":[12.,5.2,111.,8.,.4,105.],
	"park_rail":[21.,1.68,108.,-10.,1.2,105.],
	"park_yard":[-54.,3.1,119.,-41.,.83,105.],
	"cobb":[-46.,1.73,-41.,-63.,1.35,-27.],
	"waterworks_lane":[-48.,4.,-68.,-63.,1.43,-79.],
	"orchard_north":[-68.,32.,14.,-1.,3.,-81.],
	"north_fence":[46.,19.,-164.,1.,2.,-78.],
	"rolling":[-85.,31.,26.,5.,4.,110.],
	"scarp":[80.,27.,199.,-8.,4.,112.],
	"oak_eye":[-33.,1.68,-50.,3.,2.,-68.],
	"elm_eye":[-75.,1.68,142.,-36.,2.,100.],
	"gate_eye":[-46.,1.68,-111.,-27.,2.,-87.],
	"six_lines":[26.,55.,53.,-42.,1.,-63.],
	"lanterns":[-75.,73.,199.,-10.,.1,31.],
	"terrace":[-127.,54.,156.,-216.,1.,108.],
	"maple":[-139.,38.,106.,-213.,1.,162.],
	"willow":[-187.,67.,78.,-28.,1.,32.],
	"steeple":[64.,46.,-89.,7.,1.,46.],
	"orchard":[-132.,35.,116.,-228.,1.,161.],
	"lawns":[-227.,25.,50.,-170.,1.,110.],
	"valley":[-131.,58.,215.,-45.,1.,38.],
	"block":[-87.,30.,-96.,-18.,1.,-17.],
	"bells":[-99.,43.,113.,18.,1.,49.],
	"green":[22.,22.,105.,-12.,.7,62.],
	"pasture":[213.,29.,55.,146.,1.,2.],
	"supper":[-149.,23.,137.,-181.,2.,180.],
	"sill":[-177.,1.69,167.,-182.,1.45,177.],
	"stoop":[-194.,1.58,160.,-181.,1.63,176.],
	"school":[-261.,9.,94.,-222.,2.2,107.],
	"rill":[-46.,16.,-155.,-51.,2.,-69.]}
const CURBS={"clip":[-201.2,1.51,147.8,-203.8,0.,150.4],
	"post":[-259.4,1.55,88.35,-259.6,.1,90.6],
	"path":[-211.,1.5,100.,-214.,.4,97.2],
	"turf":[-177.3,1.55,163.,-178.3,.12,167.],
	"toe":[-196.42,1.3,154.67,-199.,.45,154.6],
	"low":[-119.,1.65,140.,-197.,2.2,138.],
	"west":[-244.,1.65,142.,-137.,2.5,151.],
	"walk":[-163.,1.69,146.9,-255.,2.,147.],
	"mail":[-197.,1.63,147.,-164.,2.2,169.],
	"cross":[-261.,1.66,89.,-241.,1.35,75.],
	"side":[-306.,1.67,83.,-177.,2.3,86.],
	"apron":[-178.,1.68,88.,-157.,2.5,71.],
	"jog":[-179.,1.68,79.,-250.,2.13,85.],
	"turn":[-128.,2.1,87.,-311.,1.5,90.],
	"rise":[-295.,27.,116.,-240.,1.,78.],
	"alley":[-200.,6.,150.,-129.,1.,136.],
	"high":[-165.,57.,178.,-207.,0.,111.]}
const WOODLOT=[["drift",-892.,-258.,1.69,-18.,-4.,-15.],
	["shelf",-896.,-249.,2.45,-8.,-3.,-14.],
	["channel",829.,743.,1.7,-15.,-3.,17.],
	["southbank",837.,747.,3.7,-19.,-6.,7.],
	["cover",-895.,-228.,3.3,-10.,-6.,-.2],["ford",-889.,-247.,7.,-25.,-4.,-3.],
	["brink",-894.,-225.,2.72,-12.,1.,-7.],
	["bank",-880.,-292.,13.,-41.,-9.,4.],
	["west",-891.,25.,1.64,-27.,.4,-1.],["east",1081.,21.,3.06,33.,2.,1.],
	["ridge",-49.,-744.,1.61,1.,1.,-29.],["lane",36.,733.,1.62,-.5,.38,19.],
	["pine",-854.,-585.,11.,-59.,-3.,-12.],["oxbow",809.,743.,5.,5.,-2.,24.],
	["birch",544.,743.,7.82,-4.,-3.,21.],["fir",1093.,-493.,8.,16.,.74,2.]]
func capture_surface(w):
	if "raw" in w.args or "albedo" in w.args:
		var env=w.camera.environment
		env.glow_enabled=false
		env.adjustment_enabled=false
		env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure=1.
		env.fog_enabled=false
		if "albedo" in w.args:w.get_viewport().debug_draw=Viewport.DEBUG_DRAW_UNSHADED

func woodlot_view(w,mark):
	var u=mark[1]
	var v=mark[2]
	var y=w.valley.ground(u,v)+mark[3]
	return [u,y,v,u+mark[4],y+mark[5],v+mark[6]]

const TREELINE={"pasture":[-460,205,-495,185,2.,5.],"pine":[-426,-517,-404,-503,8.,4.],
	"edge":[-217,-420,-251,-414,1.8,6.],"oak":[-467,205,-494,195,6.,3.],
	"larch":[-629,-493,-621,-502,1.6,6.],"hardwood":[-742,412,-714,397,10.,3.],
	"birch":[218,-129,205,-138,2.8,3.],"fork":[-46,-368,-51,-412,1.78,6.],
	"porchpine":[-49,-502,-55,-512,1.6,7.],"shadows":[-434,-506,-451,-519,1.75,3.5],
	"canal":[-47,-162,-55,-176,3.1,6.],"maples":[-248,145,-236,134,1.73,5.5],
	"apples":[120,-36,127,-41,1.7,3.8],"sycamore":[196,-32,210,-31,1.78,4.6],
	"rise":[-45,-511,-88,-489,10.,12.],"dairy":[278,-87,312,-64,3.,-3.]}
const WILDS={
	"lane":[573,449,624,416,2.4,-.43],"bench":[569,15,449,612,7.6,413],
	"trail":[623,491,598,437,1.68,1.81],"crest":[595,426,667,439,4.88,1.15],
	"gully":[664,435,647,422,6.1,5.32],"path":[567,415,581,444,9.1,2.9],
	"tide":[668,47,488,598,5,427],"fringe":[561,373,570,404,3.37,1.37],
	"seedhead":[586,429,590,428,1.23,.68],"patch":[613,420,618,423,1.08,.39]}
func wild_view(w,key):
	var v=WILDS[key]
	if key in ["tide","bench"]:return v
	var y=w.valley.ground(v[0],v[1])
	return [v[0],y+v[4],v[1],v[2],y+v[5],v[3]]

const GRAIN={
	"corn":[383,10,382,-24,1.68,1.28],"tassel":[380,-5,380,-8,1.84,1.5],
	"end":[317,19,388,-8,5.62,1.9],"long":[346,52,422,-16,25.,1.1],
	"stands":[202,106,208,178,2.18,1.15],"cobs":[202,151,212,149,1.24,1.43],
	"wheat":[266,13,268,-16,1.63,1.16],"head":[260,-5,259,-8,1.01,.65],
	"oakes":[-157,458,-265,409,7.63,2.8],"hyde":[-516,99,-563,147,3.14,1.9],
	"willow":[-538,465,-474,448,4.3,1.48],"rolls":[177.84,462.07,180.5,463.5,1.56,.68]}
func treeline(w,key):
	var v=GRAIN[key] if key in GRAIN else TREELINE[key]
	var y=w.valley.ground(v[0],v[1])
	return [v[0],y+v[4],v[1],v[2],y+v[5],v[3]]
const SPOTS={
 "maple":[13.6,1.77,16,14.,2.,-27.],"receiving":[-32.,4.7,-42.,-22.,2.,-26.],
 "alder":[-7.,5.,22.,-19.,2.,-4.],"county":[-18.,147.,24.,-18.,0.,-15.],
 "town":[-32,73,117,-12,0,12],"shops":[-22,1.67,22,-46,2.9,39],
 "church":[23,1.84,20,14,6,41],"clinic":[-129,5.5,20,-150,2,-14],
 "elm":[-212,4.7,145,-180,2.6,171],"bridge":[635,2.1,21,669,1,24],
 "creek":[215,4.,-117,201,-2,-133],"meadow":[607,13.,459,741,8,407],
 "dairy":[275,30,-81,149,1,6],"farm":[149,3.3,29,168,2,-12],
 "forest":[333,9,-69,298,14,-103],"west":[-386,38,-103,-35,2,24],
 "barn":[160,6.,6,178,2,-16],"driver":[-248,1.54,26,-110,2,24],
 "station":[34,2.,19,49,2,-4],"motel":[66,2.,-39,83,2,-22],
 "hill":[225,20,121,26,2,35],"timber":[215,3.7,-122,214,2.,-150],"pond":[-13,3.42,69,13,5.4,41],"crestrun":[226,23,95,14,5,40]}
# Same rendered pixels with shading toggled, not a proxy for HDR scene values.
# Surveyed 1.5+ metre faces kept clear of loose rock in bare mode.
func ledge_meter(w,tag):
	var marks={"face":[Vector3(288.82,9.5,-65.),Vector3.RIGHT],
		"step":[Vector3(284.68,13.,-67.),Vector3.RIGHT],
		"north_face":[Vector3(-125.5,16.5,-533.),Vector3.RIGHT],
		"west_face":[Vector3(-18.,7.,-682.5),Vector3.BACK],
		"side":[Vector3(-75.,9.,-526.6),Vector3.BACK]}
	if not marks.has(tag):return
	var mat=w.valley.mat
	var original=mat.get_shader_parameter("foot_tone")
	var previous=[]
	for level in [0.,.19,.32]:
		mat.set_shader_parameter("foot_tone",level)
		await wait_frames(7)
		var im=w.get_viewport().get_texture().get_image()
		var result=[]
		for y in [.03125,.09375,.28125,.34375,.40625,.53125,.65625]:
			var values=[]
			var j=result.size()
			for i in 53:
				var sample_point=marks[tag][0]+marks[tag][1]*float(i-26)*.018+Vector3.UP*y
				var pos=Vector2i(w.camera.unproject_position(sample_point))
				if not Rect2i(Vector2i.ZERO,im.get_size()).has_point(pos):continue
				var l=im.get_pixelv(pos).srgb_to_linear().get_luminance()
				if level==0.:values.append(l)
				else:values.append(log(maxf(.0001,previous[j][values.size()])/maxf(.0001,l))/log(2.))
			if level==0.:previous.append(values.duplicate())
			values.sort()
			result.append(snappedf(values[values.size()/2],.001) if values.size()>25 else -99.)
		if level>0.:print("SHOE ",tag," ",level," ",result)
	mat.set_shader_parameter("foot_tone",original)

func wait_frames(n):
	for i in n:await RenderingServer.frame_post_draw
func snap(w,path,tag):
	await wait_frames(6)
	var im=preload("review_color.gd").capture(w.camera.get_viewport())
	im.save_jpg(path+"/"+tag+".jpg",.946)
	print("SHOT ",tag)
func pose(w,entry):
	w.set_camera(2)
	w.fly=Vector3(entry[0],entry[1],entry[2])
	var diff=Vector3(entry[3],entry[4],entry[5])-w.fly
	w.street.orbit=atan2(-diff.x,-diff.z)
	w.street.pitch=-asin(diff.normalized().y)
	w.valley.refresh(w.fly,true)
const MILL_BLOCK={
	"june_link":[-78,21,-21,-62,1.5,-3],
	"june_drive":[-69.18,1.57,20,-69,1,-14],
	"june_load":[-59,1.56,-10,-56,1,-1.25],
	"june_dawn":[-52,1.71,-7,-65,1,-3],
	"june_park":[-47,1.54,-13,-64,1,-9],
	"june_morning":[-49,3,23,-59,2,2],
	"june_gable":[-69,1.5,-11.52,-61,1.32,-28],
	"june_skylight":[-61,27,-7,-61,0,-7.1],
	"june_gate":[-57.09,0,-4],
	"june_back":[-60,1.6,-1.78,-62,1,-13],
	"sv_westgate":[-97,1.62,4,-97,1.31,-7],
	"sv_pad":[-83.32,1.54,-10.67,-84.4,0.99,-9],
	"sv_crew":[-76,1.54,-11,-74,0.52,-16],
	"sv_blank":[-86.83,0,-11.67],
	"sv_outlet":[-88.8,1.62,-13.19,-85.9,0.88,-9.3],
	"sv_badge":[-99.36,1.26,13.21,-96.88,0.79,11.7],
	"sv_unit":[-95.07,1.6,15,-97.17,0.94,11.08],
	"sv_hood":[-97.14,0,15.28],
	"sv_tail":[-98.98,1.33,7.47,-97.2,1,12],
	"sv_stalls":[-68,1.65,-8,-72,1.35,3],
	"sv_fence":[-66,2.4,-13,-85,1.21,-13],
	"sv_tests":[-88,1.52,-15,-84,1.47,-9],
	"sv_rack":[-86,1.77,-11.5,-83,1,-8.75],
	"sv_staffjade":[-70,0,0.1],
	"sv_hatch":[-83,10,-11,-90,4,-3],
	"sv_fork":[-98,1.55,16,-97,1.36,1],
	"sv_link":[-99,1.61,-8,-99,1.51,14],
	"sv_lawn":[-99,1.67,-8,-105,1.51,-9],
	"sv_staff":[-67,1.63,15,-71,1.42,-7],
	"sv_deck":[-66,12,-6,-90,0,0],
	"sv_bays":[-74,35,2,-74,0,1.95],
	"sv_locker":[-71,1.76,-10,-59,2.06,1],
	"sv_wash":[-94,1.62,-10,-78,1.1,-11],
	"sv_rear_jade":[-104.7,0,-9],
	"sv_sheriff":[-100,1.63,21,-106,1,10],
	"sv_red":[-81,2,-11,-91,1.78,-9],
	"sv_civic":[-109,20,36,-84,2,0],
	"sv_aerial":[-130,46,57,-82,0,4],
	"sv_sky":[-89,70,0,-89,0,-0.01],
	"sv_town":[-21,60,98,-82,0,6],
	"sv_motor":[-101,1.6,24,-76,3,5],
	"sv_apron":[-88,1.6,19,-91,2.55,6],
	"sv_dusk":[-64,11,38,-92,2,7],
	"sv_enter":[-81,0,10],
	"sv_watch":[-81,1.6,10,-87,1.5,24],
	"sv_roof":[-110,13,-26,-85,1.5,-4],
	"sv_back":[-87,1.63,-24,-82,2,-9],
	"sv_return":[-110,1.66,-8,-90,2.1,-2],
	"sv_west":[-102,14,21,-110,1,-6],
	"sv_diner":[-61,2,22,-59,3,1],
	"sv_front":[-92,0,17],
	"sv_rear":[-91,0,-11],
	"sv_tree":[-74,1.63,-11,-94,1.6,-9],
	"sv_road":[-105,1.65,10,-80,1,15],
	"sv_corner":[-74,1.65,10,-94,1.8,5],
	"sv_block":[-117,22,-36,-81,2,22],
	"sv_bank":[-26,21,-17,-78,1,7],
	"sv_refl":[-61,33,79,-85,0,-11],
	"sv_stop":[-100,1.6,36,-90,3,10],
	"hem_cutbank":[723,5.74,439,772,10,460],
	"hem_fan":[713,12,397,746,4,343],
	"hem_far":[744,24,423,735,4,344],
	"hem_crowns":[711,15,367,756,4,330],
	"hem_shade":[746,6.14,367,735,10,331],
	"hem_needle":[741,0,359],
	"hem_gully":[762,0,375],
	"hem_saddle":[717,2.64,383,745,7,348],
	"hem_trail":[741,4.12,404,810,4,425],
	"hem_fork":[710,25,353,773,6,414],
	"hem_bluff":[730,5.94,455,766,9,463],
	"hem_wood":[742,0,410],
	"hem_ravine":[695,15,451,761,3,412],
	"hem_round":[799,24,402,746,1,432],
	"hem_amber":[765,4.11,384,736,4.21,347],
	"hem_meadow":[607,13,459,741,8,407],
	"hem_cut":[617,7.68,422,673,9,463],
	"hem_crest":[595,8.18,426,675,7.84,437],
	"hem_approach":[653,5.8,420,765,6,402],
	"hem_turn":[656,1.65,385,742,4,365],
	"hem_road":[706,1.2,393,785,4.12,420],
	"hem_ford":[676,-2.56,390,681,-3,185],
	"hem_cross":[684,-2.12,390,721,1.2,399],
	"hem_gate":[720,3,400,777,4,420],
	"hem_north":[669,2.8,340,747,3,365],
	"hem_south":[722,6.7,439,783,6.4,458],
	"hem_upstream":[752,51,507,720,0,363],
	"hem_seam":[765,3.2,384,738,1,347],
	"hem_hill":[614,46,437,747,0,408],
	"hem_fly":[708,27,445,769,1.7,347],
	"hem_wide":[681,94,382,766,0,403],
	"hem_high":[593,58,441,748,0,406],
	"hem_pines":[742,0,365],
	"hem_back":[800,5.1,422,707,1.85,391],
	"hem_honey":[779,5.14,415,731,1.5,432],
	"hem_middle":[748,0,410],
	"hem_glade":[773,0,460],
	"bow_spur":[375,4,352,372,-1.9,347],
	"bow_angled":[366,1.65,351,374,-1.6,347],
	"bow_toe":[374.5,0,347.5],
	"bow_shore":[380,-0.39,345,370,-0.9,348],
	"bow_bend":[369,0,351],
	"bow_low":[357,6.2,366,373,-0.34,346],
	"bow_hollow":[343,26,394,375,1,341],
	"bow_wash":[354,12,369,370,0,343],
	"bow_water":[383,-0.26,344,365,2,351],
	"bow_near":[369,1.1,352,361,1.05,354],
	"bow_rise":[351,4.25,363,368,0,346],
	"bow_look":[337,23,376,385,-0.45,341],
	"bow_west":[325,38,352,378,0.7,335],
	"bow_over":[369,10,347,358,1.1,356],
	"bow_roots":[364,0,357],
	"dawn_west":[-589,68,62,-54,3,30],
	"dawn_east":[557,81,-60,-19,2,20],
	"dawn_cattle":[-330,135,491,-62,0,84],
	"dawn_from_river":[430,22,23,-70,5,24],
	"dawn_terrace":[-96,46,477,-42,1,-65],
	"dawn_flight":[-28,465,410,-11,2,21],
	"dawn_oblique":[-447,172,-216,-30,4,39],
	"dawn_road":[-571,8,24,8,1,24],
	"bow_loop":[403,11,291,404,-1,319],
	"bow_facing":[421,1.94,324,405,-0.75,327],
	"bow_pond":[436,18,337,401,0,312],
	"bow_sky":[345,67,380,380,0,343],
	"bow_point":[400,14,342,373,0.4,348],
	"bow_way":[379,3.5,357,386,1.12,328],
	"bow_swale":[353,4.27,365,372,0.08,347],
	"bow_lip":[363,0,353],
	"bow_bar":[371,0,351],
	"bow_fern":[383,0,352],
	"bow_beach":[376,0.64,349,391,-0.92,329],
	"bow_reeds":[379,-0.29,341,366,1.06,349],
	"bow_pasture":[335,15,349,384,1.6,340],
	"bow_bark":[364,4.05,335,383,-1,342],
	"bow_gap":[371,2.03,349,378,0.12,345],
	"bow_rock":[386,0.35,349,374,0.4,345],
	"bow_north":[397,12,296,371,1,349],
	"bow_flank":[417,29,353,351,0,348],
	"bow_spring":[357,0,359],
	"cove_laundry":[62.99,1.68,-22.16,66.62,1.29,-22.16],
	"cove_exit":[66.59,1.59,-22.09,59.4,1.2,-22.82],
	"cove_soap":[66.42,0,-22.08],
	"cove_door":[62.27,1.59,-25.74,65.3,0.73,-24.7],
	"cove_step":[64.11,1.67,-23.1,65.62,0.37,-24.9],
	"cove_staff":[55.77,1.68,-16.97,55.39,1.04,-30],
	"cove_court":[44.8,1.59,-42.77,52.5,0.7,-37.4],
	"cove_walk":[57.8,1.61,-24.8,43.6,1,-24.8],
	"cove_hollow":[63.86,0,-24.88],
	"cove_mail":[51.38,1.6,-40.43,54.42,1,-27.33],
	"cove_store":[68.3,1.57,9.52,64.5,0.71,6.14],
	"cove_lodge":[63.84,1.61,-41.5,63.8,0.97,-11],
	"cove_mill":[63.8,1.67,16.3,63.81,1.24,-6.41],
	"cove_zebra":[51.74,1.63,-23.86,64.16,1.25,-24.11],
	"cove_trunk":[60.62,1.58,-12.51,65.85,0.99,-16.9],
	"cove_jade":[63.83,0,-17.44],
	"cove_low":[63.84,0,-34],
	"cove_gate":[63.81,0,3.41],
	"cove_head":[63.85,1.66,-30.7,62,0.75,-18.1],
	"cove_north":[55.7,1.62,18.45,56.4,0.89,-4.6],
	"cove_south":[55.55,1.65,-44,56.31,0.98,-22.4],
	"cove_pike":[64,1.56,-27.4,58.95,1.3,-8.9],
	"cove_corner":[66.25,4.45,-10.8,54.7,0.39,-20.9],
	"cove_link":[70.1,28,16,54,0,-7.2],
	"cove_post":[69.24,19,-45.7,55,0.25,-23.7],
	"cove_loading":[45.8,1.8,-19.45,58,0.78,-20],
	"cove_air":[60,72,-12,60,0,-12.1],
	"cove_pump":[48.5,1.55,12.51,57.7,1.13,-5.8],
	"cove_driver":[60.94,1.21,12.82,60,0.94,-9.7],
	"cove_dark":[57.14,1.48,-8.5,55.95,0.72,-24.13],
	"cove_foot":[55.86,0,-19.4],
	"cove_hotel":[55.31,0,-36.59],
	"cove_apron":[55.84,0,6.8],
	"cove_oak":[61.52,1.63,-51.52,54.9,0.73,-33.64],
	"pike_keys":[88.52,1.62,-12.34,87.76,1.52,-9.86],
	"pike_close":[84.1,1.52,-13.7,82.45,1.48,-9.94],
	"pike_meter":[77.8,1.74,-13.01,75.15,1.54,-9.75],
	"pike_alley":[92.2,2.45,-15.11,81.55,1.54,-9.89],
	"pike_hoist":[91.44,3.55,-10.8,96.2,1.09,-5.02],
	"pike_truck":[93.35,1.69,2.15,96.29,1.38,-4.57],
	"pike_shop":[92.65,1.57,-1.19,89.9,1.06,-1.19],
	"pike_return":[94,1.5,-15.53,95,1.02,-5.5],
	"pike_trees":[105,2.35,8.72,98.4,1.33,-4.95],
	"pike_bay":[97,1.7,-10.4,96.3,1.47,-7.2],
	"pike_slide":[101,13.5,13,89.5,0.92,-6.1],
	"pike_field":[111,13,18,91,1,-2],
	"pike_tow":[101,2.31,-11.31,96,1.37,-5.3],
	"pike_front":[100.4,1.79,4.4,95.4,1,-5.3],
	"pike_air":[92.4,1.51,-0.41,89.97,1.28,-1.16],
	"pike_road":[98,1.75,25,92,1.55,0.9],
	"pike_exit":[96,2,-1,96,0.76,17.8],
	"pike_sky":[91,46,0.14,91,0,0.1],
	"pike_supply":[98,8.2,-19,84,0.47,-5.9],
	"pike_morning":[97.7,1.9,14.2,91,1.59,1.3],
	"pike_walk":[93,0,-7.5],
	"pike_plan":[79,31,-2,79,0.1,-2.1],
	"pike_shoulder":[94,2.1,9,89,1,-5],
	"pike_turn":[92.05,1.63,-10.22,91.4,1.5,3],
	"pike_work":[86.28,1.67,-16.75,77,1.57,-9.77],
	"pike_staff":[82,1.64,-11.15,73,1.35,-11.55],
	"pike_rear":[70,1.64,-14.9,86,1.45,-10.5],
	"pike_oak":[90,10,-34,78,1,-9],
	"pike_clear":[99,4.3,-3,89,1.4,-4],
	"pike_shift":[86,0,-14.3],
	"pike_lane":[91.8,0,0],
	"pike_door":[81,1.58,-13.7,82,1.62,-9.8],
	"pike_approach":[85,1.7,26,84,1.31,3],
	"reed_side":[683.6,4.8,31.17,674,1.38,40.2],
	"reed_slate":[674.62,1.52,34.7,671.1,1.27,37.6],
	"reed_cast":[655.3,-1.62,50.22,641.7,-2.13,47.5],
	"reed_lamp":[675,1.77,34,674,2.94,40.9],
	"reed_cut":[640,1.2,42,627,-1,49],
	"reed_up":[652,-0.15,50,634,-1.4,44],
	"reed_down":[645,-1.1,59,659,-0.8,65],
	"reed_stones":[654,-1,50,659,-1.2,57],
	"reed_angler":[663,1.1,51,651,-1.9,52],
	"reed_view":[636,12,25,659,-2.3,57],
	"reed_can":[679,2.5,30.9,680,1,33.6],
	"derby":[671.45,1.5,34.88,671.1,1.15,37.9],
	"reed_road":[679,1.86,23,675,1.56,43],
	"reed_park":[685,6.3,26,674,1,39],
	"reed_east":[690,14,65,672,0.2,40],
	"reed_trail":[674,1.64,40,666,0.83,42],
	"reed_gate":[666,1.69,34,673,1.3,39],
	"reed_glen":[642,5.1,65,668,0.25,52],
	"reed_water":[657,0,51,644,-1.2,55],
	"reed_hill":[666,1.65,52,656,-1.55,66],
	"reed_hike":[660,0.39,50,667,0.68,46],
	"reed_bend":[654,18,80,652,-1.7,42],
	"reed_jade":[674,0,35.9],
	"reed_ford":[655,-1.2,50],
	"pine_anglers":[77.4,1.6,-34.8,80.3,1.2,-29.5],
	"pine_room_walk":[79.3,0,-32.58],
	"pine_bend":[84,6.8,-58,86,.41,-44],
	"pine_court":[96,10,-57,76,2,-29],
	"pine_guest":[78.03,1.54,-35.7,81.2,1.29,-30],
	"pine_last":[89,1.6,-37,96,1.9,-31],
	"pine_end":[101,12,-56,91,0,-35],
	"pine_rod":[80.15,1.18,-31.3,78.7,0.77,-29.9],
	"pine_byway":[45,1.65,-49,85,1.89,-44],
	"pine_lane":[79,2.54,-54,86,1.1,-40],
	"pine_back":[96.3,1.61,-14,78,1.3,-19],
	"pine_alley":[65,1.55,-17.3,90,1.22,-19],
	"pine_approach":[76.5,0,-36.5],
	"pine_green":[89,0,-38],
	"pine_room":[81.36,0,-25.8],
	"pine_park":[63,0,-37.6],
	"pine_motel":[66,2,-39,83,2,-22],
	"pine_hollow":[54,24,-66,81,1,-33],
	"pine_sign":[63,2.4,-51,78,2.56,-31],
	"pine_oak":[90,1.63,-47,72,2.3,-28],
	"pine_stop":[82,6.45,-43,82,1,-31],
	"pine_102":[79.83,1.64,-31.7,78.5,1.26,-27],
	"pine_ice":[61,2.4,-36,69,1.9,-29],
	"pine_west":[56,1.67,-34,83,1,-34],
	"pine_east":[100,3.67,-41,73,1,-34],
	"pine_walk":[70,0,-31],
	"pine_vacant":[78.27,0,-32.9],
	"pine_yellow":[84.7,0,-36.18],
	"pine_high":[81,49,-33,81,0,-32.8],
	"pine_glass":[73,1.61,-29.3,84,1.5,-33],
	"pine_tackle":[83,1.33,-36.2,80,1.43,-31],
	"pine_service":[74.8,12,-10,75,1,-21],
	"briar_turn":[-697,10,-13,-682,0.4,-24],
	"briar_roller":[-663.5,1.86,-12,-663.4,1.4,-23.5],
	"briar_bay":[-663.35,0,-15.8],
	"briar_chain":[-661.6,2.2,-22.4,-664,1.94,-14],
	"briar_in":[-690,2,21.2,-685,1.55,14.4],
	"briar_wheel":[-651,2.09,11,-657,1,6],
	"briar_grade":[-649,3.34,4,-653,1,-5],
	"briar_stop":[-645,1.95,13,-648,1.55,18],
	"briar_bill":[-662.4,1.53,-20.65,-659.57,0.6,-18.11],
	"briar_tower":[-629,32,35,-664,2,-7],
	"briar_rise":[-690,21,-42,-666,0.8,-7],
	"briar_eye":[-675,1.68,24,-666,3.2,-8],
	"briar_east":[-644,6.8,19,-664,2,-8],
	"briar_back":[-682,2.1,-24,-662,1.5,-16.8],
	"briar_load":[-661,3.4,-25,-662,0.9,-17],
	"briar_gate":[-689,2.16,27,-688,1.4,10],
	"briar_exit":[-643,2.15,4,-643,1.8,18],
	"briar_west":[-686,2.48,12,-669,1.35,5],
	"briar_office":[-670,2.05,9,-674,1.58,-3],
	"briar_park":[-644,2.08,5,-656,1.4,8],
	"briar_scale":[-673.6,0,7],
	"briar_desk":[-673.6,0,-1],
	"briar_jade":[-666,0,-20],
	"briar_return":[-652,0,7],
	"briar_gatewalk":[-673.6,0,16.2],
	"knob_heart":[-305,47.5,-500,-321,43,-504],
	"knob_crown":[-302,66,-476,-375,42,-506],
	"knob_sun":[-326,63,-472,-365,43,-510],
	"knob_bluff":[-347,54,-472,-357,44,-507],
	"knob_brook":[-362.5,0,-497],
	"knob_sip":[-374,0,-493],
	"knob_source":[-318.5,0,-501.5],
	"knob_ford":[-362.5,0,-502.5],
	"knob_pool":[-373,45.62,-493,-388,43,-511],
	"knob_loft":[-320,73,-457,-375,44,-540],
	"knob_air":[-322,94,-446,-387,43,-503],
	"knob_mist":[-421,72,-439,-378,43,-528],
	"knob_clearing":[-303,73,-456,-384,44,-511],
	"knob_gap":[-312,57,-486,-379,43,-509],
	"knob_east":[-305,50.3,-507,-370,44,-499],
	"knob_trail":[-253,50.6,-512,-289,47,-506],
	"knob_land":[-374,74,-505,-374,43,-506],
	"knob_shelf":[-406,50,-527,-378,43,-505],
	"knob_spring":[-339,49.4,-494,-347,45,-506],
	"knob_water":[-378,47,-489,-381,44,-515],
	"knob_pond":[-391,0,-490],
	"knob_cut":[-349,0,-496],
	"knob_glade":[-303,0,-506],
	"knob_tree":[-408,0,-503],
	"knob_step":[-316,0,-488],
	"knob_post":[-245,0,-512],
	"green_bypass":[-129.6,1.65,-5.82,-141,0.64,-5.9],
	"green_route":[-134.61,0,-5.79],
	"green_bench":[-112.62,1.37,7.44,-111.8,0.64,5.98],
	"green_fern":[-143.36,2.7,0.29,-135,0.45,-7.86],
	"green_along":[-116.4,1.65,15.8,-116,1,-6],
	"green_transfer":[-114.95,1.55,-7.3,-127,1,-7.3],
	"green_corner":[-124,6,-0.54,-113,0,-4],
	"green_wait":[-114.92,1.62,-10.84,-114.88,0.7,7.5],
	"green_west":[-191.6,4.28,24,-179,0.8,16],
	"green_shade":[-176.29,1.67,-6.4,-183,0.2,-9],
	"green_pass":[-114.8,0,-6.7],
	"green_south":[-145,16,34,-144,0.2,14],
	"green_exit":[-115,1.6,13,-123,0,20],
	"green_link":[-116,1.66,12,-111,0.75,5.7],
	"green_front":[-111,1.47,9.76,-111,0.65,5.9],
	"green_top":[-111,16,10,-111,0,9.8],
	"green_ems":[-125.04,1.66,-15.53,-122.3,1.42,-22],
	"green_side":[-126.2,1.63,-23.55,-121.6,1.22,-22.87],
	"green_beds":[-157,1.58,-4.9,-167,0.64,-7.31],
	"green_van":[-123.36,1.65,-28.2,-121.57,1.3,-21.83],
	"green_ramp":[-178,1.68,16.6,-158,0,16.8],
	"green_drive":[-118,2,23,-121,0,-3],
	"green_park":[-159,1.48,6,-157,0.8,11],
	"green_jade":[-111.27,0,7.86],
	"green_view":[-122,0,-17.45],
	"green_end":[-143,1.43,-28,-130,1,-27],
	"green_tree":[-115.4,1.66,1.9,-115.7,0,-8.3],
	"ambulance_lane":[-119,2,3,-122,1.4,-23],
	"ambulance_canopy":[-115,2.38,-15,-124,1.6,-23],
	"ambulance_back":[-121,2.0,-32,-122,1.3,-23],
	"ambulance_yard":[-105,22,-27,-137,0,-10],
	"ambulance_jade":[-119.6,0,-14],
	"arrival":[-153,1.61,-1,-161,1,-7],
	"dropoff":[-141,1.63,-6,-152,1.65,-9],
	"clinic_foot":[-151,1.57,16,-150,1.6,-9],
	"clinic_map":[-148,65,-13,-148,0,-13.5],
	"forecourt":[-177,8,20,-151,0,6],
	"clinic_strip":[-187,37,48,-125,0.8,-2],
	"clinic_flight":[-105,73,5,-125,0,-5],
	"clinic_axis":[-111,24,45,-135,1,-4],
	"clinic_wall":[-137,1.6,22,-148,2,-14],
	"clinic_bay":[-165,2,13,-143,1,-6],
	"clinic_park":[-123,1.6,12,-144,1,1],
	"clinic_entry":[-150,0,2],
	"clinic_rear":[-182,12,-48,-148,2,-29],
	"clinic_north":[-131,10,-44,-153,1,-19],
	"sheriff_row":[-120,11,28,-103,1,3],
	"deputy_view":[-107,1.6,21,-103,1.75,5],
	"deputy_walk":[-111,0,7.6],
	"deputy_back":[-115,5,-15,-102,1,-4],
	"engine_line":[-85,1.79,23,-104,1,7],
	"west_mill":[-65,34,57,-104,0,9],
	"west_lane":[-88,2.5,25,-131,1,21],
	"clinic_approach":[-193,1.6,22,-155,2,16],
	"long_clinic":[-210,61,-87,-121,1,16],
	"barbers":[-73,6,12,-87,0.1,34],
	"steps_tall":[-554,19,-267,-582,-1,-292],
	"steps_south":[-579,4,-279,-577,-.6,-289],
	"steps_slope":[-591,8,-282,-579,-0.6,-289],
	"steps_crown":[-567,21,-304,-582,0,-283],
	"steps_rock":[-578.15,0.81,-281.7,-575,-1.51,-289.5],
	"steps_oak":[-551,7.33,-291,-558,4,-296],
	"steps_ground":[-580.5,0,-282.5],
	"steps_grass":[-586,0,-281.5],
	"steps_bar":[-578,0,-278.5],
	"upper_steps":[-551,8,-265,-587,-1,-295],
	"upper_west":[-599,6,-282,-573,-1,-289],
	"upper_shingle":[-577.1,0.6,-276.3,-573.1,-1.5,-291.2],
	"upper_wade":[-564,-0.35,-279,-583,-1.36,-292],
	"upper_pines":[-557,14,-309,-580,0,-284],
	"upper_lip":[-588.5,0,-284.5],
	"lower_steps":[-145,7,-172,-175,-0.9,-187],
	"lower_west":[-186,6,-178,-161,-1,-184],
	"lower_shingle":[-173.5,1.43,-174.4,-160,-1.1,-184],
	"lower_wade":[-151,-0.72,-181,-172,-1.63,-188.4],
	"lower_hills":[-157,17,-156,-172,-1,-194],
	"lower_lip":[-163.5,0,-177.5],
	"high_hollow":[280,5,-144,245,-1.9,-147],
	"east_hollow":[436,6,-151,401,-1,-167],
	"pike_counter":[72.,0.,1.7],
	"under_lift":[78.47,0.,.64],
	"pike_floor":[84.04,0.,-.67],
	"reclaim":[76.7,2.11,-16.14,73.,.89,-11.65],
	"driver_side":[27.15,2.33,-20.,34.,1.16,-24.],
	"rural_route":[36.28,0.,-25.3],
	"corner_bay":[72.,1.53,-19.,73.,1.,-10.],
	"rear_lane":[97.,17.,-26.,79.,1.,-11.],
	"sorting":[42.,4.3,-16.,34.,1.2,-25.],
	"street_bay":[65.,15.,-24.,73.,.4,-10.],
	"haul":[58.,2.,-19.4,33.,1.,-21.],
	"passage":[71.,1.64,-14.,73.,.96,-11.],
	"shade_tree":[93.,3.4,23.,91.8,1.8,16.],
	"service":[104.,19.,-23.,77.,2.,-6.],
	"plenum":[65.,13.,8.,78.,4.,-1.],
	"picket":[33.92,1.59,-7.05,33.59,1.37,-16.41],
	"label":[34.88,1.32,-24.77,34.63,.8,-26.95],
	"finch_lane":[35.7,4.3,19.,44.,1.,6.],
	"narrow":[49.,1.46,13.8,50.,1.2,7.],
	"pike_line":[90.,14.,-13.,79.,1.,9.],
	"alley_end":[24.,1.73,-23.,35.,1.,-16.],
	"handoff":[34.,2.,-21.,32.3,1.,-9.],
	"booth":[36.,1.54,1.,33.2,1.,-5.],
	"sidewalk":[28.,1.73,18.5,37.,.21,18.9],
	"afterhours":[51.,2.6,-21.,34.,1.,-27.],
	"price":[68.66,1.26,7.72,70.,.83,5.35],
	"curb":[68.,1.45,19.,73.,.56,14.],
	"shrubs":[99.,6.,19.,91.,.43,10.],
	"lane":[33.,1.62,16.,32.5,.78,-3.],
	"wall_mail":[17.,16.,-35.,31.,-.12,-26.],
	"pump":[41.69,1.58,13.6,43.,.98,4.],
	"pike":[92.,2.15,21.6,77.,1.45,4.],
	"yardrate":[95.,4.4,10.,87.,1.2,4.1],
	"tight":[73.,7.,25.,70.,1.1,9.],
	"garage_eye":[72.,1.58,18.6,72.,1.4,4.2],
	"post_apron":[53.9,8.6,-42.74,40.,.9,-34.],
	"postal_dispatch":[57.,5.6,-18.6,39.,.9,-25.7],
	"corner_shop":[58.5,2.45,3.6,44.,1.3,1.8],
	"east_walk":[65.8,1.7,19.05,48.,1.28,17.7],
	"awning":[23.4,2.4,-48.3,34.,1.63,-38.3],
	"link":[12.,24.,-36.,33.,1.,-23.],
	"wells_front":[-226.,5.,151.,-217.,1.,171.],
	"rail":[-213.4,1.53,164.7,-213.45,1.12,168.4],
	"tricycle":[64.,1.09,168.38,64.5,.463,170.1],
	"wells":[-230.,7.,147.,-217.,1.,169.],
	"sloan_gate":[-143.4,1.59,146.61,-140.,1.45,167.],
	"sloan_path":[-142.7,0.,149.25],
	"sloan":[-130.,8.,146.,-140.,0.,165.],
	"gibson":[-116.,6.,149.,-103.,1.,171.],
	"reeves":[55.,6.,148.,65.,1.,166.],
	"holt":[-175.,5.,86.,-169.,1.,106.],
	"norton":[-268.,7.,89.,-257.,1.,103.],
	"reed":[-124.,6.,89.,-132.,1.,103.],
	"spence":[-229.,4.8,89.,-209.,0.8,102.],
	"distant_elm":[-82.,51.,129.,-141.,0.,176.],
	"laurel_view":[-313.,32.,84.,-229.,0.,108.],
	"mann_edge":[-57.,2.,145.,-48.,0.7,168.],
	"quilt":[-211.76,1.36,162.72,-213.,1.,166.6],
	"toy":[62.,1.1,170.,65.,0.65,172.],
	"wagon_eye":[63.,0.,170.],
	"quilt_jade":[-213.,0.,165.],
	"trees_west":[-201.,1.75,147.,-222.,1.44,153.],
	"turn":[-287.,6.,146.,-265.,2.,171.],
	"cobbles":[-140.7,1.6,149.,-142.,0.2,163.],
	"elm_strip":[-22.,31.,118.,-17.,1.,168.],
	"elm_span":[-96.,35.,150.,-38.,0.,167.],
	"elm_back":[13.,30.,218.,-20.,0.,174.],
	"mann":[-77.,1.65,147.,-59.,2.,177.],
	"webb":[-29.,1.65,149.,-20.,2.,170.],
	"boyd":[-10.,2.1,147.,19.,2.,173.],
	"elm_cross":[37.9,2.05,146.,13.,1.3,149.],
	"mann_yard":[-66.,13.,146.,-65.,0.,166.],
	"webb_yard":[-39.,15.,150.,-18.,0.,161.],
	"boyd_yard":[9.,15.,146.,20.,0.,165.],
	"elm_west":[-45.,6.,147.,-70.,2.,157.],
	"tomatoes":[-14.39,1.26,149.36,-13.73,1.,150.84],
	"stand":[-8.65,1.72,146.02,-13.4,1.2,150.9],
	"header":[-71.7,2.45,158.34,-73.73,2.73,161.68],
	"stakes":[-31.6,2.13,157.21,-25.,1.43,169.72],
	"drive":[16.,1.23,156.8,12.1,.74,161.63],
	"elm_shade":[-69.,4.14,143.6,-19.,1.31,154.5],
	"webb_foot":[-18.,1.6,147.,-14.,1.1,152.],
	"boyd_foot":[20.,1.62,150.,13.,1.5,169.],
	"mann_foot":[-65.,1.62,155.,-71.,1.4,162.],
	"mann_jade":[-69.58,0.,162.],
	"webb_jade":[-15.8,0.,149.85],
	"boyd_jade":[15.26,0.,160.],
	"boyd_side":[6.1,2.2,164.,18.,1.47,175.],
	"street_ref":[112.,36.,49.,65.,.8,5.],
	"east_high":[102.,48.,42.,58.,0.,-7.],
	"pump_jade":[46.93,0.,7.5],
	"post_jade":[48.28,0.,-35.17],
	"runout":[18.6,2.,20.95,39.,1.21,18.8],
	"northbank":[-590.,26.,-267.,-610.,0.,-232.],
	"springside":[-596.,5.2,-248.,-625.,.1,-211.],
	"slabs":[-632.,3.6,-225.,-643.,1.15,-230.7],
	"flats":[-648.,35.,-184.,-612.,0.,-232.],
	"drybank":[-601.,1.16,-218.,-627.,-.62,-214.],
	"call":[-16.5,1.46,17.81,-13.78,1.14,13.46],
	"pickup":[-6.26,1.59,22.52,-11.55,1.2,13.22],
	"exchange":[-12.49,0.,15.32],
	"shopping":[-31.,1.61,2.,-18.,1.19,8.],
	"bell":[-71.,1.51,19.44,-55.,.89,15.],
	"basin":[-647.,23.,-196.,-606.,-.6,-242.],
	"spring":[-630.5,.66,-209.5,-611.,-1.,-220.],
	"feet":[-626.5,0.,-217.5],
	"fan":[-631.,2.1,-226.,-646.,1.6,-230.],
	"silts":[-597.,11.,-247.,-626.,-.25,-209.],
	"swale":[-632.,14.,-202.,-615.,-1.,-233.],
	"tongue":[-651.,10.,-234.,-612.,-1.,-239.],
	"oxeye":[-584.,9.,-212.,-593.,1.,-243.],
	"branch":[-625.,29.,-191.,-615.,1.,-257.],
	"brook":[-570.,11.,-267.,-587.,0.,-292.],
	"branch_eye":[-600.,5.66,-279.,-605.,.7,-221.],
	"warehouse":[-84.,32.,-33.,-37.,1.,22.],
	"mill_rise":[-2.,36.,-39.,-46.,0.,29.],
	"drinks":[-76.,2.25,23.5,-56.,1.49,16.],
	"cut":[-66.,1.58,26.,-57.,.53,30.],
	"dash":[-59.94,1.51,41.38,-64.,.86,37.],
	"carriage":[-15.,16.,27.,-19.,0.,8.],
	"verge":[-39.,1.64,19.,-23.,1.1,16.],
	"district":[-158.,91.,-96.,-34.,0.,21.],
	"corner":[-83.,26.,-8.,-43.,1.7,30.],
	"front":[-33.,1.59,19.,-45.,2.37,31.],
	"jade_eye":[-57.,1.55,29.98,-38.,1.45,29.64],
	"back":[-18.,15.,65.,-45.,.65,46.],
	"rear":[-56.,1.6,50.76,-32.,1.68,47.8],
	"roof":[-22.,16.,30.,-44.,4.8,39.],
	"dolly":[-44.25,2.65,49.45,-38.16,1.21,53.11],
	"diner_lot":[-51.7,2.71,20.3,-61.,.88,14.],
	"aisle":[-68.82,1.47,34.,-62.,1.18,40.],
	"loading":[-29.,2.1,48.4,-40.,1.,52.1],
	"parking":[-78.,8.3,30.,-61.,.45,40.],
	"junction":[-12.,8.,14.,-29.,0.,29.],
	"block":[-44.,78.,32.,-44.,0.,32.25],
	"west":[-80.,1.57,23.,-35.,1.8,28.],
	"porches":[-86.,14.,120.,-55.,1.,119.],
	"walk":[-43.,0.,30.],
	"bay":[-39.91,0.,50.]}
func mill_camera(w,key):
	var view=MILL_BLOCK[key]
	if view.size()==3:
		w.set_camera(0)
		w.teleport(view[0],view[2])
		w.street.orbit=.39 if key=="exchange" else 2.64 if key=="walk" else 2.51
		w.street.pitch=.71
		w.street.zoom=.48
	else:
		pose(w,view)
		w.fly_fov=32. if key in ["warehouse","mill_rise","street_ref"] else 50. if key=="northbank" else 59.
const STILL={
	"pier":[-474.,-.04,322.47,-482.,-.92,349.],
	"millrun":[657.,2.97,24.,651.,-2.55,8.],
	"timbers":[214.,4.83,-138.,191.,-2.37,-134.],
	"oxbow":[421,1.94,324,405,-.75,327],
	"cove":[277,1.3,71,292,-1,97],
	"lily":[-470,1.25,311,-480,-1.65,333],
	"ford":[676,-2.56,390,681,-3,378],
	"deck":[-481.,-.51,326.,-470.,.78,308.],
	"reed":[616,.33,162,611,-3,185],
	"reach":[-577,14,-263,-599,-1,-311],
	"narrows":[-53,-.04,-180,-66,-1.,-190],
	"spill":[653.5,-1.66,-12.9,653.5,-3.37,-19.],
	"open":[286.,.07,95.,319.,1.11,85.]}
const LANTERN={"timber":[-666.,-9.], "pine":[-244.,-505.], "street":[-20.,24.],
	"farm":[151.,22.], "arcade":[-18.,35.6], "ford":[682.,390.], "post":[34.,-35.]}

func at_lamp(w,key):
	var loc=LANTERN[key]
	w.teleport(loc[0],loc[1])
	w.street.orbit=.54 if key!="post" else PI+.54
	w.street.zoom=.49
	w.street.pitch=.73

func still_grass(field,isolated=false):
	field.set_process(false)
	for mat in field._plants:
		mat.set_shader_parameter("wind_intensity",0.)
		mat.set_shader_parameter("wind_time",0.)
		if isolated:mat.set_shader_parameter("interaction_center",Vector2(10000.,10000.))

# One-pixel horizontal reversals flag opposing soil and sod colours on the
# same column. Sample at 720p across the central, projected half metre.
func sod_read(w,tag,reach):
	var frame=w.get_viewport().get_texture().get_image()
	frame.convert(Image.FORMAT_L8)
	var data=frame.get_data()
	var width=frame.get_width()
	var mid=frame.get_height()>>1
	var span=floori(.215*mid/tan(.5*deg_to_rad(w.camera.fov))/reach)
	var count=0
	var changes=0
	for y in range(mid-span,mid+span):
		for j in range(y*width+12,(y+1)*width-12):
			var d=int(data[j])-data[j-width]
			if absi(d)<16:continue
			changes+=1
			var d2=int(data[j+width])-data[j]
			if d*d2<0 and absi(d2)>=16:count+=1
	print("SOD ",tag," ",reach," ",count," / ",changes)

const GREEN_WALK={
	"bowen":[-34.,1.65,-53.,-38.,.53,-59.],
	"hale":[-15.,2.12,-55.,-20.,.84,-64.],
	"parrish":[-4.,1.52,-52.5,1.,.85,-58.],
	"monroe":[65.,2.1,-51.,60.,.42,-56.],
	"vaughn":[-56.,1.48,86.,-52.,.85,94.],
	"foster":[11.,1.65,88.,14.,.74,94.],
	"cobb_bed":[-50.,1.56,-24.,-56.,.77,-21.],
	"barton":[-48.,1.72,-58.,-57.,1.,-55.],
	"dunbar":[-56.,1.68,-41.,-60.,.72,-37.],
	"bed_jade":[-36.5,-55.,.2],
	"six_wide":[-45.,5.,-57.,-60.,1.,-34.],
	"oak_wide":[37.,5.4,-51.6,1.,1.,-62.],
	"back_gate":[8.,106.95,.23],"back_track":[13.,1.04,108.,7.,.32,105.],
	"strip":[-17.,58.,75.,-16.,0.,61.],
	"lawn":[-14.,18.,85.,-12.,0.,61.],
	"avenue":[-39.,1.58,62.,12.,1.4,62.],
	"porch":[-24.2,1.65,63.6,-29.,1.,65.],
	"shade":[-28.,1.52,62.,-30.,.62,65.],
	"walk":[-47.,2.35,61.8,-65.,.53,62.],
	"east":[80.,1.65,69.,56.,1.,62.],
	"layby":[-36.8,5.4,73.1,-33.61,.51,68.05],
	"layover":[-35.6,1.61,65.,-34.4,.83,69.],
	"scout":[-91.,1.65,41.52,-95.,.7,39.],
	"churchway":[67.,1.76,79.,64.,.87,74.],
	"pool":[-30.54,4.3,65.63,-30.34,0.,65.26],
	"corner":[-36.,68.91,.74],"table":[-30.82,64.4,2.6],
	"jade":[-28.3,62.,.73],"bench":[9.,62.,3.21],"turn":[-5.4,62.,1.4]}

func run(w,path):
	await wait_frames(14)
	w.get_node("Interface").hide()
	if "stepscale" in w.args:
		for view in RIM_VIEWS+[["ridge",617.,420.,.38],["fern",-211.,-420.,.73]]:
			if view[0] in ["maple","apple"]:continue
			if "select" in w.args and not view[0] in w.args:continue
			jade_grass_view(w,view)
			await wait_frames(18)
			for h in ([600,719,720,721,733,812,906] if "noon" in w.args else [390,720,930,1050,1260]):
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[view[0],h])
		return
	if "sod_rows" in w.args:
		# Known continuous half-block banks, viewed across the cut.
		var steps={"stack":[634.5,412.,4.,-1.],"wood":[333.5,-57.,2.,1.],
			"summit":[-412.5,-500.,45.5,-1.],"ford":[271.5,-132.,3.5,-1.],
			"needle":[-185.5,-410.,30.,1.],"oxbow":[674.5,54.,.5,-1.],
			"corner":[617.,420.,6.,-1.]}
		if "soil_rows" in w.args:
			var viewer=w.valley.flora.viewer
			if "still_leaf" in w.args and viewer and viewer.blades:still_grass(viewer,true)
			if "floor_only" in w.args:w.valley.show_nature(1)
			steps={"pine":[-492.5,-268.,5.5,1.],"edge":[22.5,-270.,3.,1.],
				"hill":[-408.5,-51.,10.5,1.],"field":[-311.5,-91.,9.,1.],
				"patch":[420.5,-77.,1.5,1.],"grove":[61.5,382.,-.5,1.],
				"wet":[122.5,-157.,-2.5,1.],"stone":[-64.5,-718.,4.5,1.],
				"scree":[321.5,-64.,5.,1.],"clay":[333.5,-57.,2.,1.]}
		if "bare" in w.args:w.valley.show_nature(2)
		for tag in steps:
			if "select" in w.args and tag not in w.args:continue
			var a=steps[tag]
			var reach=2.15 if "close" in w.args else 3.9
			if tag=="oxbow":reach=minf(reach,2.55) # Fit between the bank and the adjacent home.
			var y=a[2]+.26
			var line=[a[0],y,a[1]+reach*a[3],a[0],a[2]-.24,a[1]]
			if "root_top" in w.args:
				line=[a[0],a[2]+3.,a[1]+1.,a[0],a[2],a[1]-.5]
			pose(w,line)
			await wait_frames(23)
			for m in ([390,720,1050,1260] if "hours" in w.args else [720]):
				w.set_hour(m)
				await snap(w,path,tag+"-%04d"%m)
				if "bare" in w.args:sod_read(w,tag,reach)
		return
	if "contact_meter" in w.args:
		await preload("turf_contact.gd").new().run(self,w,path)
		return
	if "skimming" in w.args:
		var field=w.valley.flora.viewer
		if "sample" in w.args and field and field.blades:still_grass(field,true)
		# Ground is preloaded normally at the start. Keep readings separate
		# from the screenshot pass, which synchronizes to the GPU.
		var verge="verge_run" in w.args
		var x=419. if verge else 238.
		var z=738. if verge else 274. if "diagonal" in w.args else 449. if "boundary" in w.args else 424.
		var axis=Vector2(.8,.6) if "diagonal" in w.args else Vector2.RIGHT
		var flank_offset=axis.orthogonal()*-9.
		var forward_offset=axis*22.
		var speed=5. if "ctrl" in w.args else 2. if "fast" in w.args else .47
		var steps=ceili(600./speed)
		var front=0
		var center=0
		var miss=0
		var side=0
		var cool=0
		var v=w.valley
		if verge:
			flank_offset=Vector2(0.,8.)
			pose(w,[x,31.,z,x+19.,13.,z+16.])
		else:pose(w,[238.,18.,z,238.+21.*axis.x,5.,z+21.*axis.y])
		w.set_hour(720)
		await wait_frames(32)
		for i in steps*2:
			var point=Vector2(x,z)+axis*speed*(steps-absi(i-steps))
			w.fly.x=point.x
			w.fly.z=point.y
			var capture="sample" in w.args and i in [55,67,76,81,98,146,155,164,168]
			if capture and "resident" in w.args:v.refresh(w.fly,true)
			await RenderingServer.frame_post_draw
			var cell=Vector2i((point/50.).floor())*50
			var lead=Vector2i(((point+forward_offset)/50.).floor())*50
			var flank=Vector2i(((point+forward_offset+flank_offset)/50.).floor())*50
			center+=int(v.pending.has(cell) or not v.near.has(cell))
			front+=int(v.pending.has(lead) or not v.near.has(lead))
			side+=int(v.pending.has(flank) or not v.near.has(flank))
			miss+=int(not v.hits.has(cell) or not v.hits.has(lead))
			if capture:
				preload("review_color.gd").capture(w.camera.get_viewport()).save_jpg(path+"/view"+str(i)+"-0720.jpg",.946)
		while (not v.pending.is_empty() or not v.queue.is_empty()) and cool<250:
			await RenderingServer.frame_post_draw
			cool+=1
		print("SKIM ",z," step ",speed," frames ",steps*2," center ",center," forward ",front," flank ",side," collision ",miss," settle ",cool)
		return
	if "petals" in w.args:
		var viewer=w.valley.flora.viewer
		assert(viewer and viewer.blades)
		still_grass(viewer)
		var shots={"fence":[617.,420.,.41],"bar":[240.,-129.,.41],"brook":[257.,-132.,.41],
			"dry":[643.,448.,.52],"bloom":[586.,429.,.42],"bank":[268.,-133.,.38],
			"close":WILDS.patch,"west":WILDS.seedhead}
		var modes=["plain","shade","day","soft","again"]
		for key in shots:
			if "select" in w.args and key not in w.args:continue
			var a=shots[key]
			if a.size()==3:
				jade_grass_view(w,[key,a[0],a[1],a[2]])
			else:
				pose(w,wild_view(w,"patch" if key=="close" else "seedhead"))
			await wait_frames(39)
			w.manual=true
			viewer.set_physics_process(false)
			for m in ([390,480,720,930,1050,1260] if "hours" in w.args else [720]):
				for i in modes.size():
					viewer.petals=i%4
					w.set_hour(m)
					await wait_frames(8)
					if key=="fence" and m==720:
						var petals=viewer._lighting._flower_materials
						print("PETAL ",m," ",modes[i]," ",petals.size()," ",viewer._lighting._petal_sun," ",viewer._lighting._petal_shadow_return," ",viewer._lighting._petal_open_return)
					var img=preload("review_color.gd").capture(w.camera.get_viewport())
					var tag=path+"/"+key+"-"+modes[i]+"-%04d"%m
					if "pixels" in w.args:img.save_png(tag+".png")
					else:img.save_jpg(tag+".jpg",.96)
			w.manual=false
		return
	if "shelter" in w.args:
		if "sky_probe" in w.args:
			var plate=w.valley.mat.get_shader_parameter("thicket").get_image()
			print("SHELTER ",plate.get_size()," ",plate.get_format())
			plate.save_png(path+"/shelter.png")
		var viewer=w.valley.flora.viewer
		if viewer and viewer.blades:
			still_grass(viewer)
		if "floor_only" in w.args:w.valley.show_nature(1)
		if "terrain_only" in w.args:w.valley.show_nature(2)
		for spot in [["hollow",331.,-69.,1.63,.49],["pine",-426.,-514.,1.57,.37],
			["ridge",-210.,-420.,5.93,.82],["gap",617.,422.,3.56,.68],
			["wood",326.,-71.,5.81,.88],["bank",-465.,205.,1.78,.45]]:
			if "select" in w.args and spot[0] not in w.args:continue
			var h=w.valley.ground(spot[1],spot[2])+spot[3]
			pose(w,[spot[1],h,spot[2],spot[1]-.327,h-spot[4],spot[2]-1.])
			await wait_frames(12)
			for m in ([420,720,990] if "sky_probe" in w.args else [390,720,1050,1260] if "hours" in w.args else [720]):
				w.set_hour(m)
				await snap(w,path,spot[0]+"-%04d"%m)
		return
	if "wilds" in w.args and "perf" not in w.args:
		var hours=[390,720,930,1050,1260] if "hours" in w.args else [930]
		for key in WILDS:
			if "select" in w.args and key not in w.args:continue
			pose(w,wild_view(w,key))
			for m in hours:
				w.set_hour(m)
				await snap(w,path,key+"-%04d"%m)
		for mark in [["high",617,422],["blue",586,429],["low",643,448],["rill",604,392]]:
			if "select" in w.args and mark[0] not in w.args:continue
			w.teleport(mark[1],mark[2])
			w.street.orbit=1.37
			await wait_frames(20)
			for m in hours:
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[mark[0],m])
		return
	if "wading" in w.args:
		for run_fast in [false,true]:
			w.teleport(673.,390.)
			w.set_hour(720 if not run_fast else 1050)
			w.street.orbit=.69
			w.street.zoom=.45
			await wait_frames(18)
			var actor=w.street.player
			actor.scripted_input=true
			actor.requested_run=run_fast
			var last=w.wading.events
			var count=0
			for frame in 2050:
				actor.requested_direction=Vector2.RIGHT
				await RenderingServer.frame_post_draw
				if w.wading.events>last:
					last=w.wading.events
					if count<5:
						await snap(w,path,("dash" if run_fast else "walk")+"-%02d"%count)
					count+=1
				if actor.position.x>692.:break
			actor.requested_direction=Vector2.ZERO
			actor.scripted_input=false
			await wait_frames(100)
			print("Water replay ",count," stop ",actor.position," left ",w.wading.active)
		return
	if "waterline" in w.args:
		var cameras={"lip":[653.48,-2.79,-17.,653.06,-3.32,-20.],
			"sheet":[656.08,-2.32,-15.4,654.8,-3.58,-17.4],
			"drop":[653.2,.65,-16.,653.3,-3.5,-18.],
			"cut":[617,7.68,422,673,9.,463],"plain":[671,43,489,595,5.,427],
			"seed":[586,8.45,429,589,7.,430],"loop":[403,11,291,404,-1.,319],
			"shelf":[-574.1,.35,-289.4,-577.,-2.,-290.],
			"bar":[229,3.4,-129,245,-1.3,-136],"pond":[436,18,337,401,0.,312],
			"ford":[256,32,-90,210,-2,-138]}
		for mark in ["pier","lily","oxbow","timbers","cove","deck","reed","spill","open"]:cameras[mark]=STILL[mark]
		if "ford_walk" in w.args:
			for m in ([390,720,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(m)
				for x in [674,682,689]:
					w.teleport(x,390.)
					w.street.orbit=.66
					w.street.zoom=.49
					await wait_frames(22)
					await snap(w,path,"ford%d-%04d"%[x,m])
			w.set_camera(2)
		if "bare" in w.args:w.valley.show_nature(2)
		for key in cameras:
			if "select" in w.args and key not in w.args:continue
			pose(w,cameras[key])
			for h in ([390,720,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[key,h])
		return
	if "washday" in w.args:
		w.set_hour(930)
		for rail in w.wash.lines:
			var xform=rail.home.global_transform*rail.frame
			var eye=xform*Vector3(3.35,1.58,-3.18)
			var aim=xform*Vector3(0,1.46,0)
			pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
			await wait_frames(15)
			w.manual=true
			for i in 3:
				w.wash.quality=2 if i==0 else 0
				w.wash.clock=[0.,1.17,3.15][i]-rail.phase/1.38
				w.wash.update(0.,w.camera.position,-w.camera.global_basis.z,false)
				await snap(w,path,rail.home.address+"-"+str(i))
			w.manual=false
		return
	if "woodlot" in w.args:
		if "bare" in w.args:w.valley.show_nature(2)
		# The playable side of each county approach, facing the distant tree line.
		for mark in WOODLOT:
			if "select" in w.args and mark[0] not in w.args:continue
			pose(w,woodlot_view(w,mark))
			for h in ([390,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				capture_surface(w)
				await snap(w,path,mark[0]+"-%04d"%h)
		return
	if "beyond" in w.args:
		# Compare the visible seam on four sides, along road and creek,
		# on a low approach and looking back at the corner from a high flight.
		var views={
			"north":[-451,518,-428,-425,45.,-500],"corner":[-710,240,-554,-874,39.,-728],
			"cliff":[-688,86,-574,-794,41.,-743],"pass":[-55.,7.,-647.,-46.,0.,-749.],
			"mill":[978.,34.,25.,1092.,0.,25.],"creek":[-760.,104.,-232.,-884.,0.,-267.],
			"south":[718.,269.,594.,685.,0.,736.],"east":[830.,162.,-543.,1068.,20.,-704.],
			"road":[-834.,1.68,25.,-900.,1.3,25.],"low":[-868.,46.,-628.,-896.,42.,-643.]}
		for key in views:
			pose(w,views[key])
			for h in ([390,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "postage" in w.args:
		var rooftops={
			"west":[-402.,94.,210.,-15.,3.,22.],"viaduct":[-160.,132.,-213.,0.,5.,0.],
			"church":[10.,187.,435.,-23.,3.,48.],"school":[35.,110.,-214.,15.,6.,101.],
			"mill":[212.,42.,227.,-90.,5.,39.],"rim":[-424.,137.,-518.,0.,0.,0.],
			"farm":[355.,69.,-186.,-92.,5.,88.],"ridge":[-72.,475.,63.,-75.,0.,53.]}
		for key in rooftops:
			pose(w,rooftops[key])
			for h in [510,1050,1260]:
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "tree_load" in w.args:
		# Take successive submission counts at the same camera. Never
		# disable collision or change the survey to isolate a render layer.
		var port=w.get_viewport()
		var flora=w.valley.flora
		for tag in ["pine","rise","hardwood","pasture"]:
			pose(w,treeline(w,tag))
			w.set_hour(720)
			await wait_frames(60)
			var private_stands=[]
			if flora.viewer:
				for b in flora.viewer.batches_by_tree:
					if b.material_override:private_stands.append(b)
			for level in ["all","grass_out","local_out","stands_out","all_out","terrain_out","lots_out","core_out"]:
				if level=="grass_out":w.valley.show_nature(1)
				if level=="local_out":
					for b in private_stands:b.hide()
				if level=="stands_out":
					for tile in flora.active.values():tile.hide()
				if level=="all_out":w.valley.show_nature(2)
				if level=="terrain_out":w.valley.hide()
				if level=="lots_out":
					for row in w.street.plan.yards:row[2].hide()
				if level=="core_out":w.street.plan.hide()
				await wait_frames(10)
				var values=[]
				for group in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
					for attr in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
						values.append(port.get_render_info(group,attr))
				print("TREES ",tag," ",level," ",values)
			w.street.plan.show()
			for row in w.street.plan.yards:row[2].show()
			w.valley.show()
			for tile in flora.active.values():tile.show()
			for b in private_stands:b.show()
			w.valley.show_nature(0)
		return
	if "pine_rise" in w.args:
		var cameras={"east":[-451,75,-428,-425,45.,-500],"cross":[-410,75,-511,-476,51.,-440],
			"notch":[-470,66,-452,-441,48,-503],"green":[-452,84,-484,-373,32,-525],
			"light":[-434,48.,-506,-445,47.,-553]}
		for level in [156,236,272,344,518]:
			cameras[str(level)]=[-451,level,-428,-425,45.,-500]
		for key in cameras:
			pose(w,cameras[key])
			w.set_hour(930)
			await snap(w,path,key+"-0930")
		return
	if "fog_bench" in w.args:
		if w.valley.flora.viewer and w.valley.flora.viewer.blades:still_grass(w.valley.flora.viewer)
		for tag in ["pier","lily","reach","cove","timbers","ford","spill","bridge","forest","farm","shops","maple","block","supper","stoop","lanterns"]:
			if "select" in w.args and tag not in w.args:continue
			var mark=STILL[tag] if tag in STILL else BLUE_HOUR[tag] if tag in BLUE_HOUR else SPOTS[tag]
			pose(w,mark)
			for h in ([390,720,1180,1260,0] if "hours" in w.args else [1180,1260]):
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[tag,h])
		return
	if "eaves" in w.args:
		var cuts={
			"tip":[-28.3,62.,.73,.66],
			"north":[-22.,62.,.04,.66],
			"gable":[-13.,62.,-.15,.72],
			"flat":[-19.,62.71,.41,.61],
			"shallow":[-19.,62.,.22,.31],
			"step":[-19.,76.8,3.14,.72],
			"chapel":[14.,54.94,3.11,.57],
			"alder":[-24.,17.3,3.,.74],
			"parlor":[-16.83,67.65,.35,.86],
			"behind":[-16.83,66.45,3.14,.71],
			"gate":[-19.,74.31,.11,.68],
			"tower":[-28.1,64.,.9,1.04]}
		if "outbreak" in w.args:w.cycle_state()
		w.set_camera(0)
		if w.valley.flora.viewer and w.valley.flora.viewer.blades:still_grass(w.valley.flora.viewer)
		for tag in cuts:
			if "select" in w.args and tag not in w.args:continue
			var data=cuts[tag]
			w.teleport(data[0],data[1])
			w.street.pitch=data[3]
			w.street.orbit=data[2]
			w.street.zoom=.68
			await wait_frames(37)
			for h in [930,1180]:
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[tag,h])
		return
	if "green_walk" in w.args:
		if "outbreak" in w.args:w.cycle_state()
		if w.valley.flora.viewer and w.valley.flora.viewer.blades:still_grass(w.valley.flora.viewer)
		var cuts=GREEN_WALK
		for tag in cuts:
			if "select" in w.args and tag not in w.args:continue
			var pose_data=cuts[tag]
			if pose_data.size()==3:
				w.set_camera(0)
				w.teleport(pose_data[0],pose_data[1])
				w.street.pitch=.66
				w.street.orbit=pose_data[2]
				w.street.zoom=.68
			else:pose(w,pose_data)
			await wait_frames(14)
			for h in ([390,720,1050,1180,1260] if "hours" in w.args else [930,1180]):
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[tag,h])
		return
	if "pole_range" in w.args:
		# Dolly zoom around the Mill Green crosswalk, keeping the same patch
		# of tarmac framed through the dynamic to baked handover.
		var park="path_range" in w.args
		var center=Vector3(-33.09,-.031,63.83) if park else Vector3(-4.,.02,80.7)
		if "outbreak" in w.args:w.cycle_state()
		for distance_m in ([29,34,36,39,41,43,46,48,52] if park else [45,52,55,58,61,64,67,72,81]):
			var direction=Vector3(.29,.71,.55).normalized()
			var mast=2.584 if park else 6.48
			var h=direction.y*mast
			var d=h+sqrt(distance_m*distance_m+h*h-mast*mast)
			var eye=center+direction*d
			pose(w,[eye.x,eye.y,eye.z,center.x,center.y,center.z])
			w.fly_fov=rad_to_deg(2.*atan((6. if park else 12.)/d))
			for minute in [1180,1260]:
				w.set_hour(minute)
				await snap(w,path,"pole%d-%04d"%[distance_m,minute])
		return
	if "blue_hour" in w.args:
		if "outbreak" in w.args:w.cycle_state()
		if w.valley.flora.viewer and w.valley.flora.viewer.blades:still_grass(w.valley.flora.viewer)
		var hours=[1110,1140,1170,1200,1230,1260] if "hours" in w.args else [1180]
		if "control" in w.args:hours=[0,390,720,1050,1140,1180,1260]
		if "twilight" in w.args:hours=[1050,1080,1110,1125,1140,1150,1160,1170,1180,1190,1200,1230,1260]
		if "onfoot" in w.args:
			for key in ["mail","cross","walk","turf","post","apron"]:
				if "select" in w.args and key not in w.args:continue
				w.set_camera(0)
				w.teleport(CURBS[key][0],CURBS[key][2])
				w.street.orbit=.54
				w.street.pitch=.7
				w.street.zoom=.48
				for h in hours:
					w.set_hour(h)
					await snap(w,path,"%s-%04d"%[key,h])
					if w.look and w.look.active:
						var look=w.look
						print("PROOF ",h," phase ",look.phase.active," ",look.phase.last_error," mist ",look.mist.effect.snapshot().ready," shader ",look._exposure_effect.failure()," ",look._exposure_effect.snapshot().get("reference_failure","")," Y ",w.street.cam_y)
			return
		for key in BLUE_HOUR:
			if "select" in w.args and key not in w.args:continue
			pose(w,BLUE_HOUR[key])
			if "long_lens" in w.args:w.fly_fov=28.
			for h in hours:
				w.set_hour(h)
				if key=="lanterns":
					var env=w.camera.environment
					print("BLUE ",h," air ",env.ambient_light_energy,env.ambient_light_color," sun ",w.lighting.sun.light_energy,w.lighting.sun.light_color," fog ",env.fog_light_color,env.fog_light_energy," expo ",env.tonemap_exposure," center ",env.sky.sky_material.get_shader_parameter("center"))
				await snap(w,path,"%s-%04d"%[key,h])
		return
	if "curb_walk" in w.args:
		var views=CURBS
		if "outbreak" in w.args:w.cycle_state()
		if "bare" in w.args:w.valley.show_nature(2)
		for key in views:
			if "select" in w.args and key not in w.args:continue
			var shot=views[key]
			if "onfoot" in w.args:
				w.set_camera(0)
				w.teleport(shot[0],shot[2])
				w.street.orbit=.54
				w.street.pitch=.71
				w.street.zoom=.48
			else:pose(w,shot)
			for h in ([390,720,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[key,h])
		return
	if "verge_study" in w.args:
		if "bare" in w.args:w.valley.show_nature(2)
		var stops={"stoop":[-164.7,1.65,173.,-184.,1.89,157.],
				"left":[-200,1.7,147,-186,2.,172],"turn":[-154,2.12,147,-172,3.,158],
				"lane":[-173,11,130,-200,1.,176],"elm":[-174,28,109,-191,1.,165],
				"porch":[-193,4.2,150,-178,1.5,181],"laurel":[-231,2.3,88,-224,.8,112],
				"lawn":[-274,6.,86,-265,.2,101],"county":[-92,19,133,-68,.5,179]}
		for key in stops:
			pose(w,stops[key])
			for h in ([390,720,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[key,h])
		return
	if "air_levels" in w.args:
		for row in [["shallow",-665,228,544,-69,3.,12],["hill",-243,44.18,-464,-89,3.,36],
				["rise",-130,89,348,-55,8,22],["straight",-31,575,46,-29,0,42],
				["roof",-46,54,201,-19,6,-20],["range",616,357,525,293,0,-51],
				["bank",-176,430,387,-18,6,-462],["climb",67,576,335,-17,4,-363]]:
			pose(w,row.slice(1))
			for h in ([390,720,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[row[0],h])
		return
	if "county_walk" in w.args:
		# A pair per district: approach at walking height and a landscape
		# view. Absolute eye heights keep every A/B shot reproducible.
		var places={
			"downtown":[[-13,1.68,28.8,-53,3.4,34.],[-12,39,64,-30,1.,12]],
			"old":[[-161,1.7,146,-189,2.,153],[-174,28,109,-191,1.,165]],
			"family":[[-254,1.67,84,-281,2.,76],[-235,27,132,-278,1.,74]],
			"church":[[23,1.67,28,12,5.,48],[52,34,81,13,5,41]],
			"mill":[[231,1.65,26,165,3.,21],[344,32,48,201,2.,13]],
			"holloway":[[155,1.68,16,177,3.,-6],[235,27,36,164,1.,-4]],
			"south":[[-345,3.7,458,-293,6.,480],[-341,52,401,-366,2.,516]],
			"pine":[[-430,47.7,-486,-440,49.,-507],[-451,75,-428,-425,45.,-500]],
			"bishop":[[-211,32.18,-419,-213,29.,-392],[-177,72,-389,-216,32.,-463]],
			"creek":[[223,3.18,-126,230,-2.,-141],[256,32,-90,210,-2,-138]],
			"west":[[-461,2.6,310,-480,-.65,329],[-451,39,379,-483,1,319]],
			"east":[[617,7.68,422,673,9.,463],[671,43,489,595,5.,427]],
			"yard":[[-675,1.68,24,-666,4.,-8],[-634,39,37,-667,0.,-8]],
			"oxbow":[[409,4.5,297,403,-1.,316],[464,39,364,403,1.,299]],
			"overview":[[-243,43.2,-455,-166,9.,-107],[-233,163,301,-69,3.,12]]}
		for key in places:
			if "select" in w.args and key not in w.args:continue
			for lens in [0,1]:
				pose(w,places[key][lens])
				for h in ([390,720,1050,1260] if "hours" in w.args else [930]):
					w.set_hour(h)
					await snap(w,path,"%s-%d-%04d"%[key,lens,h])
		return
	if "layer_review" in w.args:
		for mark in [["ridge",-211,-420],["meadow",617,422],["grove",152,-283],["brook",257,-132]]:
			w.teleport(mark[1],mark[2])
			w.street.orbit=PI*.5
			w.street.zoom=.73
			w.set_hour(930)
			await wait_frames(24)
			for layer in [0,1,2]:
				w.valley.show_nature(layer)
				await snap(w,path,"%s-%d"%[mark[0],layer])
		if "ui" in w.args:
			w.get_node("Interface").show()
			for lens in [0,2]:
				w.set_camera(lens)
				w.valley.show_nature(2)
				w.tick=1.
				await wait_frames(20)
				await snap(w,path,"hud-%d"%lens)
		return
	if "backlight" in w.args:
		for tag in ["pine","edge","shadows","larch","oak","maples","dairy","sycamore"]:
			var view=treeline(w,tag)
			if tag in ["pine","edge","larch","oak","maples"]:
				var y=w.valley.ground(view[0],view[2])
				view[1]=y+1.68
				view[4]=y+8.
			pose(w,view)
			for m in [420,720,990,1260]:
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[tag,m])
		return
	if "oak_portraits" in w.args or "hardwoods" in w.args:
		var forest="hardwoods" in w.args
		var placed={}
		# Prefer a moderate height on the edge of an open lot. Use the same
		# stems with the custom and editor-only profiles.
		for key in w.valley.flora.catalog:
			var idx=3+posmod(hash(key),4) if forest else posmod(hash(key),4)
			var species=idx if forest else 2
			if placed.has(idx):continue
			var group=w.valley.flora.catalog[key]
			if not group.has(species):continue
			for tree in group[species]:
				var root=tree.origin
				var s=tree.basis.y.length()
				if s<(.64 if forest else .83) or s>1.15 or root.y>(24. if forest else 9.):continue
				var clear=true
				for d in [3.,6.,9.,12.,15.]:
					var test=root+Vector3(.6,0.,.8)*d
					if w.valley.kind(test.x,test.z) not in [0,2,3,5] or absf(w.valley.ground(test.x,test.z)-root.y)>1.5:
						clear=false
						break
				if not clear:continue
				placed[idx]=root
				print("TREE SITE ",idx," ",root," scale ",s)
				for camera in [["face",Vector3(9.,4.97,12.),5.],["foot",Vector3(2.4,1.75,3.2),1.36],["crown",Vector3(4.2,7.,5.6),7.8]]:
					if "snag" in w.args and idx!=6:continue
					if "broad" in w.args and idx==6:continue
					var eye=root+camera[1]*s
					if "reverse" in w.args:eye=root+camera[1].rotated(Vector3.UP,PI*.5)*s
					pose(w,[eye.x,eye.y,eye.z,root.x,root.y+s*camera[2],root.z])
					for hour in ([390,930,1050,1260] if "hours" in w.args else [930]):
						w.set_hour(hour)
						await snap(w,path,"%s%d-%04d"%[camera[0],idx,hour])
				break
			if placed.size()==4:break
		if placed.size()<4:push_error("Incomplete portraits "+str(placed.keys()))
		return
	if "blue_distance" in w.args:
		# From a ridge in the playable forest to the lower valley, then back
		# through the canopy and through built landmarks in the town.
		var views={"shadows":treeline(w,"shadows"),"edge":treeline(w,"edge"),
			"north":[-434,48.,-506,-445,47.,-553],"crest":[-434,58.,-506,-445,52.,-553],
			"meadow":SPOTS.meadow,"knob":[278,20.,-87,233,11.,-56],
			"main":SPOTS.driver,"ridge":SKYLINE.ridge,"town":SPOTS.town,
			"ford":SPOTS.creek,"east":[938,18.,-415,1030,11.,-402],
			"hill":SPOTS.hill,"silo":SPOTS.farm}
		for tag in views:
			var v=views[tag].duplicate()
			if tag=="knob" or tag=="east":
				v[1]=w.valley.ground(v[0],v[2])+2.
				v[4]=v[1]-(7. if tag=="knob" else 2.)
			pose(w,v)
			for h in ([390,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,tag+"-%04d"%h)
		return
	if "root_study" in w.args:
		var seen=0
		for key in [Vector2i(-450,-550),Vector2i(-250,-450),Vector2i(-500,200)]:
			var roots=w.valley.flora.stands[key]
			for step in [1,3,5]:
				var stem=roots[step%roots.size()]
				var aim=stem.origin+Vector3.UP*.2
				var at=aim+(Vector3(-1.9,1.7,-1.2) if seen==7 else Vector3(1.9,1.7,1.2))
				at.y=maxf(at.y,w.valley.ground(at.x,at.z)+.56)
				pose(w,[at.x,at.y,at.z,aim.x,aim.y,aim.z])
				w.set_hour(930)
				await wait_frames(16)
				await snap(w,path,"foot%d-0930"%seen)
				seen+=1
		return
	if "cover_height" in w.args:
		await cover_height(w,path)
		return
	if "fan_motion" in w.args:
		await fan_motion(w,path)
		return
	if "canopy_seam" in w.args:
		# Keep the camera stationary. Move the streaming reference across
		# each radius, isolating the LOD change from parallax.
		var field=w.valley.flora.viewer
		if not field or not field.pine_ok:return
		var cx=-425
		var cz=-525
		var y=w.valley.ground(cx,cz)
		pose(w,[cx,y+26,cz+66,cx,y+4,cz])
		w.set_hour(930)
		await wait_frames(24)
		w.manual=true
		field.set_process(false)
		var eye=Vector2(cx,cz)
		field.trees(eye+Vector2(0.,85.),true)
		await snap(w,path,"far-0000")
		field.trees(eye+Vector2(0.,65.),false)
		for frame in 5:
			if frame>0 and field.has_method("advance_stands"):field.advance_stands(.08)
			await snap(w,path,"approach-%04d"%frame)
		field.trees(eye+Vector2(0.,82.),false)
		for frame in 5:
			if frame>0 and field.has_method("advance_stands"):field.advance_stands(.08)
			await snap(w,path,"return-%04d"%frame)
		field.set_process(true)
		return
	if "pomology" in w.args:
		if "root_base" in w.args:w.valley.show_nature(2)
		var views={"lane":[120.,1.55,-36.,127.,2.5,-41.],"ladder":[118.,1.57,-28.,132.,2.,-41.],
			"apple":[142.76,1.15,-36.48,141.,1.48,-38.],"pear":[139.47,.85,-30.7,141.,1.37,-32.],
			"hedge":[147.97,1.41,-36.37,147.,2.28,-38.],"fence":MILL_WALK.fence,
			"earth":[140.05,.77,-36.67,141.,.12,-38.],"collar":[141.02,6.,-37.,141.,.01,-38.],
			"base":[145.45,.74,-31.2,147.,.27,-32.],
			"sward":[119.,9.,-26.,134.,1.,-37.],"bower":[144.,1.54,-44.,141.,1.38,-44.]}
		var viewer=w.valley.flora.viewer
		if viewer and viewer.blades:still_grass(viewer,true)
		for tag in views:
			if "select" in w.args and tag not in w.args:continue
			pose(w,views[tag])
			await wait_frames(15)
			for h in ([390,720,1050,1260] if "hours" in w.args else [720]):
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[tag,h])
		return
	if "edgechart" in w.args:
		# Thin rails, signs and telephone wires alongside the foliage test.
		var locations={"sign":MERCURY.alder,"lamp":MERCURY.station,"west":MILL_WALK.west,
			"shop":MERCURY.corner,"alt":SKYLINE.ridge,"treetops":treeline(w,"shadows"),
			"fence":MILL_WALK.fence,"desk":DINER_SHOTS.bar}
		var viewer=w.valley.flora.viewer
		if viewer and viewer.blades:still_grass(viewer,true)
		for tag in locations:
			if "select" in w.args and tag not in w.args:continue
			pose(w,locations[tag])
			await wait_frames(18)
			for m in [720,1260]:
				w.set_hour(m)
				await wait_frames(7)
				var picture=preload("review_color.gd").capture(w.get_viewport())
				var name=path+"/%s-%04d"%[tag,m]
				picture.save_jpg(name+".jpg",.954)
				# Lossless in the centre so faint edges can be measured.
				picture.get_region(Rect2i(398,192,484,336)).save_png(name+".png")
		return
	if "lightchart" in w.args:
		for mark in [["pine",-426,-514],["ford",257,-132],["green",-36,62],["gas",48,15],["lamp",-20,24],["red",176,-6]]:
			w.teleport(mark[1],mark[2])
			w.street.orbit=.54
			w.street.pitch=.73
			w.street.zoom=.54
			await wait_frames(22)
			for m in [390,720,1050,1260]:
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[mark[0],m])
		for key in ["street","pine"]:
			at_lamp(w,key)
			w.set_camera(1)
			await wait_frames(22)
			for m in [390,720,1050,1260]:
				w.set_hour(m)
				await snap(w,path,"%s-eye-%04d"%[key,m])
		return
	if "swatches" in w.args:
		await swatches(w,path)
		return
	if "grain" in w.args and "perf" not in w.args:
		for key in GRAIN:
			pose(w,treeline(w,key))
			await wait_frames(16)
			for m in ([390,720,930,1050] if "hours" in w.args else [720]):
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[key,m])
		return
	if "harvest" in w.args:
		var fields={
			"willow":[-575,452,-439,486,33.],"windrow":[-538,465,-506,464,1.68],
			"price":[168,370,197,457,29.],"apron":[175,389,193,416,1.64],
			"tate":[836,74,892,201,46.],"tacks":[845,105,856,126,2.82],
			"roll":[177.84,462.07,180.5,463.5,1.56],"bundle":[855,117,854,112,1.62],
			"straw":[247,443,244,450,1.48],"late":[184,449,218,464,6.21],
			"close":[176,439,178,451,1.68],"rows":[245,502,265,420,3.4]}
		for key in fields:
			var v=fields[key]
			var h=w.valley.ground(v[0],v[1])
			pose(w,[v[0],h+v[4],v[1],v[2],h+.65,v[3]])
			await wait_frames(14)
			for m in ([390,720,930,1050] if "hours" in w.args else [930]):
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[key,m])
		return
	if "mill_walk" in w.args:
		var marks=MILL_WALK
		if "outage" in w.args:w.cycle_state()
		for key in marks:
			if "select" in w.args and key not in w.args:continue
			pose(w,marks[key])
			for t in ([390,720,1050,1260] if "hours" in w.args else [720]):
				w.set_hour(t)
				await wait_frames(15)
				await snap(w,path,"%s-%04d"%[key,t])
		return
	if "tree_eyes" in w.args:
		w.teleport(-426,-514)
		w.set_camera(1)
		var turn=0
		for azimuth in [.54,.28,.06,-.19,-.47,-.87,1.]:
			w.street.orbit=azimuth
			await wait_frames(15)
			for m in [720,0]:
				w.set_hour(m)
				await wait_frames(7)
				await snap(w,path,"eye%d-%04d"%[turn,m])
			turn+=1
		return
	if "moonwalk" in w.args:
		var hours=[1170,1210,1260,0,330] if "hours" in w.args else [1260,0]
		var guides={"hollow":[331,-69],"forest":[-426,-514],"path":[-211,-420],
			"meadow":[617,422],"stream":[682,390],"green":[-36,62],"lamp":[-20,24],"gas":[48,15]}
		if "outage" in w.args:w.cycle_state()
		for key in guides:
			if "select" in w.args and key not in w.args:continue
			var at=guides[key]
			w.teleport(at[0],at[1])
			w.street.orbit=PI*.5 if key=="hollow" else .54
			w.street.pitch=.73
			w.street.zoom=.58
			await wait_frames(24)
			for m in hours:
				w.set_hour(m)
				await wait_frames(6)
				var env=w.camera.environment
				if key=="forest":
					print("Moon ",m," ambient ",env.ambient_light_energy," ",env.ambient_light_color," e ",env.tonemap_exposure," key ",w.lighting.sun.light_energy," lamp ",w.street.trail_light.light_energy)
				await snap(w,path,"%s-%04d"%[key,m])
			if "glance" in w.args:
				w.set_camera(1)
				w.set_hour(0)
				await wait_frames(12)
				await snap(w,path,key+"-eye")
		return
	if "lampstudy" in w.args:
		for phase in 2:
			if phase:w.cycle_state()
			for key in LANTERN:
				at_lamp(w,key)
				await wait_frames(24)
				for m in ([390,480,720,930,1050,1140,1170,1210,1260,0] if "hours" in w.args else [1260]):
					w.set_hour(m)
					await snap(w,path,"%s-%d-%04d"%[key,phase,m])
				if key in ["street","post","pine"]:
					w.set_hour(1260)
					w.set_camera(1)
					await snap(w,path,"%s-eye-%d"%[key,phase])
		return
	if "threshold" in w.args:
		for spot in [["Mill-0",.85],["Six-P",.21],["Park-L",.83],["Oak-4",1.63]]:
			if "threshold_pair" in w.args and spot[0] not in ["Mill-0","Oak-4"]:continue
			var b=w.street.plan.yards.filter(func(row):return row[0]==spot[0]).front()[2]
			for offset in [4.,.06,-1.36,spot[1]-b.depth]:
				var pos=b.to_global(Vector3(b.entrance,0,b.depth+offset))
				w.teleport(pos.x,pos.z)
				w.street.orbit=b.rotation.y+.32
				w.street.zoom=.357
				await wait_frames(24)
				for m in [720,1050,1320,0]:
					if m==0:w.cycle_state()
					w.set_hour(1320 if m==0 else m)
					var id="%s_%d_%04d"%[spot[0],roundi(offset*100),m]
					await snap(w,path,id)
					print("ACTOR ",id," ",w.street.plan.market.ambient.previous," ",b.to_local(w.street.player.position))
				w.cycle_state()
		return
	if "overflight" in w.args:
		await flyby(w,path)
		return
	if "shade_pair" in w.args or "field_pair" in w.args:
		await compare_contacts(w,path)
		return
	if "walk" in w.args or "perf" in w.args:
		await measure(w,path)
		return
	if "postcard" in w.args:
		pose(w,SPOTS.pond)
		for h in [390,480,720,930,1050,1260,0]:
			w.set_hour(h)
			await snap(w,path,"pond-%04d"%h)
		w.teleport(156,14)
		await wait_frames(26)
		var start=w.street.player.position
		Input.action_press("move_backward")
		await wait_frames(72)
		Input.action_release("move_backward")
		print("WASD ",start.distance_to(w.street.player.position))
		for k in [1,2,3,4,0]:
			w.lens_menu.select(k)
			w.lens_menu.item_selected.emit(k)
			await wait_frames(4)
			print("LENS ",k," ",w.camera.position)
		w.dropdown.item_selected.emit(12)
		await wait_frames(45)
		print("FINCH ",w.street.player.position)
		return
	if "audit" in w.args:
		await audit(w,path)
		return
	if "curbs" in w.args:
		# Site address in the middle of the sidewalk, looking along its tangent.
		var marks={
			"monroe":[64.8,1.47,-50.19,66.2,.96,-55.14],
			"rural":[-254.94,1.58,145.33,-254.91,1.038,148.656],
			"schoolgate":[-49.,19.,-54.,-49.,0.,-53.95],
			"alley":[-62.,39.,4.,-62.,.11,3.98],
			"apron":[-67.,1.58,-8.,-67.,1.28,3.7],
			"face":[-44.,1.52,14.,-54.,1.37,3.],
			"gap":[-50.,1.38,-6.,-53.,.46,6.],
			"depot":[-46.,1.4,4.,-44.,-.11,0.],
			"commerce":[-46.,27.,2.,-46.,0.,1.956],
			"countywalk":[-50.63,1.56,-23.,-50.63,.544,-43.],
			"park":[-19.,1.46,88.08,-28.,.791,88.08],"elm":[-237.,1.58,147.08,-262.,.432,147.08],
			"parkend":[-40.,7.,84.53,-40.,0.,90.],"parkwest":[-86.,1.45,88.08,-112.,.61,88.08],
			"maple":[10.,22.,-50.,10.,0.,-51.],"oak":[-23.,1.38,-53.26,-11.,.664,-53.26],
			"oakend":[65.,14.,-47.,65.,0.,-49.],"end":[-302.,1.34,147.08,-330.,.314,147.08],
			"link":[-79.,13.55,143.,-79.,.133,142.89],"fair":[-94.,14.,80.,-94.,0.,90.],
			"six":[-50.74,1.42,-70.,-50.74,.713,-56.],"western":[-228.,12.,28.,-228.,.661,18.],
			"main":[-47.,13.,-33.,-48.,0.,-33.],"mail":[-45.,2.3,85.76,-38.,.403,88.711],
			"food":[-34.,1.51,-44.83,-19.,.546,-44.83],"school":[59.,1.34,88.08,86.,.628,88.08],
			"field":[-294.,1.38,88.08,-277.,.396,88.08],"branch":[-52.,17.,-50.,-52.,0.,-49.],
			"last":[118.,16.,143.,118.,.014,142.84],"hall":[22.,1.39,-53.26,36.,.323,-53.26]}
		for key in marks:
			pose(w,marks[key])
			for h in ([480,930,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "deputy" in w.args or "pullets" in w.args:
		if "outbreak" in w.args:w.cycle_state()
		var site={
			"plot":[-111,58,3.,-111,0.,0.],
			"division":[-139,19,45,-107,0,-4],
			"clinic":[-124,1.7,22,-108,2.,1.],
			"corner":[-86.,2.,18.,-106.,2.,-3.],
			"departure":[-104.,1.45,27.,-107.,2.6,1.],
			"behind":[-103.,25.,-45.,-101.,1.,3.],
			"north":[-87.,72.,-57.,-82.,0.,-61.]}
		var address="Mill-L"
		if "pullets" in w.args:
			address="Farm-C"
			site={"plot":[149.,37.,-16.3,149.,0.,-17.],
				"yard":[164.,10.,2.,151.,1.,-15.],
				"house":[145.,1.62,-4.,152.,1.4,-16.],
				"barn":[166.,1.72,-14.,152.,1.33,-17.],
				"south":[155.76,1.56,-6.,151.8,1.43,-19.],
				"north":[149.,3.,-28.,152.,1.54,-17.],
				"rows":[136.,1.73,-20.,151.,1.45,-18.]}
		for row in w.street.plan.yards:
			if row[0]!=address:continue
			var shop=row[2]
			for v in shop.shots:
				var eye=shop.to_global(Vector3(v[1],v[2],v[3]))
				var aim=shop.to_global(Vector3(v[4],v[5],v[6]))
				site["room"+str(shop.shots.find(v))]=[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
		for key in site:
			pose(w,site[key])
			await wait_frames(15)
			for m in ([390,720,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[key,m])
		return
	if "timber" in w.args:
		await timber(w,path)
		return
	if "deadfall" in w.args:
		for spot in [["pine",-218.5,40.5,-457.5],["ravine",-220.5,37.5,-446.5],
				["fir",-201.5,34.,-436.5],["fern",-204.5,28.5,-407.5],["rise",-229.5,26.,-403.5],
				["stump",-210.5,34.5,-437.5],["saw",-216.5,42.,-463.5],["cap",-203.5,32.5,-428.5]]:
			var stump=spot[0] in ["stump","saw","cap"]
			for i in 2:
				var c=Vector3(spot[1],spot[2]+.246,spot[3])
				var e=c+([Vector3(.98,.68,1.39),Vector3(-.94,1.52,-.53)] if stump else [Vector3(1.98,.94,1.87),Vector3(-1.81,2.68,-1.432)])[i]
				pose(w,[e.x,e.y,e.z,c.x,c.y,c.z])
				await wait_frames(14)
				for m in ([480,930,1050] if "hours" in w.args else [930]):
					w.set_hour(m)
					await snap(w,path,"%s-%d-%04d"%[spot[0],i,m])
		return
	if "sediment" in w.args or "sides" in w.args:
		var angles={
			"rise":[617,415,617,427,1.6,.23], "north":[621,420,618,425,1.24,-.11],
			"scrub":[463,263,463,256,1.44,-.28], "hay":[175,395,172,416,1.59,.2],
			"west":[614,405,618,424,3.42,-.09], "bank":[248,-122,249,-138,2.48,-.26],
			"pine":[-253,-443,-207,-430,6.,-.2], "path":[-211,-420,-242,-415,1.73,-.19],
			"maple":[-502,232,-512,177,12.,-.26],"terrace":[246,460,249,441,1.12,-.13],
			"briar":[-580,35,-566,42,2.32,-.33],"dairy":[311,-92,301,-56,4.4,-.21]}
		if "sediment" in w.args:
			angles={
				"bar":[250.53,-137.37,250.2,-141.48,1.62,-.962],
				"pebbles":[-52.8,-182.25,-56.21,-184.6,.82,-.42],
				"shingle":[675.45,385.,677.,385.32,1.314,-.731],
				"shallows":[674.22,385.17,680.51,384.,2.58,-.594],
				"river":[246.15,-125.34,246.,-145.68,4.7,-.44],
				"track":[-544.1,18.94,-536.,19.13,1.54,-.684],
				"verge":[252.2,19.33,256.,18.46,1.29,-1.24],
				"open":[232.,16.01,256.,24.,5.42,-.221],
				"needle":[-211.47,-424.81,-215.37,-427.4,1.421,-.826],
				"twig":[-213.4,-427.,-216.3,-426.31,.945,-.889],
				"wood":[-209.,-422.,-208.,-431.,2.52,-.517],
				"trail":[-211.53,-421.9,-214.28,-426.48,1.384,-.455],
				"glade":[-417.,-514.,-407.,-515.,1.61,-.491],
				"mill":[-682.37,-6.096,-679.,-5.6,1.57,-.61]}
		for key in angles:
			var a=angles[key]
			var eye=w.valley.ground(a[0],a[1])+a[4]
			pose(w,[a[0],eye,a[1],a[2],eye+a[5]*Vector2(a[0]-a[2],a[1]-a[3]).length(),a[3]])
			await wait_frames(12)
			for m in ([390,720,930,1050] if "hours" in w.args else [930]):
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[key,m])
		return
	if "light_pair" in w.args:
		var v=w.valley.flora.viewer
		if v and v.blades:still_grass(v)
		var air=w.look.mist
		var original=air.path_light_provider
		for mark in [["red",130,32,.64],["pine",-129,30,.66],["porch",-81,93,0.],["lane",-222,151,1.24]]:
			w.teleport(mark[1],mark[2])
			w.street.zoom=1.65 if "pole_frame" in w.args else 1.
			w.street.pitch=asin(.6)
			w.street.orbit=mark[3]
			await wait_frames(40)
			var speed=Engine.time_scale
			Engine.time_scale=0.
			for m in [720,1140,1180,1260]:
				w.set_hour(m)
				await wait_frames(8)
				if "vapor" in w.args:
					await snap(w,path,"%s-%04d"%[mark[0],m])
					continue
				print("ROAD ",mark[0]," ",m," ",original.call())
				for label in ["absent","loaded","again"]:
					air.path_light_provider=original if label=="loaded" else Callable()
					await snap(w,path,"%s-%s-%04d"%[label,mark[0],m])
			Engine.time_scale=speed
			air.path_light_provider=original
		return
	if "tuft_probe" in w.args:
		fog_camera(w,"lawn")
		w.set_hour(930)
		await wait_frames(40)
		var v=w.valley.flora.viewer
		for i in 10:
			var plant=v._meshes[i].surface_get_material(0)
			if not plant.get_shader_parameter("tinted_grass"):continue
			var data=preload("forest_clock.gd").blade_profile(plant)
			print("STALK ",i," ",data)
		return
	if "flight_sweep" in w.args:
		pose(w,[-305.,210.,-85.,-249.,26.,-507.])
		w.set_hour(1180 if "dusk" in w.args else 720)
		await wait_frames(32)
		var previous=PackedByteArray()
		var prev_y=0.
		var peak=0.
		var jump=0.
		var worst=0.
		var moment=0
		for i in 181:
			w.fly.y=59.+520.*sin(PI*i/180.)
			await RenderingServer.frame_post_draw
			var viewport=w.get_viewport()
			var frame=viewport.get_texture().get_image()
			if i in [0,10,24,48,85,178]:
				preload("review_color.gd").display(frame,viewport.use_hdr_2d).save_jpg(path+("/air-%03d.jpg"%i),.93)
			frame.resize(48,27,Image.INTERPOLATE_TRILINEAR)
			frame.convert(Image.FORMAT_L8)
			var now=frame.get_data()
			if i>0 and w.fly.y>=175. and prev_y>=175.:
				var delta=0.
				# Exclude the nearest roofs. Look for a simultaneous
				# luminance change across the whole middle distance.
				for y in range(7,17):
					var belt=0.
					for x in 48:
						var j=x+y*48
						var diff=int(now[j])-int(previous[j])
						belt+=diff
						delta+=abs(diff)
					worst=maxf(worst,absf(belt)/48.)
				if delta/480.>peak:
					peak=delta/480.
					moment=i
				jump=maxf(jump,absf(w.fly.y-prev_y))
			prev_y=w.fly.y
			previous=now
		print("PROOF rise step ",jump," peak ",peak," frame ",moment," row change ",worst)
		return
	if "edge_woods" in w.args:
		var shores={"oak":[-372,123,-639,-354,38,-815],"pine":[-665,106,-660,-632,44,-794],
			"grove":[-360,248,-720,-360,0,-792],"brush":[-597,160,630,-592,0,834],
			"northroad":[-90,158,-650,-56,0,-784],"path":[960,161,-570,1120,34,-598],
			"dry":[1038,114,289,1136,33,325],"mouth":[-810,86,-229,-936,0,-238],
			"survey":[-305.,560.,-85.,-249.,328.,-507.]}
		for tag in shores:
			if "select" in w.args and tag not in w.args:continue
			pose(w,shores[tag])
			await wait_frames(22)
			for minute in ([720,1180] if "hours" in w.args else [720]):
				w.set_hour(minute)
				await snap(w,path,"%s-%04d"%[tag,minute])
		return
	if "mill_block" in w.args:
		if "bare" in w.args:w.valley.show_nature(2)
		for aged in ([false,true] if "eras" in w.args else ["outbreak" in w.args]):
			if w.street.plan.market.aged!=aged:w.cycle_state()
			for tag in MILL_BLOCK:
				if "select" in w.args and tag not in w.args:continue
				mill_camera(w,tag)
				await wait_frames(25)
				var hours=[930,1260] if "hours" in w.args else [930]
				if "dusk" in w.args:hours.append(1180)
				if "sun_arc" in w.args:hours=[390,720,930,1050,1180,1260]
				for minute in hours:
					w.set_hour(minute)
					await wait_frames(10)
					await snap(w,path,"%s%s-%04d"%[tag,"-after" if aged else "",minute])
		return
	if "flight_rim" in w.args:
		# The base of the hill silhouette should blend into the last
		# visible ground, especially when looking out of the county.
		for tag in ["north","east","beyond","west","flight","flight2","flight3"]:
			var eye={"north":SKYLINE.knob,"east":[790.,121.,184.,1050.,43.,179.],
				"beyond":[-648.,330.,-440.,-800.,252.,-604.],"west":[-214.,102.,-371.,-546.,13.,-582.],
				"flight":[-305.,306.,-85.,-249.,134.,-507.],
				"flight2":[-305.,415.,-85.,-249.,208.,-507.],
				"flight3":[-305.,560.,-85.,-249.,328.,-507.]}[tag]
			pose(w,eye)
			await wait_frames(21)
			for minute in [720,1180,1260]:
				w.set_hour(minute)
				await snap(w,path,"%s-%04d"%[tag,minute])
		return
	if "ridge_scan" in w.args:
		await ridge_scan(w,path)
		return
	if "hill_air" in w.args:
		for tag in ["high","rim","slope","ridge","knob","lawn"]:
			var y=w.valley.ground(-421.,-498.)+23.
			pose(w,SKYLINE.get(tag,[-421.,y,-498.,-428.,y-9.,-522.]))
			await wait_frames(25)
			for h in ([720] if "check_air" in w.args else [390,720,930,1050,1180,1260]):
				w.set_hour(h)
				await snap(w,path,"%s-%04d"%[tag,h])
				if "check_air" not in w.args:continue
				var env=w.camera.environment
				print("SKYTEST ",tag," ",env.fog_depth_begin," ",env.fog_depth_end," ",env.fog_density," ",env.fog_sky_affect)
				var sky=env.background_mode
				var base=env.background_color
				env.background_mode=Environment.BG_COLOR
				env.background_color=Color.MAGENTA
				await snap(w,path,tag+"-back")
				env.fog_enabled=false
				await snap(w,path,tag+"-reveal")
				env.background_color=base
				env.background_mode=sky
				env.fog_enabled=true
		return
	if "pine_sky" in w.args:
		var v=w.valley.flora.viewer
		if v and v.blades:still_grass(v)
		for key in ["fir","grove","valley","trail","high","edge","woods"]:
			if key in FOG_WALK:fog_camera(w,key)
			else:
				var camera={"trail":[-211.,-420.,1.6,-1.5,-.12,-3.],"high":[-421.,-498.,23.,-7.,-9.,-24.],"edge":[331.,-52.,2.2,.35,.06,-1.],"woods":[-426.,-514.,1.6,.37,-.07,-1.]}[key]
				var y=w.valley.ground(camera[0],camera[1])+camera[2]
				pose(w,[camera[0],y,camera[1],camera[0]+camera[3],y+camera[4],camera[1]+camera[5]])
			await wait_frames(31)
			for m in [390,720,930,1050,1260]:
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[key,m])
		return
	if "door_shade" in w.args:
		for slot in [0,8]:
			var b=w.street.plan.yards[slot][2]
			for mark in ["outside","sill","hall"]:
				var p=b.to_global(Vector3(b.entrance,0,b.depth+{"outside":2.4,"sill":.35,"hall":-2.1}[mark]))
				w.teleport(p.x,p.z)
				w.street.zoom=.46
				w.street.orbit=b.rotation.y+.26
				await wait_frames(29)
				for m in [720,1260]:
					w.set_hour(m)
					await snap(w,path,"%s%d-%04d"%[mark,slot,m])
					print("SKYLIGHT ",slot," ",mark," ",m," ",w.street.plan.market.ambient.previous," ",b.to_local(w.street.player.position))
		return
	if "walk_shade" in w.args:
		var v=w.valley.flora.viewer
		if v and v.blades:still_grass(v)
		for key in ["lawn","fir","grove","street","shop"]:
			fog_camera(w,key)
			w.street.zoom=.39
			await wait_frames(29)
			var speed=Engine.time_scale
			Engine.time_scale=0.
			for m in [390,720,930,1180,1260]:
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[key,m])
			Engine.time_scale=speed
		return
	if "meadow_clock" in w.args:
		var v=w.valley.flora.viewer
		if v and v.blades:still_grass(v)
		for key in ["lawn","fir","grove","valley","water"]:
			fog_camera(w,key)
			await wait_frames(28)
			var speed=Engine.time_scale
			Engine.time_scale=0.
			for m in [390,720,930,1180,1260]:
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[key,m])
				if key=="lawn" and v:
					for plant in v._plants:
						if plant.get_shader_parameter("tinted_grass"):
							print("GRASS ",m," ",plant.get_shader_parameter("rooted_sky")," ",plant.get_shader_parameter("study_ground_sky_mix")," ",plant.get_shader_parameter("study_grass_root_palette"))
							break
			Engine.time_scale=speed
		return
	if "beam_pair" in w.args:
		var v=w.valley.flora.viewer
		if v and v.blades:still_grass(v)
		var beam=w.look.sun_air
		var field=w.look.mist.effect
		var before=field.directional_provider
		for key in ["fir","lawn","grove","street"]:
			fog_camera(w,key)
			await wait_frames(29)
			var speed=Engine.time_scale
			Engine.time_scale=0.
			for m in [390,480,720,930,1050,1260]:
				w.set_hour(m)
				await wait_frames(8)
				print("BEAM ",key," ",m," ",beam.parameters[3]," upload ",beam.upload_us," total ",beam.uploads)
				for label in ["absent","loaded","again"]:
					field.directional_provider=before if label=="loaded" else func():return beam.unlit
					await snap(w,path,"%s-%s-%04d"%[label,key,m])
			Engine.time_scale=speed
			field.directional_provider=before
		return
	if "sky_pair" in w.args:
		var v=w.valley.flora.viewer
		if v and v.blades:still_grass(v)
		var air=w.look.mist
		assert(air.has_sky_field())
		var original=air._sky_current
		for key in ["fir","valley","lawn"]:
			fog_camera(w,key)
			await wait_frames(35)
			var scale=Engine.time_scale
			Engine.time_scale=0.
			for m in [420,720,990,1170,1260]:
				w.set_hour(m)
				await wait_frames(8)
				for label in ["absent","loaded","again"]:
					air._sky_current=original if label=="loaded" else func():return false
					await snap(w,path,"%s-%s-%04d"%[label,key,m])
					if label=="loaded" and key=="fir":print("SKYCOVER ",m," ",air._sky_parameters())
			Engine.time_scale=scale
			air._sky_current=original
		return
	if "glass_walk" in w.args:
		if "blackout" in w.args:w.cycle_state()
		for front in COUNTER_WALK:
			counter_camera(w,front)
			await wait_frames(38)
			for m in ([720,1180,1260] if "hours" in w.args else [1260]):
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[front,m])
		return
	if "light_tour" in w.args:
		var menu=w.lens_menu
		w.get_node("Interface").show()
		if "menu" in w.args:
			menu.show_popup()
			await snap(w,path,"camera-list")
			menu.get_popup().hide()
		w.get_node("Interface").hide()
		for i in w.VIEWS.size():
			var v=w.VIEWS[i]
			var moving=v[2].size()==3
			var label="view"+str(i)
			if "select" in w.args and label not in w.args:continue
			var mode=w.air_menu.selected
			var position=w.street.player.position
			menu.select(i+6)
			menu.item_selected.emit(i+6)
			await wait_frames(28)
			var eye=w.street.player.position if moving else w.fly
			var axis=Vector2(v[2][0],v[2][1 if moving else 2])
			var error=Vector2(eye.x,eye.z).distance_to(axis)
			print("PROOF tour ",label," error ",error," mode ",mode," hour ",w.lighting.minutes)
			assert(w.lens_id==(0 if moving else 2) and w.air_menu.selected==mode)
			assert(error<.75 and w.lighting.minutes==v[1] and menu.selected==w.lens_id)
			if not moving:assert(position.distance_to(w.street.player.position)<.05)
			await snap(w,path,"%s-%04d"%[label,v[1]])
			if "chart_walk" in w.args:
				w.get_node("Interface").show()
				await wait_frames(27)
				if not moving and w.mode=="World":
					assert(w.minimap.vicinity.text==v[0])
				await snap(w,path,label+"-screen")
				if "map_zoom" in w.args:
					for z in [0,2]:
						w.minimap.zoom=z
						w.minimap.apply_zoom()
						await snap(w,path,label+"-zoom"+str(z))
					w.minimap.zoom=1
					w.minimap.apply_zoom()
				w.get_node("Interface").hide()
			if "menu" in w.args and i==6:
				w.get_node("Interface").show()
				await wait_frames(32)
				await snap(w,path,"tour-ui")
				w.get_node("Interface").hide()
		return
	if "night_watch" in w.args:
		w.sparks.freeze=true
		for spot in ["grove","fir","water","street","valley","lawn","ford","pier","timbers"]:
			if "select" in w.args and spot not in w.args:continue
			if spot in FOG_WALK:
				w.set_camera(0)
				fog_camera(w,spot)
			else:pose(w,STILL[spot])
			w.set_hour(1210)
			await wait_frames(21)
			for t in ([0.,.3,.6,.9,1.2,1.5,2.] if "series" in w.args else [0.]):
				w.sparks.flight=t
				await snap(w,path,"%s-%04d"%[spot,roundi(t*100.)])
				print("LAWN flies ",spot," ",w.sparks.nearby," ",w.sparks.group.multimesh.instance_count if w.sparks.group else 0)
		return
	if "air_check" in w.args:
		if "blackout" in w.args:w.cycle_state()
		for spot in FOG_WALK:
			if "select" in w.args and spot not in w.args:continue
			fog_camera(w,spot)
			await wait_frames(24)
			var test_hours=[390,720,1050,1180,1260,0] if "hours" in w.args else [1260]
			if "canopy" in w.args:test_hours=[420,480,720,990,1170,1200,1260]
			if "dusk" in w.args:test_hours=[1110,1140,1160,1180,1200,1230,1260]
			for m in test_hours:
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[spot,m])
				if "read_lamp" in w.args:
					var street=w.street
					var lamp=street.trail_light
					var actor=street.player.global_position
					var house=street.actor_house(actor)
					var ambient=street.plan.market.ambient
					print("GUIDE ",spot," ",m," at ",actor," lamp ",lamp.light_energy," b ",lamp.bounce," response ",ambient.previous," lit ",ambient.surfaces[0][1].emission_energy_multiplier," lot ",house.name if house else "-"," atr ",ambient.sample_at(house.to_local(actor),house.field) if house else Color.BLACK," mats ",ambient.surfaces.size())
		return
	if "glades" in w.args:
		for mark in [["knob",331,-69],["willow",-465,205],["fern",-211,-420],["prairie",617,422],["hay-edge",106,393],["maple",-143,142],["pines",-426,-514],["scrub",461,261],["ford",257,-132]]:
			w.teleport(mark[1],mark[2])
			w.street.orbit=deg_to_rad(90.)
			await wait_frames(20)
			for m in ([390,720,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[mark[0],m])
		return
	if "understory" in w.args:
		for mark in [["knob",331,-69],["willow",-465,205],["fern",-211,-420]]:
			w.teleport(mark[1],mark[2])
			w.set_hour(930)
			await wait_frames(24)
			for angle in range(0,360,45):
				w.street.orbit=deg_to_rad(angle)
				await snap(w,path,mark[0]+str(angle))
		return
	if "ecotone" in w.args:
		for mark in [
			["bar",245,11,240,-15,1.72],["home",300,-11,308,-36,1.67],
			["east",353,66,370,106,3.5],["north",145,-99,169,-107,1.65],
			["willow",-465,205,-502,198,4.8],["wood",332,-69,286,-80,1.62],
			["knob",278,-87,265,-64,2.12],["fern",-211,-420,-242,-415,1.78],
			["shoulder",-586,29,-539,33,1.72],["west",-425,-519,-407,-505,2.12],
			["broom",461,261,432,272,1.82],["fallow",-380,214,-361,219,1.86]]:
			var eye=w.valley.ground(mark[1],mark[2])+mark[5]
			pose(w,[mark[1],eye,mark[2],mark[3],eye-.22*Vector2(mark[1]-mark[3],mark[2]-mark[4]).length(),mark[4]])
			w.set_hour(930)
			await snap(w,path,mark[0])
		return
	if "clinical" in w.args:
		var district=w.street.plan
		if not district.clinic:
			push_error("Creek Clinic GLB not installed")
			return
		var vp=w.camera.get_viewport()
		for d in [26.,89.,104.,118.,192.,251.,290.,380.]:
			for angle in ["map","drive","bank"]:
				var eye=Vector3(-150.,0.,-22.)+d*{"map":Vector3(.01,1,.04),"drive":Vector3(.066,.21,.975),"bank":Vector3(.78,.48,.401)}[angle]
				pose(w,[eye.x,eye.y,eye.z,-150.,2.,-21.])
				w.set_hour(930)
				await snap(w,path,angle+"_"+str(int(d)))
				print(angle," ",d," ",vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," ",vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		return
	if "altitudes" in w.args:
		for altitude in [8,60,124,234,376,503,590]:
			for shape in ["cross","plunge","level"]:
				var aim=Vector3(0.,0.,-altitude*.62) if shape=="cross" else Vector3(0.,0.,-altitude*.023) if shape=="plunge" else Vector3(0.,altitude*.81,-400.)
				pose(w,[-17.,altitude,14.,aim.x-17.,aim.y,aim.z+14.])
				for h in [390,720,1050]:
					w.set_hour(h)
					await snap(w,path,shape+"_"+str(altitude)+"-%04d"%h)
		return
	if "plat" in w.args:
		for spot in [["civic",-7,3,136],["church",18,90,124],["west",-153,25,141],["route",-72,-72,106],["south",-140,139,145]]:
			w.set_camera(3)
			w.fly=Vector3(spot[1],0,spot[2])
			w.street.zoom=spot[3]/168.
			w.valley.refresh(w.fly,true)
			w.set_hour(720)
			await snap(w,path,spot[0])
		return
	if "parcels" in w.args:
		for spot in [["holloway",304,24,438],["south",-112,373,742],["west",-463,83,525],["high",328,-308,385]]:
			w.set_camera(3)
			w.fly=Vector3(spot[1],0,spot[2])
			w.street.zoom=spot[3]/168.
			w.valley.refresh(w.fly,true)
			w.set_hour(930)
			await snap(w,path,spot[0])
		var points={
			"maize":[336,1.74,-7,348,1.,-19],"pasture":[173,1.31,-80,147,1.2,-98],
			"cut":[-89,6.,-332,-134,12.,-340],"gateway":[-526,2,27,-515,2,70],
			"farm":[154,2,25,182,2,-24],"track":[305,2.,20,374,1.,-24],
			"gate":[240,1.65,24,275,1.5,-12],"ridge":[272,22,-74,342,1,18],
			"wheat":[424,4,74,376,1,123],"cove":[302,8,79,259,0,116],
			"meadow":[211,9,352,221,3,482],"oldbarn":[-476,8,45,-546,1,71],
			"willow":[-445,9,312,-514,0,333],"row":[-608,8,31,-530,1,145],
			"woodlot":[-239,17,341,-143,0,503],"hills":[321,34,-305,444,1,-89]}
		for tag in points:
			pose(w,points[tag])
			for m in [480,1050]:
				w.set_hour(m)
				await snap(w,path,tag+"-%04d"%m)
		return
	if "family" in w.args:
		w.manual=true
		w.set_hour(930)
		for row in w.street.plan.yards:
			var b=row[2]
			if b.address not in b.LOTS or b is HallHouse or b.spec[10] not in w.args:continue
			var swap=b.address in b.FRONT_BEDS
			var center=b.bedroom_door() if swap else b.flex_door()
			var loc=b.to_global(Vector3(-2.73,0,center))
			w.teleport(loc.x,loc.z)
			w.street.plan.update_houses(loc,loc+Vector3.UP*1.6,false)
			b.cover.advance(false,1.)
			w.camera.set_perspective(73.,.048,160.)
			var shot=b.shots.back()
			w.camera.position=b.to_global(Vector3(shot[1],shot[2],shot[3]))
			w.camera.look_at(b.to_global(Vector3(shot[4],shot[5],shot[6])))
			await snap(w,path,b.address+"-door")
			w.camera.set_orthogonal(5.98,.08,300.)
			w.camera.transform=b.global_transform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(-(b.width+2.)*.5,26,shot[6]))
			w.street.plan.update_houses(loc,w.camera.position,true)
			b.cover.advance(true,1.)
			await snap(w,path,b.address+"-plan")
		return
	if "plans" in w.args:
		w.manual=true
		w.set_hour(930)
		for row in w.street.plan.yards:
			var b=row[2]
			if "each" not in w.args and b.address not in ["Mill-0","Mill-1","Elm-2","Ridge-4","Ridge-7","Oak-1","Oak-4","Park-4","Six-4"]:continue
			var loc=b.to_global(Vector3(b.entrance,0,b.depth-1.))
			w.teleport(loc.x,loc.z)
			w.camera.set_orthogonal(16.,.08,300.)
			w.camera.transform=b.global_transform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(0,26,0))
			w.street.plan.update_houses(loc,w.camera.position,true)
			b.cover.advance(true,1.)
			await snap(w,path,b.address)
		return
	if "corridor" in w.args:
		var points={
			"laurel":[95,14,87,127,0,83],
			"west":[-284,8,22,-338,0,29],
			"elm":[-167,5,147,-220,1,145],
			"oak":[9,6,-48,50,1,-49],
			"center":[-68,7,24,-33,1,24],
			"clinicgate":[-124,22,47,-140,0,10],
			"cross":[-322,18,140,-324,0,95],
			"south6":[35,9,158,36,0,102],
			"north6":[-44,8,-108,-46,1,-49],
			"farmgate":[111,11,27,159,1,24],
			"park":[-56,11,87,-12,1,82],
			"east":[126,40,143,118,0,28]}
		for tag in points:
			pose(w,points[tag])
			for m in [930,1260]:
				w.set_hour(m)
				await snap(w,path,tag+"-%04d"%m)
		return
	if "sawmill" in w.args:
		var views={"road":[-693,2.8,24,-665,3.,-9],"turn":[-644,6.8,19,-664,2.,-8],"gate":[-666,1.68,17,-669,2.9,-3],"plan":[-666,72,-8,-666,1,-8.02],"back":[-686,8,-36,-668,2.,-10],"row":[-715,9.,21.,-678,2.,-5],"van":[-660,23,43,-657,1.,-8]}
		for entry in w.street.plan.yards:
			if entry[0]!="Mill-Y":continue
			var shed=entry[2]
			for v in shed.shots:
				var eye=shed.to_global(Vector3(v[1],v[2],v[3]))
				var aim=shed.to_global(Vector3(v[4],v[5],v[6]))
				views["room"+str(shed.shots.find(v))]=[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
		if "outbreak" in w.args:w.cycle_state()
		for key in views:
			pose(w,views[key])
			for h in ([480,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "landinghouse" in w.args:
		var views={"inlet":[-495,1.13,327,-474.,2.,306.],"road":[-490,5.2,297,-474,2.4,307],"plan":[-475,44,311,-475,1.,310.95],"catch":[-475.,.97,322,-474,2.7,305],"jetty":[-474.,2.98,311,-478,-1.,327],"opposite":[-481,1.,354,-474,2.,305],"drive":[-470,3.44,294,-474.,3.1,306.],"shore":[-462.,2.11,319,-475,1.,310.]}
		var sites=w.street.plan.yards.filter(func(row):return row[0]=="Pond-F")
		if not sites.is_empty():
			var cabin=sites.front()[2]
			for v in cabin.shots:
				var eye=cabin.to_global(Vector3(v[1],v[2],v[3]))
				var aim=cabin.to_global(Vector3(v[4],v[5],v[6]))
				views["room"+str(cabin.shots.find(v))]=[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
		if "outbreak" in w.args:w.cycle_state()
		for key in views:
			pose(w,views[key])
			for h in ([480,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "sunpath" in w.args:
		var views={"church":SPOTS.church,"porch":SPOTS.elm,"holloway":SPOTS.farm,
			"shore":[-474.,3.,328.,-473.,4.,311.],"cross":MERCURY.corner,"alder":SPOTS.alder,
			"grove":SPOTS.timber,"shops":SPOTS.shops,"corner":MERCURY.walk}
		for key in views:
			pose(w,views[key])
			for m in [390,480,720,930,1050,1140,1260,0]:
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[key,m])
		return
	if "starlight" in w.args:
		var views={"church":[23,1.84,20,14,13,41],"pond":[-474.,1.7,327.,-473.,14.,310.],
			"county":[-182,1.62,-228,-171,6.,-202],"holloway":[149,2.22,29,168,16,-12],
			"sky":[215.,4.,-117,217.,29.,-122.],"hill":[225,20,121,26,61,35],
			"prairie":[607,13.,459,741,76,407],"wire":[4.,2.1,-48.,8.,6.29,-44.]}
		for m in [0,270,360,390,720,1050,1140,1200,1260,1380]:
			w.set_hour(m)
			var v=w.lighting.sun.global_basis.z
			print("KEY ",m," ",v)
			var eye=Vector3(617.,33.,459.)
			var aim=eye+v*50.
			views["axis"]=[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
			for key in views:
				if not key in ["axis","holloway","prairie"] and m not in [0,1200,1260]:continue
				pose(w,views[key])
				await snap(w,path,"%s-%04d"%[key,m])
		return
	if "mercury" in w.args:
		var views=MERCURY
		if "outbreak" in w.args:w.cycle_state()
		for key in views:
			pose(w,views[key])
			for m in ([390,480,720,930,1050,1140,1260,0] if "hours" in w.args else [1260]):
				w.set_hour(m)
				await snap(w,path,"%s-%04d"%[key,m])
		return
	if "overhead" in w.args:
		w.set_hour(1050)
		for row in [[-83.15,35.88,"station"],[-85.,33.95,"front"],[-18.,36.45,"laundry"],[-84.,24.55,"mill"],[-46.,-37.44,"oak"]]:
			w.teleport(row[0],row[1])
			w.street.pitch=.721
			for z in [.49,.879]:
				w.street.zoom=z
				for a in [0,.41,1.23,3.62]:
					w.street.orbit=PI+a
					await wait_frames(12)
					await snap(w,path,"%s-%02d-%03d"%[row[2],roundi(100*z),roundi(100*a)])
		pose(w,[-81.,1.58,20.,-84.8,2.01,33.])
		await snap(w,path,"fly")
		return
	if "barber" in w.args:
		var views={"street":[-81.,1.58,20.,-84.8,2.01,33.],"survey":[-84.,42.,39.,-84.,0.,38.9],"forecourt":[-72.,4.24,22.,-85.,1.97,34.],"park":[-96.,2.02,44.,-86.,1.93,39.],"town":[-110.,24.,9.,-65.,1.324,28.]}
		for row in w.street.plan.yards:
			if row[0]!="Main-B":continue
			var shop=row[2]
			for v in shop.shots:
				var eye=shop.to_global(Vector3(v[1],v[2],v[3]))
				var aim=shop.to_global(Vector3(v[4],v[5],v[6]))
				views["room"+str(shop.shots.find(v))]=[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
		if "outbreak" in w.args:w.cycle_state()
		for key in views:
			pose(w,views[key])
			for h in ([480,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "townhall" in w.args:
		var views={"alder":[4,3.,-2,26,2.,-11],"cross":[14.,1.66,8.,23.,2.14,-11.],"square":[8.,13.,-29.,29.,2.,-10.],"sky":[26.,43.,-10.,26.,0.,-10.05],"east":[45.,8.,-23.,26.,1.,-10.],"front":[12.,1.62,-10.5,23.,2.14,-10.5]}
		var hall=w.street.plan.yards.filter(func(row):return row[0]=="Maple-H").front()[2]
		for v in hall.shots:
			var eye=hall.to_global(Vector3(v[1],v[2],v[3]))
			var aim=hall.to_global(Vector3(v[4],v[5],v[6]))
			views["room"+str(hall.shots.find(v))]=[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
		if "outbreak" in w.args:w.cycle_state()
		for key in views:
			pose(w,views[key])
			for h in ([480,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "school" in w.args:
		var views={"campus":[52.,25.,64.,76.,0.,108.],"yard":[89.,12.,141.,74.,3.,105.],"bus":[59.,1.62,81.,75.,2.3,107.],"park":[81.,1.61,86.,76.,2.33,105.],"survey":[76.,63.,109.,76.,0.,110.]}
		views.merge({"drop":[63.42,1.632,100.,69.,1.34,101.],"gate":[67.,1.63,86.,75.,1.28,94.],"court":[85.,1.51,121.,93.,2.12,130.],"play":[69.,1.602,128.,74.,1.47,123.],"staff":[115.,2.,103.,96.,1.71,107.]})
		views.merge({"chalk":[73.814,1.56,110.3,78.85,1.54,112.8],"paint":[88.244,1.62,110.3,83.22,1.54,112.24],"shuttle":[56.,2.48,110.,64.,1.6,101.]})
		var school=w.street.plan.yards.filter(func(row):return row[0]=="Park-S").front()[2]
		for v in school.shots:
			var eye=school.to_global(Vector3(v[1],v[2],v[3]))
			var aim=school.to_global(Vector3(v[4],v[5],v[6]))
			views["room"+str(school.shots.find(v))]=[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
		if "outbreak" in w.args:w.cycle_state()
		for key in views:
			pose(w,views[key])
			for h in ([480,930,1050,1260] if "hours" in w.args else [930]):
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "still" in w.args:
		for key in STILL:
			if "select" in w.args and key not in w.args:continue
			pose(w,STILL[key])
			await wait_frames(18)
			for m in ([390] if "dawn" in w.args else [390,480,720,930,1050,1140,1260,0] if "hours" in w.args else [480,1050]):
				w.set_hour(m)
				await snap(w,path,key+"-%04d"%m)
		return
	if "riffles" in w.args:
		var drops=[[-578,-289,-1.55,34.],[-164,-184,-2.05,19.],[260,-149,-2.55,-9.],[653,-19,-3.05,81.],[681,397,-3.55,101.]]
		for i in drops.size():
			var point=drops[i]
			var target=Vector3(point[0]+.5,point[2]-.14,point[1]+.5)
			var ahead=Vector3.RIGHT.rotated(Vector3.UP,-deg_to_rad(point[3]))
			for high in [false,true]:
				var eye=target+ahead*(10. if high else 4.4)+Vector3.UP*(6.7 if high else .98)+ahead.cross(Vector3.UP)*(2.6 if high else -.95)
				pose(w,[eye.x,eye.y,eye.z,target.x,target.y,target.z])
				w.set_hour(930)
				await snap(w,path,str(i)+("-high" if high else "-low"))
		return
	if "creekstudy" in w.args:
		var points={
			"fork":[-52.,7.,-176.,-40.,-1.,-196.],
			"ford":[669,3,383,687,-4,393],
			"islet":[194,7,-106,190,-2,-139],
			"banks":[639,8,16,658,-2,34],
			"impound":[268,5,74,299,-2,98],
			"westwater":[-511,8,309,-492,-2,337],
			"woodbridge":[231,5,-131,214,0,-142],
			"reach":[-577,14,-263,-599,-1,-311],
			"south":[421,12,286,398,-2,323],
			"oxbow":[421,1.94,324,405,-.75,327],"cove":[277,1.3,71,292,-1,97],
			"lily":[-470,1.25,311,-480,-1.65,333],"bar":[616,.33,162,611,-3,185],
			"head":[-600,18,-287,-621,-1,-300],"willow":[185,1.71,-114,199,-1,-136],
			"feet":[676,-2.56,390,681,-3,378],"gravel":[-53,-.04,-180,-66,-1.,-190]}
		for tag in points:
			pose(w,points[tag])
			for m in [480,1050]:
				w.set_hour(m)
				await snap(w,path,tag+"-%04d"%m)
		return
	if "diner" in w.args or "garage" in w.args or ("wash" in w.args and "shale" not in w.args):
		var wash="wash" in w.args
		var garage="garage" in w.args
		var shots=WASH_SHOTS if wash else GARAGE_SHOTS if garage else DINER_SHOTS
		if wash:w.teleport(-18.,29.)
		elif garage:w.teleport(72.,8.5)
		else:w.teleport(-58.25,14.5)
		await wait_frames(22)
		await snap(w,path,"jade")
		for key in shots:
			var spot=shots[key]
			pose(w,spot)
			for h in [480,930,1170,1260]:
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		w.cycle_state()
		for key in ["face","drums" if wash else "lift" if garage else "bar"]:
			pose(w,shots[key])
			w.set_hour(930)
			await snap(w,path,key+"-after")
		return
	if "postal" in w.args:
		var office=w.street.plan.yards.filter(func(row):return row[0]=="Oak-PO").front()[2]
		assert(office.address=="Oak-PO")
		w.teleport(34,-43.5)
		await wait_frames(20)
		await snap(w,path,"jade")
		for v in [[41,2.31,-46,34,2.,-38],[30,1.57,-36,39,1.56,-35],[23,4,-49,34,2,-36],[36,1.64,-37,32,1.5,-34],[31,1.62,-32,35,1.5,-29],[56,12,-40,36,1,-33],[34,1.61,-46,34,2,-37],[36,2,-21,36,1.5,-28]]:
			pose(w,v)
			for h in [480,1170]:
				w.set_hour(h)
				await snap(w,path,"po%d-%d"%[v[0]*10+v[1],h])
		w.cycle_state()
		pose(w,[32,1.67,-37.5,38,1.44,-34])
		await snap(w,path,"after")
		return
	if "neighborhood" in w.args:
		var data={"oak":[-43,3,-46,-20,3,-70],"sycamore":[23,5,80,-12,2,99],"county":[-47,4,-26,-63,2,-55],"lanes":[-17,115,-12,-17,0,-32],"north":[30,2,-48,53,2,-63]}
		for spot in data:
			pose(w,data[spot])
			for m in [480,930,1170]:
				w.set_hour(m)
				await snap(w,path,spot+"-%04d"%m)
		return
	if "haze" in w.args:
		for key in ["timber","forest","driver","farm","town","bridge","hill","station"]:
			pose(w,SPOTS[key])
			for h in [390,420,480,540,720,930,990,1050,1140,1170,1260,0]:
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "lightstudy" in w.args:
		for key in ["shops","station","forest","farm","town","bridge","elm","church"]:
			pose(w,SPOTS[key])
			for h in [390,480,720,930,1050,1140,1170,1260,0]:
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		return
	if "gallery" in w.args:
		if "landing" in w.args:
			if "outbreak" in w.args:w.cycle_state()
			var marks={"mill":[652,2.13,24,674,2.1,47],"door":[666,3.1,31,674,1.75,47],
				"shore":[647,1.15,43,666,.4,53],"beach":[656,-.12,50,647,-2.1,56],
				"approach":[667,1.65,47,650,-1.6,55],"porch":[675.59,1.63,41.46,677,.98,42.58],"tank":[672.48,1.65,46.36,670.,.823,46.73],"fly":[674,1.72,49.15,673,1.37,50.7],
				"shop":[674,1.69,44.75,672,1.,49],"gear":[674,1.61,48,678,1.26,46],
				"county":[637,43,10,667,1,45],"high":[674,42,47,674,0,47.1]}
			for tag in marks:
				pose(w,marks[tag])
				for h in [480,1050,1260]:
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "crosswalk" in w.args:
			var junctions={"westwalk":[-80,72],"churchwalk":[32,32],"grove":[32,67],"green":[-35,84],"start":[-323,24],"west":[-323,84],"ellt":[-323,143],"link":[-75,84],"elm":[-75,143],"end":[119,143],"farm":[119,84],"rural":[119,24],"alder":[-46,24],"laundry":[-75,24],"finch":[37,24],"maple":[14,24],"six":[37,84],"main":[37,143],"oak":[-46,-49],"mail":[14,-49],"tire":[60,-49],"east":[60,24]}
			for tag in junctions:
				var x=junctions[tag][0]
				var z=junctions[tag][1]
				for kind in ["sky","walk"]:
					pose(w,[x,18.4,z+.08,x,0,z] if kind=="sky" else [x+1.56,1.68,z+13.6,x+1.25,1.,z])
					w.set_hour(930)
					await snap(w,path,tag+"_"+kind)
			return
		if "nursery" in w.args:
			if "outbreak" in w.args:w.cycle_state()
			var marks={"isle":[114,51,-21,114,0,-21.05],"path":[124,1.61,-25,115,1.67,-25],"west":[97,2,-17,110,3,-22],"house":[139,1.67,-5,111,2.5,-22],"patch":[114,2,-9,112,2,-23],"yard":[135,18,-4,114,1,-21],"shed":[101,6,-38,109,2,-24],"inside":[114,1.58,-25,108,1.16,-26],"seed":[110,1.51,-23.67,108,1.03,-22],"water":[107,1.68,-26.48,110,.76,-28],"home":[108,1.54,-25,130,1.45,-25],"glass":[107,1.51,-24,110,3.78,-21],"bench":[107.47,1.65,-24.8,105.42,1.36,-25.6],"tank":[107.,1.7,-32,106.,1.68,-28.41]}
			for tag in marks:
				pose(w,marks[tag])
				for h in ([480,930,1050,1260] if "hours" in w.args else [930]):
					w.set_hour(h)
					await snap(w,path,"%s-%04d"%[tag,h])
			return
		if "skyline" in w.args:
			for tag in ["slope","rim","ridge","lawn","knob","lookout"]:
				var base=SKYLINE[tag]
				for delta in [-32,0,32]:
					var v=base.duplicate()
					v[2]+=delta
					pose(w,v)
					for h in [720,1050]:
						w.set_hour(h)
						await snap(w,path,"%s_%d-%04d"%[tag,delta,h])
			return
		if "crowns" in w.args:
			for tag in TREELINE:
				if "select" in w.args and tag not in w.args:continue
				if "groves" in w.args and tag not in ["edge","pine","larch","fork","porchpine","shadows","rise"]:continue
				pose(w,treeline(w,tag))
				for h in [480,930]:
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "shale" in w.args:
			if "bare" in w.args:w.valley.show_nature(2)
			var cuts={"road":[-51,2,-525,-85,11,-525],"cut":[-69,8,-525,-76,10,-526],"wash":[286,4.8,-54,290,7,-60],"toe":[287,8,-58,287,11,-66],"cap":[289,21,-68,285,13,-65],"hill":[276,9,-15,282,15,-72],"scarp":[322,17,-87,316,17,-87],"grit":[222,-.1,-141,223,-2.42,-146],"north":[-48,20,-480,-82,14,-530]}
			if "boulders" in w.args:
				cuts={"gully":[-22.4,8.77,-505.9,-18.5,10.62,-505.5],
					"high":[-24.,12.58,-503.,-18.6,11.5,-504.3],
					"split":[-69.,8.52,-435.5,-72.5,10.24,-436.5],
					"visor":[-72.,10.16,-514.3,-75.5,11.28,-514.5],
					"rain":[-119.,27.12,-432.,-123.5,27.1,-433.5],
					"farm":[978.64,10.37,4.,977.5,12.4,-.5],
					"shoulder":[-25.,8.,-489.56,-21.5,7.62,-488.5],
					"pair":[-68.2,10.61,-404.,-72.5,9.,-406.],
					"cap":[-1.3,20.42,-438.22,2.5,19.72,-438.5],
					"face":[-125.5,17.67,-535.2,-125.5,16.9,-533.]}
			if "abutment" in w.args:
				cuts={"face":[288.,11.04,-62.6,288.,10.04,-65.],"step":[285.,14.48,-65.14,284.82,13.56,-67.],
					"north_face":[-125.5,17.67,-535.2,-125.5,16.9,-533.],
					"west_face":[-20.2,8.17,-682.5,-18.,7.4,-682.5],
					"side":[-73.39,10.51,-526.6,-75.,9.54,-526.6],"bench":[-72.3,11.38,-522.,-75.,10.61,-523.7],
					"pillar":[-69.4,10.75,-495.,-74.,9.74,-502.],"retreat":[285.,17.9,-62.89,288.,10.,-66.5]}
			for tag in cuts:
				if "select" in w.args and tag not in w.args:continue
				pose(w,cuts[tag])
				if "foot_meter" in w.args and "bare" in w.args:
					w.set_hour(930)
					await wait_frames(16)
					await ledge_meter(w,tag)
				for h in ([390,720,1050,1260] if "hours" in w.args else [480,930]):
					w.set_hour(h)
					capture_surface(w)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "spine" in w.args:
			var marks={"county":[-45,1.74,-441,-46,5,-535],"portal":[-71,3.2,-561,-138,14,-574],"stone":[-45,2.53,-512,-80,12,-543],"rise":[-177,null,-314,-191,4,-345],"bend":[-211,null,-420,-239,6,-449],"look":[-244,null,-512,-205,-18,-402],"window":[-243,null,-464,-218,-24,-363],"spur":[-265,null,-408,-309,-9,-353],"high":[-43,138,-540,-175,24,-478],"hill":[-256,174,-276,-176,16,-462]}
			for tag in marks:
				var mark=marks[tag]
				if mark[1]==null:
					mark[1]=w.valley.ground(mark[0],mark[2])+1.71
					mark[4]+=mark[1]
				pose(w,mark)
				for h in [480,1050]:
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "ruts" in w.args:
			for spot in [["price",226,315,261,301],["hyde",-521,54,-518,81],["finley",-435,42,-432,63],["rye",248,10,247,1],["mill",324,19,322,-4],["holloway",157,80,192,97],["south",197,329,222,317],["path",229,-103,218,-125]]:
				var x=spot[1]
				var z=spot[2]
				var y=w.valley.ground(x,z)
				for j in 3:
					var direction=Vector2(x,z).direction_to(Vector2(spot[3],spot[4]))
					var offset=Vector2(x,z)+direction*[3.21,10.,18.][j]
					pose(w,[x,y+[1.67,5.71,27.][j],z,offset.x,y,offset.y])
					w.set_hour(930)
					await snap(w,path,spot[0]+str(j))
			return
		if "paving" in w.args:
			if "outbreak" in w.args:w.cycle_state()
			var marks={"driver":[321,1.38,25.87,344,.3,25.87],"edges":[-465,2.1,29.5,-455,0,27.1],
				"north":[-47.72,1.55,-353,-47.74,.21,-377],"south":[38.4,1.52,285,38.4,.04,300],
				"join":[37,15.,151,37,.1,143],"town":[-136,1.58,26.,-97,.21,26.],
				"ford":[636,1.64,25.7,654,1.05,25.8],"rural":[-482,27.,74,-487,0,23],
				"close":[369,1.31,26,371,0,23.42],"seam":[-50,1.83,-507,-48,.07,-498],
				"gate":[-46,19.,-110,-46,0,-129],"west":[-309,9.,21.,-323,0,24.],
				"pickup":[155,1.69,26.,156.,1.23,15.],"apron":[155.,19.,31.,155.,0.,15.],
				"out":[157,1.85,9.,155.,1.,23.],"sign":[146,1.51,21.1,151,1.45,18.],
				"front":[226,2.,25.,207,.05,24.],"field":[303,7.86,27.,328,.12,25.]}
			for tag in marks:
				pose(w,marks[tag])
				for h in ([480,1050,1260] if "hours" in w.args else [930]):
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "kiosk" in w.args:
			if "outbreak" in w.args:w.cycle_state()
			var marks={"park":[16.,2.8,16.,0,2,2],"ticket":[-3.84,1.64,6.1,-2.72,1.28,2.7],"menu":[8.48,1.56,3.56,5.26,1.57,1.73],"hall":[0,1.6,.11,0,1.58,-2.95],"field":[-.81,1.6,-8.,0,1.56,-3.14],"food":[2.27,1.63,6.,3.34,1.45,3.01],"pitch":[0,1.7,15,0,1.8,2],"gear":[-1.66,1.68,1.09,-3.53,1.11,-2.55],"hot":[1.44,1.62,-1.61,3.,1.11,2.39],"prep":[3.75,1.54,1.21,2.61,1.06,-2.66],"road":[-17.,14.,25.,0.,0.,0.],"path":[10.5,1.7,8.,1.3,1.4,4.]}
			for tag in marks:
				var v=marks[tag]
				pose(w,[v[2]-114,v[1],-109-v[0],v[5]-114,v[4],-109-v[3]])
				for h in ([480,1050,1260] if "hours" in w.args else [930]):
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "forkfield" in w.args:
			if "outbreak" in w.args:w.cycle_state()
			var marks={
				"plate":[-145,1.62,-76,-145,1.,-102],"dugout":[-162,1.69,-84,-143,1.25,-94],
				"center":[-145,2.,-136,-145,2.,-83],"score":[-171,1.7,-110,-166,3.,-135],
				"baseline":[-128,1.69,-95,-146,.85,-77],"stands":[-158,3.1,-75,-142,1.43,-91],
				"survey":[-146,77,-48,-146,0,-106],"river":[-167,29,-192,-148,0,-106],
				"entry":[-46,1.69,-124,-95,2.,-125],"drive":[-84,1.67,-126,-118,1.96,-125],
				"parking":[-101,1.56,-112,-114,2.3,-79],"school":[-85,35,-49,-138,1.,-98],
				"west":[-204,3.,-126,-142,2.,-110],"trail":[-194,2.42,-149,-141,3.,-132]}
			for tag in marks:
				var v=marks[tag]
				if tag not in ["entry","drive","parking","school","trail","river"]:
					v[0]-=14.
					v[3]-=14.
				pose(w,v)
				for h in ([480,1050,1260] if "hours" in w.args else [930]):
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "lanegrade" in w.args:
			var marks={
				"oxbow":[395,42.,329,401,-1.,295],"flood":[399,3.,295,424,-2.,310],
				"oxpass":[420,5.,292,444,2.,307],"price":[365,12.,246,363,4.,283],
				"lane":[159,5.,86,198,6.,99],"west":[-611,18.,392,-606,14.,421],
				"hay":[484,10.,377,440,3.,320],"pond":[230,10.,90,195,7.,95],
				"turn":[341,4.,-52,369,6.,-89],"wash":[242,8.,-70,269,1.,-50]}
			for tag in marks:
				pose(w,marks[tag])
				w.set_hour(930)
				await snap(w,path,tag)
			return
		if "spans" in w.args:
			var marks={
				"mill":[648,1.48,39,654,-.9,24],"underside":[650,-1.4,32,654,-.96,20],
				"six":[-67,3.2,-175,-46,-.86,-189],"creek":[-55,-1.,-190,-46,-.66,-194],
				"timber":[227,3.5,-134,214,1.29,-138],"join":[209,.23,-141,214,.8,-144],
				"west":[627,1.47,25.81,650,.72,24.75],"east":[674,1.57,22.31,645,.81,24.],
				"north":[-47.71,1.45,-212,-47.2,.72,-184],"south":[-44.34,1.55,-168,-44.61,.57,-199],
				"cart":[214.32,3.,-158,214,1.46,-131],"rail":[213.52,3.12,-142,210.68,1.68,-136]}
			for tag in marks:
				pose(w,marks[tag])
				for h in ([480,1050,1260] if "hours" in w.args else [930]):
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "linework" in w.args:
			var marks={
				"pole":[-32,1.61,26,-58,6.3,29.25],"arm":[-52,7.72,34,-58,7.7,29.25],
				"easement":[-123,4.87,25,-90,6,30],"south":[3,1.65,24,8,7.,16],
				"orchard":[177,1.67,24,164,6.73,29.25],"connection":[234,7.71,17,213,5.43,28],
				"creek":[610,2.1,27,646,5.,29.8],"far":[683,1.71,25,672,6.,31],
				"branch":[8,12.,-11,8,5.97,28],"oak":[19,1.66,-48,8,7.,-44],
				"homes":[-168,2.,24,-132,6.2,30],"rise":[628,4.,35.,617,5.2,30.]}
			for tag in marks:
				pose(w,marks[tag])
				for h in ([480,1050,1260] if "hours" in w.args else [930]):
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "homefield" in w.args:
			if "outbreak" in w.args:w.cycle_state()
			var marks={"weigh":[198.37,1.59,-9.77,199.7,1.29,-5.37],"bags":[198.71,1.63,-7.8,201.36,.91,-11.81],"chute":[199,1.51,-7.98,202.21,1.46,-9.3],"feed":[190,1.68,-8.71,199,3.65,-8.86],"cap":[212,18.,4,205,14.,-9.31],"farm":[191,54,22,172,0,-11],"loop":[187,1.64,-5,194,4,-21],"tractor":[169,1.74,5,199,6,-19],"road":[156,1.57,24,198,6,-18],"north":[199,2.1,-40,191,3.4,-16],"lane":[185,1.6,-27,200,2.4,-19],"store":[193,1.65,-20,200,1.12,-19],"apples":[118,1.57,-28,132,2.,-41],"family":[144,1.68,-5.5,138,2.4,-33],"planting":[122,1.65,-9,120,.55,-15],"pick":[145,1.6,-35,149,2.12,-39],"crate":[121.75,1.27,-30,120.47,.43,-32.21],"yard":[164,34,-17,143,0,-21],"ranch":[159,1.68,-10,143,1.27,-21],"barn":[208,13,10,173,1.65,-23],"slope":[240,4.,-1,178,4.,-22],"vegetables":[113,3.21,-26,123,.45,-11]}
			for tag in marks:
				pose(w,marks[tag])
				for h in ([480,1050,1260] if "hours" in w.args else [930]):
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "library" in w.args:
			if "outbreak" in w.args:w.cycle_state()
			var marks={"junior":[-15.61,1.41,68.61,-17.,1.47,65.74],"news":[-19.72,1.65,73.18,-21.32,1.53,74.47],"street":[-11,2.4,86,-19,2.3,73],"porch":[-21,1.65,81,-18.7,2.,74],"green":[-28,1.68,61,-19,1.48,66],"town":[5,34,97,-19,1,58],"entrance":[-19,1.61,74,-19,1.41,68],"stacks":[-19.41,1.56,69,-24,1.12,69],"loans":[-19.84,1.64,73.3,-22.65,1.,71.63],"desk":[-16.92,1.5,70.62,-14.1,1.,72.72],"children":[-18.2,1.39,69.95,-14,.81,67.32],"catalog":[-20,1.55,66.77,-22.65,1.18,66.09]}
			for tag in marks:
				pose(w,marks[tag])
				for h in [480,1050,1260]:
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "civic" in w.args:
			var marks={"oak":[76,52.,-33,76,0,-33.3],"north":[64,3.5,-51,76,2,-33],"south":[58,24,53,78,0,-9],"east":[-16,68,59,-16,0,58.6],"west":[-87,58,12,-87,0,11.7],"corner":[13,43,-6,13,0,-6.3],"library":[82,1.65,-49,76,2,-33]}
			for tag in marks:
				pose(w,marks[tag])
				w.set_hour(930)
				await snap(w,path,tag)
			return
		if "works" in w.args:
			var marks={"rear":[-83,3.5,-115,-72,5,-108],"catwalk":[-85,20.3,-104,-73,19.81,-108],"county":[-48,1.69,-58,-72,16,-108],"frombridge":[-45,2.3,-175,-71,14,-108],"rise":[-32,18,-127,-70,13,-108],"works":[-50,2.04,-104,-64,1.84,-108],"deck":[-53,26,-97,-72,24,-108],"yard":[-67,1.7,-99,-72,4,-108],"meter":[-62,1.6,-107,-66,1.2,-105],"booster":[-63,1.6,-109,-66,1.,-110],"skyline":[-48,13,12,-69,14,-110]}
			for tag in marks:
				pose(w,marks[tag])
				for h in [480,1050,1260]:
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "knob" in w.args:
			var marks={"patrol":[-238,52.7,-506,-244,50.,-522],"summit":[-244,49.6,-511,-244,50,-522],"radio":[-243.8,49.62,-521,-247.4,49.11,-519.4],"cot":[-244.,49.58,-522,-246.,49.,-525.],"stove":[-245.,49.6,-521.45,-240.8,49.08,-522],"crest":[-258,72,-499,-244,48,-522]}
			for tag in marks:
				pose(w,marks[tag])
				for h in [480,1050,1260]:
					w.set_hour(h)
					await snap(w,path,tag+"-%04d"%h)
			return
		if "sheds" in w.args:
			var stands={"hyde":[-535,65,90],"finley":[-432,65,180],"price":[234,297,0]}
			for key in stands:
				var pt=stands[key]
				var frame=Transform3D(Basis(Vector3.UP,deg_to_rad(pt[2])),Vector3(pt[0],0,pt[1]))
				for pair in [["yard",Vector3(8,6,16),Vector3(0,1,0)],["bay",Vector3(.13,1.63,4.85),Vector3(-2,1.41,-2)],["right",Vector3(.1,1.76,2.),Vector3(4.,1.1,-.2)],["access",Vector3(7,36,33),Vector3(0,0,8)]]:
					var eye=frame*pair[1]
					var aim=frame*pair[2]
					pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
					for h in [480,1050,1260]:
						w.set_hour(h)
						await snap(w,path,key+"-"+pair[0]+"-%04d"%h)
			return
		if "landings" in w.args:
			var p=w.street.player
			for row in w.street.plan.yards:
				var b=row[2]
				if not b is HallHouse:continue
				var src=b.to_global(Vector3(b.entrance,0.,b.depth+1.))
				w.teleport(src.x,src.z)
				w.set_hour(930)
				await wait_frames(14)
				p.scripted_input=true
				p.requested_run=true
				var points=[Vector2(0.,3.69),Vector2(0.,-.94),Vector2(0.,-3.73),Vector2(-2.5,-3.7),Vector2(0.,-3.7),Vector2(0.,3.72)]
				for idx in points.size():
					var dest=b.to_global(Vector3(points[idx].x,0,points[idx].y))
					for f in 153:
						var delta=Vector2(dest.x-p.position.x,dest.z-p.position.z)
						if delta.length()<.15:break
						p.requested_direction=delta.normalized()
						await w.get_tree().physics_frame
					p.requested_direction=Vector2.ZERO
					w.street.orbit=b.rotation.y+.49
					await wait_frames(34)
					await snap(w,path,b.address+"-stairs-"+str(idx))
				p.scripted_input=false
			return
		if "halls" in w.args:
			for row in w.street.plan.yards:
				var b=row[2]
				if not b is HallHouse:continue
				for i in b.shots.size():
					var shot=b.shots[i]
					var eye=b.to_global(Vector3(shot[1],shot[2],shot[3]))
					var aim=b.to_global(Vector3(shot[4],shot[5],shot[6]))
					pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
					for h in [930,1260]:
						w.set_hour(h)
						await snap(w,path,b.address+"-%d-%04d"%[i,h])
			return
		if "gates" in w.args:
			w.cycle_state()
			for entry in [["bridge",648,26,-90],["north",-44,-181,0],["edge",100,21,90],["mill",-233,26,-90],["south",38,203,0]]:
				var back=Vector3.BACK.rotated(Vector3.UP,deg_to_rad(entry[3]))
				var aim=Vector3(entry[1],.91,entry[2])
				var eye=aim+back*9.4+Vector3.UP*.73
				pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
				for h in [480,1260]:
					w.set_hour(h)
					await snap(w,path,entry[0]+"-%04d"%h)
			return
		if "aftermath" in w.args:
			w.set_hour(1005)
			for row in w.street.plan.yards:
				var b=row[2]
				if not b.address in preload("homestead.gd").LOTS:continue
				if "all" not in w.args and b.address not in ["Mill-0","Elm-1","Elm-2","Elm-3","Ridge-6","Oak-1","Ridge-7","Park-2","Six-4","Elm-5"]:continue
				var eye=b.to_global(Vector3(-2.18,2.14,b.depth+9.6))
				var aim=b.to_global(Vector3(-.81,1.31,b.depth))
				pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
				for season in ["clean","after"]:
					if w.street.plan.market.aged!=(season=="after"):w.cycle_state()
					await snap(w,path,b.address+"-"+season)
			return
		if "lawns" in w.args:
			for key in ["elm","driver","mill_edge","laurel_walk","ridge_walk","traverse","elm_gate"]:
				var marks={"mill_edge":[-255,2.,17.,-236,1.1,12.],"laurel_walk":[-287,1.71,89.,-256,1.02,106.],"ridge_walk":[-55,2.5,-350,-75,1.,-370],"traverse":[-200,44,122,-202,0,171],"elm_gate":[-182,1.65,149,-167,.48,166]}
				pose(w,marks.get(key,SPOTS.get(key)))
				for h in [480,930]:
					w.set_hour(h)
					await snap(w,path,key+"-%04d"%h)
			return
		if "gardens" in w.args:
			for row in w.street.plan.yards:
				var b=row[2]
				if not b.address in preload("homestead.gd").LOTS:continue
				if "select" in w.args and b.address not in w.args:continue
				var eye=b.to_global(Vector3(-3.,4.8,-15.))
				var aim=b.to_global(Vector3(.0,.92,-b.depth-1.36))
				pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
				w.set_hour(930)
				await snap(w,path,b.address+"-garden")
			return
		if "motors" in w.args:
			for row in w.street.plan.yards:
				var b=row[2]
				if b.spec[7]!="car":continue
				for mark in [["curb",11.,3.1,21.,2.,2.,1.],["apron",b.width+4.,1.56,b.depth+5.,b.width+1.8,1.47,b.depth],["inside",b.width+1.24,1.63,b.depth-2.,b.width+1.8,1.,b.depth-6.1],["eave",b.width+5.,6.54,b.depth+1.,b.width+.1,3.,b.depth-1.2]]:
					var eye=b.to_global(Vector3(mark[1],mark[2],mark[3]))
					var aim=b.to_global(Vector3(mark[4],mark[5],mark[6]))
					pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
					w.set_hour(930)
					await snap(w,path,b.address+"-"+mark[0])
					if mark[0]=="inside":
						w.set_hour(1260)
						await snap(w,path,b.address+"-late")
			return
		if "parlors" in w.args:
			for row in w.street.plan.yards:
				var b=row[2]
				if not b.address in ["Ridge-4","Oak-5","Elm-5"]:continue
				for view in [[6.,5.,19.],[-8.,1.73,15.],[-13.,9.,19.]]:
					var eye=b.to_global(Vector3(view[0],view[1],view[2]))
					var aim=b.to_global(Vector3(0,2.2,0))
					pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
					w.set_hour(930)
					await snap(w,path,b.address+"-"+str(int(view[1])))
				if b.address=="Ridge-4":
					for h in [480,1260]:
						var eye=b.to_global(Vector3(-2.02,1.52,5.29))
						var aim=b.to_global(Vector3(-5.94,.92,7.88))
						pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
						w.set_hour(h)
						await snap(w,path,"tea-"+str(h))
			return
		if "sitting" in w.args:
			for row in w.street.plan.yards:
				var b=row[2]
				if not b.address in b.LOTS or ("all" not in w.args and b.address not in w.args):continue
				w.teleport(row[1].x,row[1].y)
				await wait_frames(6)
				for item in b.furniture_rows:
					if item.id!="creek.table" or item.slot!="lounge":continue
					for detail in [false,true]:
						var eye=b.to_global(item.frame*(Vector3(.125,1.183,.681) if detail else Vector3(.476,1.361,1.493)))
						var aim=b.to_global(item.frame*(Vector3(-.094,.485,0) if detail else Vector3(0,.594,-.172)))
						pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
						for hour in ([930,1260] if "hours" in w.args else [930]):
							w.set_hour(hour)
							await snap(w,path,b.address+("-top-" if detail else "-room-")+str(hour))
			return
		if "basins" in w.args:
			w.set_hour(930)
			for row in w.street.plan.yards:
				var b=row[2]
				if not b.address in b.LOTS or ("all" not in w.args and b.address not in w.args):continue
				w.teleport(row[1].x,row[1].y)
				await wait_frames(5)
				for item in b.furniture_rows:
					if item.id!="creek.kitchen":continue
					if "door_art" in w.args:
						var close=b.to_global(item.frame*Vector3(-1.566,1.53,1.941))
						var latch=b.to_global(item.frame*Vector3(-1.974,1.271,.434))
						pose(w,[close.x,close.y,close.z,latch.x,latch.y,latch.z])
						await wait_frames(10)
						await snap(w,path,b.address)
						continue
					basin_pose(w,b,item)
					await snap(w,path,b.address)
			return
		if "panes" in w.args:
			w.set_hour(930)
			for row in w.street.plan.yards:
				var b=row[2]
				if b.address not in w.args:continue
				var g=b.address in ["Ridge-7","Six-4"]
				var target=Vector3(1.72-b.width,4.7,b.depth-.07) if g else Vector3(b.width,1.54,2.64-b.depth)
				var eyes=[Vector3(-2.235,4.87,3.674),target+Vector3(-1.,.27,5.)] if g else [Vector3(b.width-3.68,1.62,1.607-b.depth),Vector3(b.width+.947,1.57,.629)]
				if b.address=="Laurel-4":eyes[1]=target+Vector3(3.,.21,-1.67)
				if b.address=="Six-3":
					target=Vector3(-b.width,2.37,0)
					eyes=[Vector3(-b.width-3.29,2.19,3.4)]
				for idx in eyes.size():
					var eye=b.to_global(eyes[idx])
					var aim=b.to_global(target)
					pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
					await snap(w,path,b.address+"-"+str(idx))
			return
		if "eaves" in w.args:
			if "outbreak" in w.args:w.cycle_state()
			for row in w.street.plan.yards:
				var b=row[2]
				if b.address not in w.args:continue
				var marks={"cross":[6.,5.,19.,0.,2.3,0.],"door":[-6.,1.72,14.,0.,2.37,0.],
					"rear":[-13.,6.,-17.,0.,2.34,0.],"lot":[17.,17.,13.,0.,1.65,0.],
					"sitting":[2.1,1.46,b.depth+3.41,4.44,.713,b.depth+.776],
					"beam":[.12,1.61,b.depth+3.64,.0,2.88,b.depth+.64],
					"right":[11.,2.8,14.,3.,2.8,1.]}
				if b.address=="Ridge-3":
					marks["wrap"]=[-12.91,4.8,13.34,-4.8,2.27,4.2]
					marks["stitch"]=[-6.89,1.53,1.18,-6.67,1.82,8.32]
				if b.address=="Elm-9":
					marks["loft"]=[6.33,7.15,8.9,1.86,5.3,2.89]
					marks["ridge"]=[-4.53,6.56,4.88,-.14,5.54,2.31]
				if b.address in ["Six-3","Park-1"]:
					marks["flue"]=[b.spec[8]*(b.width+8.),3.29,2.56,b.spec[8]*b.width,2.72,0.]
					marks["porch"]=[b.entrance,1.66,b.depth+5.253,b.entrance,2.,b.depth]
					marks["rearway"]=[-.26,3.26,-15.7,0.,2.62,-1.]
				if b.address=="Ridge-1":
					marks["score"]=[4.487,1.38,5.585,5.39,.91,5.583]
					marks["ceiling"]=[3.96,1.43,3.275,3.98,2.807,5.716]
					marks["ridge"]=[7.484,7.08,-5.69,4.1,5.18,-.22]
					marks["spinet"]=[2.385,1.46,5.369,5.622,.816,5.612]
					marks["lounge"]=[1.193,1.55,3.854,4.732,1.18,5.789]
					marks["peak"]=[8.3,5.476,12.626,4.12,4.11,6.715]
				if b.address=="Six-2":
					marks["peak"]=[5.01,6.984,10.401,1.29,4.732,4.843]
				if b.address in ["Oak-3","Elm-2","Ridge-5","Park-3"]:
					marks["pavilion"]=[-11.86,5.91,10.311,-2.14,3.258,5.46]
					marks["under"]=[1.984,1.546,b.depth+4.372,-1.96,2.026,b.depth+1.103]
					marks["peak"]=[-5.287,9.85,13.113,-2.7,4.33,b.depth]
					marks["guest"]=[-2.647,1.47,1.806,-4.,1.37,b.depth]
				if b.address=="Oak-3":
					marks["quilt"]=[-3.724,1.635,4.387,-4.094,.942,6.331]
				if b.address=="Oak-2":
					marks["alcove"]=[-2.632,1.62,1.46,-5.71,1.244,5.76]
					marks["wardrobe"]=[-2.6,1.673,5.89,-5.99,1.6,.55]
				if b.address=="Elm-4":
					marks["sitting"]=[-.746,1.28,b.depth+2.22,-3.305,.814,b.depth+.77]
					marks["joint"]=[14.35,4.86,-6.21,5.51,3.294,-.98]
					marks["parlor"]=[1.61,1.655,.695,3.91,1.08,5.43]
				if "crown_clearance" in w.args:
					marks={"gutter":[-13.,3.65,9.,-5.,3.6,8.],"porch":[-.5,1.62,b.depth+2.96,-7.,3.2,8.],
						"corner":[-9.45,9.,16.,-5.,2.55,7.],"walk":[-5.3,1.6,18.,-3.9,2.48,6.]}
				for angle in marks:
					var view=marks[angle]
					var eye=b.to_global(Vector3(view[0],view[1],view[2]))
					var aim=b.to_global(Vector3(view[3],view[4],view[5]))
					pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
					for m in ([480,930,1050,1260] if "hours" in w.args else [930]):
						w.set_hour(m)
						await snap(w,path,b.address+"-"+angle+"-%04d"%m)
			return
		if "fronts" in w.args:
			if "originals" in w.args:
				for i in [0,1,2,9]:
					var home=w.street.plan.homes[i]
					var eye=home.to_global(Vector3(6.,5.,19.))
					var aim=home.to_global(Vector3(0.,2.2,0.))
					pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
					w.set_hour(930)
					await snap(w,path,("Legacy-%d-street"%i))
				return
			for row in w.street.plan.yards:
				var b=row[2]
				if b.address not in b.LOTS or ("all" not in w.args and not b.address.begins_with(w.args[w.args.find("fronts")+1])):continue
				if "border" in w.args and not (b.address in w.valley.flora.borders.PLANS or b.address in w.valley.flora.borders.TREES):continue
				for view in [[6.,5.,19.],[-6.,1.73,14.]]:
					var eye=b.to_global(Vector3(view[0],view[1],view[2]))
					var aim=b.to_global(Vector3(0,2.2,0))
					pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
					w.set_hour(930)
					await snap(w,path,b.address+("-street" if view[0]>0 else "-porch"))
			return
		if "facades" in w.args:
			await review_homes(w,path)
			return
		w.set_camera(4)
		w.set_hour(720)
		await snap(w,path,"County-clean" if "maponly" in w.args else "atlas-clean")
		w.get_node("Interface").show()
		w.hud.get_parent().hide()
		w.readout.hide()
		await snap(w,path,"County" if "maponly" in w.args else "atlas")
		w.hud.get_parent().show()
		w.readout.show()
		w.get_node("Interface").hide()
		if "maponly" in w.args:return
		for key in SPOTS:
			pose(w,SPOTS[key])
			for h in ([930] if "quick" in w.args else [390,480,720,930,1050,1260,0] if key in ["town","farm","shops","timber","elm","station","dairy","pond"] else [480,1050]):
				w.set_hour(h)
				await snap(w,path,key+"-%04d"%h)
		for i in [0,3,6,10,11,13,15,17,18,20]:
			var a=w.PLACES.values()[i]
			w.teleport(a[0],a[1])
			w.set_hour(760)
			await wait_frames(28)
			await snap(w,path,"Jade-%02d"%i)
		w.cycle_state()
		w.teleport(-43,28)
		w.set_hour(1050)
		await wait_frames(24)
		await snap(w,path,"after")
		w.cycle_state()
		w.teleport(157,14)
		w.set_hour(930)
		await wait_frames(21)
		w.get_node("Interface").show()
		await snap(w,path,"controls")


func garden_view(w,key):
	for row in w.street.plan.yards:
		var house=row[2]
		if house.address!=key:continue
		if "fabric" in w.args:
			var rear=house.to_global(Vector3(-3.,4.8,-15.))
			var aim=house.to_global(Vector3(.0,.92,-house.depth-1.36))
			return [rear.x,rear.y,rear.z,aim.x,aim.y,aim.z]
		var eye=house.to_global(Vector3(6.,5.,19.))
		var aim=house.to_global(Vector3(0,2.2,0))
		return [eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
	assert(false,"Missing yard "+key)
	return []

func basin_pose(w,b,item):
	var eye=b.to_global(item.frame*Vector3(.178,1.72,2.612))
	var aim=b.to_global(item.frame*Vector3(-.356,1.398,-.453))
	pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])

func measure(w,path):
	var vp=w.get_viewport()
	var rid=vp.get_viewport_rid()
	var r={}
	var player=w.street.player
	var route=[
	 ["town",-43,27,1.,0.,false],["mill",624,25,1.,0.,false],["north",-46,-214,0.,1.,false],
	 ["wood",214,-124,0.,-1.,false],["farm",144,15,0.,-1.,false],
	 ["meadow",610,450,.7,.7,false],["elm",-180,149,0.,1.,false],
	 ["jump",243,25,1.,0.,true],["up",235,56,.56,.78,false],["market",-22,1,0.,-1.,false],
	 ["forest",334,-69,-.91,-.36,false],["down",242,65,-.56,-.78,false],["bank",219,-119,0.,-1.,false],["corn",378,12,0.,-1.,false],["border",1093,24,1.,0.,false],["home",55.5,31.,0.,1.,false],["ford",665,390,1.,0.,false]]
	if w.mode!="World":route=[route[4],route[8],route[10]]
	if "bench_lights" in w.args:
		# Separate the cost of direct light from that of the bench geometry.
		# Alternate short samples so GPU clock changes affect both groups.
		for pose_name in ["shade","avenue"]:
			pose(w,GREEN_WALK[pose_name])
			w.set_hour(1180)
			await wait_frames(140)
			var on=[]
			var off=[]
			for i in 28:
				var active=i%4 in [0,3]
				for lamp in w.street.plan.path_lamps:lamp.visible=active
				await wait_frames(3)
				if w.street.plan.path_lamps[0].visible!=active:
					push_error("Light reset during benchmark")
					return
				for j in 20:
					await RenderingServer.frame_post_draw
					var t=RenderingServer.viewport_get_measured_render_time_gpu(rid)
					if active:on.append(t)
					else:off.append(t)
			on.sort()
			off.sort()
			print("LAMP ",pose_name," off on median / p95 ",[off[139],on[139],off[265],on[265]])
		return
	if "perf" in w.args:
		var shots=["town","farm","forest","elm","timber","station","dairy","meadow","night","travel"]
		var crowns="crowns" in w.args
		if crowns:shots=["pasture","pine","hardwood","birch","fork","rise"]
		var county_edge="edge_speed" in w.args
		if county_edge:shots=["brink","west","ridge","bank","oxbow"]
		if "grain" in w.args:
			crowns=true
			shots=["corn","stands","long","wheat","oakes","hyde","willow","rolls"]
		if "skyline" in w.args:shots=SKYLINE.keys()
		if "ascend" in w.args:shots=["hill","town"]
		if "pine_ascent" in w.args:shots=["slope","rim"]
		if "lampspeed" in w.args:
			shots=LANTERN.keys()
			w.cycle_state()
		var mercury="mercurybench" in w.args
		if mercury:shots=["walk","mill","route","high","station","ridge"]
		if "row_speed" in w.args:shots=["drive","west","south","silo"]
		if "poolbench" in w.args:shots=["pier","lily","oxbow","ford","deck","narrows","spill","open"]
		if "poolbench" in w.args and "select" in w.args:
			shots=STILL.keys().filter(func(tag):return tag in w.args)
		var tuft="leafspeed" in w.args
		var jade_fans=tuft and "jade_delta" in w.args
		if jade_fans:shots=["pines","fir","green","apple","scrub","maple","tight"] if "rim_speed" in w.args else ["bend","wild","tight","pine"]
		elif tuft:shots=["ledge","lip","shelf"] if "cutbank" in w.args else ["grass","step","loam"]
		if "wilds" in w.args:shots=["lane","tide","patch","crest"]
		if "gardenspeed" in w.args:shots=["Laurel-2","Elm-9","Ridge-4","Mill-0"]
		if "gardenspeed" in w.args and "fabric" in w.args:shots=["Elm-7","Park-3","Ridge-3"]
		var ford="shoal_speed" in w.args
		var fit_doors="basins" in w.args
		if fit_doors:shots=["Mill-1","Elm-2","Six-1"]
		if ford:shots=["idle","walk","run"]
		if "timberspeed" in w.args:shots=["ridge_log","axe","foot","reeds"]
		if "park_speed" in w.args:
			shots=["back_track","lawn","avenue"] if "sill_run" in w.args else ["shade","porch","strip","avenue","east","walk"]
		if "park_speed" in w.args and "bed_speed" in w.args:shots=["bowen","dunbar","six_wide","oak_wide","back_track"]
		if "lane_speed" in w.args:shots=["maple","sill","block","terrace","supper","lanterns"]
		if "lane_speed" in w.args and "oak_speed" in w.args:shots=["orchard_north","north_fence","rolling","elm_eye","gate_eye","lanterns"]
		var roof_run="lane_speed" in w.args and "roof_run" in w.args
		if roof_run:shots=["lanterns"]
		if "air_speed" in w.args:shots=COUNTER_WALK if "glass_walk" in w.args else ["fir"] if "fir_hold" in w.args else FOG_WALK.keys()
		if "curb_speed" in w.args:shots=["post","walk","high","cross","mail"]
		if "mill_cost" in w.args:
			shots=["corner","rear","parking","front","walk","bay"]
			if "wash_cost" in w.args:shots=["branch","basin","fan","feet","swale","brook"]
			if "elm_cost" in w.args:shots=["elm_strip","mann","mann_jade","webb_foot","webb_yard","boyd_foot"]
			if "upper_cost" in w.args:shots=["wells_front","sloan_gate","sloan_path","tricycle","laurel_view","steps_tall","upper_wade","upper_shingle","steps_bar"]
			if "reed_cost" in w.args:shots=["reed_park","derby","reed_jade","reed_glen","reed_water","reed_ford"]
			if "station_cost" in w.args:shots=["sv_aerial","sv_civic","sv_dusk","sv_watch","sv_apron","sv_front","sv_fork","sv_motor","sv_roof","sv_link","sv_staff","sv_wash"]
			if "hemlock_cost" in w.args:shots=["hem_meadow","hem_cross","hem_hill","hem_fly","hem_wide","hem_honey","hem_fan","hem_needle","hem_cutbank"]
			if "bow_cost" in w.args:shots=["bow_sky","bow_point","bow_swale","bow_bar","bow_gap","bow_pond","bow_loop","bow_beach"]
			if "distant_cost" in w.args:shots=["dawn_west","dawn_east","dawn_cattle","dawn_terrace","dawn_flight","dawn_oblique","reed_water","street_ref"]
			if "link_cost" in w.args:shots=["cove_post","cove_mill","cove_foot","cove_zebra","cove_gate","cove_head"]
			if "pike_cost" in w.args:shots=["street_ref","pike_truck","pike_walk","pike_shop","pike_slide","pike_return"]
			if "pine_cost" in w.args:shots=["pine_hollow","pine_guest","pine_room","pine_walk","pine_park","pine_lane"]
			if "briar_cost" in w.args:shots=["briar_tower","briar_eye","briar_scale","briar_bill","briar_jade","briar_park"]
			if "glade_cost" in w.args:shots=["knob_gap","knob_mist","knob_brook","knob_spring","knob_sip","knob_east"]
			if "clinic_cost" in w.args:shots=["clinic_strip","clinic_entry","clinic_foot","clinic_park","sheriff_row","ambulance_canopy","ambulance_jade","green_front","green_jade","clinic_north"]
			if "east_cost" in w.args:shots=["street_ref","pump_jade","garage_eye","post_apron","east_walk","postal_dispatch"]
		if "sprint" in w.args:shots=["travel","boost"]
		if "narrow" in w.args:w.valley.frame_budget_usec=640
		if w.mode!="World":shots=["dairy","forest","farm"]
		for key in shots:
			var entry=MILL_BLOCK[key] if "mill_cost" in w.args else GREEN_WALK[key] if "park_speed" in w.args else BLUE_HOUR[key] if "lane_speed" in w.args else [] if "air_speed" in w.args else CURBS[key] if "curb_speed" in w.args else [] if fit_doors or tuft or county_edge else MILL_WALK[key] if "row_speed" in w.args else [] if ford or "timberspeed" in w.args else wild_view(w,key) if "wilds" in w.args else garden_view(w,key) if "gardenspeed" in w.args else STILL[key] if "poolbench" in w.args else MERCURY[key] if mercury else [] if "lampspeed" in w.args else SKYLINE[key] if "skyline" in w.args or "pine_ascent" in w.args else treeline(w,key) if crowns else SPOTS["town" if key=="night" else "driver" if key in ["travel","boost"] else key]
			if "mill_cost" in w.args:
				mill_camera(w,key)
				w.set_hour(1260 if "dark" in w.args else 930)
			elif "lane_speed" in w.args or "park_speed" in w.args:
				pose(w,entry)
				w.set_hour(1180)
			elif "air_speed" in w.args:
				if "glass_walk" in w.args:counter_camera(w,key)
				else:fog_camera(w,key)
				if "wide_fog" in w.args:
					w.street.zoom=2.7
					w.street.pitch=.48 if key in ["grove","fir","lawn"] else asin(.6)
				w.set_hour(990 if "canopy" in w.args else 1260)
			elif county_edge:
				for mark in WOODLOT:
					if mark[0]==key:pose(w,woodlot_view(w,mark))
				w.set_hour(930)
			elif jade_fans:
				for view in JADE_FANS+RIM_VIEWS:
					if view[0]==key:jade_grass_view(w,view)
			elif tuft and "cutbank" in w.args:
				var spot={"ledge":[274.5,12.,-135.,264.5,7.8,-135.],
					"lip":[261.5,3.72,-136.,251.5,-1.98,-135.],
					"shelf":[254.4,4.98,-130.88,257.6,-4.82,-140.88]}[key]
				pose(w,spot)
				w.set_hour(720)
			elif tuft:
				var spot={"grass":[619.26,420.2,618.3,421.94,.85,-.71],"step":[621.,420.,618.,425.,1.24,-.11],"loam":[-211.53,-421.9,-214.28,-426.48,1.384,-.455]}[key]
				var eye=w.valley.ground(spot[0],spot[1])+spot[4]
				var length_xz=Vector2(spot[0]-spot[2],spot[1]-spot[3]).length()
				pose(w,[spot[0],eye,spot[1],spot[2],eye+spot[5]*length_xz,spot[3]])
				w.set_hour(720)
			elif fit_doors:
				for lot in w.street.plan.yards:
					var b=lot[2]
					if b.address!=key:continue
					w.teleport(lot[1].x,lot[1].y)
					await wait_frames(8)
					for item in b.furniture_rows:
						if item.id=="creek.kitchen":basin_pose(w,b,item)
					break
				w.set_hour(930)
			elif ford:
				w.teleport({"idle":682.,"walk":679.,"run":675.}[key],390.)
				w.street.orbit=.69
				w.street.zoom=.45
				w.set_hour(720)
			elif "timberspeed" in w.args:
				var view={"ridge_log":[-220.,-446.,7.25,-.93],"axe":[-211.53,-421.9,1.49,-.52],
					"foot":[-237.,-475.,4.61,-.69],"reeds":[667.,46.,6.,-.89]}[key]
				var y=w.valley.ground(view[0],view[1])+view[2]
				pose(w,[view[0],y,view[1],view[0]-.43,y+view[3],view[1]-1.])
				w.set_hour(930)
			elif "lampspeed" in w.args:
				at_lamp(w,key)
				w.set_hour(1260)
			else:
				pose(w,entry)
				if "poolbench" in w.args and "pool_hours" in w.args:
					w.set_hour({"pier":390,"lily":390,"oxbow":390,"ford":1050,"deck":480,
						"narrows":1140,"spill":720,"open":0}.get(key,720))
				else:w.set_hour(1260 if mercury or key=="night" else 720)
			await wait_frames(60)
			if ford:
				w.street.player.scripted_input=true
				w.street.player.requested_run=key=="run"
				w.street.player.requested_direction=Vector2.ZERO if key=="idle" else Vector2.RIGHT
			var times=[]
			var last=Time.get_ticks_usec()
			var running=key in ["travel","boost"]
			for i in (1200 if roof_run else 1000 if running or "fir_hold" in w.args else 300):
				if "pine_ascent" in w.args:w.fly.y=80.+460.*sin(PI*i/299.)
				if "ascend" in w.args:
					w.fly.y=34.+545.*sin(PI*i/299.)
				if key=="travel":w.fly.x+=.72
				if key=="boost":w.fly.x=-248.+absf(fposmod(i*5.+1200.,2400.)-1200.)
				await RenderingServer.frame_post_draw
				var tick=Time.get_ticks_usec()
				var row=[(tick-last)*.001,RenderingServer.viewport_get_measured_render_time_cpu(rid),RenderingServer.viewport_get_measured_render_time_gpu(rid)]
				last=tick
				for group in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
					for field in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
						row.append(vp.get_render_info(group,field))
				row.append(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.)
				for field in [RenderingServer.RENDERING_INFO_VIDEO_MEM_USED,RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED]:
					row.append(RenderingServer.get_rendering_info(field)/1048576.)
				row.append(w.valley.last_stream*.001)
				if running:
					var here=Vector2i(floori(w.fly.x/50.),floori(w.fly.z/50.))*50
					row.append(int(not w.valley.hits.has(here)))
					row.append(int(w.valley.pending.has(here)))
					row.append(w.valley.pending.size())
					row.append(w.valley.queue.size())
					row.append(w.valley.flora.waiting.size())
				times.append(row)
			if ford:
				w.street.player.requested_direction=Vector2.ZERO
				w.street.player.scripted_input=false
				print("Shoal ",key," ",w.street.player.position," ",w.wading.events)
			r[key]=times
			print("BENCH ",key," ",times.back())
		FileAccess.open(path+"/perf"+w.mode+".json",FileAccess.WRITE).store_string(JSON.stringify(r))
		return
	var recording="film" in w.args
	var photo=0
	for seg in route:
		if recording and not seg[0] in ["farm","mill","wood","town","elm","meadow"]:continue
		w.teleport(seg[1],seg[2])
		w.street.zoom=.61
		if recording:w.street.orbit=2.36 if seg[0]=="town" else .55
		w.set_hour(480 if seg[0] in ["farm","elm"] else 1040 if seg[0] in ["wood","town"] else 930)
		await wait_frames(25)
		var start=player.position
		player.scripted_input=true
		player.requested_run=seg[0] not in ["down","bank"]
		player.requested_direction=Vector2(seg[3],seg[4]).normalized()
		var air=0
		var peak=0.
		var drop=0.
		var old=start
		var n=176 if recording else (810 if seg[0] in ["mill","north"] else 470 if seg[0] in ["wood","ford"] else 160)
		for j in n:
			player.requested_jump=seg[5] and j==45
			await w.get_tree().physics_frame
			if not player.is_on_floor():air+=1
			peak=maxf(peak,player.position.y-start.y)
			drop=maxf(drop,old.y-player.position.y)
			old=player.position
			if recording and j%2==0:
				await RenderingServer.frame_post_draw
				preload("review_color.gd").capture(vp).save_jpg(path+"/film/%04d.jpg"%photo,.9)
				photo+=1
		player.scripted_input=false
		player.requested_direction=Vector2.ZERO
		var result=[start,player.position,snappedf(start.distance_to(player.position),.01),air,peak,drop]
		print("MOVE ",seg[0]," ",result)
		r[seg[0]]=result
	FileAccess.open(path+"/walk"+w.mode+".json",FileAccess.WRITE).store_string(JSON.stringify(r))


func audit(w,path):
	var p=w.street.player
	var checks={}
	for loc in w.PLACES:
		var a=w.PLACES[loc]
		w.teleport(a[0],a[1])
		for i in 41:await w.get_tree().physics_frame
		var results=[p.is_on_floor(),p.position,p.position.y-w.valley.ground(a[0],a[1]),w.valley.near.size(),w.valley.flora.active.size()]
		print("AUDIT ",loc," ",results)
		checks[loc]=results
	for row in w.street.plan.yards:
		var approach=row[2].to_global(Vector3(0,0,10))
		w.teleport(approach.x,approach.z)
		for i in 16:await w.get_tree().physics_frame
		var b=w.street.plan.pool[row[3]]
		checks[row[0]]=[p.is_on_floor(),b.visible and b.active and b.fitted and b.address==row[0], p.position]
		if not p.is_on_floor() or not b.visible:print("REVISIT ",row[0]," ",p.position)
	w.teleport(157,14)
	w.cycle_state()
	await wait_frames(6)
	w.teleport(-180,163)
	await wait_frames(8)
	assert(w.street.plan.market.aged and w.street.plan.outbreak.visible)
	w.cycle_state()
	w.teleport(0,25)
	w.set_camera(3)
	w.fly=Vector3(-19,0,0)
	w.street.zoom=1.14
	w.set_hour(720)
	await snap(w,path,"district")
	FileAccess.open(path+"/audit.json",FileAccess.WRITE).store_string(JSON.stringify(checks))
	print("AUDIT END ",checks.size())

func review_homes(w,path):
	for row in w.street.plan.yards:
		var house=row[2]
		var step=house.to_global(Vector3(house.entrance,0,10.5))
		w.teleport(step.x,step.z)
		w.set_hour(930)
		await wait_frames(8)
		for i in [0,1]:
			var eye=house.to_global(Vector3(6,5,19) if i==0 else Vector3(house.entrance,1.59,house.depth-1.3))
			var aim=house.to_global(Vector3(0,2.2,0) if i==0 else Vector3(house.width-2.,1.,1.))
			pose(w,[eye.x,eye.y,eye.z,aim.x,aim.y,aim.z])
			await snap(w,path,row[0]+("-street" if i==0 else "-room"))

# Alternate within the same process to limit shader warmup and clock drift.
func compare_contacts(w,path):
	var rid=w.get_viewport().get_viewport_rid()
	var field_test="field_pair" in w.args
	var shaders=[w.valley.mat.shader,w.valley.park.shader]
	var shots={"park":[-159,77,-48,-159,0,-106],"base":[-159,1.62,-76,-159,1.,-102]}
	for key in (["town","park","base","night"] if field_test else ["town","elm","yard","night"]):
		if shots.has(key):pose(w,shots[key])
		else:pose(w,[-260,4.8,189,-257,.9,181] if key=="yard" else SPOTS["town" if key=="night" else key])
		w.set_hour(1260 if key=="night" else 930)
		await wait_frames(60)
		var sample=[[[],[],[]],[[],[],[]]]
		for i in [0,1,1,0,1,0,0,1]:
			if field_test:w.valley.park.shader=shaders[i]
			else:w.valley.mat.set_shader_parameter("yard_shading",i==1)
			if sample[i][0].is_empty():await snap(w,path,key+"-"+str(i))
			await wait_frames(12)
			var last=Time.get_ticks_usec()
			for frame in 74:
				await RenderingServer.frame_post_draw
				var tick=Time.get_ticks_usec()
				sample[i][0].append((tick-last)*.001)
				sample[i][1].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				sample[i][2].append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
				last=tick
		for i in 2:
			var stats=[]
			for values in sample[i]:
				values.sort()
				stats.append([values[148],values[281],values[293]])
			print("PAIRED ",key," ",i," frame/gpu/cpu median p95 p99 ",stats)

# Fixed path through unmapped residential interiors first from above and then
# at street level. Track initial fittings separately from active shells.
func flyby(w,path):
	var vp=w.get_viewport()
	var rid=vp.get_viewport_rid()
	var results={}
	var homes=w.street.plan.yards
	for mode in ["atlas","high","street","repeat"]:
		if mode=="atlas":
			w.set_camera(4)
			w.atlas_zoom=8.
		else:
			pose(w,[-316,79 if mode=="high" else 2.,143,-275,1.,175])
		await wait_frames(32)
		var last=Time.get_ticks_usec()
		var data=[]
		for i in 460:
			w.fly.x=-316.+i
			w.fly.z=175. if mode=="atlas" else 158. if mode=="high" else 152.
			await RenderingServer.frame_post_draw
			var tick=Time.get_ticks_usec()
			var fitted=0
			var active=0
			for row in homes:
				if row[2].fitted:fitted+=1
				if row[2].active:active+=1
			data.append([(tick-last)*.001,RenderingServer.viewport_get_measured_render_time_cpu(rid),
				RenderingServer.viewport_get_measured_render_time_gpu(rid),
				vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				fitted,active,w.valley.last_stream*.001,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.])
			last=tick
		results[mode]=data
	FileAccess.open(path+"/flight.json",FileAccess.WRITE).store_string(JSON.stringify(results))

# Matched shots. Keep fly poses independent of Jade's last compass heading.
# Pick the closest *rendered* piece rather than relying on CP12 seeds.
func timber(w,path):
	var flora=w.valley.flora
	var targets=[["ravine",-220,-446,13],["broken",-235,-475,13],["bark",-212,-410,13],
			["bend",-211,-420,16],["top",-244,-508,16],["lower",-175,-353,16]]
	if "fungi" in w.args:
		targets=[targets[0],["saddle",-254.5,-423.5,13],["flank",-208.5,-452.5,16]]
	for mark in targets:
		var key=Vector2i(floori(mark[1]*.02),floori(mark[2]*.02))*50
		var group=[{},0,0]
		for i in 5:flora.seed_strip(key,group)
		var target=Vector2(mark[1],mark[2])
		var nearest=INF
		var tr=Transform3D()
		for piece in group[0].get(mark[3],[]):
			var dist=Vector2(piece.origin.x,piece.origin.z).distance_to(target)
			if "fungi" in w.args:
				var patch_id=flora.fruiting(mark[3],piece.origin)
				var x=.38 if patch_id==2 else -.817 if mark[3]==13 else .084
				var near=piece*Vector3(x,.0,.6)
				if w.valley.ground(near.x,near.z)>piece.origin.y+.05:continue
			if dist<nearest:
				nearest=dist
				tr=piece
		if nearest==INF:continue
		var c=tr.origin+Vector3.UP*.206
		var patch=flora.fruiting(mark[3],tr.origin)
		print("Bracket ",mark[0]," ",patch)
		var eyes=[Vector3(1.96,.99,1.82),Vector3(-.93,2.61,1.324)] if mark[3]==13 else [Vector3(.71,.66,.83),Vector3(-.94,1.52,-.53)]
		if "fungi" in w.args:
			c=tr*Vector3((.38 if patch==2 else -.817) if mark[3]==13 else .084,.217,.231)
			eyes=[Vector3(.143,.26,.408),Vector3(-.156,-.079,.336)]
		for i in eyes.size():
			var eye=c+tr.basis.orthonormalized()*eyes[i]
			pose(w,[eye.x,eye.y,eye.z,c.x,c.y,c.z])
			await wait_frames(16)
			# Look beneath the 62 cm gameplay fly-camera floor only in this macro study.
			if "fungi" in w.args:
				w.manual=true
				w.camera.global_position=eye
			for m in ([480,930,1050] if "hours" in w.args else [930]):
				w.set_hour(m)
				await snap(w,path,"%s-%d-%04d"%[mark[0],i,m])
			w.manual=false

# The same projection reached from above and below. A whole patch can
# persist on ascent but fail to appear on descent due to distance hysteresis.
func cover_height(w,path):
	var field=w.valley.flora.viewer
	if not field or not field.blades:
		push_error("cover_height requires local ground cover")
		return
	still_grass(field,true)
	if "steady_band" in w.args:
		await steady_band(w,path)
		field.set_process(true)
		return
	pose(w,[617.,31.,411.,617.,3.,410.9])
	w.set_hour(720)
	await wait_frames(32)
	w.manual=true
	var above={}
	var samples=[34,46,54,61,72,78,83,88,93,98,103,108,115,124,138]
	for pass_id in 2:
		w.camera.position=Vector3(617.,151. if pass_id else 15.,411.)
		await wait_frames(10)
		for h in samples:
			w.camera.position=Vector3(617.,h+5.,411.)
			await wait_frames(6)
			var image=w.get_viewport().get_texture().get_image()
			if h in [46,54,61,72,78,88,98,108]:
				image.save_jpg(path+("/down" if pass_id else "/up")+str(h)+".jpg",.95)
			image.resize(480,270,Image.INTERPOLATE_BILINEAR)
			image.convert(Image.FORMAT_L8)
			var pixels=image.get_data()
			if not pass_id:
				above[h]=pixels
				continue
			var before=above[h]
			var err=0
			var count=0
			for j in pixels.size():
				var change=absi(pixels[j]-before[j])
				err+=change
				count+=int(change>=12)
			print("GRASS BAND ",h," ",snappedf(float(err)/pixels.size(),.01)," ",snappedf(float(count)*100./pixels.size(),.01))
		samples.reverse()
	w.manual=false
	field.set_process(true)

# Remove parallax from a vertical sweep. At constant ground footprint a
# jump in the retired grass count shows up as a local luminance spike.
func steady_band(w,path):
	pose(w,[589.,48.,438.,589.,0.,437.97])
	w.set_hour(720)
	await wait_frames(26)
	w.manual=true
	w.camera.set_orthogonal(68.,.1,600.)
	w.camera.basis=Basis(Vector3.RIGHT,-PI/2.)
	await wait_frames(12)
	var last=PackedByteArray()
	var series=[]
	var peak=0
	var at=0
	for i in 137:
		w.camera.position.y=43.+i*.55
		await RenderingServer.frame_post_draw
		var image=w.get_viewport().get_texture().get_image()
		if i in [12,41,63,80,99,112]:
			image.save_jpg(path+"/at"+str(i)+".jpg",.92)
		image.resize(320,180,Image.INTERPOLATE_BILINEAR)
		image.convert(Image.FORMAT_L8)
		var raw=image.get_data()
		if i:
			var jump=0
			for j in raw.size():
				jump+=int(absi(raw[j]-last[j])>12)
			series.append(jump)
			if jump>peak:
				peak=jump
				at=i
		last=raw
	series.sort()
	print("GRASS BAND steady 57600 median ",series[68]," p95 ",series[129]," p99 ",series[134]," peak ",peak," at ",at)
	w.manual=false

# Separate spatial alias review from timing. Read back only during this
# diagnostic. The second difference also includes genuine parallax/edges.
const RIM_VIEWS=[["pines",-426.,-514.,.88],["fir",-426.,-514.,.48],["green",331.,-69.,.72],
			["maple",-143.,142.,.62],["scrub",461.,261.,.72],["apple",142.,-38.,.7]]
const JADE_FANS=[["bend",257.,-132.,.61],["spur",240.,-129.,.61],["ford",268.,-133.,.88],
	["lawn",617.,420.,.61],["wild",617.,420.,.88],["tight",617.,420.,.38],
	["path",-211.53,-421.9,.72],["pine",-426.,-514.,.88]]

func jade_grass_view(w,view):
	w.teleport(view[1],view[2])
	w.street.zoom=view[3]
	w.street.orbit=PI*.5
	w.street.pitch=.73
	w.set_hour(720)

func ridge_scan(w,path):
	# Keep the camera and native sky shader. A second, ungraded pass
	# measures just the far edge without roofs, trees, fog or star points.
	pose(w,w.VIEWS[4][2])
	w.set_hour(1180)
	await wait_frames(25)
	await snap(w,path,"houses")
	w.manual=true
	var cam=w.camera
	var material=cam.environment.sky.sky_material
	var shader=Shader.new()
	var src=material.shader.code
	var needle="float back=1.-smoothstep(far_top-border,far_top+border,v.y);"
	assert(needle in src)
	shader.code=src.replace("void sky(){","void sky(){float edge=0.;").replace(needle,needle+" edge=back;").replace("COLOR=color;","COLOR=vec3(edge);")
	var outline=ShaderMaterial.new()
	outline.shader=shader
	outline.set_shader_parameter("hollows",3.)
	var plain=Environment.new()
	plain.background_mode=Environment.BG_SKY
	plain.sky=Sky.new()
	plain.sky.sky_material=outline
	cam.cull_mask=0
	cam.compositor=null
	cam.environment=plain
	cam.set_perspective(48.,.1,710.)
	var worst=0
	var flagged=0
	var measures=0
	for i in 6:
		cam.basis=Basis(Vector3.UP,TAU*i/6.)
		await wait_frames(5)
		var pic=w.get_viewport().get_texture().get_image()
		var last=-1
		var top=0
		for x in range(8,pic.get_width()-8):
			var lo=0
			var hi=pic.get_height()/2
			while hi>lo+1:
				var mid=(hi+lo)/2
				if pic.get_pixel(x,mid).r>.4:hi=mid
				else:lo=mid
			assert(hi>pic.get_height()/6 and hi<pic.get_height()/2-4)
			if last>=0:
				var jump=absi(hi-last)
				top=maxi(top,jump)
				if jump>=6:flagged+=1
				measures+=1
			last=hi
		print("ARC ",i," jump ",top)
		worst=maxi(top,worst)
	print("ARC peak ",worst," flags ",flagged," across ",measures)
	if flagged>0:push_error("Broken sky ridge at a shared lattice corner")

func fan_motion(w,path):
	var field=w.valley.flora.viewer
	if not field or not field.blades:
		if "sod_delta" not in w.args and "water_delta" not in w.args:
			push_error("fan_motion requires the local blade viewer")
			return
	else:still_grass(field)
	var views=[["meadow",617.,420.,1.76,.39],["trail",-211.53,-421.9,1.49,.52],
		["game",617.,420.,9.5,.91],["grass",619.26,420.2,.85,.69]]
	if "foot_delta" in w.args:
		for key in ["rill","straw","bank","pine"]:
			var pair=preload("turf_contact.gd").FRAMES[key]
			var name="pine_foot" if key=="pine" and "pine_delta" in w.args else key
			views.append([name,pair[0],pair[1],w.valley.ground(pair[0],pair[1])+1.44,.78,-.327,-1.])
	if "pine_delta" in w.args:
		views.append_array([["pine",-426.,-514.,1.57,.37],["hickory",-699.32,-370.05,1.58,1.25],
			["edge",331.73,-51.74,1.61,.94]])
	if "ledge_delta" in w.args:
		views.append_array([["ledge",274.5,-135.,12.,.42,-1.,0.],
			["lip",261.5,-136.,3.72,.57,-1.,.1],["shelf",254.4,-130.88,4.98,.98,.32,-1.]])
	if "sod_delta" in w.args:
		w.valley.show_nature(2)
		views=[["grass",634.5,404.,7.,3.25,0.,8.],
			["ford",274.5,-150.,10.,6.75,-3.,18.],
			["ridge",267.,-174.,19.,14.,5.,42.],
			["bank",-418.,-555.,63.,18.,6.,55.]]
	if "lens_delta" in w.args:
		# Identical passes through the lower crown. Move a fraction of a
		# metre on each side of the original eye point. No swaying.
		views=[]
		for mark in [["wood",326.,-71.,5.81,.88],["above",326.,-71.,6.44,.88],
			["pine",-426.,-514.,5.4,.54],["edge",331.73,-51.74,4.78,.69]]:
			views.append([mark[0],mark[1],mark[2],w.valley.ground(mark[1],mark[2])+mark[3],mark[4],-.327,-1.])
	if "broad_delta" in w.args:
		views=[]
		for item in [["brook",-897.0194,-1.08,-247.5009,.8371665],
			["bank",603.4451,-.08,-311.6371,.658094],["gold",771.7046,-1.58,216.4991,.726319]]:
			var t=item[4]
			views.append([item[0],item[1]+9.*t,item[3]+12.*t,item[2]+4.97*t,-.03*t,-9.*t,-12.*t])
		var spot=treeline(w,"hardwood")
		views.append(["copse",spot[0],spot[2],spot[1],spot[1]-spot[4],spot[3]-spot[0],spot[5]-spot[2]])
	if "orchard_delta" in w.args:
		views=[["fence",142.,-38.,2.,-1.,-9.,-14.],["pick",145.,-35.,1.6,-.52,4.,-4.],
			["branch",142.,-38.,2.64,-1.,-9.,-14.],["row",140.2,-39.,2.1,-.31,-.24,-1.]]
	if "apple_rise" in w.args:
		views=[["lane",120.,-36.,1.54,-.95,7.,-5.],["hedge",147.97,-36.37,1.54,-.87,-.97,-1.63],
			["shade",143.65,-38.,1.54,.16,-2.65,0.],["cut",142.,-38.,1.54,-1.,-9.,-14.]]
	if "jade_delta" in w.args:
		views=JADE_FANS
	var window="window_delta" in w.args
	if window:
		# Trunks and crowns in front of Jade. Concentrate the motion probe
		# around the silhouette, including the outer ring at close zoom.
		views=RIM_VIEWS
	var water="water_delta" in w.args
	if water:
		views=[["pier",390],["oxbow",390],["ford",1050],["open",0],["spill",720]]
	for view in views:
		if water:pose(w,STILL[view[0]])
		elif view.size()==4:
			jade_grass_view(w,view)
		else:
			var fixed=view.size()==7
			var y=view[3] if fixed else w.valley.ground(view[1],view[2])+view[3]
			pose(w,[view[1],y,view[2],view[1]+(view[5] if fixed else -.43),y-view[4],view[2]+(view[6] if fixed else -1.)])
		w.set_hour(view[1] if water else 1210 if window and "night_rim" in w.args else 720)
		await wait_frames(22)
		w.manual=true
		var eye=w.camera.position
		var basis=w.camera.global_basis
		var pivot=w.street.target
		var step=w.camera.global_basis.x*.009
		# A fixed backward dolly, from crisp tufts through subpixel drapes.
		if "sod_delta" in w.args:step=w.camera.global_basis.z*.118
		if "lens_delta" in w.args:
			step=w.camera.global_basis.z*(.088 if "lens_run" in w.args else .024)
			if "apple_rise" in w.args:step=Vector3.UP*.048
			eye-=(6. if "lens_run" in w.args else 16.)*step
		var prev=PackedByteArray()
		var old=PackedByteArray()
		var peak=0.
		var low=PackedByteArray()
		var pop=0
		var changes=0.
		var samples=0
		for frame in 35:
			if water:
				for mat in [w.valley.mat,w.valley.park,w.valley.backdrop.ground_material]:
					mat.set_shader_parameter("water_clock",4.17+frame/60.)
				if "water_slide" not in w.args:step=Vector3.ZERO
			if window and "pan" in w.args:
				var turn=Basis(Vector3.UP,(frame-16)*.00425)
				w.camera.transform=Transform3D(turn*basis,pivot+turn*(eye-pivot))
			else:w.camera.position=eye+step*frame
			if window:
				w.track_walk(w.street.player.showcase_display_position())
			await RenderingServer.frame_post_draw
			var image=w.get_viewport().get_texture().get_image()
			if "lens_delta" in w.args and frame in [0,8,24,32]:
				preload("review_color.gd").display(image,w.get_viewport().use_hdr_2d).save_jpg(path+"/%s-%02d.jpg"%[view[0],frame],.946)
			if frame==16:
				var review=preload("review_color.gd").display(image,w.get_viewport().use_hdr_2d)
				review.save_jpg(path+"/"+view[0]+("-%04d.jpg"%w.lighting.minutes),.946)
				if window and "square" in w.args:
					review.get_region(Rect2i(380,100,520,520)).save_png(path+"/"+view[0]+".png")
			# Display transfer matters for the dimmest reflected crests.
			if water:
				var size=image.get_size()
				image=image.get_region(Rect2i(size.x/4,size.y*5/8,size.x/2,size.y*3/8))
				image=preload("review_color.gd").display(image,w.get_viewport().use_hdr_2d)
			image.convert(Image.FORMAT_L8)
			var pix=image.get_data()
			var area=image.get_size()
			if "lens_run" in w.args:
				# Large-area flicker. Measure after averaging away the
				# leaves' texture to discriminate whole-crown fades.
				image.resize(40,22,Image.INTERPOLATE_TRILINEAR)
				var mean=image.get_data()
				if frame:
					var delta=0.
					for k in mean.size():delta+=absf(float(mean[k])-low[k])
					peak=maxf(peak,delta/mean.size())
				low=mean
			if frame>=2:
				for row in range(0 if water else 100,area.y-40,6):
					# Stride 6 alone only hits four of the sixteen Bayer
					# phases. Move rows and columns independently for lens QA.
					var y=row
					var shift=0
					if "lens_delta" in w.args or window:
						y+=((row-100)/12)&1
						shift=((row-100)/24)&1
					var start=y*area.x+shift
					var border=maxi(30,area.x/2-226) if window else 30
					if window and absi(y-area.y/2)>226:continue
					for j in range(start+border,start+area.x-border,6):
						var diff=absi(pix[j]-2*prev[j]+old[j])
						pop+=int(diff>25)
						changes+=diff
						samples+=1
			old=prev
			prev=pix
		if "lens_run" in w.args:print("PEAK ",view[0]," ",peak)
		if window:print("RIM ",view[0]," ",w.meter.tracking)
		print("DRIFT ",view[0]," second delta ",changes/samples," over25 per 1000 ",1000.*pop/samples," n ",samples)
		w.manual=false
	if field and field.blades:field.set_process(true)

# Fixed horizontal forest matte and camera. Reuse the same green pixels for
# each ink. Read uncompressed before the proof JPEG and check the display curve.
func turf_meter(w,tag):
	var materials=[w.valley.mat,w.valley.park]
	var current=materials[0].get_shader_parameter("shade")
	var accepted=PackedVector2Array()
	var palette=w.valley.UNDERWOOD
	for name in palette:
		var paint=Color(palette[name])
		for mat in materials:mat.set_shader_parameter("shade",Vector3(paint.r,paint.g,paint.b))
		await wait_frames(4)
		var image=w.get_viewport().get_texture().get_image()
		var chip=image.get_pixel(32,image.get_height()/2)
		if chip.to_html(false)!="5a6a3c":
			push_error("Invalid calibration chip %s"%chip.to_html(false))
			break
		if name=="cool_woods":
			for y in range(40,image.get_height()-40,5):
				for x in range(80,image.get_width()-80,5):
					var sample=image.get_pixel(x,y)
					if sample.g>.19 and sample.g>maxf(sample.r,sample.b) and minf(sample.r,sample.b)>.06:
						accepted.append(Vector2(x,y))
		var ratios=[[],[],[]]
		for xy in accepted:
			var p=image.get_pixelv(xy).srgb_to_linear()
			if p.g<=0. or p.r<=0. or p.b<=0.:continue
			ratios[0].append(log(p.r/p.g)/log(2.))
			ratios[1].append(log(p.b/p.g)/log(2.))
			ratios[2].append(p.g)
		var n=ratios[0].size()
		if not n or n!=accepted.size():push_error("Invalid turf sample %s"%tag)
		var result=[]
		for values in ratios:
			values.sort()
			if n:result.append(snappedf(values[n/2],.001))
		print("TURF EV ",tag," ",name," ",n," ",result)
	for mat in materials:mat.set_shader_parameter("shade",current)

func swatches(w,path):
	var cuts={
		"blade":[619.26,420.2,618.3,421.94,.85,-.71],
		"step":[621,420,618,425,1.24,-.11],
		"field":[617,415,617,427,1.6,.23],
		"loam":[-211.53,-421.9,-214.28,-426.48,1.384,-.455],
		"fern":[-211.47,-424.81,-215.37,-427.4,1.421,-.826],
		"trail":[-544.1,18.94,-536.,19.13,1.54,-.684],
		"cliff":[322,-87,316,-87,0.,0.],
		"bank":[250.53,-137.37,250.2,-141.48,1.62,-.962],
		"hollow":[311,-92,301,-56,4.4,-.21],
		"slope":[614,405,618,424,9.42,-.32],
		"mill":[162.,24.,74.,26.,1.49,-.055],
		"valley":[-187,-373,-388,-518,60.,-.27],
		"farm":[234,6,233,1,1.8,-.75],
		"jade":[617,422],"woods":[-211,-420],"ridge":[331,-69]}
	if "cutbank" in w.args:
		cuts={"wall":[257.,-132.],"ankle":[254.4,-130.88,256.,-137.,1.48,-.98],
			"run":[261.5,-136.,251.,-135.,3.72,-.57],
			"ledge":[274.5,-135.,229.,-135.,10.,-.42],
			"mouth":[253.,-145.,258.,-131.,1.54,.32],
			"county":[251.,-164.,259.,-131.,22.6,-.48],
			"spur":[240.,-129.],"elbow":[268.,-133.]}
	if "underpine" in w.args:
		cuts={"fir":[-424.,-514.,-424.,-515.,8.,-5.],
			"hemlock":[-211.,-420.,-211.,-421.,8.,-5.],
			"north":[-702.,-368.,-702.,-369.,8.,-5.],
			"oak":[331.,-53.,331.,-54.,8.,-5.],
			"millrun":[-450.,201.,-450.,200.,8.,-5.],
			"crow":[-325.,-580.,-325.,-581.,8.,-5.]}
	if "folds" in w.args:
		cuts={"step":cuts.step,"field":cuts.field,"slope":cuts.slope,"jade":cuts.jade,
			"high":[625.,404.,605.,462.,36.,-.78],"crest":[599.,412.,633.,438.,7.5,-.23],
			"lip":[613.,424.,618.,432.,1.69,-.42],"across":[638.,397.,594.,426.,4.7,-.13],
			"spurs":[647.,432.,540.,416.,22.,-.43],"valley":[615.,429.,615.,427.,86.,-35.],
			"foot":[627.,419.],"lawn":[599.,430.],"tall":[623.,452.]}
	if "sylvan" in w.args:
		cuts={"loam":cuts.loam,"fern":cuts.fern,"woods":cuts.woods,"foot":cuts.trail,
			"switch":[-210.5,-420.5,-214.,-428.,10.,-1.78],
			"bend":[-222.,-434.,-224.,-430.,5.3,-1.36],
			"angler":[665.3,46.,662.,50.,4.1,-.97],
			"row":[-195.,-361.,-207.,-363.,13.,-1.3],
			"cross":[-238.,-384.,-230.,-373.,18.,-1.36],
			"fisher":[662.,49.],"slope-path":[-178.,-350.]}
	if "duff" in w.args:
		cuts={"needles":[-423.33,-513.31,-424.48,-514.6,1.65,-1.08],
			"loft":[-425.,-511.,-424.,-514.,7.,-1.84],
			"ridge-top":[-206.16,-419.16,-207.57,-420.46,1.47,-.97],
			"low-bank":[-449.42,202.04,-450.36,200.86,1.39,-.94],
			"low-wood":[331.73,-51.74,330.92,-53.71,1.61,-.94],
			"hickory":[-699.32,-370.05,-699.92,-371.06,1.58,-1.25],
			"bend":cuts.loam,"high":[-424.,-514.],"low":[331.,-53.]}
	if "pastures" in w.args:
		cuts={"blade":cuts.blade,"slope":cuts.slope,"field":cuts.field,"fern":cuts.fern,"jade":cuts.jade,
			"mulch":[254.4,-130.88,256.,-137.,1.48,-.98],
			"warm":[632.,411.,631.,414.,1.48,-.82],
			"verge":[617.,422.,616.,420.,4.1,-1.49],
			"lawn":[-106.,-31.,-108.,-31.,1.66,-.87],
			"rise":[374.,501.,368.,497.,4.4,-1.17],
			"grassland":[636.5,395.,637.,399.,6.,-2.61],
			"deep":[-424.,-514.,-424.,-515.,5.,-3.2],
			"reed":[667.,46.,660.,47.,1.61,-.81]}
	if "surfaces" in w.args:
		cuts={
			"wheat":[-215.1,429.4,-215.35,432.2,1.63,-.72],
			"corn":[-564.,177,-565.,181.,1.68,-.51],
			"hay":[-453.3,480.,-461.,481.,2.2,-.36],
			"fallow":[-439.2,-317.,-436.,-318.,1.59,-.61],
			"pasture":[486.,-62.,489.,-64.,1.61,-.41],
			"dry":[457.,253.,462.,258.,1.6,-.47],
			"sand":[380.1,289.2,381.,291.,1.65,-.86],
			"shingle":[277.45,74.7,276.,71.,1.53,-.61],
			"grit":[-664.,-6.,-663.,-3.,1.39,-.68],
			"seal":[176.,25.8,173.,24.6,1.58,-.63],
			"shoulder":[162.,29.2,157.,27.,1.36,-.45],
			"wheel":[-96.,-343.,-93.,-343.,1.56,-.53],
			"lane":[213.,-150.,212.,-155.,1.61,-.47],
			"road":cuts.mill,"trail":cuts.trail,"bar":cuts.bank}
	if "bare" in w.args:
		w.valley.show_nature(2)
	for key in cuts:
		if "select" in w.args and key not in w.args:continue
		if "short" in w.args and key not in ["blade","step","loam","cliff","jade","hollow"]:continue
		var a=cuts[key]
		if a.size()==2:
			w.teleport(a[0],a[1])
			w.street.orbit=PI*.5
			w.street.zoom=.61
			w.street.pitch=.73
		else:
			var eye=w.valley.ground(a[0],a[1])+a[4]
			if "cutbank" in w.args:
				eye=a[4]+{"ankle":3.5,"run":0.,"ledge":2.,"mouth":-2.55,"county":0.}[key]
			if "folds" in w.args:
				# Keep the same eye plane even if one of the test beds rises.
				eye=a[4]+{"step":5.5,"field":5.,"slope":4.,"high":3.5,"crest":5.5,
					"lip":6.,"across":2.,"spurs":5.,"valley":6.5}[key]
			pose(w,[a[0],eye,a[1],a[2],eye+a[5]*Vector2(a[0]-a[2],a[1]-a[3]).length(),a[3]] if key!="cliff" else [322,17,-87,316,17,-87])
		await wait_frames(22)
		for m in ([390,720,1050,1260] if "hours" in w.args else [720]):
			w.set_hour(m)
			capture_surface(w)
			await snap(w,path,"%s-%04d"%[key,m])
			if "turf_proof" in w.args and "albedo" in w.args and "underpine" in w.args:await turf_meter(w,key)

const COUNTER_WALK=preload("homestead.gd").COUNTERS
func counter_camera(w,key):
	for house in w.street.plan.pool:
		if house.address!=key:continue
		var point=house.transform*Vector3(house.width*.65,0.,10.95 if key=="Main-W" else house.depth+2.54)
		w.teleport(point.x,point.z)
		w.street.zoom=1.26
		w.street.pitch=.49
		w.street.orbit=house.rotation.y+.57
		return

const FOG_WALK={"grove":[331,-69,.64],"water":[682,390,1.1],"fir":[-426,-514,1.44],
	"street":[-46,24,.64],"lawn":[617,422,.64],"shop":[-52,10,.64],"valley":[-465,205,-.4]}
func fog_camera(w,key):
	var mark=FOG_WALK[key]
	w.teleport(mark[0],mark[1])
	w.street.zoom=1.
	w.street.pitch=asin(.6)
	w.street.orbit=mark[2]

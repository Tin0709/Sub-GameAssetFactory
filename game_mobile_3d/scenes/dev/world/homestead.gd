extends "res://scenes/dev/architecture/creek/residential.gd"
## Stable building recipes. Local +Z is always street side.
## Family, typology, half width/depth, ridge, rise, porch reach [west,east,depth],
## outbuilding, chimney side, front window pattern, second room, siding, shingle, entry X.
const Music=preload("porch_music.gd")
const Porch=preload("porch_houses.gd")
const Pair=preload("oak_elm.gd")
const Roofs=preload("valley_roofs.gd")
const Summer=preload("summer_rooms.gd")
const Frontage=preload("frontage.gd")
const LOTS = {
	"Mill-0":["Baker","Clerestory ranch",6.65,4.45,"shed",2.42,[1.6,4.8,2.1],"bay",-1,2,"sew","b96850","524944",-.28],
	"Mill-1":["Pruitt","Bungalow",5.95,5.15,"hip",3.26,[5.95,5.95,2.46],"none",1,0,"child","e4c784","3e6157",.24],
	"Mill-2":["Raines","Cape",6.1,4.95,"cross",3.65,[1.55,1.55,1.9],"car",0,1,"den","b6c4bb","45475a",0.],
	"Mill-3":["Dalton","Tenant cottage",5.75,5.75,"front",2.55,[4.5,1.45,1.85],"woodshed",-1,2,"child","b58463","5c4336",-.46],
	"Mill-4":["Wyatt","Ranch",7.45,4.45,"side",1.58,[1.4,1.4,1.48],"bay",0,0,"sew","a8503b","544c47",.21],
	"Laurel-0":["Lowe","Cross gable",6.2,5.35,"cross",2.95,[4.6,4.6,2.52],"none",1,1,"child","adc8ce","395367",.22],
	"Laurel-1":["Norton","Breezeway ranch",6.84,4.85,"hip",2.04,[1.56,6.61,2.05],"car",-1,0,"den","a4513e","504e4c",-.12],
	"Laurel-2":["Spence","Craftsman",6.4,5.62,"front",3.43,[6.4,1.65,2.6],"none",1,2,"sew","c1b97c","645340",-.41],
	"Laurel-3":["Holt","Garden cottage",5.87,4.77,"side",2.93,[1.53,5.87,1.95],"woodshed",-1,1,"den","c4bcb2","7b423c",.35],
	"Laurel-4":["Reed","Farm bungalow",6.06,6.11,"front",2.14,[1.6,1.6,2.55],"car",0,0,"child","d4b38c","484950",0.],
	"Elm-0":["Ellis","Hip bungalow",6.32,5.45,"hip",2.48,[6.32,6.32,2.64],"none",1,1,"child","b38355","503e39",-.15],
	"Elm-1":["Wells","Ranch",7.1,4.67,"side",1.67,[1.51,4.67,1.84],"car",-1,0,"sew","cfc7a5","4b615b",.13],
	"Elm-2":["Pearce","Clipped gable bungalow",5.8,5.55,"front",3.21,[5.8,5.8,2.15],"woodshed",0,1,"den","8caa9c","563d31",-.22],
	"Elm-3":["Sloan","Cape",6.54,4.96,"cross",3.89,[1.5,1.5,2.47],"none",-1,2,"child","ede0bc","4e4542",.13],
	"Elm-4":["Gibson","Screen ranch",6.02,5.1,"side",1.356,[5.68,1.48,2.44],"car",0,2,"sew","ab6454","5a5142",-.19],
	"Elm-5":["Mann","Porch house",6.96,5.13,"front",3.45,[6.96,6.96,2.9],"none",1,0,"child","cfceb9","5c4543",.34],
	"Elm-6":["Webb","Bungalow",6.19,5.82,"front",2.94,[1.5,5.3,2.23],"car",-1,1,"den","8b959e","434e5d",0.],
	"Elm-7":["Boyd","Gable ranch",7.31,4.64,"cross",1.84,[5.71,1.65,1.64],"bay",-1,0,"sew","bd6c51","473a36",-.24],
	"Elm-8":["Reeves","Clipped gable cottage",5.89,4.96,"clip",4.13,[1.74,1.74,1.81],"none",0,1,"child","a9b9a4","624139",0.],
	"Elm-9":["Kerr","Cape",6.56,5.24,"side",3.43,[1.76,1.76,2.33],"woodshed",1,2,"den","e0c388","304d52",.22],
	"Ridge-0":["Hyde","Timber cabin",5.94,6.65,"salt",2.83,[5.94,5.94,2.58],"none",-1,2,"den","8f613f","3d5343",.12],
	"Ridge-1":["Finley","Tenant cottage with music room",6.28,4.67,"side",2.11,[6.28,1.48,1.86],"woodshed",0,2,"child","ba8b68","854535",-.43],
	"Ridge-2":["Justice","Orchard ranch",7.36,5.15,"hip",1.96,[1.61,5.8,2.43],"car",-1,0,"child","a7644f","5d5247",.31],
	"Ridge-3":["Tate","Field cottage",5.86,5.34,"side",2.52,[5.86,5.86,2.93],"woodshed",0,1,"sew","efdbb8","556777",0.],
	"Ridge-4":["Oakes","Sunroom ranch",7.76,4.72,"side",1.67,[7.76,7.76,2.26],"bay",-1,1,"child","bf8862","514336",-.2],
	"Ridge-5":["Price","Asymmetric farm cottage",6.15,6.21,"price",3.89,[1.49,4.62,2.78],"woodshed",1,2,"sew","bcc9b4","674339",0.],
	"Ridge-6":["Trent","Hunting lodge",6.7,5.5,"cross",3.01,[1.63,6.7,2.66],"bay",-1,0,"den","936247","3d4d47",.24],
	"Ridge-7":["Bishop","Timber house",6.6,6.54,"side",3.45,[5.73,1.55,2.32],"car",-1,1,"child","ad825a","603932",-.25],
	"Oak-1":["Bowen","Millworker cottage",5.86,5.62,"salt",2.84,[1.67,4.44,2.16],"woodshed",-1,1,"study","c6c791","57493c",.22],
	"Oak-2":["Hale","Brick Tudor",7.12,4.79,"cross",3.288,[7.12,1.93,1.78],"car",0,0,"child","ab6454","494953",-.23],
	"Oak-3":["Parrish","Queen Anne bay",6.08,5.35,"front",3.68,[1.61,6.08,2.81],"none",1,2,"sew","baad88","37554b",-.26],
	"Oak-4":["Tyler","Dutch cottage",5.79,5.63,"barn",3.31,[1.68,1.68,1.73],"none",-1,0,"den","ede1ca","6a4039",.12],
	"Oak-5":["Avery","Porch cottage",6.43,5.05,"barn",3.14,[6.43,4.84,2.38],"bay",0,1,"study","7d9b8f","424347",-.31],
	"Oak-6":["Monroe","Cross gable",6.56,5.88,"cross",3.48,[1.55,5.27,2.62],"car",-1,2,"child","c58058","474141",.24],
	"Park-1":["Vaughn","Dutch Colonial Revival",6.45,4.96,"barn",3.56,[1.72,1.72,1.92],"none",1,1,"child","aec5c7","4e4642",-.14],
	"Park-2":["Mays","Setback bungalow",5.97,5.24,"front",2.91,[1.61,1.61,2.09],"woodshed",0,2,"study","b96850","574139",.1],
	"Park-3":["Ellison","Prairie cottage",6.13,5.02,"ellison",2.37,[6.13,6.13,2.23],"bay",-1,0,"sew","e1cd94","415861",.04],
	"Park-4":["Foster","L ranch",7.45,4.59,"cross",2.04,[1.68,4.74,1.66],"none",1,1,"den","a4513e","4e4843",-.14],
	"Six-1":["Cobb","Railyard cabin",5.93,5.96,"front",2.57,[5.93,1.73,2.54],"none",-1,0,"study","976446","5c3932",.12],
	"Six-2":["Dunbar","Three-dormer Saltbox",6.83,4.99,"salt",3.65,[1.64,1.64,1.81],"none",1,2,"child","e2d1b6","455964",0.],
	"Six-3":["Barton","Craftsman bungalow",6.44,4.63,"side",1.81,[1.68,5.36,2.49],"bay",-1,1,"sew","a8503b","5b5044",.11],
	"Six-4":["Rowe","Gambrel house",6.06,5.74,"barn",3.64,[6.06,6.06,2.35],"woodshed",0,2,"study","82969e","454647",-.16]
}
# Main blocks replace the 14 non-enterable draft shapes in World only.
# [stable ID, centre X/Z, front yaw, centre-to-curb distance].
const BLOCKS=[
	["Oak-1",-31,-66,0,13.8],["Oak-2",-12,-70,0,17.8],["Oak-3",7,-66,0,13.8],
	["Oak-4",26,-70,0,17.8],["Oak-5",47,-67,0,14.8],["Oak-6",67,-64,0,11.8],
	["Park-1",-60,99,180,12.],["Park-2",-38,100,180,13.],
	["Park-3",-16,99,180,12.],["Park-4",6,100,180,13.],
	["Six-1",-63,-28,90,13.5],["Six-2",-67,-45,90,17.5],
	["Six-3",-63,-62,90,13.5],["Six-4",-67,-79,90,17.5]
]
static func rebuilt():
	# The CP13 site is now the default. Retain the GLB and its
	# original unmodified comparison mode, mutually exclusive in county.
	var args=OS.get_cmdline_user_args()
	return "legacy_clinic" not in args and "plain_clinic" not in args

const MEDICAL_SITE=["Mill-M",-150.,-28.,0.,48.]
const CIVIC={
	"SV-T":["Sycamore Valley Power Station","Gian máy và điều khiển",28.,16.,"turbine",5.24,[6.6,6.6,4.1],"none",0,0,"valley","a4513e","386062",0.],
	"SV-B":["Valley Boiler House","Nhà lò và đường ống",22.,12.,"stack",2.45,[2.,2.,0.],"none",0,0,"boiler","a4513e","464d50",0.],
	"SV-W":["Sycamore Valley Machine Shop","Xưởng bảo trì và phụ tùng",14.,9.,"sawtooth",2.35,[2.,2.,1.44],"none",0,0,"repair","a4513e","475458",-9.],
	"SV-A":["Sycamore Valley • Shift House","Điều hành và nhà ăn ca",16.,10.,"flat",2.8,[3.6,3.6,2.84],"none",0,0,"station_house","a4513e","4a5659",0.],
	"Mill-M":["Creek Community Clinic","Phòng khám cộng đồng",20.8,15.5,"flat",2.42,[4.23,4.23,4.8],"none",0,0,"clinic","994b39","464f53",0.],
	"Farm-C":["Holloway Egg House","Nhà gà lấy trứng",4.01,2.59,"lean",1.01,[4.01,4.01,.52],"none",0,0,"layers","a4513e","7e9190",2.5],
	"Mill-L":["County Sheriff Office","Văn phòng cảnh sát quận",4.08,6.2,"hip",1.44,[4.08,4.08,2.32],"none",0,0,"dispatch","a7644f","3e5058",2.29],
	"Main-B":["Bell Barber Shop","Tiệm cắt tóc",3.56,5.,"flat",2.26,[3.56,3.56,1.817],"none",0,0,"barber","a4513e","4a4440",0.],
	"Mill-Y":["Briar Run Hardwoods","Xưởng xẻ gỗ",10.6,6.44,"side",2.3,[10.6,-4.6,1.82],"none",0,0,"lumber","b9a487","405354",-7.6],
	"Pond-F":["West Pond Fishing Club","Chòi câu cá",3.62,2.85,"side",1.72,[3.57,3.57,1.48],"none",0,0,"tackle","51746c","8e4430",0.],
	"Maple-H":["Sycamore Fork Town Hall","Tòa thị chính",6.6,5.32,"flat",1.61,[2.29,2.29,1.17],"none",0,0,"council","b96850","484951",0.],
	"Park-S":["Sycamore Fork Elementary","Trường tiểu học",11.48,8.4,"hip",2.02,[3.3,3.3,2.61],"none",0,0,"school","a4513e","47454a",0.],
	"Farm-G":["Holloway Glasshouse","Nhà ươm cây",3.6,5.1,"glass",1.57,[1.23,1.23,1.08],"none",0,0,"nursery","a4513e","467569",0.],
	"Six-P":["Fork Field Clubhouse","Quầy sân bóng",5.06,3.13,"hip",1.24,[5.06,5.06,2.25],"none",0,0,"clubhouse","a4513e","314e4a",0.],
	"Farm-S":["Holloway Feed Mill","Silo và gian cân",4.36,2.83,"side",1.61,[3.78,3.78,1.26],"none",0,0,"grain","a4513e","484b4c",0.],
	"Park-L":["Mill Green Library","Thư viện cộng đồng",7.32,4.56,"hip",1.84,[2.68,2.68,2.74],"none",0,0,"books","a4513e","464859",0.],
	"Mill-B":["Reed’s Bait & Ice","Tiệm đồ câu",4.76,3.81,"side",1.68,[4.76,4.76,2.31],"none",0,0,"angler","4c7973","9f4937",0.],
	"Six-W":["Fork Water Works","Tháp nước và trạm bơm",4.15,3.12,"side",1.33,[1.62,1.62,1.75],"none",0,0,"booster","a4513e","365b5b",0.],
	"Pine-R":["Pine Knob Ranger Cabin","Trạm kiểm lâm",4.32,3.73,"front",2.28,[4.32,4.32,2.15],"none",1,0,"patrol","825334","384b48",0.],
	"Farm-H":["Hyde Corn Crib","Kho ngô",4.88,3.68,"front",2.03,[4.88,4.88,1.45],"none",0,0,"crib","953f2e","494941",0.],
	"Farm-F":["Finley Packing House","Nhà đóng hàng",5.68,4.42,"side",2.29,[5.68,5.68,1.92],"none",0,0,"pack","a79c76","465856",0.],
	"Farm-P":["Price Hay Shed","Kho cỏ khô",5.83,4.41,"barn",3.15,[5.83,5.83,.84],"none",0,0,"hay","a14737","65534c",0.],
	"Main-W":["Bluebird Coin Laundry","Tiệm giặt",6.42,6.52,"flat",1.12,[6.42,6.42,1.88],"none",0,0,"wash","bd6c51","3c4449",0.],
	"Mill-G":["Pike Tire & Service","Xưởng sửa xe",10.62,6.7,"flat",.6,[10.55,-3.9,2.02],"none",0,0,"garage","ab6454","504f48",-7.],
	"Mill-D":["June Diner","Quán ăn",7.9,5.,"flat",.62,[1.74,1.74,2.54],"none",0,0,"diner","ab6454","3c4449",0.],
	"Oak-PO":["Sycamore Fork Post Office","Bưu điện",7.4,5.1,"hip",2.18,[2.63,2.63,2.47],"none",0,0,"postal","a4513e","394450",0.],
	"Slate-Q":["Slate Run Scale House","Nhà cân đá",5.9,3.25,"front",2.2,[1.69,1.69,1.75],"none",0,0,"scale","a99c80","3a5d56",0.],
	"Slate-P":["Slate Run Parts Shed","Kho phụ tùng",6.5,4.,"front",1.8,[2.4,5.86,1.46],"none",0,0,"parts","974938","495550",0.],
	"Gap-R":["Winding Gap · County Radio","Trạm chuyển tiếp",5.2,3.65,"front",1.62,[1.64,1.64,1.69],"none",0,0,"relay","ae6448","405762",1.6],
	"Pine-T":["Pine Knob · Fire Watch","Tháp canh rừng",2.7,2.7,"front",1.55,[2.,2.,9.5],"none",0,0,"lookout","c99354","904430",-1.],
	"Camp-A":["Camp Hemlock · Juniper","Trạm sơ cứu",4.3,3.25,"front",1.92,[2.3,2.3,1.55],"none",0,0,"aid","d2bc8a","8b4035",0.],
	"Camp-W":["Camp Hemlock · Willow","Nhà tắm Willow",4.35,3.25,"front",1.6,[1.7,1.7,.83],"none",0,0,"wash","92704b","365d56",0.],
	"Camp-S":["Camp Hemlock · Sycamore","Nhà sinh hoạt",6.,4.,"front",2.55,[6.,6.,.25],"none",0,0,"games","905932","42695e",0.],
	"Camp-H":["Camp Hemlock · Hickory","Nhà ăn Hickory",7.5,5.2,"front",2.6,[7.5,7.5,2.53],"none",0,0,"mess","a6643d","744233",0.],
	"Camp-L":["Camp Hemlock · Laurel","Nhà ngủ Laurel",5.4,3.6,"front",2.2,[3.94,3.94,2.47],"none",0,0,"bunk","895435","344c41",0.]}
const CIVIC_SITES=[["SV-T",-768,-120,0,20.5],["SV-B",-768,-153,0,14.5],["SV-W",-690,-116,0,12.5],["SV-A",-713,-79,0,13.5],["Farm-C",151.3,-21.65,0,10.4],["Mill-L",-104.687,.0,0,20.],["Main-B",-84.865,36.636,180,8.636],["Maple-H",26.25,-10.5,-90,8.85],["Park-S",81,108,180,21.],["Farm-G",110,-25,90,10.5],["Six-P",-114,-109,90,9.75],["Farm-S",200,-8.9,-90,11.],["Park-L",-19,70,0,11.],["Mill-B",674,47,180,19.],["Six-W",-64,-108,90,14.5],["Pine-R",-244,-522,0,11.],["Farm-H",-535,65,90,14.],["Farm-F",-432,65,180,14.],["Farm-P",234,297,0,14.],
	["Main-W",-18,39,180,11.],["Mill-G",79,-3,0,23.],["Mill-D",-58.5,4,0,16.],["Oak-PO",34,-33,180,12.8],["Pond-F",-474,306,180,10.5],["Mill-Y",-666,-9,0,29.],["Slate-Q",671.5,-184.5,90,6.55],["Slate-P",711.5,-164.5,180,7.5],["Gap-R",-809.,458.,0,6.5],["Pine-T",-578.5,-507.5,0,12.5],["Camp-A",857.5,452.5,-90,6.5],["Camp-W",826.5,469.5,90,6.5],["Camp-S",850.5,489.5,0,6.5],["Camp-H",812.5,510.5,90,9.5],["Camp-L",857.5,469.5,-90,7.5]]
static func recipe(id):
	return CIVIC[id] if CIVIC.has(id) else LOTS[id]

var yaw_stops=[0.,-55.,72.,-60.,180.]
var address:String
var spec:Array
var fitted=false
var active=true
var silhouette:MultiMeshInstance3D
const SHELL_GROUPS=["walls","roof","outside"]


const COUNTERS=["Mill-D","Main-W","Oak-PO","Mill-G","Park-L","Maple-H","Main-B"]
var counter_front=false
var porch_panes:Array[Transform3D]=[]
var leaf_trays=false
var tray_planting=[]
var deck_shelter:=Vector4.ZERO
static var lane_finish:Shader
static func outdoor_response(original:Shader)->Shader:
	if lane_finish:return lane_finish
	# The World alone carries window footprints on this channel. Retain
	# the Lab's existing house shader and all its other surface responses.
	var src=original.code
	var door="if(yard && use_spill && night>.0 && p.z>spill_start)"
	var shade="EMISSION=col*ao*bounce;"
	assert(src.contains(door) and src.contains(shade))
	lane_finish=Shader.new()
	# Preserve the block silhouette. At distance the two surfaces of a
	# shingle step share skylight, as on a pitched roof. Unlit fascias
	# and soffits retain their deep shadows.
	var roof_light="""
		if(id==5. && spec.w>=2. && spec.w<4.){
			// Project the step width in both orthographic and perspective views.
			float w=mix(-VERTEX.z,1.,PROJECTION_MATRIX[3][3]);
			float metre=w/max(.01,abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y*.5);
			float pitch=smoothstep(.008,.067,metre);
			float facing=mix(.53*skyward+.032,.25+.138*skyward,pitch);
			fill=facing*vec3(.141,.16,.182)*min(vec3(.366),.52*pigment+1.58*col);
		}"""
	if "blue_tile" in OS.get_cmdline_user_args():roof_light=""
	if "wall_strips" not in OS.get_cmdline_user_args():
		# The apron bake is horizontal. Its full intensity belongs on
		# porch boards, never in vertical stripes on clapboards or brick.
		var beam="float projection=field.b*night*(1.-smoothstep(1.1,3.8,p.y));"
		assert(src.contains(beam))
		src=src.replace(beam,beam+"""
			float casing=smoothstep(.06,1.42,p.y)*(1.-smoothstep(1.79,2.94,p.y));
			float vertical=.076+.188*casing*casing;
			projection*=mix(vertical,1.,smoothstep(.28,.81,normal.y));
			""")
	lane_finish.code=src.replace(door,"if(overhead && use_spill && night>.0 && !loft && !interior)").replace(shade,shade+"""
	if(!interior && night>0. && p.y>2.96 && normal.y>-.1){
		float skyward=normal.y>.45?normal.y:0.;
		vec3 pigment=sqrt(max(vec3(0.),col));
		vec3 fill=skyward*vec3(.124,.176,.197)*min(vec3(.24),pigment);
		"""+roof_light+"""
		EMISSION+=ao*smoothstep(2.96,3.45,p.y)*night*fill;
	}
	""")
	return lane_finish

func build_lot(id:String,defer_fit:=false):
	address=id
	television_lift=.0125
	spec=recipe(id)
	name=id
	set_meta("review","pending")
	set_meta("family",spec[0])
	width=spec[2]
	depth=spec[3]
	style=0 if spec[11] in ["a4513e","a8503b","b96850","ab6454","bd6c51","a7644f"] else 1
	entrance=spec[13]
	paint=spec[11]
	trim="eadfc5" if style==0 or spec[1]!="Timber cabin" else "c49a68"
	accent="365951" if spec[9]==0 else "774130" if spec[9]==1 else "424e5a"
	paper="e2d7bd"
	record_contacts=true
	joint_span=24
	joint_origin=Vector3(12,1,12)
	cover.footprint=Rect2(-width,-depth,width*2,depth*2+float(spec[6][2]))
	begin()
	add_child(glass_above)
	street_hinge_right=address in ["Ridge-4","Ridge-3"]
	build_plan()
	build_roofs()
	build_entry()
	if defer_fit and deck_shelter.w>0. and not upper and "local_shell" not in OS.get_cmdline_user_args():
		mark_shell()
	facade_ranges.clear()
	build_wing()
	age_lot()
	# Workbench can switch each layer independently, even on empty lots.
	for key in ["story","greenery","wear"]:
		if not batches.has(key):batches[key]={}
	if address in LOTS:
		preload("backyard.gd").dress(self)
		preload("front_garden.gd").plant(self)
	var porch=defer_fit and address in LOTS and "quiet_lane" not in OS.get_cmdline_user_args()
	if porch:
		glass_mat.shader=preload("porch_light.gdshader")
	counter_front=defer_fit and address in COUNTERS and "dark_counter" not in OS.get_cmdline_user_args()
	if counter_front or porch:
		for pane in layers.glass.get_children():
			porch_panes.append(transform*pane.transform.scaled_local(pane.mesh.size))
	var bulbs=PackedColorArray()
	if porch:
		for pane in porch_panes:
			bulbs.append(preload("plot_shade.gd").bulb(pane))
	# Open shelters have no panes. Preserve the shared streaming and
	# day/night bindings without allocating any invisible window meshes.
	if not layers.has("glass"):
		layers.glass=Node3D.new()
		add_child(layers.glass)
		glazing()
	batch_glass(layers.glass,bulbs)
	if not defer_fit:fit()
	finish()
	for group in layers.values():
		for child in group.get_children():
			if child is MultiMeshInstance3D and child.multimesh.mesh==chamfer:
				bevel_batches.append(child.multimesh)
	if not storm_shapes.is_empty():
		layers.story.visibility_changed.connect(sync_story)
	condition(false)
	var zone=SunMap.RECT
	if address.begins_with("SV-"):
		var head={"SV-T":24.,"SV-B":33.,"SV-A":4.33,"SV-W":6.6}[address]
		mat.set_shader_parameter("industrial_height",head)
		if address=="SV-T":zone=Rect2(-30,-20,60,46)
	field=SunMap.bake(illumination.bind(0),zone,2 if defer_fit else SunMap.PPM)
	if not porch_panes.is_empty():
		preload("plot_shade.gd").on_trim(field,self)
		if counter_front:porch_panes.clear()
		else:mat.shader=outdoor_response(mat.shader)
	if deck_shelter.w>0.:mat.set_shader_parameter("deck_shelter",deck_shelter)
	use_light(mat,field)
	cover.setup(mat,[layers.roof])
	var street_kitchen=address in STREET_KITCHENS
	stops=[["Hiên",entrance,depth+1.],["Phòng khách",1.95 if street_kitchen else .4,-2.3 if street_kitchen else 1.5],["Phòng ngủ",-2.83,flex_door() if address in FRONT_BEDS else bedroom_door()],["Bếp",.55 if street_kitchen else 1.82,2.1 if street_kitchen else -1.4],["Phòng tắm",-.3,2.33-depth]]
	var bed_sign=1. if address in FRONT_BEDS else -1.
	shots=[["Mặt tiền",11,5,21,0,2,1],
		["Phòng khách",1.83 if street_kitchen else .46,1.62,-1.03 if street_kitchen else 1.,4.,1.,-3. if street_kitchen else 3.],
		["Phòng ngủ",-2.54,1.58,split_z()+bed_sign*.65,-width+.9,.97,bed_sign*(depth-1.)],
		["Bếp",.46 if street_kitchen else 1.88,1.61,2. if street_kitchen else -.69,width-.7,1.2,depth-2. if street_kitchen else 1.-depth]]
	if id in LOTS:
		var rear=id in FRONT_BEDS
		var z=bedroom_door() if rear else flex_door()
		var title={"sew":"Phòng may","den":"Phòng làm việc","study":"Phòng đọc","child":"Phòng trẻ"}[spec[10]]
		stops.append([title,-2.86,z])
		yaw_stops.append(70. if rear else 108.)
		shots.append([title,-2.38,1.57,z+(-1.24 if rear else 1.23),.74-width,1.06,(split_z()-depth)*.5 if rear else z])
	add_bay_stop()
	if address=="Oak-3":
		stops.append(["Chăn ghép",-3.58,4.57])
		yaw_stops.append(180.)
		shots.append(["Chăn ghép",-3.724,1.635,4.387,-4.094,.942,6.331])
	if address=="Ridge-5":
		stops.append(["Hiên nhà may",3.58,11.77])
		yaw_stops.append(180.)
		shots.append(["Hiên nhà may",3.58,1.51,11.77,2.94,1.22,8.81])
	if address==Music.FINLEY:
		stops.append(["Góc đàn",3.704,5.528])
		yaw_stops.append(-90.)
		shots.append(["Góc đàn",2.385,1.46,5.369,5.622,.816,5.612])
	if address=="Ridge-4":
		stops.append(["Hiên kính",-3.14,6.04])
		yaw_stops.append(103.)
		shots.append(["Hiên kính",-2.02,1.52,5.29,-5.94,.92,7.88])
	if defer_fit:
		if not "--split-shells" in OS.get_cmdline_user_args():pack_shell()
		stream(false)

# Only the dormant World shell is sorted. Keep its printed components in
# complete 20-float records. Every studio, fit and feedback index belongs
# to the original layer batches and is independent of the display order.
var shell_counts:=PackedInt32Array()
var shell_band:=0
var shell_radius:=0.
const SIZES=[.19,.33,.52,.79]

# A long, thin batten can cover far less of a pixel than its diagonal
# suggests. Keep the first two levels intact. At greater distances require
# BOTH < 2 px diagonal and < 0.25 pixels² of projected area for any extra
# omissions. The camera sends the conservative metre/pixel bound, including
# corner magnification. Never use this for gameplay, the map or interiors.
# Opt-in for review only. High aerial shots still lose isolated glints.
var area_shell=false

static func shell_span(x:Vector3,y:Vector3,z:Vector3,diameter:float)->float:
	if diameter<.33 or diameter>=1.58:return diameter
	# Columns measure the three local axes in world metres. Keep sheared
	# parts in their original tier. For an orthogonal box, Cauchy-Schwarz
	# bounds projected area by the length of its three face areas.
	if absf(x.dot(y))+absf(x.dot(z))+absf(y.dot(z))>.00001:return diameter
	var a=x.length_squared()
	var b=y.length_squared()
	var c=z.length_squared()
	var area=sqrt(a*b+b*c+c*a)
	return minf(diameter,maxf(.20,maxf(diameter/2.,sqrt(4.*area))))

func sort_shell(packed:PackedFloat32Array)->PackedFloat32Array:
	var levels=[PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
	var extent=0.
	for j in range(0,packed.size(),20):
		var x=Vector3(packed[j],packed[j+1],packed[j+2])
		var y=Vector3(packed[j+4],packed[j+5],packed[j+6])
		var z=Vector3(packed[j+8],packed[j+9],packed[j+10])
		var size_sq=x.length_squared()+y.length_squared()+z.length_squared()
		var offset=Vector3(packed[j+3],packed[j+7],packed[j+11])
		var diameter=sqrt(size_sq)
		extent=maxf(extent,offset.length()+diameter*.5)
		var span=diameter
		if area_shell:
			span=shell_span(Vector3(x.x,y.x,z.x),Vector3(x.y,y.y,z.y),Vector3(x.z,y.z,z.z),diameter)
		var band=SIZES.bsearch(span,false)
		levels[band].append_array(packed.slice(j,j+20))
	shell_radius=extent
	var ordered=PackedFloat32Array()
	shell_counts.resize(5)
	for band in range(4,-1,-1):
		ordered.append_array(levels[band])
		shell_counts[band]=ordered.size()/20
	return ordered

func range_shell(delta:Vector3,sight:Vector3):
	if shell_counts.is_empty():return
	# Perspective depth to the nearest point. Keep long outlines even
	# if a beam or a whole course of siding is very thin.
	var size=delta.dot(sight)-shell_radius*sight.length()
	var band=0
	if not active and size>SIZES[0]:
		band=SIZES.bsearch(size)
	if shell_band!=band:
		shell_band=band
		silhouette.multimesh.visible_instance_count=shell_counts[band]

# The distant form uses precisely the same instance records, including print
# indices, paint and roof flags. Glass and outbreak layers stay independent.
func pack_shell():
	var packed=PackedFloat32Array()
	var total=0
	for key in SHELL_GROUPS:
		for node in layers[key].get_children():
			if not node is MultiMeshInstance3D:return
			var src=node.multimesh
			if src.mesh!=chamfer and src.mesh!=cube:return
			if not src.use_colors or not src.use_custom_data:return
			packed.append_array(src.buffer)
			total+=src.instance_count
	if total==0 or packed.size()!=total*20:return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=cube
	mm.instance_count=total
	area_shell="area_shell" in OS.get_cmdline_user_args()
	mm.buffer=packed if "full_shells" in OS.get_cmdline_user_args() else sort_shell(packed)
	silhouette=MultiMeshInstance3D.new()
	silhouette.multimesh=mm
	silhouette.material_override=mat
	add_child(silhouette)

func finish()->void:
	# Keep exactly the kit's 6 samples/metre and one empty boundary voxel.
	# Defer the second bake until the furniture really exists.
	if record_contacts and not contact_runs.is_empty():
		var lo=Vector3(144,72,144)
		var hi=Vector3.ZERO
		for i in range(0,contact_runs.size(),2):
			lo=lo.min(contact_runs[i])
			hi=hi.max(contact_runs[i+1])
		lo-=Vector3.ONE
		var extent=Vector3i(hi-lo+Vector3.ONE)
		var planes:Array[Image]=[]
		for i in extent.z:planes.append(Image.create_empty(extent.x,extent.y,false,Image.FORMAT_R8))
		for i in range(0,contact_runs.size(),2):
			var start=Vector3i(contact_runs[i]-lo)
			var end=Vector3i(contact_runs[i+1]-lo)
			var area=Rect2i(start.x,start.y,end.x-start.x,end.y-start.y)
			for iz in range(start.z,end.z):planes[iz].fill_rect(area,Color.WHITE)
		var volume=ImageTexture3D.new()
		var err=volume.create(Image.FORMAT_R8,extent.x,extent.y,extent.z,false,planes)
		assert(err==OK)
		shared_batches.contacts=volume
		mat.set_shader_parameter("contact_origin",joint_origin-lo/STEP)
		mat.set_shader_parameter("contact_scale",Vector3.ONE*STEP/Vector3(extent))
		if fitted:contact_runs.clear()
	super.finish()

# Prepare only on the main thread. The disabled body owns the new shapes.
# A direct teleport may need both steps within the same physics tick.
var staged=false
func stage_furniture():
	if fitted or staged:return
	fit()
	fitted=false
	staged=true

func finish_furniture():
	if not staged:return
	fitted=true
	staged=false
	finish()
	layers.decor.visible=active
	if layers.has("decor_up"):layers.decor_up.visible=active

func stream(nearby:bool):
	if nearby==active:return
	active=nearby
	if nearby and not fitted:
		stage_furniture()
		finish_furniture()
	solid.process_mode=Node.PROCESS_MODE_INHERIT if nearby else Node.PROCESS_MODE_DISABLED
	if fitted:layers.decor.visible=nearby
	layers.glass.visible=nearby or (dusk>.01 and not aged)
	if not nearby:
		window_exposed=true
		light_windows()
		glass_mat.set_shader_parameter("following",false)
	interior_shown=nearby
	param("flat_lod",not nearby)
	if silhouette:
		silhouette.visible=not nearby
		for key in SHELL_GROUPS:layers[key].visible=nearby
	else:
		for mesh in bevel_batches:mesh.mesh=chamfer if nearby else cube
	if not nearby:
		shell_open=false
		cut=false
		if transitioning():set_process(true)

# Keep the exterior reflection in step with the reversible roof reveal.
# A camera already inside the envelope must not relight the panes.
var entry_glow:=false
var shell_ready:=false
var shell_open:=false
var shell_amount:=0.

var facade_ranges:=[]

func envelope(front:Array,rear:Array,left:Array,right:Array)->void:
	var starts=begin_facade("walls")
	super.envelope(front,rear,left,right)
	end_facade("walls",starts)

# Record just the exterior geometry within a shared material batch.
func begin_facade(group:String)->Dictionary:
	var starts={}
	for key in batches.get(group,{}):starts[key]=batches[group][key].size()
	return starts

func end_facade(group:String,starts:Dictionary):
	for key in batches.get(group,{}):
		var parts:Array=batches[group][key]
		var first:int=starts.get(key,0)
		if parts.size()>first:facade_ranges.append([parts,first,parts.size()])

func mark_shell():
	if facade_ranges.is_empty():return
	for span in facade_ranges:
		mark_parts(span[0],span[1],span[2])
	for parts in batches.get("outside",{}).values():
		mark_parts(parts,0,parts.size())
	shell_ready=true

func mark_parts(parts:Array,start:int,end:int):
	# Preserve flush boards and floor slabs. Bit 16 leaves the kit's
	# vertical print and roof flags intact.
	for i in range(start,end,3):
		if parts[i].origin.y>.065:parts[i+2].a+=16.

func observe(loc:Vector3,follow:bool,force:bool,inspect_lower:bool,dist:float,close:bool,eye:Vector3)->void:
	super.observe(loc,follow,force,inspect_lower,dist,close,eye)
	if address.begins_with("SV-"):
		var rail=clampf(to_local(loc).y,0.,6.) if follow else (6. if upper and not inspect_lower else 0.)
		param("walk_height",rail)
		glass_mat.set_shader_parameter("industrial_floor",Vector2(global_position.y+rail,1.))
		layers.glass.visible=not cut and (active or (dusk>.01 and not aged))
	if not shell_ready:return
	var f=to_local(loc)
	var margin=.24 if shell_open else -.04
	shell_open=follow and cut and absf(f.x)<width+margin and absf(f.z)<depth+margin
	if shell_amount!=float(shell_open):set_process(true)

func transitioning()->bool:
	return super.transitioning() or shell_amount!=float(shell_open)

func window_visibility()->float:
	if not active or not cut:entry_glow=window_exposed
	if not active:return float(window_exposed)
	if not entry_glow:return 0.
	return 1.-smoothstep(0.,1.,cover.amount)

func _process(dt:float)->void:
	if shell_amount!=float(shell_open):
		shell_amount=move_toward(shell_amount,float(shell_open),dt/.36)
		var fade=smoothstep(0.,1.,shell_amount)
		param("shell_fade",fade)
		glass_mat.set_shader_parameter("shell_fade",fade)
	var previous=cover.amount
	super._process(dt)
	if active and previous!=cover.amount and dusk>0.:light_windows()

func light_windows()->void:
	super.light_windows()
	if not active:layers.glass.visible=dusk>.01 and not aged

# The three original homes have hard-coded returns. On these parcels
# use the authored porch and annex instead of a legacy style rectangle.
func add_bay_stop():
	if spec[7]!="car":return
	var title="Garage" if address in Frontage.ENCLOSED else "Hiên xe"
	stops.append([title,width+1.76,depth-3.02])
	yaw_stops.append(0.)
	shots.append([title,width+1.24,1.63,depth-2.,width+1.8,1.,depth-6.1])

const Pocket=preload("pocket.gd")

var wash_leaves
func under_roof(f:Vector3)->bool:
	if wash_leaves and fitted:wash_leaves.approach(self,f)
	var pt=Vector2(f.x,f.z)
	var margin=.46 if cover.inside else .0
	var under=Rect2(-width,-depth,2.*width,2.*depth).grow(margin).has_point(pt)
	var porch=spec[6]
	under=under or Rect2(-porch[0],depth,porch[0]+porch[1],porch[2]).grow(margin).has_point(pt)
	if spec[7]!="none":
		var extension=3.58 if spec[7]=="car" else 2.64 if spec[7]=="woodshed" else 2.
		var run=6.51 if spec[7]=="car" else 3.84 if spec[7]=="woodshed" else 4.48
		under=under or Rect2(width,-depth if spec[7]=="woodshed" else depth-run,extension,run).grow(margin).has_point(pt)
	if address in Frontage.RETURN:
		var size=Frontage.RETURN[address]
		under=under or Rect2(-width-size[0],depth-size[1],size[0],size[1]+porch[2]).grow(margin).has_point(pt)
	if address==Music.FINLEY:
		under=under or Rect2(Music.JAMB,depth,width-Music.JAMB,porch[2]).grow(margin).has_point(pt)
	if address=="Ridge-4":under=under or Summer.ROOM.grow(margin).has_point(pt)
	cover.inside=under
	return under

func room(p:Vector3)->String:
	if spec[7]=="car" and p.x>width and p.x<width+3.58 and p.z>depth-6.51 and p.z<depth:
		return "Garage" if address in Frontage.ENCLOSED else "Hiên xe"
	for entry in rooms:
		if entry[0].has_point(Vector2(p.x,p.z)):return entry[2]
	return "Sân"

# Independently assigned street-side kitchens, screened dining rooms,
# galley runs and family rooms. Keep address and furniture IDs unchanged.
const STREET_KITCHENS=["Mill-1","Laurel-2","Elm-0","Elm-6","Ridge-0","Ridge-5","Oak-1","Oak-6","Six-4"]
const GALLEYS=["Mill-0","Mill-3","Laurel-0","Laurel-4","Elm-2","Elm-5","Elm-9","Ridge-2","Ridge-7","Oak-4","Park-2","Six-2"]
const DINING_ROOMS=["Mill-2","Mill-4","Laurel-1","Elm-1","Elm-3","Elm-7","Ridge-4","Oak-2","Park-1","Park-4","Six-3"]
const FRONT_BEDS=["Mill-1","Laurel-4","Elm-3","Elm-5","Ridge-1","Ridge-4","Oak-2","Park-1","Six-2"]

func split_z():
	# The principal bedroom opens onto a hall, never into the bathroom.
	return maxf(5.18-depth,[-.29,.23,.47][spec[9]])

func bedroom_door():
	return (-depth+3.19+split_z())*.5

func flex_door():
	return (depth+split_z())*.5

func flat_front(center,half,openings,forward:=0.):
	super.facade(center,depth+forward,0.,half,openings)

var window_spans={}
var storm_shapes:Array[CollisionShape3D]=[]

func sync_story()->void:
	for part in storm_shapes:part.disabled=not layers.story.visible

func facade(x,z,yaw:float,half:float,holes:Array)->void:
	if yaw==0. and floor_y==0. and address in LOTS:
		for aperture in holes:
			if aperture.size()!=3:continue
			var side=int(signf(aperture[0]))
			var bay=Frontage.BAY.get(address,[])
			var projected=not bay.is_empty() and bay[0]==side
			window_spans[side]=[aperture[0],bay[2] if projected else aperture[1]+.335,
				depth+(bay[1]+.03 if projected else .245),
				depth+(bay[1]-.064 if projected else 0.),
				0. if projected or aperture[1]>2.2 else aperture[1]*.25]
	if yaw==0. and address==Music.FINLEY:
		Music.music_room(self,holes)
		layer="walls"
	elif yaw==0. and address==Pair.OAK:
		Pair.project(self,holes)
		layer="walls"
	elif yaw==0. and address in Frontage.BAY:
		Frontage.front(self,holes)
		layer="walls"
	else:super.facade(x,z,yaw,half,holes)

func build_plan():
	var guest=-(width+1.96)*.5
	var lounge=width*.61
	var fl=[1.65,1.86,1.29][spec[9]]
	var fr=[2.72,1.83,2.41][spec[9]]
	var center=-(depth*.46)
	# On the rear face local +X goes west. On the right face local +X goes
	# north. Reverse the appliance run to put the tap under the sash and
	# keep the hood and upper cabinet outside both jambs.
	var back=[[1.87-width-.226,1.066,1.24],[.88,.74,1.71],[width*.68,1.6,1.]]
	var east=[[center,1.79,1.12],[depth*.55,1.35,1.71]]
	if address in STREET_KITCHENS:
		east[0]=[-maxf(2.64,depth-2.82)-.226,1.028,1.23]
		back[0]=[2.63-width,2.41,1.41]
	elif address in GALLEYS:
		east[1]=[depth-2.82-.226,1.094,1.24]
		# Leave a direct service route between the galley and the yard.
		back[0]=[-2.18,1.47]
	if address in Frontage.ENCLOSED:
		# The attached garage occupies the front 6.51 m of the east elevation.
		# The first opening on this wall is measured from the rear towards +Z
		# in world projection, hence positive local X points to the garden.
		east=[east[1]] if address in GALLEYS else [[depth-1.47,1.48,1.33]]
	var windows=[[guest,fl,1.],[entrance,1.56],[lounge,fr,1.12]]
	if address==Pair.ELM:
		windows[0]=[guest,2.647,1.16]
		windows[2]=[3.799,3.473,.804]
	envelope(windows,back,
		[[center,1.45,1.],[depth*.56,1.37,1.04]],east)
	if spec[10]=="study":
		# Front reading room opens to the entrance hall, bedroom stays private.
		var length=depth-.1655+split_z()+.185
		var mid=-depth+.1655+length*.5
		wall_run(-1.96,mid,90,length,[mid-bedroom_door()])
		partition(-1.96,depth-.62,90,.909)
	else:
		wall_run(-1.96,0,90,2.*(depth-.1655),[-flex_door(),-bedroom_door()])
	partition((-width+.1655-2.041)*.5,split_z(),0,width-.1655-2.041)
	wet_corner(-1.879,1.26,-depth+3.11)
	if address in DINING_ROOMS:
		var end=width-.166
		wall_run((end+1.23)*.5,0,0,end-1.23,[.21])
	elif address in STREET_KITCHENS:
		partition(width-1.76,0,0,3.188)
	elif spec[10]=="den":
		partition(width-1.4,.06,0,2.469)
	cap()
	var extra="Phòng trẻ" if spec[10]=="child" else "Phòng may" if spec[10]=="sew" else "Thư phòng"
	zone(guest,(-depth+split_z())*.5,width-1.96,depth+split_z(),extra if address in FRONT_BEDS else "Phòng ngủ")
	var extension=spec[6][2] if address==Pair.OAK else 0.
	zone(guest,flex_door()+extension*.5,width-1.96,depth+extension-split_z(),"Phòng ngủ" if address in FRONT_BEDS else extra)
	zone(-.35,-depth+1.55,3.13,3.11,"Phòng tắm")
	zone((width+1.26)*.5,-depth*.5,width-1.26,depth,"Phòng khách" if address in STREET_KITCHENS else "Bếp")
	zone((width-1.96)*.5,depth*.5,width+1.96,depth,"Bếp" if address in STREET_KITCHENS else "Phòng khách")


func illumination(x:float,z:float,level:int)->Color:
	if address in Frontage.ENCLOSED and level==0 and x>width and x<width+3.58 and z>depth-6.51 and z<depth:
		var d=depth-z
		var light=.16+.56*exp(-.28*pow(d-4.,2.))
		return Color(.22+.66*exp(-.36*d),light,.08*exp(-.32*d),smoothstep(.05,1.21,d))
	if address==Music.FINLEY and x>Music.JAMB and z>0.:
		var edge=minf(minf(x-Music.JAMB,width-x),depth+spec[6][2]-z)
		var shade=super.illumination(x,z,level)
		shade.r=.18+.47*exp(-maxf(0.,edge)*.76)
		shade.a=smoothstep(-.12,.25,edge)
		return shade
	if address==Pair.OAK and x<Pair.RETURN and z>0.:
		var edge=minf(minf(x+width,Pair.RETURN-x),depth+spec[6][2]-z)
		var shade=super.illumination(x,z,level)
		shade.r=.18+.47*exp(-maxf(0.,edge)*.76)
		shade.a=smoothstep(-.12,.25,edge)
		return shade
	return super.illumination(x,z,level)

# Stepped shoulders use adjacent strips instead of coincident overlapping slabs.
func plate(y,h,r,c):
	var spans=[.48,.75,.92,1.]
	box(0,y,0,2*r*spans[0],h,2*r,c,METAL)
	for i in 3:
		for side in [-1,1]:
			box(side*r*(spans[i]+spans[i+1])*.5,y,0,r*(spans[i+1]-spans[i]),h,2*r*spans[2-i],c,METAL)

func build_roofs():
	if address=="Mill-1":
		preload("pruitt.gd").roof(self)
		return
	if address=="Ridge-0":
		preload("hyde.gd").roof(self)
		return
	if address==Porch.VAUGHN:
		Porch.gambrel(self)
		return
	if address==Pair.ELM:
		Pair.gibson_roof(self)
		return
	if address==Pair.OAK:
		Pair.hale_roof(self)
		return
	if address=="Ridge-5":
		Frontage.Joinery.price_roof(self)
		return
	if address=="Park-3":
		Frontage.Joinery.ellison_roof(self)
		return
	if address=="Elm-2":
		Frontage.Joinery.pearce_roof(self)
		return
	if Roofs.roof(self):return
	var front=spec[4]=="front"
	var ridge=depth if front else width
	var span=width if front else depth
	var rise:float=spec[5]
	var hip=spec[4]=="hip"
	var tiles=ceili((span+.49)/.47)
	var stride=(span+.49)/tiles
	at(0,floor_y,0,90. if front else 0.)
	layer="roof"
	for i in tiles:
		var end=ridge+.49-(span*.68*i/tiles if hip else 0.)
		var shoulder=(tiles-i)*stride
		var progress=float(i)/tiles
		var next=float(i+1)/tiles
		if spec[4]=="barn":
			progress=minf(progress*1.57,.27+progress*.73)
			next=minf(next*1.57,.27+next*.73)
		var base_y=3.063+rise*progress
		var dy=rise*(next-progress)
		var shift=i*stride*.32 if spec[4]=="salt" else 0.
		box(0,base_y+dy*.5,shift,end*2,dy,shoulder*2,spec[12],TAR,.009)
		for side in [-1,1]:
			box(0,base_y+.046,shift+side*(shoulder+.026),end*2+.014,.092,.056,Color(spec[12]).lightened(.074),TAR,.007)
			if not hip and i>0:
				box(side*(ridge+.498),base_y+dy*.5,shift,.044,dy,shoulder*2-.22,paint,WOOD)
		if i==0:
			for side in [-1,1]:
				var fascia=ridge if side>0 and address=="Ridge-3" else end
				box(0,3.015,side*(shoulder-.08),2.*fascia,.167,.167,trim,WOOD,.015)
	box(0,3.11+rise,(span+.49)*.32 if spec[4]=="salt" else 0.,2.*(ridge+.51-(span*.68 if hip else 0.)),.17,.29,Color(spec[12]).darkened(.18),TAR,.016)
	if spec[4]=="cross":
		gable(-width*.61,depth-.73,1.86,2.32,3.25,rise*.54,spec[12],8,0.,90.)
		at(-width*.61,0,depth+1.046)
		box(0,3.66,.01,.621,.59,.093,trim,WOOD,.015)
		for j in 4:box(0,3.49+j*.114,.061,.486,.07,.044,accent,WOOD,.007)
	Frontage.roof_details(self)
	if address==Music.DUNBAR:Music.dunbar(self)
	if address==Music.FINLEY:Music.finley_gable(self)
	if spec[8]!=0:
		var flue=width*spec[8]
		var top=floor_y+3.85+rise*(.37 if front else .93)
		var starts=begin_facade("walls")
		at(flue,0,0)
		layer="walls"
		base(.24*spec[8],top*.5,0,.78,top,1.091,"974d3a",BRICK)
		box(.24*spec[8],top,0,.904,.182,1.206,"cbbea2",STONE,.015)
		box(.24*spec[8],top+.18,0,.586,.205,.83,"65382d",BRICK,.008)
		if not facade_ranges.is_empty():end_facade("walls",starts)

func build_entry():
	if address==Porch.VAUGHN:
		Porch.portico(self)
		return
	if address==Porch.BARTON:
		Porch.bungalow(self)
		return
	if address==Pair.ELM:
		Pair.gibson_porch(self)
		return
	if address==Pair.OAK:
		Pair.arch(self)
		return
	if address=="Laurel-1":
		Roofs.norton(self)
		return
	var porch=spec[6]
	if address=="Ridge-4":
		Summer.glaze(self)
		porch=[1.56,porch[1],porch[2]]
	var length:float=porch[2]
	var center=(porch[1]-porch[0])*.5
	var half=(porch[0]+porch[1])*.5
	var face=depth+length
	at(center,0,depth)
	layer="roof"
	if address=="Elm-2":
		Frontage.Joinery.pearce_porch(self)
	elif address=="Ridge-3":
		# Front and side are fitted together by Frontage.wrap.
		pass
	elif half<2.:
		gable(center,depth+length*.5,length*.5+.26,half+.32,2.848,1.088,spec[12],7,0.,90.)
	else:
		for i in 5:
			var run=(length+.25)/5.
			box(0,3.021-i*.089,(i+.5)*run,2.*half+.56,.145,run,spec[12],RIB,.012)
	at(center,0,face-.185)
	layer="outside"
	box(0,2.532,0,2.*half+.356,.251,.27,accent,WOOD,.017)
	for side in [-1,1]:
		if address=="Ridge-4" and side<0:continue
		var post=half*side
		if Frontage.Joinery.pier(self,post,side,half,length):continue
		base(post,.331,0,.414,.662,.414,"9a6f50" if style==1 else paint,BRICK)
		box(post,.674,0,.473,.115,.473,trim,STONE,.012)
		base(post,1.56,0,.259,1.72,.259,trim,WOOD)
		box(post,2.342,0,.409,.158,.39,trim,WOOD,.018)
		if half<2.:box(post,2.622,-length*.5,.204,.2,length+.175,trim,WOOD,.012)
	# Both approach and porch are flush to avoid a phantom stair at the sidewalk.
	at(0,0,0)
	deck_shelter=Vector4(center,depth,half+.205,length)
	box(center,-.044,depth+length*.5,2.*half+.41,.12,length,HONEY,WOOD,.012)
	approach(face)
	for side in [-1,1]:
		var end:float=porch[1] if side==1 else -porch[0]
		var post=entrance+1.36*side
		if absf(end-post)<2.:continue
		var timber=address in Frontage.Joinery.TIMBER
		var post_color=Frontage.Joinery.LOG if timber else trim
		base(post,1.211,face-.185,.226,2.4,.226,post_color,WOOD)
		if timber:
			box(post,.137,face-.185,.329,.244,.349,"807360",STONE,.012)
			box(post,2.349,face-.185,.347,.151,.34,post_color,WOOD,.013)
		var gap=absf(end-post)-.255
		for h in [.24,.86]:box((end+post)*.5,h,face-.185,gap,.104,.129,post_color,WOOD,.008)
		var slots=ceili(gap/.265)
		for j in slots:box((end+post)*.5+((j+.5)/slots-.5)*gap,.55,face-.185,.085,.54,.085,accent,WOOD)
		hit((end+post)*.5,.48,face-.185,gap,.96,.129)
		if address=="Ridge-5":preload("price_hems.gd").porch(self,(end+post)*.5,face-.185)

	if address=="Elm-8":Roofs.cottage_frame(self,half,length)
	Frontage.porch(self)
	Frontage.wrap(self)
	Summer.canopy(self)
	if address=="Mill-1":preload("pruitt.gd").porch(self)

func approach(face):
	preload("front_garden.gd").path(self,face)

func build_wing():
	var wing=spec[7]
	if wing=="none":return
	var car=wing=="car"
	var extension=3.58 if car else 2.64 if wing=="woodshed" else 2.
	var run=6.51 if car else 3.84 if wing=="woodshed" else 4.48
	var middle=depth-run*.5 if wing!="woodshed" else -depth+run*.5
	at(width,0,middle)
	layer="roof"
	if car and address in Frontage.ENCLOSED:
		preload("motor_bay.gd").cover_bay(self,run,extension)
		at(width,0,middle)
	elif car:
		preload("motor_bay.gd").lean_to(self,run,extension)
	else:
		for j in 6:
			var pitch=(extension+.4)/6.
			box((j+.5)*pitch,2.93-.064*j,0,pitch,.147,run+.6,spec[12],RIB,.015)
	layer="outside"
	box(extension*.5,-.06,0,extension,.13,run,"aaa18c",STONE,.012)
	for k in [-1,1]:
		base(extension-.14,1.227,(run*.5-.14)*k,.277,2.454,.268,trim,WOOD)
		box(extension-.14,.287,(run*.5-.14)*k,.427,.579,.427,paint,BRICK,.016)
	box(extension-.14,2.433,0,.341,.19,run+.27,trim,WOOD,.02)
	if car:
		Frontage.motor_house(self,run,extension)
		preload("motor_bay.gd").equip(self,run,extension)
		at(width,0,middle)
		layer="outside"
		base(extension*.5,1.153,-run*.5,extension,2.31,.159,paint,WOOD)
		# Same +5 mm finish as the carport. A recessed top was entirely
		# under the level turf on eight of the ten family lots.
		var surface=-.0035 if "old_elm" in OS.get_cmdline_user_args() else .005
		box(extension*.5,surface-.061,(11.08-depth+run)*.5,extension,.122,11.08-depth,"aaa18c",STONE)
	elif wing=="woodshed":
		for j in 7:box(extension-.14,.205+.31*j,0,.131,.239,run-.545,accent,WOOD)
		hit(extension-.14,1.07,0,.258,2.14,run)
		# Keep the firewood at the closed end, crosswise to the viewing slit.
		for j in 3:
			for k in 5-j:base(1.243,.147+.292*k,.341+j*.34-run*.5,1.897,.288,.29,CEDAR,WOOD,.03)
	else:
		for j in 2:box(extension-.14,.32+j*.39,0,.143,.108,run-.519,accent,WOOD,.009)
		hit(extension-.14,.44,0,.13,.88,run)

func age_lot():
	preload("home_story.gd").build(self)

func fridge_door(index:int)->int:
	if "old_notes" in OS.get_cmdline_user_args():return super.fridge_door(index)
	var notes=preload("kitchen_life.gd").NOTES.get(address)
	if not notes:return super.fridge_door(index)
	return notes[index]

func kitchen(c,fit_x:=1.,back_depth:=.48)->void:
	super.kitchen(c,fit_x,back_depth)
	if address in LOTS:
		preload("kitchen_life.gd").dress(self,c,fit_x,back_depth)

func mug(x,y,z,c)->void:
	# Keep the handles pointing outwards, away from both plate rims.
	var table_frame=frame
	if furnishing_slot=="seat-b":
		frame=frame.rotated_local(Vector3.UP,PI)
		x=-x
		z=-z
	super.mug(x,y,z,c)
	frame=table_frame

func needlework(slot,variant,casting,thread,cloth_a,cloth_b):
	tag_item("treadle","Máy may và vải","decor",slot,variant,"../../world/homestead.gd::needlework")
	box(.176,.832,0,.888,.082,.498,casting,METAL,.015)
	box(.423,1.063,-.016,.301,.451,.322,casting,METAL,.02)
	box(.154,1.273,-.016,.824,.203,.369,casting,METAL,.026)
	box(-.181,1.11,0,.141,.217,.214,IRON,METAL,.014)
	box(-.181,.938,.014,.023,.133,.024,SILVER,METAL)
	box(.624,1.161,.0,.107,.248,.234,IRON,METAL,.021)
	box(.441,1.445,-.034,.081,.173,.084,thread,CLOTH,.009)
	box(.19,1.265,.179,.508,.049,.024,"46716b",METAL,.004)
	box(-.695,.814,0,.878,.041,.662,cloth_a,CLOTH,.009)
	box(-.856,.872,.03,.524,.079,.613,cloth_b,CLOTH,.011)
	end_item()

func fit():
	fitted=true
	layer="decor"
	if address=="Oak-3":preload("workroom.gd").window_quilt(self)
	if address==Music.FINLEY:Music.piano(self)
	if address=="Laurel-1":Roofs.glider(self)
	if address==Pair.ELM:Pair.seat(self)
	if address=="Ridge-4":Summer.tea(self)
	var swap=address in FRONT_BEDS
	var face=180. if swap else 0.
	var side=-1. if swap else 1.
	furnishing_slot="master"
	var bed_depth=depth+(spec[6][2] if address==Pair.OAK else 0.)
	var cobb=address=="Six-1"
	if cobb:at(-4.43,0,-4.64,90.)
	else:at(-width+1.565,0,side*(1.48-bed_depth),face)
	bed(DENIM if spec[9] else MOSS)
	if cobb:at(-5.145,0,-3.212,90.)
	else:at(-width+2.98,0,side*(.73-bed_depth),face)
	chest(.812,2)
	lamp(.691)
	at(-width+1.14,0,split_z()-.575*side,180.-face)
	wardrobe()
	if address==Pair.OAK:Pair.heirloom(self)
	if cobb:preload("rail_shift.gd").dress(self)
	furnishing_slot=spec[10]
	if spec[10]=="child":
		preload("junior.gd").dress(self,side)
	elif spec[10]=="sew":
		preload("workroom.gd").dress(self)
	else:
		preload("study.gd").dress(self)
	at(.022,0,-depth+1.329)
	washroom(true)
	at(-1.423,0,-depth+1.842,90)
	tub()
	furnishing_slot="kitchen"
	var front=address in STREET_KITCHENS
	var galley=address in GALLEYS
	if front or galley:
		at(width-.69,0,maxf(2.64,depth-2.82) if front else -depth+2.82,-90)
	else:
		at(width-1.87,0,-depth+.661)
	kitchen(MOSS if spec[9]==0 else CREAM if spec[9]==1 else DENIM,1.,.4585)
	if front:
		at(width*.515,0,depth*.49,90.)
	elif galley:
		at(maxf(3.267,(width+.1)*.5),0,-depth*.49)
	else:
		at((width+1.26)*.5,0,-depth*(.43 if address in DINING_ROOMS else .355),90. if address in DINING_ROOMS else 0.)
	dining()
	furnishing_slot="lounge"
	var cloth=MOSS if spec[10]=="sew" else DENIM if spec[10]=="den" else WINE
	if front:
		var x=(width+1.26)*.5
		at(x,0,-depth*.48)
		quilt(0,0,2.92,3.46,WINE,LINEN)
		at(x,0,.82-depth)
		sofa(cloth,3)
		at(x,0,-depth*.49)
		preload("parlour.gd").table(self)
		at(x,0,-.673,180.)
		crt()
	else:
		var wide=address in DINING_ROOMS
		var x=width*.574
		at(x,0,depth*.531)
		quilt(0,0,3.25,2.62,DENIM if spec[9] else WINE,LINEN)
		at(width-.79 if wide else 1.764,0,depth*.531,-90. if wide else 90.)
		sofa(cloth,2 if depth<5. else 3)
		at(x,0,depth*.531,90)
		preload("parlour.gd").table(self)
		at(1.69 if wide else width-.718,0,depth*.531,90. if wide else -90.)
		crt()
	if address in LOTS and "open_hall" not in OS.get_cmdline_user_args():
		wash_leaves=Pocket.new()
		wash_leaves.install(self)

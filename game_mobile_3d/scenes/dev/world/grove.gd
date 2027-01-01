extends Node3D
const Ecology=preload("ecology.gd")
const OUTCROP=7
const Hemlock=preload("hemlock_stand.gd")
const Oxbow=preload("oxbow_reach.gd")
const PondMeadow=preload("pond_meadow.gd")
const ReedBank=preload("reed_bank.gd")
const Brow=preload("bishop_brow.gd")
const Glade=preload("deerlick.gd")
var dress_glade=false
const HighFork=preload("high_fork.gd")
const UpperFork=preload("creek_bend.gd")
const Deadfall=preload("deadfall.gd")
var damp_wood=false
var fallen={}
var deadwood:ShaderMaterial
var log_shadows=false
var wet_stones=false
var fit_ledge=false
var stone_feet:Array[AABB]=[]
var map
var outcrops={}
const FloorPrint=preload("woodland_floor.gd")
const Cereal=preload("cereal.gd")
var harvest=preload("haymaking.gd").new()
var mat=ShaderMaterial.new()
var canopy_mat=ShaderMaterial.new()
var variants=[]
var rng:=RandomNumberGenerator.new()
var base=BoxMesh.new()
var stands={}
# StreetKit owns these colliders. Reserve their footprint without
# moving the hand-placed trunk or adding another collision body.
var street_feet={}
# Sparse exceptions where the CPU trunk flag would erase a wet or
# stony surface from the GPU's colour survey.
var underfoot:Dictionary[int,int]={}
var catalog={}
# The catalog and fringe are append-only during world assembly. Some
# downtown keys sit midway between regular cells. Index actual centres,
# retaining insertion order for ties in the streaming queue.
class StandIndex:
	const SIDE=150.
	var keys=[]
	var bins={}

	func nearby(source:Dictionary,here:Vector2,radius:float)->Array:
		if keys.size()!=source.size():
			keys=source.keys()
			bins.clear()
			for i in keys.size():
				var center=Vector2(keys[i])+Vector2(25.,25.)
				var bin_id=Vector2i((center/SIDE).floor())
				if not bins.has(bin_id):bins[bin_id]=PackedInt32Array()
				bins[bin_id].append(i)
		var lo=Vector2i(((here-Vector2.ONE*radius)/SIDE).floor())
		var hi=Vector2i(((here+Vector2.ONE*radius)/SIDE).floor())
		var ids=PackedInt32Array()
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var cell=Vector2i(x,y)
				if bins.has(cell):ids.append_array(bins[cell])
		ids.sort()
		var result=[]
		result.resize(ids.size())
		for i in ids.size():result[i]=keys[ids[i]]
		return result

var local_stands=StandIndex.new()
var border_stands=StandIndex.new()
var index_stands=false
var active={}
var waiting=[]
var cursor=Vector2.INF
var overview=Node3D.new()
var skyline=ShaderMaterial.new()
var herbs=[]
var slab_tips:=PackedVector3Array()
var viewer
var borders=preload("yard_borders.gd").new()
var yard_cuts={}
var mowing=0
var lean=0
var resettled=0
var uneven=false
var crop_stands=false
var corn_style="old"
var corn_mat:ShaderMaterial
var corn_aged=false
var wheat_mat:ShaderMaterial
var distant_wheat
var distant_corn
var corn_models={}
const CORN_STYLES=["old","A","B","C"]

func cycle_corn():
	if not corn_mat:return
	corn_style=CORN_STYLES[(CORN_STYLES.find(corn_style)+1)%CORN_STYLES.size()]
	if not corn_models.has(corn_style):
		corn_models[corn_style]=preload("corn_kit.gd").new().model(corn_style,corn_mat)
	herbs[7]=corn_models[corn_style]
	if distant_corn:distant_corn.visible=corn_style!="old" and map.nature_layer==0
	season(corn_aged)

const Rows=preload("corn_rows.gd")

func leaf_materials():
	if wheat_mat:return [mat,canopy_mat,corn_mat,wheat_mat]
	return [mat,canopy_mat,corn_mat] if corn_mat else [mat,canopy_mat]

func sow(node,rows):
	var plants=rows if corn_style=="old" else Rows.arrange(rows,corn_aged)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=herbs[7]
	mm.use_custom_data=corn_style!="old"
	mm.instance_count=plants.size()
	for i in plants.size():
		mm.set_instance_transform(i,plants[i])
		if mm.use_custom_data:mm.set_instance_custom_data(i,Rows.pigment(plants[i].origin,corn_aged))
	node.multimesh=mm
	# One shared stand per planted tile. Weeds occupy exposed soil
	# between rows and spread into failed patches after the outbreak.
	var weeds=node.get_node_or_null("Volunteer")
	if corn_style=="old":
		if weeds:weeds.free()
		return
	if not weeds:
		weeds=MultiMeshInstance3D.new()
		weeds.name="Volunteer"
		weeds.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		weeds.visibility_range_end=38.
		node.add_child(weeds)
	var tufts=MultiMesh.new()
	tufts.mesh=herbs[0]
	tufts.transform_format=MultiMesh.TRANSFORM_3D
	var wild=[]
	for t in rows:
		var p=t.origin
		var bits=hash(Vector2i(floori(p.z),floori(p.x))) & 65535
		if (bits&255)>=(33 if corn_aged else 4):continue
		var s=(.75 if corn_aged else .49)+float(bits>>8)*.001
		var offset=Vector3(.31 if bits&256 else -.31,0.,.29 if bits&512 else -.29)
		wild.append(Transform3D(Basis(Vector3.UP,float(bits>>10)*.25).scaled(Vector3.ONE*s),p+offset))
	tufts.instance_count=wild.size()
	for i in wild.size():tufts.set_instance_transform(i,wild[i])
	weeds.multimesh=tufts

func season(aged):
	corn_aged=aged
	if not corn_mat:return
	for root in map.near.values():
		for node in root.get_children():
			if node.has_meta("corn_rows"):sow(node,node.get_meta("corn_rows"))

var sedge=0
func private_preview(body):
	var args=OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or "bare" in args or "cp12-cover" in args:return
	if "study" not in args and (map.mode!="World" or DisplayServer.get_name()=="headless"):return
	var layer=load("res://scenes/dev/world/field_viewer.gd").new()
	add_child(layer)
	layer.cover_profile=map.cover_profile
	layer.can_grow_laurel=map.compact_world and map.mode=="World" and "cp16-old-shrubs" not in args
	if layer.open(body):
		viewer=layer
		if layer.blades:
			if map.mode!="World":layer.bloom_style=layer.Bloom.SPARSE
			layer.hummocks=map.mode=="World" and "trim_banks" not in args
			var ground=map.mat
			var reach=4
			if map.mode!="World" or "tile_grass" in args:reach=0
			elif "soft_ground" in args:reach=1
			elif "long_ground" in args:reach=2
			elif "ranged" in args:reach=3
			layer.link_ground(ground.get_shader_parameter("fleck"),reach)
			mat.set_shader_parameter("ranged",reach>=3)
			if corn_mat:corn_mat.set_shader_parameter("ranged",reach>=3)
			if wheat_mat:wheat_mat.set_shader_parameter("ranged",reach>=3)
			# The street survey finishes before Jade and the local viewer exist.
			if ground.get_shader_parameter("catchment"):
				layer.link_pasture(ground)
			if map.mode=="World" and "straight_lawns" not in args:
				mowing=1 if "mow_lanes" in args else 2 if "mow_pockets" in args else 3
			if ground.shader.code.contains("#define HOMESTEAD") and "flat_bed" not in args and "albedo" not in args:
				layer.enable_contacts(.47 if "dark_bed" in args else .29 if "light_bed" in args else .395)
				if layer.tuft_map:
					for receiver in [ground,map.park]:
						receiver.set_shader_parameter("roots",layer.tuft_map)
						if layer.print_shrubs:
							receiver.set_shader_parameter("shrub_bed",Vector2(layer.cover_profile.shrub_block,layer.cover_profile.shrub_contact))
						receiver.set_shader_parameter("leaf_bed",layer.contact_depth if map.nature_layer==0 else 0.)
			if mowing>0:
				prepare_verges()
				if "empty_swale" not in args:UpperFork.scour(self)
	else:layer.free()

# Small cut maps only in the residential corridors. Taper the unmown
# meadow beyond the survey lawn, leaving mailboxes, driveways and paths
# exactly where they are. Overlapping gardens share the closer cut.
func prepare_verges():
	for site in map.survey.lots:
		var tag:String=site[0]
		if not (tag.begins_with("Elm-") or tag.begins_with("Laurel-") or tag.begins_with("Mill-")):continue
		var bx=int(site[1])
		var bz=int(site[2])
		var curb=143 if tag.begins_with("Elm-") else 84 if tag.begins_with("Laurel-") else 24
		var depth=absi(curb-bz)
		var side=signi(curb-bz)
		var seed=hash(tag)&255
		var extent=12.4+float(seed&7)*.51
		for j in range(-17,depth-3):
			var z=bz+side*j
			for i in range(-25,26):
				var x=bx+i
				var drift=sin(float(x)*.21+float(z)*.34)+cos(float(z)*.41+seed)
				var cut=extent+(2.1 if i<0 else -.7)+drift*1.57+smoothstep(.0,14.,j)*2.2
				var keep=1.-smoothstep(cut-1.,cut+6.8,absf(i+.5))
				if mowing>=2:
					var stand=cos(x*.49+sin(z*.3))+sin(z*.38-x*.21)
					keep*=.45+.54*smoothstep(-1.32,.41,stand)
				keep*=smoothstep(-17.,-11.,j)
				if keep<=.01:continue
				clip_grass(x,z,keep)

func clip_grass(x:int,z:int,amount:float):
	# Keep the same exclusion for lawn borders and rear activity zones.
	var idx=map.index(x,z)*3
	var k:int=map.land[idx]
	if k!=0 and k!=2 and not (k==13 and map.land[idx+2]>0):return
	if k!=13 and map.land[idx+2]>=189:return
	var key=Vector2i(floori(x*.02),floori(z*.02))*50
	if not yard_cuts.has(key):
		var stamps=PackedByteArray()
		stamps.resize(2500)
		yard_cuts[key]=stamps
	var at=(z-key.y)*50+x-key.x
	yard_cuts[key][at]=maxi(yard_cuts[key][at],roundi(amount*255.))

# The four small Park lots back directly onto an unmown meadow. Follow the
# actual rear furniture anchors, not the cadastral rectangle or street grid.
func park_lawns(yards):
	if "long_park" in OS.get_cmdline_user_args() or "straight_lawns" in OS.get_cmdline_user_args():return
	var clearances={"creek.washline":Vector2(3.35,1.9),"creek.swing_frame":Vector2(2.8,2.8),
		"creek.picnic_set":Vector2(2.8,2.3),"creek.tomato_bed":Vector2(2.7,1.9)}
	for row in yards:
		var house=row[2]
		if not row[0].begins_with("Park-") or row[0] not in house.LOTS:continue
		for item in house.furniture_rows:
			if item.id not in clearances:continue
			var tr:Transform3D=house.global_transform*item.frame
			var inv=tr.affine_inverse()
			var inv_home=house.global_transform.affine_inverse()
			for x in range(floori(tr.origin.x)-11,floori(tr.origin.x)+12):
				for z in range(floori(tr.origin.z)-9,floori(tr.origin.z)+10):
					var p=Vector3(x+.5,tr.origin.y,z+.5)
					var q=inv*p
					var local=inv_home*p
					var d=(Vector2(q.x,q.z).abs()-clearances[item.id]).max(Vector2.ZERO).length()
					var yard=maxf(absf(local.x)-house.width+.64,absf(local.z+house.depth)-1.4)
					d=minf(d,yard)
					var falloff=3.35+.65*sin(x*.83+z*.41)+.42*cos(z*1.14)
					if d>=falloff:continue
					clip_grass(x,z,1.-smoothstep(.0,falloff,d))

var batch=SurfaceTool.new()
var bark_pass=false
var orchard_flare=3
var weathered=false
var forking=false
# Filled quarry notches used to be shallow water. The regional rock
# generator has an ordered stream. Preserve all its old accept/reject
# decisions, including the four defensive samples around each stone.
var _filled_shore:Dictionary={}
func _survey_rock(x,z)->int:
	if not _filled_shore.is_empty() and _filled_shore.has(map.index(x,z)):return 4
	return map.kind(x,z)
func setup(m,t):
	dress_glade=m.mode=="World" and m.survey.has("glade_trail") and "bare_glade" not in OS.get_cmdline_user_args()
	map=m
	_filled_shore.clear()
	if m.get("terrain_proof") and preload("cp16/terrain_proof.gd").selected(m)==8:
		var land_source=FileAccess.open(preload("cp16/terrain_proof.gd").SOURCE,FileAccess.READ)
		var raw_length:=land_source.get_32()
		var raw:=land_source.get_buffer(land_source.get_32()).decompress(raw_length,FileAccess.COMPRESSION_DEFLATE)
		var pit:=Rect2i(preload("cp16/quarry.gd").PIT)
		for z in range(pit.position.y,pit.end.y):
			var i:int=m.index(pit.position.x,z)
			for idx in range(i,i+pit.size.x):
				if raw[3*idx]==4 and m.land[3*idx]==15:_filled_shore[idx]=true
		print("Shore seed guard ",_filled_shore.size())
	index_stands=m.mode=="World" and "scan_stands" not in OS.get_cmdline_user_args()
	add_child(overview)
	skyline.shader=preload("skyline.gdshader")
	var args=OS.get_cmdline_user_args()
	if map.mode=="World" and "old_reeds" not in args:sedge=1 if "cove_fans" in args else 2 if "cove_wall" in args else 3
	if map.mode=="World" and "nursery" not in args:lean=1 if "pockets" in args else 2 if "ridge_full" in args else 3
	crop_stands=map.mode=="World" and "wide_batches" not in args
	uneven=map.mode=="World" and "even_firs" not in args
	if map.mode=="World" and "flat_crowns" not in args:
		skyline.set_shader_parameter("printed",true)
		skyline.set_shader_parameter("fleck",t)
	mat.shader=preload("leaves.gdshader")
	var printed="--old-grass" not in OS.get_cmdline_user_args()
	if printed:mat.set_shader_parameter("meadow",FloorPrint.new().bake())
	canopy_mat.shader=preload("crown.gdshader")
	if map.cover_profile:
		canopy_mat.set_shader_parameter("stepped_crowns",map.cover_profile.block_planting)
		canopy_mat.set_shader_parameter("crown_wrap",map.cover_profile.crown_wrap)
		canopy_mat.set_shader_parameter("crown_wind",map.cover_profile.crown_wind)
	var grain=m.mode=="World" and "plain_bark" not in args
	var leaf_print=Ecology.canopy_print(grain)
	forking=map.mode=="World" and "spiral_boughs" not in args
	if forking and "short_pull" not in args:canopy_mat.set_shader_parameter("skirt_pull",2.35)
	weathered=map.mode=="World" and "straight_snag" not in args
	orchard_flare=0 if not grain or "block_foot" in args else 2 if "split_foot" in args else 1 if "step_foot" in args else 3
	canopy_mat.set_shader_parameter("root_lip",.495 if orchard_flare==0 else .301)
	if grain:canopy_mat.set_shader_parameter("woodcut",1. if "dry_bark" in args else 2. if "flush_bark" in args else 3.)
	canopy_mat.set_shader_parameter("leaf_print",leaf_print)
	mat.set_shader_parameter("leaf_print",leaf_print)
	var spray=Ecology.spray()
	for material in [mat,canopy_mat]:
		material.set_shader_parameter("fleck",t)
		material.set_shader_parameter("spray",spray)
	bark_pass=true
	for i in 7:
		var mesh=preload("canopy.gd").new().build(self,i)
		mesh.surface_set_material(0,canopy_mat)
		variants.append(mesh)
	# Preserve the old herb and crop generator state independently of canopy edits.
	rng.seed=907
	for draw in 2*53+4*47:rng.randf()
	batch=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	fit_ledge=map.mode=="World" and "hanging_stone" not in args
	if fit_ledge:
		Ecology.stone(batch,Vector3(-.038,-.255,.0),Vector3(2.31,2.04,1.93),Color("80766f"),Color("a09784"),-2.48)
		Ecology.stone(batch,Vector3(-.25,.803,.018),Vector3(1.946,.996,1.74),Color("847973"),Color("929052"),0.,true)
		Ecology.stone(batch,Vector3(.81,-.16,.38),Vector3(1.12,1.13,1.15),Color("736e63"),Color("89856a"),-2.13)
	else:
		Ecology.stone(batch,Vector3(0,-.27,0),Vector3(2.45,2.54,1.92),Color("79756c"),Color("919081"))
		Ecology.stone(batch,Vector3(-.13,.75,.016),Vector3(2.14,1.1,1.63),Color("837d74"),Color("839053"))
		Ecology.stone(batch,Vector3(.99,-.16,.52),Vector3(1.38,1.68,1.26),Color("706f66"),Color("949083"))
	var rock=batch.commit()
	if fit_ledge:
		# Two rectangular supports, kept separate so the missing corner
		# between the two pieces can overhang a drop. Only quarter-turn yaw.
		var bases:Dictionary={}
		for p in rock.get_faces():
			if p.y< -1.:
				bases[p.y]=bases.get(p.y,AABB(p,Vector3.ZERO)).expand(p)
		for box in bases.values():stone_feet.append(box)
	rock.surface_set_material(0,mat)
	variants.append(rock)
	for i in [8,9]:
		var tree=preload("canopy.gd").new().build(self,i)
		tree.surface_set_material(0,canopy_mat)
		variants.append(tree)
	bark_pass=false
	damp_wood=m.mode=="World" and "--plain-logs" not in OS.get_cmdline_user_args()
	log_shadows=damp_wood and ("timber_shadow" in args or (m.cover_profile and m.cover_profile.deadfall_shadows))
	wet_stones=printed and m.mode=="World" and "old_stream" not in args and "dry_stones" not in args
	var wood=Deadfall.new() if damp_wood else null
	deadwood=wood.mat if wood else null
	for k in 18:
		if damp_wood and k in [13,16]:
			var brackets=wood.rooted and "old_brackets" not in args
			herbs.append(wood.build(k,0 if brackets else -1))
			if brackets:
				fallen[k]=[herbs[k],wood.build(k,1)]
				if k==13:fallen[k].append(wood.build(k,2))
			continue
		if sedge>0 and k in [3,17]:
			# Keep the previous draw order of the seed generator. No
			# adjacent cereal, orchard, or herb changes in a reed A/B.
			for unused in (9 if k==17 else 32):rand()
			var clump=Cereal.rushes(k==17,map.cover_profile.rush_tilt,map.cover_profile.rush_fold) if map.cover_profile else Cereal.rushes(k==17)
			clump.surface_set_material(0,mat)
			herbs.append(clump)
			continue
		if printed and k in FloorPrint.SHAPES:
			# Eight old sprigs consumed angle, radius, height and tone. Keep
			# the cereal, cattail and shrub seeds identical for A/B reviews.
			for unused in 8*4:rand()
			var cluster=FloorPrint.clump(k)
			cluster.surface_set_material(0,mat)
			herbs.append(cluster)
			continue
		batch=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		var color=Color(["88ad32","608537","b5b648","96a840","6b832f","a79543","e5b957","87a127","d4be6b","ab8e4c","7d9834","718f36","82826b","573923","7b9543","907d68","65783e","7d943e"][k])
		if k==11:
			var clipped=printed and map.cover_profile and map.cover_profile.block_planting and map.cover_profile.planted_beds
			for j in 4:
				var x=rand()-.5
				var y=.22+rand()*.18
				var z=rand()-.5
				var tint=color.darkened(.27*rand())
				if clipped:
					# Two large leaves and two lower shoulders on a common
					# 1/16 grid. Retain the same random stream for crops.
					var leaf=[[-1,5,0,12,12,12],[2,10,0,10,6,10],[-5,7,3,6,6,8],[5,4,-4,6,8,6]][j]
					timber(leaf[0]/16.,leaf[1]/16.,leaf[2]/16.,leaf[3]/16.,leaf[4]/16.,leaf[5]/16.,Color(["415d2d","678d3c","5b8033","537635"][j]),true)
					continue
				if not printed:
					timber(x,y,z,.72,.58,.72,tint)
					continue
				if j==0:timber(0,.247,0,.753,.622,.731,Color("466025"),true)
				else:timber(x*.82,.31+y*.42,z*.79,.624,.512,.545,tint,true)
			if printed:
				for j in 4:
					var a=j*PI*.5+.7
					if clipped:Ecology.frond(batch,Vector3(-sin(a)*.13,.58,cos(a)*.13),a,.47,.31,Color("658536"))
					else:Ecology.frond(batch,Vector3(-sin(a)*.16,.61,cos(a)*.16),a,.97,.69,Color("698832"))
		if k==12:
			Ecology.chip(batch,Vector3.ZERO,Vector3(.66,.37,.49),color,Color("81874f"))
			Ecology.chip(batch,Vector3(.21,0,.15),Vector3(.31,.154,.245),Color("726e63"),Color("928e79"))
		if k==15:
			Ecology.chip(batch,Vector3.ZERO,Vector3(.28,.165,.21),Color("726859"),Color("a49a83"))
			Ecology.chip(batch,Vector3(.164,0,.119),Vector3(.13,.078,.17),Color("615c53"),Color("888675"))
		if k==16:
			timber(0,.146,0,.463,.583,.459,Color("543820"))
			timber(0,.433,0,.371,.035,.367,Color("ba955d"))
			timber(.141,.087,-.23,.193,.224,.22,Color("65783e"))
		if k==13:
			timber(0,.17,0,2.48,.45,.46,color)
			timber(1.218,.17,0,.089,.347,.37,Color("ae8450"))
			timber(-.6,.38,0,.2,.22,.22,color)
		if k==17:
			# Cattails: paired blades, dark seed spike and a pale dry tip.
			for j in 3:
				var root=Vector3(rand()*.48-.24,0,rand()*.48-.24)
				var length=.73+rand()*.53
				var blade=Vector3(.064,0,0).rotated(Vector3.UP,j*2.4)
				sprig(root,blade,length*.81,color.srgb_to_linear())
				sprig(root,blade.rotated(Vector3.UP,PI*.5),length*.68,Color("97ab56").srgb_to_linear())
				timber(root.x,length*.5-.04,root.z,.035,length,.035,Color("838847"))
				timber(root.x,length,root.z,.067,.206,.067,Color("704526"))
				timber(root.x,length+.115,root.z,.038,.044,.038,Color("d6ae68"))
		if k==7:
			Cereal.maize(batch)
		for l in (0 if k in [7,11,12,13,15,16,17] else 10 if k==6 else 8):
			var a=rand()*TAU
			var u=Vector3(cos(a),0,sin(a))
			var p=u*rand()*.395
			var h=(.49+rand()*.51)*[.44,.39,.58,.97,.29,.36,.91,1.87,.28,.44,.28,.4,.4,.4,.74][k]
			var hue=color.darkened(rand()*.16).srgb_to_linear()
			if k==6:Cereal.wheat(batch,p,u,h,hue,l)
			else:sprig(p,u*.095,h,hue)
		if k==0 or k==2:
			sprig(Vector3.ZERO,Vector3(.02,0,.02),.55,Color("637a2b").srgb_to_linear())
			for a in [0.,1.57]:sprig(Vector3.UP*.525,Vector3(.072,0,0).rotated(Vector3.UP,a),.09,Color("fff4cf" if k==0 else "b690f2").srgb_to_linear())
		batch.index()
		var mesh=Cereal.ranges(batch.commit(),k)
		mesh.surface_set_material(0,mat)
		herbs.append(mesh)
	if map.mode=="World" and "corn=old" not in args:
		corn_style="A" if "corn=A" in args else "C" if "corn=C" in args else "B"
		var kit=preload("corn_kit.gd").new()
		corn_mat=ShaderMaterial.new()
		corn_mat.shader=preload("corn.gdshader")
		corn_mat.set_shader_parameter("corn_sheet",kit.paint())
		if "still_leaf" in args:corn_mat.set_shader_parameter("corn_wind",0.)
		corn_models["old"]=herbs[7]
		herbs[7]=kit.model(corn_style,corn_mat)
		corn_models[corn_style]=herbs[7]
		if not map.compact_world and "short_corn" not in args:distant_corn=kit.skyline(self,map,corn_mat)
		if not map.compact_world and "plain_wheat" not in args:
			var grain_kit=preload("wheat_kit.gd").new()
			wheat_mat=corn_mat.duplicate()
			wheat_mat.set_shader_parameter("wheat",true)
			wheat_mat.set_shader_parameter("corn_sheet",grain_kit.straw())
			herbs[6]=grain_kit.heads(wheat_mat)
			distant_wheat=grain_kit.skyline(self,map,wheat_mat,6)
	# Gravel breaks the surface only in shallow clusters. The bottom extends
	# through the bed even at the highest accepted water depth.
	batch=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	Ecology.chip(batch,Vector3(0,-.405,.04),Vector3(.84,1.01,.74),Color("56554b"),Color("94907b"),wet_stones)
	Ecology.chip(batch,Vector3(.229,-.324,-.32),Vector3(.41,.67,.322),Color("575446"),Color("af9c7c"),wet_stones)
	var shingle=batch.commit()
	shingle.surface_set_material(0,mat)
	for pt in shingle.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if not slab_tips.has(pt):slab_tips.append(pt)
	herbs.append(shingle)
	harvest.survey(self)
	if map.compact_world:harvest.rolls.clear()
	herbs.append(harvest.windrow(mat))

func rand():return rng.randf()
func timber(x,y,z,w,h,d,col,bush=false):
	var arr=base.get_mesh_arrays()
	var c=col.srgb_to_linear()
	# Keep the long axis on the branch, even on end faces.
	var along=0.
	if bark_pass and maxf(w,d)>h*1.5:along=-1. if w>d else -2.
	for i in arr[Mesh.ARRAY_INDEX]:
		var normal=arr[Mesh.ARRAY_NORMAL][i]
		var point=arr[Mesh.ARRAY_VERTEX][i]
		if bush and not bark_pass and map and map.cover_profile and map.cover_profile.planted_beds and normal.y==0.:
			normal=(normal+Vector3.UP*.4*map.cover_profile.shrub_wrap).normalized()
		batch.set_normal(normal)
		if bark_pass or bush:batch.set_uv2(Vector2(point.x,point.z) if normal.y else Vector2(point.z if normal.x else point.x,point.y))
		batch.set_color(c)
		# Reserve the second coordinate on horizontal wooden boughs.
		batch.set_uv(Vector2(-.25,0.) if bush else Vector2(0.,along))
		batch.add_vertex(Vector3(x,y,z)+arr[Mesh.ARRAY_VERTEX][i]*Vector3(w,h,d))
func height_at(x,z):
	if map.mode!="C" or map.kind(x,z) in [3,4,5,13,15]:return map.ground(x,z)
	var u=floorf(x-.5)
	var v=floorf(z-.5)
	var t=x-.5-u
	return lerpf(lerpf(map.ground(u,v),map.ground(u+1,v),t),lerpf(map.ground(u,v+1),map.ground(u+1,v+1),t),z-.5-v)
# These receive permanent collision from StreetKit. Only stream the visuals.
func street_tree(point:Vector3,h:float,spread:float,fruit:=false,species:=-1):
	# Group sparse streets from four neighbouring cells at their centre.
	# Keep each rural cell separate where natural stands already use the batch.
	var tile=Vector2i(floori(point.x/50.),floori(point.z/50.))*50
	if map.cover_profile and map.cover_profile.block_planting:
		if not street_feet.has(tile):street_feet[tile]=PackedInt32Array()
		street_feet[tile].append(floori(point.x)-tile.x+50*(floori(point.z)-tile.y))
	if absf(point.x)<100. and absf(point.z)<125.:
		tile=Vector2i(floori(point.x/100.),floori(point.z/100.))*100+Vector2i(25,25)
		if not catalog.has(tile):catalog[tile]={}
	var seed_id=absi(hash(Vector2i(roundi(point.x*8),roundi(point.z*8))))
	var kind=[2,3,2,4,3,2,3,5,4,3,2][seed_id%11]
	if species>=2:kind=species
	var height=h/[11.11,10.19,11.96,10.44][kind-2]
	var reach=clampf(height*spread*.94,.48,1.05)
	if fruit:
		kind=8 if point.z< -34. else 9
		reach=clampf(spread,.83,1.06)
		height=h/5.21
	var transform_tree=Transform3D(Basis(Vector3.UP,(seed_id/11%4)*PI*.5).scaled(Vector3(reach,height,reach)),point)
	var group=catalog[tile]
	if not group.has(kind):group[kind]=[]
	group[kind].append(transform_tree)

# Shared canopy silhouettes cover both the distant skyline and atlas.
# Clusters are coarser than the near stand but keep the exact tree transforms.
func finish_street_trees():
	var mesh=QuadMesh.new()
	mesh.material=skyline
	var batches={}
	var colors=[]
	for code in ["315335","3a5c36","668338","496726","81994b","a87833","605041","ffffff","628133","61763b"]:
		colors.append(Color(code).srgb_to_linear())
	for key in catalog:
		var cell=Vector2i((Vector2(key)/150.).floor())
		for id in catalog[key]:
			if id==OUTCROP:continue
			if not batches.has(cell):batches[cell]=[]
			batches[cell].append([id,catalog[key][id]])
	for cell in batches:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=mesh
		var count=0
		for group in batches[cell]:count+=group[1].size()
		mm.instance_count=count
		var i=0
		for group in batches[cell]:
			var color=colors[group[0]]
			color.a=group[0]*.1
			for tr in group[1]:
				mm.set_instance_transform(i,tr)
				mm.set_instance_color(i,color)
				i+=1
		var layer=MultiMeshInstance3D.new()
		layer.multimesh=mm
		layer.extra_cull_margin=21.
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		overview.add_child(layer)

# Domain warp in metres, evaluated across the ridge rather than in a
# repeating tile. Move a trunk only onto untouched forest floor. Keeping
# the same owner also keeps physics, the overview and all LODs together.
func natural_site(key:Vector2i,loc:Vector3,occupied:Dictionary)->Vector3:
	var x:=loc.x
	var z:=loc.z
	var seed:=hash(Vector2i(floori(x),floori(z)))
	var u:=.137*x+.103*z+.84*cos(.19*z)
	var v:=.121*z-.105*x+.72*sin(.107*x)
	var dx:=.014*float(seed&255)-1.78
	var dz:=.014*float((seed>>8)&255)-1.78
	var power:=3.4 if lean==1 else 6.9
	var off:=Vector2(dx+power*sin(u),dz+power*cos(v))
	for amount in [1.,-.62]:
		var px:=x+off.x*float(amount)
		var pz:=z+off.y*float(amount)
		if px<key.x+1.62 or px>key.x+48.38 or pz<key.y+1.62 or pz>key.y+48.38:continue
		var tile:=Vector2i(floori(px),floori(pz))
		if occupied.has(tile):continue
		if tile.x<map.offset.x+3 or tile.y<map.offset.y+3 or tile.x>=map.offset.x+map.span.x-3:continue
		px=tile.x+clampf(px-tile.x,.21,.79)
		pz=tile.y+clampf(pz-tile.y,.21,.79)
		if map.cover_profile and map.cover_profile.block_planting:
			px=tile.x+.5
			pz=tile.y+.5
		var idx:int=map.index(px,pz)
		var ground:PackedByteArray=map.land
		if ground[3*idx]!=1 or ground[3*idx+2]>0:continue
		var stride:int=map.span.x
		var open:=true
		for step in [-3,3,-3*stride,3*stride,-2-2*stride,2-2*stride,-2+2*stride,2+2*stride]:
			if ground[(idx+step)*3]!=1:
				open=false
				break
		if not open:continue
		for j in range(-2,3):
			for i in range(-2,3):
				var other=occupied.get(Vector2i(tile.x+i,tile.y+j))
				if other!=null and (px-other.x)**2+(pz-other.z)**2<4.41:
					open=false
					break
			if not open:break
		if not open:continue
		occupied.erase(Vector2i(floori(x),floori(z)))
		var site:=Vector3(px,map.top[idx]-.08,pz)
		occupied[tile]=site
		resettled+=1
		return site
	return loc

# Choose a nearby bed for an exposed toe without moving a supported rock.
# Sample the lower core and the offset fragment separately at their bases.
func hanging(tr:Transform3D)->float:
	var worst:=0.
	for box in stone_feet:
		var contact:AABB=tr*box
		for z in range(floori(contact.position.z),ceili(contact.end.z)):
			for x in range(floori(contact.position.x),ceili(contact.end.x)):
				worst=maxf(worst,contact.position.y-map.ground(x,z))
	return worst

func ledge_site(original:Transform3D,cell:Vector2i,others:Array,trunks:Array)->Transform3D:
	var best:=original
	var mark:=hanging(best)
	if mark==0.:return original
	mark+=.4
	for step in [Vector2i.ZERO,Vector2.LEFT*.38,Vector2.RIGHT*.38,Vector2.UP*.38,Vector2.DOWN*.38,
			Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,
			Vector2i(-1,-1),Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),
			Vector2i.LEFT*2,Vector2i.RIGHT*2,Vector2i.UP*2,Vector2i.DOWN*2]:
		var distance=step.length()
		if distance*.047>mark:break
		var x=original.origin.x+step.x
		var z=original.origin.z+step.y
		if x<cell.x or z<cell.y or x>=cell.x+50 or z>=cell.y+50 or _survey_rock(x,z)!=15:continue
		if Vector2(x,z).distance_squared_to(Vector2(276.5,-80.5))<64.:continue
		var root=Vector3(x,map.ground(x,z)-.15,z)
		var safe=true
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			if _survey_rock(x+d.x*2.,z+d.y*2.) not in [0,1,2,15]:safe=false
		if not safe:continue
		if distance>0.:
			for placed in [others,trunks]:
				for t in placed:
					if Vector2(t.origin.x-x,t.origin.z-z).length_squared()<6.:safe=false
		if not safe:continue
		for turn in 4:
			var probe=Transform3D(original.basis.rotated(Vector3.UP,turn*PI*.5),root)
			var gap=hanging(probe)
			var score=gap+(.4 if gap>0. else 0.)+.047*distance+.031*absf(root.y-original.origin.y)
			if score<mark:
				mark=score
				best=probe
				if mark<.001:return probe
	return best

# Test intermediate steps too. An endpoint alone can skip a narrow path.
func bank_clear(x:float,z:float)->bool:
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		for j in range(1,4):
			if map.kind(x+axis.x*j,z+axis.y*j) in [9,10,11,12,13,14]:return false
	return true

const Willow=preload("willow_rise.gd")
func willow_sector(key:Vector2i)->bool:
	return map.mode=="World" and ((key.x==-650 and key.y in [350,400]) or (key.y==550 and key.x in [-650,-600]))

func camp_cell(key:Vector2i)->bool:
	return key.x in [800,850] and key.y in [400,450,500] and map.survey.has("camp_trail")

func camp_clear(x:float,z:float,gap:float)->bool:
	if absf(x-814.)<7.56+gap and absf(z-510.5)<8.1+gap:return true
	if absf(x-850.5)<2.62+gap and absf(z-494.)<1.49+gap:return true
	if absf(x-850.5)<6.35+gap and absf(z-489.5)<4.36+gap:return true
	if absf(x-857.5)<4.15+gap and absf(z-452.5)<5.1+gap:return true
	if absf(x-826.5)<4.15+gap and absf(z-469.5)<5.1+gap:return true
	if z>=452. and z<487.:
		return (absf(x-857.5)<4.15+gap and absf(z-469.5)<5.92+gap) or (absf(x-852.)<2.1+gap and absf(z-469.5)<4.26+gap)
	if z<490.:return absf(x-845.5)<4.1+gap and absf(z-442.5)<.77+gap
	return (absf(x-851.5)<1.75+gap and absf(z-502.5)<1.48+gap) or Vector2(x-841.5,z-510.5).length_squared()<pow(6.1+gap,2)

func canopy(key):
	var camp=camp_cell(key)
	var willow=willow_sector(key)
	var hemlock=map.mode=="World" and key.x in [700,750,800] and key.y>=300 and key.y<=450 and "plain_east" not in OS.get_cmdline_user_args()
	if catalog.is_empty():borders.prepare_rows(map,OS.get_cmdline_user_args())
	rng.seed=hash(key)+1971
	var groups={}
	var trunks=[]
	var shelter=[]
	var shore=[]
	for j in 10:
		for i in 10:
			var x=key.x+i*5+rand()*4+.5
			var z=key.y+j*5+rand()*4+.5
			# A double just below an integer can round onto the next
			# half-block when written to the float32 instance transform.
			# Keep the chosen survey square and the order of RNG draws.
			var stored:=Vector2(x,z)
			if floori(stored.x)!=floori(x):x=floorf(x)+.875
			if floori(stored.y)!=floori(z):z=floorf(z)+.875
			var k=map.kind(x,z)
			if k in [3,5]:
				var u=floori(x)
				var v=floori(z)
				var stand=sin(.091*u+.033*v)+cos(.126*v-.067*u)
				if stand>-.21 and absi(hash(Vector2i(u,v)))%10<8:shore.append(Vector2(u+.5,v+.5))
			if k==19 and map.land[map.index(x,z)*3+2]==255:
				shelter.append(Vector2(floorf(x)+.5,floorf(z)+.5) if map.cover_profile and map.cover_profile.block_planting else Vector2(x,z))
			if k not in [0,1,2,3]:continue
			# Coherent groves interleaved with glades and sheltered understory.
			var pocket=sin(x*.059+sin(z*.049))+cos(z*.091-x*.024)
			var density=.616+.241*pocket if k==1 else .31+.19*pocket if k==3 else .041*maxf(0.,pocket-.31)
			if rand()>density:continue
			var valid=true
			for side in [Vector2(3,0),Vector2(-3,0),Vector2(0,3),Vector2(0,-3)]:
				if map.kind(x+side.x,z+side.y) in [9,10,11,12,13,14]:valid=false
			if not valid:continue
			if x>226 and x<300 and z> -95 and z< -42:continue
			var r=rand()
			var highland=clampf(.11+height_at(x,z)*.016+smoothstep(91.,322.,-z)*.48+.24*sin(.018*x-.017*z),.05,.92)
			var id=(0 if pocket<.24 else 1) if rand()<highland else 2 if r<.33 else 3 if r<.73 else 4 if r<.943 else 5
			if r>.984:id=6
			if k==3:id=4
			var east=hemlock and k==1 and x<830. and z<494.
			if east:id=Hemlock.species(x,z,id)
			var s=(.34+rand()*.49 if pocket<-.47 else .6+rand()*.83)
			if k==3:s*=.76
			var root=Vector3(x,height_at(x,z)-.08,z)
			if map.cover_profile and map.cover_profile.block_planting:
				root.x=floorf(x)+.5
				root.z=floorf(z)+.5
			var tr=Transform3D(Basis(Vector3.UP,round(rand()*4)*PI*.5).scaled(Vector3.ONE*s),root)
			# Short wind-scoured cohorts and sporadic leaders break horizontal
			# rows. Preserve trunk clearances, stand RNG and survey coordinates.
			if uneven and k==1 and id<2:
				var copse=sin(.074*x+.142*z+sin(.055*z)*1.4)+cos(.089*x-.068*z)
				var age=(hash(Vector2i(floori(x),floori(z)))&255)/255.
				var growth=.67+.49*smoothstep(-1.42,1.32,copse)+.22*(age-.44)
				if lean==3 and z< -320. and tr.origin.y>20.:
					# Cohorts of first-growth trees mark old windthrow gaps.
					var exposure=sin(x*.066-z*.043+sin(z*.121))+cos(z*.115+sin(x*.132)*.64)
					var gap=smoothstep(.42,1.48,exposure+.38*(age-.5))
					s=maxf(.34,s*(1.-gap*.53))
					tr.basis=tr.basis.orthonormalized().scaled(Vector3.ONE*s)
				tr.basis.y.y=clampf(s*growth,.34,1.56)
			if east and id<2:tr=Hemlock.shape(tr)
			# A narrow sightline down the old East Bluff cable cut. Filter
			# after shaping so neighbouring stands keep their original seed.
			if x>828. and x<906. and z< -290. and map.survey.has("quarry"):
				if absf(z+326.+(x-897.)*.295)<5.+.075*(906.-x):continue
			if willow and Willow.clear_ground(x,z,2.6):continue
			if camp and camp_clear(root.x,root.z,2.7):continue
			if key.x in [-700,-650] and key.y==300 and map.survey.has("radio_track"):
				if absf(root.x+685.)<4.5 and absf(root.z-331.)<5.:continue
				# Thin only the narrow wedge aligned with the old viewing scope.
				var reach=root.x+684.
				if reach>0. and reach<38. and absf(root.z-329.+reach*.5)<2.7+reach*.04:continue
			if key.x in [-850,-800] and key.y in [400,450] and map.survey.has("radio_track"):
				if absf(root.x+816.)<18.5 and absf(root.z-460.)<15.:continue
			if key.x in [-600,-550] and key.y in [-550,-500] and map.survey.has("lookout_trail"):
				if absf(root.x+578.5)<8.4 and absf(root.z+503.5)<12.4:continue
				var outlook=Vector2(root.x+578.5,root.z+507.5)
				if outlook.y>0. and outlook.length()<29.:
					var age=lerpf(.51,1.4,smoothstep(13.,29.,outlook.length()))
					tr.basis=tr.basis.scaled(Vector3.ONE*minf(1.,age/tr.basis.y.length()))
			# Regrowth on the uphill side of the infirmary. Keep the older
			# trees beyond the clearing and the existing ground pattern.
			if camp and root.x>862. and root.x<881. and absf(root.z-452.5)<17.:
				var edge=Vector2(root.x-857.5,root.z-452.5).length()
				var cap=lerpf(.44,1.5,smoothstep(10.,21.,edge))
				tr.basis=tr.basis.scaled(Vector3.ONE*minf(1.,cap/tr.basis.y.length()))
			if k==3 and map.cover_profile and map.cover_profile.block_planting and not bank_clear(root.x,root.z):continue
			if not groups.has(id):groups[id]=[]
			groups[id].append(tr)
			trunks.append(tr)
	if lean and key.y<=-350 and (groups.has(0) or groups.has(1)):
		var occupied={}
		for tr in trunks:occupied[Vector2i(floori(tr.origin.x),floori(tr.origin.z))]=tr.origin
		var moved={}
		for species in [0,1]:
			if not groups.has(species):continue
			var pines=groups[species]
			for i in pines.size():
				var old=pines[i].origin
				if old.y<20. or map.kind(old.x,old.z)!=1 or map.land[map.index(old.x,old.z)*3+2]!=0:continue
				var at=natural_site(key,old,occupied)
				if at!=old:
					moved[old]=at
					pines[i].origin=at
		for i in trunks.size():
			var pt=trunks[i].origin
			if pt in moved:trunks[i].origin=moved[pt]
	# A separate seed keeps neighbouring, previously reviewed stands intact.
	var state=rng.state
	rng.seed=hash(key)+1986
	for point in shelter:
		var id=2 if rand()<.76 else 3
		var size=.32+.49*rand()
		var root=Vector3(point.x,height_at(point.x,point.y)-.08,point.y)
		var tr=Transform3D(Basis(Vector3.UP,rng.randi_range(0,3)*PI*.5).scaled(Vector3.ONE*size),root)
		if not groups.has(id):groups[id]=[]
		groups[id].append(tr)
		trunks.append(tr)
	rng.state=state
	var oxbow=map.mode=="World" and key.x in [300,350] and key.y in [300,350] and "bare_oxbow" not in OS.get_cmdline_user_args()
	for point in shore:
		var u=point.x
		var v=point.y
		if absf(v-390.)<7. and absf(u-682.)<25.:continue
		if absf(v-24.)<12. or absf(u+46.)<9. or absf(u-214.)<6.:continue
		var open=true
		for gap in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2(-.7,.7),Vector2(.7,.7),Vector2(-.7,-.7),Vector2(.7,-.7)]:
			if map.kind(u+3.*gap.x,v+3.*gap.y) in [9,10,11,12,13,14]:open=false
		if not open:continue
		if map.cover_profile and map.cover_profile.block_planting and not bank_clear(u,v):continue
		var root=Vector3(u,map.ground(u,v)-.08,v)
		for stem in trunks:
			if stem.origin.distance_squared_to(root)<11.:open=false
		if not open:continue
		var bits=absi(hash(Vector2i(floori(v),floori(u))))
		var id=[2,3,4,4,4][bits%5]
		var size=.32+.0016*((bits>>5)&255)
		var tr=Transform3D(Basis(Vector3.UP,(bits%4)*PI*.5).scaled(Vector3.ONE*size),root)
		if not groups.has(id):groups[id]=[]
		groups[id].append(tr)
		trunks.append(tr)
	# The pier pair and the two shelves just upstream of the timber bridge.
	var stand=[]
	if key==Vector2i(-500,300):
		stand=[[-482.5,306.5,3,.87],[-466.5,309.5,4,.71],[-463.5,305.5,2,.48]]
	elif map.mode=="World" and key.y==-150 and key.x in [200,250] and "open_bend" not in OS.get_cmdline_user_args():
		# Leave a clear view up the hollow between these two groups.
		if key.x==200:
			stand=[[247.5,-123.5,2,.89],[245.5,-119.5,0,1.04],[241.5,-114.5,1,.63],
				[236.5,-124.5,4,.56],[234.5,-133.5,2,.8]]
		else:
			stand=[[269.5,-118.5,2,.76],[266.5,-117.5,1,.59],[254.5,-134.5,4,.51]]
	var fork=map.mode=="World" and key.y>=-300 and key.y<=-200 and key.x>=-700 and key.x<=-550 and "empty_swale" not in OS.get_cmdline_user_args()
	var edge_stand=hemlock and "high_east" not in OS.get_cmdline_user_args()
	if camp:HighFork.plant(map,key,stand,Hemlock.CAMP,Hemlock.SHADE)
	if edge_stand:HighFork.plant(map,key,stand,Hemlock.EAST,Hemlock.GROVE)
	if fork:UpperFork.plant(map,key,stand)
	var upper=map.mode=="World" and key.x>=-650 and key.x<=-550 and key.y in [-350,-300] and "bare_ledges" not in OS.get_cmdline_user_args()
	if upper:HighFork.plant(map,key,stand)
	var glade=dress_glade and key.y in [-550,-500] and key.x>=-450 and key.x<=-300
	if glade:HighFork.plant(map,key,stand,Glade.RIDGE,Glade.PINES)
	var pond=map.mode=="World" and key.y in [300,350] and key.x>=-600 and key.x<=-450 and "bare_pond" not in OS.get_cmdline_user_args()
	if pond:
		PondMeadow.open_bars(groups,trunks)
		HighFork.plant(map,key,stand,PondMeadow.FIELD,PondMeadow.PINES)
	var landing=map.mode=="World" and key.x in [600,650] and key.y in [0,50] and "bare_landing" not in OS.get_cmdline_user_args()
	if oxbow:
		Oxbow.clear_bed(groups,trunks)
		HighFork.plant(map,key,stand,Oxbow.FIELD,Oxbow.PINES)
	if landing:HighFork.plant(map,key,stand,ReedBank.BEND,ReedBank.PINES)
	if map.compact_world:stand.clear()
	var row=borders.woodlots.get(key,[])
	if not row.is_empty():stand.append_array(row)
	if not stand.is_empty():
		for tree in stand:
			var root=Vector3(tree[0],map.ground(tree[0],tree[1])-.08,tree[1])
			if trunks.any(func(t):return t.origin.distance_squared_to(root)<10.):continue
			var tr=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*tree[3]),root)
			if not groups.has(tree[2]):groups[tree[2]]=[]
			groups[tree[2]].append(tr)
			trunks.append(tr)
			if not row.is_empty():borders.stems.append(root)
	if upper and key.x==-600:HighFork.open_walk(map,groups,trunks)
	if key.x in [-650,-600,-550] and key.y>=-500 and key.y<=-300 and map.survey.has("ledge_trail"):
		preload("ledge_span.gd").clear_path(map,groups,trunks)
	var brow=map.brow and key.x in [-50,0,50,100] and key.y in [-600,-550,-500]
	if brow:
		Brow.vista(groups,trunks)
	if map.bolt_ridge and key.x in [300,350,400,450] and key.y in [-600,-550,-500,-450]:preload("bolt_ridge.gd").open_view(groups,trunks)
	if map.fern_stop and key==Vector2i(100,-400):preload("fern_stop.gd").thin(groups,trunks)
	if glade:Glade.clear_banks(groups,trunks)
	if map.compact_world:
		# All riparian sources, including the post-pass which treats a
		# stony bridge bed as a bank, must respect the rail clearance.
		for b in map.survey.bridges:
			var a=Vector2(b[0],b[1])
			var end=Vector2(b[2],b[3])
			var keep=b[4]*.5+4.35
			if not Rect2(a,end-a).abs().grow(keep).intersects(Rect2(Vector2(key),Vector2(50.,50.))):continue
			for i in range(trunks.size()-1,-1,-1):
				var tx=trunks[i]
				var at=Vector2(tx.origin.x,tx.origin.z)
				if at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,end))>keep:continue
				for group in groups.values():group.erase(tx)
				trunks.remove_at(i)
			for id in groups.keys():
				if groups[id].is_empty():groups.erase(id)
	if key.y==700 and key.x in [-750,-700] and map.mode=="World" and "bare_hale" not in OS.get_cmdline_user_args():
		for i in range(trunks.size()-1,-1,-1):
			var t=trunks[i]
			if not Rect2(-702.,710.,11.,15.).has_point(Vector2(t.origin.x,t.origin.z)):continue
			for trees in groups.values():trees.erase(t)
			trunks.remove_at(i)
		for id in groups.keys():
			if groups[id].is_empty():groups.erase(id)
	for t in trunks:
		var idx=map.index(t.origin.x,t.origin.z)*3
		if map.land[idx]<=2:
			if map.land[idx+2]>0 and map.land[idx+2]!=255:
				underfoot[idx]=map.land[idx+2]
			map.land[idx+2]=255
	stands[key]=trunks
	if camp:HighFork.bloom(map,key,borders.cells,trunks,Hemlock.CAMP,Hemlock.BANKS)
	if edge_stand:HighFork.bloom(map,key,borders.cells,trunks,Hemlock.EAST,Hemlock.HEM)
	if fork:UpperFork.bloom(map,key,borders.cells,trunks)
	if upper:HighFork.bloom(map,key,borders.cells,trunks)
	if pond:HighFork.bloom(map,key,borders.cells,trunks,PondMeadow.FIELD,PondMeadow.FLOWERS)
	if oxbow:HighFork.bloom(map,key,borders.cells,trunks,Oxbow.FIELD,Oxbow.FLOWERS)
	if landing:HighFork.bloom(map,key,borders.cells,trunks,ReedBank.BEND,ReedBank.FLOWERS)
	if glade:HighFork.bloom(map,key,borders.cells,trunks,Glade.RIDGE,Glade.GLADE)
	# Separate RNG stream, sparse ledges on exposed bedrock. Do not seed
	# cliff props on the farm road, the playable ford, or the survey lookout.
	rng.seed=hash(key)+4201
	var stone_rows=[]
	for j in 10:
		for i in 10:
			var x=key.x+i*5+rng.randi_range(0,4)+.5
			var z=key.y+j*5+rng.randi_range(0,4)+.5
			if _survey_rock(x,z)!=15 or rand()>.53:continue
			var at=Vector2(x,z)
			if at.distance_squared_to(Vector2(276.5,-80.5))<64.:continue
			var safe=true
			for direction in [Vector2(2,0),Vector2(-2,0),Vector2(0,2),Vector2(0,-2)]:
				if _survey_rock(x+direction.x,z+direction.y) not in [0,1,2,15]:safe=false
			if not safe:continue
			var size=.65+.61*rand()
			var ledge=Transform3D(Basis(Vector3.UP,rng.randi_range(0,3)*PI*.5).scaled(Vector3.ONE*size),Vector3(x,height_at(x,z)-.15,z))
			stone_rows.append(ledge_site(ledge,key,stone_rows,trunks) if fit_ledge else ledge)
	if edge_stand and fit_ledge:
		stone_rows=stone_rows.filter(func(t):return not Hemlock.SEAM.has_point(Vector2(t.origin.x,t.origin.z)))
		UpperFork.stones(self,key,stone_rows,trunks,Hemlock.STONES)
	if fork and fit_ledge:
		# Art-directed pairs on the wash replace only the random stones
		# within this footprint. Preserve the seed sequence of other sites.
		stone_rows=stone_rows.filter(func(t):return not Rect2(-671,-260,106,51).has_point(Vector2(t.origin.x,t.origin.z)))
		UpperFork.stones(self,key,stone_rows,trunks)
	if pond and fit_ledge:
		stone_rows=stone_rows.filter(func(t):return not PondMeadow.FIELD.has_point(Vector2(t.origin.x,t.origin.z)))
		UpperFork.stones(self,key,stone_rows,trunks,PondMeadow.LEDGES)
	if oxbow and fit_ledge:
		stone_rows=stone_rows.filter(func(t):return not Oxbow.FIELD.has_point(Vector2(t.origin.x,t.origin.z)))
		UpperFork.stones(self,key,stone_rows,trunks,Oxbow.LEDGES)
	if landing and fit_ledge:
		stone_rows=stone_rows.filter(func(t):return not ReedBank.BEND.has_point(Vector2(t.origin.x,t.origin.z)))
		UpperFork.stones(self,key,stone_rows,trunks,ReedBank.LEDGES)
	if glade and fit_ledge:
		stone_rows=stone_rows.filter(func(t):return not Glade.RIDGE.has_point(Vector2(t.origin.x,t.origin.z)))
		UpperFork.stones(self,key,stone_rows,trunks,Glade.LEDGES)
	if brow:
		stone_rows=stone_rows.filter(func(t):return not Brow.on_path(t.origin,2.25))
		if fit_ledge:UpperFork.stones(self,key,stone_rows,trunks,Brow.ROCKS)
	if not stone_rows.is_empty():
		groups[OUTCROP]=stone_rows
		outcrops[key]=stone_rows
	catalog[key]=groups

# Full crowns are preloaded before the silhouette handoff. A wider
# release radius keeps a turn at a cell boundary from reloading them.
func stream(here:Vector2,force,altitude:=0.):
	if force or cursor.distance_squared_to(here)>1024:
		cursor=here
		waiting.clear()
		for key in active.keys():
			if here.distance_squared_to(Vector2(key)+Vector2(25,25))>422.*422.:
				active[key].free()
				active.erase(key)
		for key in (local_stands.nearby(catalog,here,386.) if index_stands else catalog):
			if active.has(key) or (catalog[key].is_empty() and not harvest.rolls.has(key)):continue
			var d=here.distance_to(Vector2(key)+Vector2(25,25))
			if d<386.:waiting.append([d,key])
		if map.backdrop and not map.backdrop.fringe.is_empty():
			var strip=map.backdrop
			for key in strip.loaded.keys():
				if here.distance_squared_to(Vector2(key)+Vector2(25,25))>380.*380.:
					strip.loaded[key].free()
					strip.loaded.erase(key)
			for key in (border_stands.nearby(strip.fringe,here,346.) if index_stands else strip.fringe):
				if strip.loaded.has(key):continue
				var d=here.distance_to(Vector2(key)+Vector2(25,25))
				if d<346.:waiting.append([d,key,true])
		waiting.sort_custom(func(a,b):return a[0]<b[0])
	var start=Time.get_ticks_usec()
	while not waiting.is_empty():
		var item=waiting.pop_front()
		var key=item[1]
		if item.size()==3:detail(key,map.backdrop.fringe[key],true)
		else:detail(key,catalog[key])
		if not force and Time.get_ticks_usec()-start>300:break

	if viewer:viewer.trees(here,force,altitude)

func detail(key,groups,scenery:=false):
	var cluster=Node3D.new()
	if scenery:
		map.backdrop.border.add_child(cluster)
		map.backdrop.loaded[key]=cluster
	else:
		add_child(cluster)
		active[key]=cluster
		harvest.render(key,cluster)
	if viewer and viewer.pine_ok:groups=viewer.mix_stand(groups)
	var banks=dress_glade and key.x in [-400,-350] and key.y in [-550,-500] and "wide_glade" not in OS.get_cmdline_user_args()
	for id in groups:
		var points=groups[id]
		if banks and id<2 and points.size()>=8:
			for part in Glade.banks(points,key):
				draw_stand(cluster,key,id,part)
		else:
			draw_stand(cluster,key,id,points)

func draw_stand(cluster,key,id,points):
	# A path can remove the last instance in a surveyed stand.
	if points.is_empty():return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=variants[id]
	mm.instance_count=points.size()
	for i in mm.instance_count:mm.set_instance_transform(i,points[i])
	var n=MultiMeshInstance3D.new()
	n.multimesh=mm
	cluster.add_child(n)
	if id!=OUTCROP and map.compact_world:
		n.set_instance_shader_parameter("cp16_tip",mm.mesh.get_aabb().end.y)
	# Keep the full, closed oak crowns at the orchard, creek bend and
	# southeast fringe. Here the close variant's crossed leaf cards are
	# seen end-on above Jade. Retain the same roots, shadows and colliders.
	var keep_crown=id==2 and map.compact_world and key in [
		Vector2i(150,300),Vector2i(350,150),Vector2i(600,400),Vector2i(600,450)]
	if viewer and not keep_crown and ((viewer.pine_ok and id<2) or (viewer.oak_ok and id==2)):
		viewer.track(n,points,key,id)
	n.extra_cull_margin=.65
	# Allow an extra half diagonal for the grouped street blocks.
	n.visibility_range_end=366. if id==OUTCROP or key.x%50!=0 else 312.
	n.visibility_range_end_margin=20
	if crop_stands and id!=OUTCROP:
		# stand_range() retires each root by 249 m. Keep every root
		# reachable on the way in too, accounting for hysteresis and
		# the true batch centre (street groups can span 100 m).
		var box=mm.mesh.get_aabb()
		var bounds=points[0]*box
		for j in range(1,points.size()):
			bounds=bounds.merge(points[j]*box)
		var middle=bounds.get_center()
		var radius_sq=0.
		for point:Transform3D in points:
			radius_sq=maxf(radius_sq,point.origin.distance_squared_to(middle))
		n.visibility_range_end_margin=3.
		n.visibility_range_end=250.+sqrt(radius_sq)+n.visibility_range_end_margin

func sprig(p,axis,h,c):
	var square=map.cover_profile and map.cover_profile.block_planting
	var top=Vector3.UP*(maxf(.0625,snappedf(h,.0625)) if square else h)
	var tip=.90 if square else .47
	var shade=c*.4
	for j in [0,1,2,2,3,0]:
		var t=j>=2
		batch.set_color(c if t else shade)
		batch.set_normal(Vector3.UP)
		batch.set_uv(Vector2(1.,float(t)))
		batch.add_vertex(p+axis*(1. if j in [1,2] else -1.)*(tip if t else 1.)+(top if t else Vector3.DOWN*.053))
func trunks_for(key):
	harvest.collision(key,map.hits[key])
	for ledge in outcrops.get(key,[]):
		var hit=CollisionShape3D.new()
		var shape=BoxShape3D.new()
		var size=ledge.basis.get_scale().x
		shape.size=Vector3(2.18,2.48,1.66)*size
		hit.shape=shape
		hit.transform=Transform3D(ledge.basis.orthonormalized(),ledge.origin+Vector3.UP*.06*size)
		map.hits[key].add_child(hit)
	for t in stands[key]:
		var shape=BoxShape3D.new()
		var scale=t.basis.get_scale().x
		shape.size=Vector3(.5*scale,4.,.5*scale)
		var hit=CollisionShape3D.new()
		hit.shape=shape
		hit.position=t.origin+Vector3.UP*2.
		map.hits[key].add_child(hit)

func seed_strip(key:Vector2i,state:Array,rows:int=10):
	var willow:=willow_sector(key)
	var stock:bool=key==Vector2i(-400,200) and map.rested_pasture
	var drill:bool=key==Vector2i(-300,-350) and map.mode=="World" and "bare_drill" not in OS.get_cmdline_user_args()
	var wagon:bool=key.x==700 and key.y in [-150,-100] and map.survey.has("quarry") and "bare_tank" not in OS.get_cmdline_user_args()
	var hale:bool=key.y==700 and key.x in [-750,-700] and map.mode=="World" and "bare_hale" not in OS.get_cmdline_user_args()
	var honor:bool=key==Vector2i(0,400) and map.mode=="World" and "bare_stand" not in OS.get_cmdline_user_args()
	var oakes:bool=key.x==-150 and key.y in [400,450] and map.mode=="World" and "bare_gourd" not in OS.get_cmdline_user_args()
	var camp:=camp_cell(key)
	# Cells are complete, aligned 50 m squares. Map the first survey pixel
	# once, then walk contiguous rows without dynamic map calls per plant.
	var pixels:PackedByteArray=map.land
	var heights:PackedFloat32Array=map.top
	var stride:int=map.span.x
	var offset:Vector2i=map.offset
	var origin:=(key.y-offset.y)*stride+key.x-offset.x
	var sloped:bool=map.mode=="C"
	var blades:bool=viewer and viewer.blades
	var grid:bool=map.cover_profile!=null and map.cover_profile.block_planting
	var drifts:bool=blades and viewer.drifts and not sloped
	var bushes:bool=viewer and viewer.bushes
	var groups:Dictionary=state[0]
	var start:int=state[1]
	if start==0:rng.seed=hash(key)+710
	else:rng.state=state[2]
	var end:=mini(50,start+rows)
	var cuts:PackedByteArray=yard_cuts.get(key,PackedByteArray()) if mowing else PackedByteArray()
	var untended:=cuts.is_empty()
	var intake:bool=key==Vector2i(250,50) and map.mode=="World" and "bare_intake" not in OS.get_cmdline_user_args()
	var quartz:=key==Vector2i(400,-550) and bool(map.bolt_ridge) and "bare_flint" not in OS.get_cmdline_user_args()
	for j:int in range(start,end):
		var line:=origin+j*stride
		for i:int in 50:
			var x:=key.x+i
			var z:=key.y+j
			var idx:=line+i
			var k:int=pixels[3*idx]
			if k==15 and _filled_shore.has(idx):continue
			if map.compact_world and (map.plot_index[idx] or not is_nan(map.deck[idx])):continue
			var cut:float=0. if untended else cuts[50*j+i]/255.
			if key.x==-450 and key.y==300 and x in [-435,-434] and z>=310 and z<322 and map.split_walk:continue
			if key.x==-700 and key.y==300 and map.survey.has("radio_track"):
				if (x>=-687 and x<=-684 and z>=329 and z<=333) or (x in [-683,-682] and z>=328 and z<=333) or (x in [-686,-685] and z==334):continue
			if key.x==-850 and key.y in [400,450] and x>=-831 and z>=448 and z<472 and map.survey.has("radio_track"):continue
			if key.x==-500 and key.y==-500 and abs(x+457)<=1 and z in [-481,-480] and map.survey.has("lookout_trail"):continue
			if key.x==-600 and key.y in [-550,-500] and map.survey.has("lookout_trail"):
				if (abs(x+579)<=4 and abs(z+508)<=4) or (abs(x+579)<=2 and z>=-504 and z<=-495):continue
			if k==13:
				if camp and camp_clear(x+.5,z+.5,.25):continue
				var weight:=pixels[3*idx+2]/255.
				if weight>0.:
					# Separate sequence keeps surrounding foliage stable as yards change.
					var bits:=hash(Vector2i(x,z))
					if (bits&255)<weight*189.:
						var angle:=float((bits>>8)&255)*.02454
						var size:=.41+.42*weight+.001*float((bits>>16)&255)
						var loc:=Vector3(x+.5,heights[idx],z+.5)
						if not untended and blades:
							if (bits&255)<weight*(189.-cut*126.):
								if state.size()==3:state.append({})
								viewer.tuft(state[3],4,loc,size,angle,false,0,maxf(.47,.54+.41*weight-.37*cut),0,0,13)
							continue
						if not groups.has(4):groups[4]=[]
						groups[4].append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3(.89,size,.89)),loc))
				continue
			if x==703 and z>=453 and z<=456 and map.survey.has("canoe_trail"):continue
			if k==4:
				if x>=694 and x<=703 and z>=453 and z<=458 and map.survey.has("canoe_trail"):continue
				var level:=pixels[3*idx+2]
				if abs(z-390)<6 and abs(x-682)<21:continue
				if absf(x+474.5)<1.92 and z>=314 and z<321:continue
				var riffle:=pixels[3*idx+1]>>6
				if riffle>0 and level<=226:
					# Stand a few slabs in the current. Keep the central ford
					# clear and use the same mesh / draw as the shallow shingle.
					var slab:=hash(Vector2i(x,z))
					if (slab&255)<(74 if riffle==1 else 46 if riffle==2 else 18):
						var bed_depth:=roundf((level-128.)/34.)*.5-.05
						var height:=.14+float((slab>>12)&15)*.021
						var wide:=.82+height*1.84
						var size_y:=(bed_depth+height+.04)/1.243
						var pos:=Vector3(x+.5,heights[idx]-.04+.84*size_y,z+.5)
						pos.x+=float(((slab>>17)&15)-8)*.024
						pos.z+=float(((slab>>21)&15)-8)*.025
						var basis:=Basis(Vector3.UP,(slab>>8&7)*PI*.25).scaled(Vector3(wide*(1.07+.052*((slab>>25)&7)),size_y,wide*.84))
						if not groups.has(18):groups[18]=[]
						var slab_transform:=Transform3D(basis,pos)
						if wet_stones:slab_transform=fit_riffle(slab_transform,heights[idx]+bed_depth)
						groups[18].append(slab_transform)
						continue
				if level==158 or level==162 or level==192:
					var b:=hash(Vector2i(x,z))
					var quiet:=pixels[3*idx+1]==0
					var pocket:=sin(x*.382-z*.184)+cos(.711*z+x*.179)
					if quiet and x>=-636 and x<=-603 and z>=-235 and z<=-201 and not UpperFork.reeds(x,z):continue
					if quiet and dress_glade and x>=-411 and x<=-312 and z>=-524 and z<=-491 and not Glade.reeds(x,z):continue
					if quiet and x>=-510 and x<=-417 and z>=302 and z<=360 and not PondMeadow.reeds(x,z) and "bare_pond" not in OS.get_cmdline_user_args():continue
					var inlet:=quiet and sedge>=2
					var shelter:=1.
					if inlet and sedge==3:
						# Leave bays open between colonies. Sheltered pockets
						# carry more groups without filling the whole shore.
						shelter=smoothstep(-1.31,1.15,sin(x*.24+z*.19)+cos(z*.35-x*.04))
					var threshold:=(-.79 if inlet else -.34 if quiet else .28 if level==158 else .91)
					if pocket>threshold+1.79*(1.-shelter) and (b&255)<(238 if inlet else 198 if quiet else 135 if level==158 else 79):
						var surface:=heights[idx]+(level-128.)/68.
						var reed:=quiet or (level==158 and ((b>>8)&7)<4)
						var id:=17 if reed else 18
						var size:=.7+.002*float((b>>10)&255)
						var radius:=.51+((b>>12)&31)*.011
						var root:=Vector3(x+.5,heights[idx] if reed else surface-.48+radius*.3,z+.5)
						root.x+=float(((b>>18)&15)-8)*(.021 if reed else .008)
						root.z+=float(((b>>23)&15)-8)*(.021 if reed else .008)
						var scale:=Vector3(size,size+.38,size) if reed else Vector3(radius,1.08,radius)
						if grid and reed:
							root.x=x+.5
							root.z=z+.5
							# Match the exposed head height across shallow pools and
							# running water. Shelter changes density, not plant size.
							if sedge>0:
								var water_depth:=roundf((level-128.)/34.)*.5-(0. if quiet else .05)
								scale=Cereal.cattail_scale(water_depth,map.cover_profile.cattail_height,b)
							else:
								size=clampf(size,.94,1.06)
								scale=Vector3(size,size+.38,size)
						elif inlet:
							scale.y+=shelter*(.29+.19*clampf(pocket,0.,1.))
							scale.x*=1.17
							scale.z*=1.17
						if not groups.has(id):groups[id]=[]
						groups[id].append(Transform3D(Basis(Vector3.UP,(b&3)*PI*.5).scaled(scale),root))
				continue
			if k==9 or (k>=11 and k<=14):continue
			if k<=2 and pixels[3*idx+2]==255:continue
			var bed:=oakes and x>=-117 and x<=-106 and ((z>=447 and z<=452) or (x>=-109 and z in [453,454]) or (x<=-108 and z==446))
			if intake and ((x>=273 and x<=275 and z>=72 and z<=74) or (x==274 and z>=75 and z<=80)):bed=true
			if stock and x>=-393 and x<=-389 and z in [218,219]:bed=true
			if drill and x in [-254,-253,-252,-251] and z in [-315,-314]:bed=true
			if wagon and z>=-101 and z<=-92 and preload("slate_wagon.gd").wheel_bed(x,z):bed=true
			var fence_grass:=false
			if hale and x>=-701 and x<=-692 and z>=711 and z<=724:
				if z>=715 or x in [-697,-696]:
					bed=true
					if z in [715,716,722,723] and x in [-701,-699,-698,-694,-693,-692] or x in [-701,-692] and z>=717:
						fence_grass=true
						cut=.59
						bed=false
			if honor and preload("oakes_honor.gd").pad(x,z):bed=true
			var row:=k>=6 and k<=8
			if not row and rng.randf()>.68+.27*sin(x*.24+cos(z*.315)):
				if not bed and (k==0 or k==2) and drifts and pixels[3*idx+2]<188:
					# Open short gaps along the same swaths as the taller fans.
					if viewer.carpet_grade not in [1,2] and sin(x*.18+cos(z*.243))+cos(z*.133+x*.12)<-.81:continue
					if state.size()==3:state.append({})
					if cut<.49 and not (camp and camp_clear(x+.5,z+.5,.25)):viewer.understory(state[3],x,z,heights[idx],pixels[3*idx+1]%81!=0,pixels[3*idx+1])
				continue
			var y:=heights[idx]
			var p:=Vector3(x+(.45 if row else .23+rng.randf()*.54),y,z+.24+rng.randf()*.52)
			if sloped:p.y=height_at(p.x,p.z)-.04
			var choice:=rng.randf()
			if row:
				if pixels[3*idx+2]>127:p.z=z+.5+.12*(p.z-z-.5)
				else:p.x=x+.5+.12*(p.x-x-.5)
			if k==19:
				if pixels[3*idx+2]==255:
					k=11 if choice>.7 else 14 if choice>.21 else 0
				else:
					if choice>.42:continue
					k=4
			elif k==10 and pixels[3*idx+1]>0:
				# Correct the tuft relative to the curve rather than the block edge.
				# The correction consumes no random values from adjacent lots.
				var lateral:=Vector2.from_angle((pixels[3*idx+1]-1)*TAU/254.-PI)
				var off:=(pixels[3*idx+2]-128)/32.+lateral.dot(Vector2(p.x-x-.5,p.z-z-.5))
				var shift:=lateral*clampf(-off*.86,-.64,.64)
				p.x=clampf(p.x+shift.x,x+.04,x+.96)
				p.z=clampf(p.z+shift.y,z+.04,z+.96)
				if sloped:p.y=height_at(p.x,p.z)-.04
			elif k==16:k=0 if choice<.2 else 4
			elif k==17:
				if choice>.27:
					# Reuse the location jitter so adjoining cells retain their RNG stream.
					if blades and not bed and (z<0 or map.rested_pasture) and choice<.27+.47*pixels[3*idx+2]/255. and cut<.35:
						if state.size()==3:state.append({})
						viewer.tuft(state[3],14 if choice>.58 else 4,p,.68+choice,p.x*7.+p.z,false,0,1.,0,0,17)
					continue
				k=5 if choice<.16 else 4
			elif k==18:
				k=11 if choice>.94 else 14 if choice>.22 else 2
			elif k==0 or k==2:
				var swath:=sin(x*.18+cos(z*.243))+cos(z*.133+x*.12)
				if swath<.77 and choice>.056:k=4
				elif choice>.39:k=14
			elif k==3 or k==5:
				if absf(x+474.5)<1.92 and z>=310 and z<316:continue
				var clump:=sin(x*.37+z*.14)+cos(z*.46)
				if clump>.43 and pixels[3*idx+2]>=86 and choice<.66:k=17
				elif choice>.89:k=12
				elif choice>.51:k=15
				elif k==5:continue
			elif k==15:
				if choice>.87:k=12
				elif choice>.57:continue
			elif k==1:
				if choice<.048:k=11
				elif choice>.996 and map.kind(x+1,z)==1 and map.kind(x-1,z)==1 and map.ground(x+1,z)==y and map.ground(x-1,z)==y:k=13
				elif choice>.989:k=16
			var s:=.66+rng.randf()*.62 if k!=13 else 1.
			if damp_wood and k==13:
				Deadfall.drop(map,x,z,y,groups)
				continue
			if damp_wood and k==16:
				# Centre the root flare on a single terrace, even after yaw.
				p.x=x+.5
				p.z=z+.5
			if k==8:
				# Preserve the random stream for the rest of the 50 m cell.
				var cross_row:=z if pixels[3*idx+2]>127 else x
				var piled:=(x<0 or (x>=234 and x<400)) and posmod(cross_row,9)==0
				if piled:
					var scale:=Vector3(1.,.16+.88*s,.25+.71*s)
					p.x=x+.5+(.32*choice-.16 if x>=0 else 0.)
					p.z=z+.5+(.32*choice-.16 if x<0 else 0.)
					k=19
					var yaw:=0. if x<0 else PI*.5
					if not groups.has(k):groups[k]=[]
					groups[k].append(Transform3D(Basis(Vector3.UP,yaw+(rng.randf()-.5)*.061).scaled_local(scale),p))
					continue
				s*=.45
			if k==7:s=lerpf(.84,1.09,(s-.66)/.62)
			# Dry fragments tumble onto the lower, grassy ledges. Preserve
			# the draw sequence even when replacing tufts with scree.
			if pixels[3*idx]<=2 and pixels[3*idx+2]>188 and k!=13:
				var fraction:=(pixels[3*idx+2]-189)/42.
				if choice<.74*fraction:k=12 if choice<.26*fraction else 15
			if k==12 or k==15:
				# Reuse the same two random draws even on bare shelves.
				var size_bias:=.57+.63*(.5+.5*cos(x*.51-z*.78+sin(z*.82)))
				var angle:=rng.randf()*PI
				if intake and bed:continue
				if pixels[3*idx]==15 and choice<.37 and size_bias<.94:continue
				var radius:=minf(size_bias,.905)
				p.x=clampf(p.x,x+.456*radius,x+1.-.456*radius)
				p.z=clampf(p.z,z+.456*radius,z+1.-.456*radius)
				if not groups.has(k):groups[k]=[]
				groups[k].append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3(radius,s*size_bias,radius)),p))
				continue
			if sedge and (k==3 or k==17):
				# Keep the bent leaves free to reach over a ledge but put
				# every stem and its shadow on the same piece of gravel.
				p.x=clampf(p.x,x+.32,x+.68)
				p.z=clampf(p.z,z+.32,z+.68)
			var yaw:=rng.randf()*PI if k!=13 else 0.
			if bed or (fence_grass and k==11):continue
			# The higher lip hides the quartz cap under Jade's camera.
			# Thin only after sampling yaw so no other tuft changes.
			if quartz and Vector2(p.x-441.22,p.z+502.29).length_squared()<1.95:continue
			if willow and Willow.clear_ground(x+.5,z+.5,.35):continue
			if camp and camp_clear(x+.5,z+.5,.25):continue
			if k==11 and bushes:
				if state.size()==3:state.append({})
				viewer.shrub(state[3],p,s,yaw,pixels[3*idx+1]%81!=0,map)
				continue
			if blades and (k<=2 or k==4 or k==14):
				if state.size()==3:state.append({})
				var on_edge:=not sloped and pixels[3*idx]<=2 and pixels[3*idx+1]%81!=0
				var profile:int=viewer.bank_profile(pixels,idx,stride,k) if on_edge else 0
				if cut>.61 and choice<.62*cut:continue
				viewer.tuft(state[3],k,p,s,yaw,on_edge,profile,1.-(.55 if mowing==3 else .76)*cut,pixels[3*idx+1],0,pixels[3*idx])
				continue
			if grid and k in [0,1,2,3,4,5,6,7,8,11,14,17]:
				# Retain the crop row's seed stream and harvest stage.
				p.x=x+.5
				p.z=z+.5
				s=clampf(s,.405,.495) if k==8 else clampf(s,.94,1.06)
				if k==7:yaw=roundf(yaw*4./PI)*PI*.25
			if not groups.has(k):groups[k]=[]
			groups[k].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(1.,s,1.)),p))
	state[1]=end
	state[2]=rng.state
	if blades and map.backdrop and map.backdrop.grasses and map.backdrop.grasses.faces.has(key):
		map.backdrop.grasses.seed(key,viewer,start,end)
	if damp_wood and state[1]==50:
		Deadfall.space(groups,state[3] if not grid and state.size()>3 and not fallen.is_empty() else null)
	if state[1]==50:
		if key==Vector2i(-600,-300) and map.mode=="World" and "bare_rapids" not in OS.get_cmdline_user_args():
			HighFork.shingle(self,groups)
		if key.x in [600,650] and key.y in [0,50] and map.mode=="World" and "bare_landing" not in OS.get_cmdline_user_args():
			ReedBank.landing(self,key,groups)
		if key==Vector2i(350,300) and map.mode=="World" and "bare_oxbow" not in OS.get_cmdline_user_args():
			Oxbow.shingle(groups)
		if key==Vector2i(-500,300) and sedge==3 and "bare_pond" not in OS.get_cmdline_user_args() and "old_shelf" not in OS.get_cmdline_user_args():
			PondMeadow.fishing_shelf(map,groups)
		var beds:Dictionary={}
		if grid and map.cover_profile.planted_beds:
			borders.resolve_beds()
			beds=borders.bed_sites.get(key,{})
		borders.populate(key,state,viewer,beds)
		if key.x in [650,700,750] and key.y in [-350,-300] and map.survey.has("quarry") and "bare_slates" not in OS.get_cmdline_user_args():
			preload("slate_green.gd").seed(key,state,viewer if blades else null,map)
		if key.y==-200 and key.x in [650,700] and map.survey.has("quarry"):
			preload("slate_margin.gd").seed_yard(key,state,viewer if blades else null,map)
		if grid:
			var cards=state[3] if blades and state.size()>3 else {}
			preload("block_planting.gd").settle(viewer,cards,key,stands.get(key,[]),groups,map,street_feet.get(key,[]),beds)

# One shared variant per visible wood batch. Do not split the draw
# by individual log, or consume RNG from the surrounding forest.
func fruiting(id,root):
	if not fallen.has(id):return -1
	var cell=Vector2i(floori(root.x/50.),floori(root.z/50.))
	var dice=hash(Vector3i(cell.x,id,cell.y))%10
	if id==16:return 1 if dice<3 else 0
	return 0 if dice<4 else 1 if dice<8 else 2

func plant(n,groups,external_pool:float=INF):
	for id in groups:
		if id==7 and corn_mat:
			var patch_node=MultiMeshInstance3D.new()
			patch_node.set_meta("corn_rows",groups[id])
			sow(patch_node,groups[id])
			patch_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			patch_node.visibility_range_end=100.
			patch_node.extra_cull_margin=.25
			n.add_child(patch_node)
			continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var patch=fruiting(id,groups[id][0].origin) if fallen.has(id) and not groups[id].is_empty() else -1
		mm.mesh=herbs[id] if patch<0 else fallen[id][patch]
		mm.use_custom_data=(wet_stones and id==18) or (id==6 and wheat_mat!=null)
		mm.instance_count=groups[id].size()
		for i in mm.instance_count:
			var transform:Transform3D=groups[id][i]
			if mm.use_custom_data and id==6:
				var stalk=Rows.pigment(transform.origin,false,true)
				# Near wheat carries the same soil stress as the horizon.
				stalk.a=0.
				# The last drill against the turning strip is thinner.
				var index=map.index(transform.origin.x,transform.origin.z)
				var stride=map.span.x
				if (index<stride or index>=map.top.size()-stride or index%stride==0 or index%stride==stride-1
						or map.land[3*(index-1)]!=6 or map.land[3*(index+1)]!=6
						or map.land[3*(index-stride)]!=6 or map.land[3*(index+stride)]!=6):
					# Adjacent stalks share a worn patch along a tractor turn.
					var p=transform.origin
					var worn=smoothstep(.18,.78,sin(p.x*.83+p.z*.72)+.4*sin(p.z*1.68-p.x*.57))
					var edge=(.61+.36*stalk.r)*(1.-.55*worn)
					transform.basis=transform.basis.scaled_local(Vector3(edge,(.62+.38*edge)*(1.-.26*worn),edge))
				mm.set_instance_custom_data(i,stalk)
			elif mm.use_custom_data:
				var contact=stone_contact(transform.origin) if is_inf(external_pool) else Color(external_pool-transform.origin.y,1.,0.,0.)
				mm.set_instance_custom_data(i,contact)
			mm.set_instance_transform(i,transform)
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if log_shadows and id in [13,16]:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if viewer and viewer.grass_reach>=3:
			node.visibility_range_end=100.
			node.visibility_range_end_margin=1.
		else:
			node.visibility_range_end=95.
			node.visibility_range_end_margin=10.
		n.add_child(node)

# Relative height for precision. All gravel instances are rooted in running water.
func stone_contact(p:Vector3)->Color:
	var i=map.index(p.x,p.z)
	var depth=roundf((map.land[3*i+2]-128.)/34.)*.5-.05
	return Color(map.top[i]+depth-p.y,1. if map.land[3*i+1]>=64 else 0.,0.,0.)

# A pair of gravel caps can share a pool but should never project
# through a falling sheet. Slide into the cell, then trim only if needed.
func fit_riffle(t:Transform3D,level:float)->Transform3D:
	var center=t.origin.floor()+Vector3(.5,0.,.5)
	var crosses_lip:=false
	var lo:=Vector2.ZERO
	var hi:=Vector2.ZERO
	for tip in slab_tips:
		var v=t.basis*tip
		var q=Vector2(v.x,v.z)
		lo=lo.min(q)
		hi=hi.max(q)
		var i=map.index(t.origin.x+q.x,t.origin.z+q.y)
		if map.land[3*i]!=4 or absf(map.top[i]+roundf((map.land[3*i+2]-128.)/34.)*.5-.05-level)>.1:
			crosses_lip=true
	if not crosses_lip:return t
	var span=hi-lo
	var scale_xz=minf(1.,.924/maxf(span.x,span.y))
	t.basis=t.basis.scaled(Vector3(scale_xz,1.,scale_xz))
	var shift=-(hi+lo)*.5*scale_xz
	t.origin.x=center.x+shift.x
	t.origin.z=center.z+shift.y
	return t

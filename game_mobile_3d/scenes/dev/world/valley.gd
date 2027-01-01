extends Node3D
const DIR="res://scenes/dev/world/"
var backdrop
var survey
var file:FileAccess
var sizes:Dictionary={}
var far:Dictionary={}
# Merge distant 5 m grids. The fine panels in tiles.py own the seam skirts.
const GROUP=150
var pages={}
var offsets={}
var owners={}
var grouped=true
var spans:Array[AABB]=[]
var near:Dictionary={}
var hits:Dictionary={}
var mat:=ShaderMaterial.new()
var park:=ShaderMaterial.new()
var field_bounds=Rect2i(-209,-144,99,77)
var offset:Vector2i
var span:Vector2i
var land:PackedByteArray
var top:PackedFloat32Array
var mode:String
const CoverProfile=preload("res://scripts/meadow_cover_profile.gd")
const StepContacts=preload("res://scripts/terrain_step_contacts.gd")
var cover_profile:CoverProfile
var flora=preload("grove.gd").new()
var anchor=Vector2.INF
var queue:Array=[]
var pending={}
# Optional flight telemetry in microseconds. No per-strip clock reads in play.
var trace_tiles="trace_tiles" in OS.get_cmdline_user_args()
var phases=[0,0,0,0,0,0,0]
var last_stream=0
var stand_usec=0
var window_usec=0
var frame_budget_usec=1050
var indices:=PackedInt32Array()

func read()->PackedByteArray:
	var n=file.get_32()
	return file.get_buffer(file.get_32()).decompress(n,FileAccess.COMPRESSION_DEFLATE)

# The production choice and old/new proof variants are selected before
# park material compilation, so the field and cell edges cannot diverge.
const EDITIONS={
	"A":["70a640","497b42","a3ac51","996537","79768a",1.05],
	"B":["6da43b","39794a","a7b74c","a26035","747994",1.02],
	"C":["79a946","397449","aeb94c","aa6a3d","7a8099",1.13],
	"D":["78a446","3f794b","a0b45a","98633d","737e8b",.84],
	"E":["73a342","4b7c41","99ac4e","9e633c","817e79",.95],
	"F":["70a047","427643","9caa51","9e633c","777b82",.98]}
# Alternate woodland swatches only. Preserve the calibrated open meadow,
# wet banks and harvest washes. "cool_woods" recalls the first F proof.
const UNDERWOOD={"cool_woods":"427643","olive":"677944","hazel":"577643",
	"lichen":"5c6c3d","cress":"5f7242","wood_fern":"5d7244"}
func paint_surface():
	var args=OS.get_cmdline_user_args()
	var edition="F" if mode=="World" else "old"
	for arg in args:
		if arg.begins_with("paint="):edition=arg.substr(6)
	var plain=not EDITIONS.has(edition) or "--plain-ground" in args
	if plain and not compact_world:return
	var script=Shader.new()
	var proof="#define CREEK_ROAD_MESH\n" if compact_world else ""
	if plain:
		script.code=proof+mat.shader.code
		mat.shader=script
		return
	if "turf_proof" in args and "gallery" in args and "albedo" in args:proof+="#define TURF_PROOF\n"
	if mode=="World" and edition=="F" and cover_profile and cover_profile.painted_lanes and "old_ground" not in args and "raised_lanes" not in args:
		proof+="#define PRINTED_LANES\n"
	if mode=="World" and edition=="F" and "soil_flags" not in args:
		proof+="#define ROOT_CHANNEL\n"
		if "old_stream" not in args and "live_lips" not in args:proof+="#define FOAM_MAP\n"
		if "root_ring" in args:proof+="#define ROOT_RING\n"
	script.code=proof+"#define PRINTED_EARTH\n"+("#define BRUSH\n" if edition in ["E","F"] else "")+("#define HOMESTEAD\n" if edition=="F" else "")+mat.shader.code
	mat.shader=script
	if mode=="World" and edition=="F":preload("quiet_ground.gd").setup(mat,args)
	var colors=EDITIONS[edition]
	var slots=["lawn","shade","seed_head","loam","bedrock"]
	for i in slots.size():
		var c=Color(colors[i])
		if edition=="F" and slots[i]=="shade":
			c=Color(UNDERWOOD.cress)
			for option in UNDERWOOD:
				if option in args:c=Color(UNDERWOOD[option])
		mat.set_shader_parameter(slots[i],Vector3(c.r,c.g,c.b))
	mat.set_shader_parameter("ink_strength",colors[5])
	mat.set_shader_parameter("plate_scale",.25 if "px32" in args else .125)
	if mode=="World" and edition=="F" and "old_ground" not in args:
		var broad:bool=cover_profile!=null and cover_profile.broad_shoots
		mat.set_shader_parameter("ground_motifs",preload("ground_motifs.gd").new().bake(broad))
		mat.set_shader_parameter("broad_shoots",broad)
		mat.set_shader_parameter("painted_ground",cover_profile.ground_print if cover_profile else 1.)
		if cover_profile:
			mat.set_shader_parameter("field_print",cover_profile.field_print)
			mat.set_shader_parameter("shore_print",cover_profile.shore_print)
			mat.set_shader_parameter("asphalt_print",cover_profile.asphalt_print)
			mat.set_shader_parameter("track_blend",cover_profile.track_blend)
			mat.set_shader_parameter("trail_print",cover_profile.trail_print)
	if mode=="World" and edition=="F" and "gallery" in args:
		for layer in ["ink_strength","painted_ground","shore_print","asphalt_print","trail_print","track_blend"]:
			if ("omit_"+layer) in args:mat.set_shader_parameter(layer,0.)
	var sprigs=0
	if edition=="F" and mode=="World" and "plain_sprigs" not in args:
		sprigs=1 if "sprigs" in args else 2
	mat.set_shader_parameter("relief",preload("earth_print.gd").new().bake(mini(5,1+EDITIONS.keys().find(edition)),sprigs))

# The editor may rebuild the survey while another lab is streaming
# cells on Windows. Pick the same complete file as cell_cache.latest.
static func cell_path(version:String)->String:
	var base=DIR+("forkB" if version=="World" else "trial"+version)
	var path=base+".cells"
	var alternate=base+".live.cells"
	if OS.has_feature("editor") and FileAccess.file_exists(alternate):
		if not FileAccess.file_exists(path) or FileAccess.get_modified_time(alternate)>FileAccess.get_modified_time(path):
			return alternate
	return path

var waymark_cells:Dictionary={}
var compact_world:=false
var terrain_proof:=false
var layout:Dictionary
var water_height:PackedFloat32Array
var deck:PackedFloat32Array
var plot_index:PackedByteArray
var split_walk:=false
var bolt_ridge:=false
var mercer_turn:=false
var fern_stop:=false
var brow:=false
var redbud=false
var rested_pasture:=false

func setup(version:String):
	waymark_cells.clear()
	mode=version
	var path=DIR+("cp14/land" if compact_world else ("fork" if version=="World" else "trial"))
	if compact_world:
		field_bounds=Rect2i(-274,-136,78,60)
		layout=JSON.parse_string(FileAccess.get_file_as_string(DIR+"cp14/layout.json"))
	if compact_world:
		file=preload("cp16/terrain_proof.gd").load_once(get_tree())
		terrain_proof=file!=null
	if not terrain_proof:file=FileAccess.open(path+".bin" if compact_world else cell_path(version),FileAccess.READ)
	survey=JSON.parse_string(FileAccess.get_file_as_string(path+".json"))
	var b=survey.bounds
	offset=Vector2i(b[0],b[1])
	span=Vector2i(b[2],b[3])
	mat.shader=preload("earth.gdshader")
	paint_surface()
	mat.set_shader_parameter("banks",mode!="C")
	mat.set_shader_parameter("domain",Vector4(b[0],b[1],b[2],b[3]))
	if mode=="World":
		park.shader=Shader.new()
		park.shader.code="#define FORK_FIELD\n"+("#define CREEK_YOUTH_FIELD\n" if compact_world else "")+mat.shader.code
	land=read()
	top=read().to_float32_array()
	rested_pasture=not compact_world and mode=="World" and "bare_paddock" not in OS.get_cmdline_user_args()
	if rested_pasture:
		seed_paddock()
		for surface in [mat,park]:surface.set_shader_parameter("rested_pasture",true)
	redbud=mode=="World" and survey.has("canoe_trail") and "bare_swing" not in OS.get_cmdline_user_args()
	split_walk=not compact_world and mode=="World" and "bare_split" not in OS.get_cmdline_user_args()
	fern_stop=not compact_world and mode=="World" and "bare_fern_stop" not in OS.get_cmdline_user_args()
	brow=not compact_world and mode=="World" and "bare_brow" not in OS.get_cmdline_user_args()
	if split_walk:preload("willow_split.gd").tread(self)
	if redbud:preload("swing.gd").tread(self)
	if not compact_world and mode=="World" and "bare_bishop" not in OS.get_cmdline_user_args():
		seed_bishop()
		if "bare_drill" not in OS.get_cmdline_user_args():
			# Worn earth under the parked drill and hitch.
			for x in range(-255,-249):
				for z in range(-316,-312):
					var at:=3*index(x,z)
					var d:=Vector2((x+252.1)*.43,(z+313.5)*.64).length()
					if land[at]==17:land[at+2]=roundi(land[at+2]*smoothstep(.49,1.29,d))
	if not compact_world and mode=="World" and "bare_grist" not in OS.get_cmdline_user_args():
		preload("grist.gd").approach(self)
	var noise:=PackedByteArray()
	var rng=RandomNumberGenerator.new()
	rng.seed=199607
	for i in 16384:noise.append(rng.randi()%256)
	var tex=Image.create_from_data(128,128,false,Image.FORMAT_R8,noise)
	tex.generate_mipmaps()
	mat.set_shader_parameter("fleck",ImageTexture.create_from_image(tex))
	bolt_ridge=not compact_world and mode=="World" and "bare_bolt" not in OS.get_cmdline_user_args()
	mercer_turn=not compact_world and mode=="World" and "bare_mercer_turn" not in OS.get_cmdline_user_args()
	if mercer_turn:preload("mercer_turn.gd").clearance(self)
	add_child(flora)
	flora.setup(self,mat.get_shader_parameter("fleck"))
	# Use the original R8 in the heavily sampled canopy shader.
	if "--plain-ground" not in OS.get_cmdline_user_args():
		var args=OS.get_cmdline_user_args()
		var duff=0
		if version=="World" and mat.shader.code.contains("#define HOMESTEAD") and "old_litter" not in args:
			duff=2 if "thick_litter" in args else 1 if "thin_litter" in args else 3
		mat.set_shader_parameter("fleck",preload("ground_print.gd").new().bake(noise,duff))
		if duff:
			for material in [mat,park]:
				material.set_shader_parameter("duff",float(duff))
		mat.set_shader_parameter("aggregate",true)
	if mat.shader.code.contains("#define BRUSH"):
		mat.set_shader_parameter("wash_plate",mat.get_shader_parameter("fleck"))
	grouped=mode=="World" and "--separate-ground" not in OS.get_cmdline_user_args()
	var batches={}
	for z in range(offset.y,offset.y+span.y,50):
		for x in range(offset.x,offset.x+span.x,50):
			var key=Vector2i(x,z)
			var group=offset+((key-offset)/GROUP)*GROUP
			if grouped and not field_bounds.intersects(Rect2i(group,Vector2i(GROUP,GROUP))):
				if not batches.has(group):batches[group]=PackedVector3Array()
				owners[key]=group
				offsets[key]=file.get_position()
				batches[group].append_array(read().to_vector3_array())
			else:
				far[key]=surface(key)
			sizes[key]=file.get_position()
			for i in 2:
				file.get_32()
				var length=file.get_32()
				file.seek(file.get_position()+length)
			flora.canopy(key)
	if compact_world:
		water_height=read().to_float32_array()
		deck=read().to_float32_array()
		plot_index=read()
	# Leave the forest random stream intact, then overlay just the new tread.
	if bolt_ridge:preload("bolt_ridge.gd").tread(self)
	if brow:preload("bishop_brow.gd").tread(self)
	if fern_stop:preload("fern_stop.gd").open_ground(self)
	for group in batches:
		pages[group]=mesh_for(batches[group],mat)
	if mode=="World" and "open_sky" not in OS.get_cmdline_user_args():
		backdrop=preload("foothills.gd").new()
		add_child(backdrop)
		backdrop.build(self)
		backdrop.hide()
	if flora.resettled:print("Pines resettled ",flora.resettled)
	print("REGION ",mode," tiles ",sizes.size()," height ",survey.heights)

# Half-resolution skyline proxy for water. Keep it independent of which
# bank cells happen to be loaded, including when the camera flies past.
func bank_rise()->ImageTexture:
	var rise=Image.create_from_data(span.x,span.y,false,Image.FORMAT_RF,top.to_byte_array())
	rise.resize(span.x/2,span.y/2,Image.INTERPOLATE_BILINEAR)
	# The old 8 m shortcut assumed all five riverside reaches were in
	# the lowlands. The high spring also needs the 58 m reflection ring.
	var high_pool=survey.has("glade_trail") and "open_pool" not in OS.get_cmdline_user_args()
	var rim=Rect2(-467,-583,211,149)
	var pit=Rect2(643,-392,227,223) if survey.has("quarry") else Rect2()
	for group in flora.stands.values():
		for t in group:
			var base:Vector3=t.origin
			if base.y>8. and not (high_pool and rim.has_point(Vector2(base.x,base.z))) and not pit.has_point(Vector2(base.x,base.z)):continue
			var at:=Vector2i(floori(base.x),floori(base.z))-offset
			at=at/2
			var height:float=7.8*t.basis.y.length()
			for dz in range(-1,2):
				for dx in range(-1,2):
					var texel:=at+Vector2i(dx,dz)
					if texel.x<0 or texel.y<0 or texel.x>=rise.get_width() or texel.y>=rise.get_height():continue
					var tip:=base.y+height*(1.-.31*(absi(dx)+absi(dz)))
					if rise.get_pixelv(texel).r<tip:rise.set_pixelv(texel,Color(tip,0.,0.))
	for deck in spans:
		var lo:=Vector2i(floori(deck.position.x),floori(deck.position.z))-offset
		var hi:=Vector2i(ceili(deck.end.x),ceili(deck.end.z))-offset
		rise.fill_rect(Rect2i(lo/2,(hi+Vector2i.ONE)/2-lo/2),Color(deck.end.y,0.,0.))
	rise.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(rise)

# Blue 189..231 belongs to scree. Old RGB previews store the trunk in
# 240..255. World uses alpha 0..15 instead. Both locate it to 12.5 cm
# along each axis. Keep the original CPU sentinel (255) intact.
# Orchard stems sit exactly on the intersection of four lawn cells. A
# quadrant address in the unused range above the surveyed 0..15 keeps
# plot UVs and moisture intact, even on the edge of a contact tile.
# Field headlands (19) have a spare survey alpha byte. Carry four
# level edges, exposed corners and a planted centre in one byte.
# With no green side, bits 0..3 list corners. Otherwise neighbours on
# opposite corners cannot both be exposed. Share a bit for each diagonal
# and store the four full sides instead. Bit 4 always marks the trunk.
func headland_pads(data:PackedByteArray,layer:Image)->int:
	var width:int=span.x
	var count:=0
	var elevations:PackedFloat32Array=top
	var limit:=elevations.size()
	var at:=data.find(19)
	var steps:=PackedInt32Array([-1,1,-width,width])
	while at>=0:
		if at%3==0:
			var i:=at/3
			var x:=i%width
			var mask:=0
			for side:int in 4:
				var j:=i+steps[side]
				if j<0 or j>=limit or (side==0 and x==0) or (side==1 and x==width-1):continue
				var other:=data[j*3]
				if (other<=1 or other==7) and absf(elevations[i]-elevations[j])<.01:mask|=1<<side
			var label:=32+mask if mask else 0
			for corner:int in 4:
				var u:=corner&1
				var v:=2+(corner>>1)
				if mask&((1<<u)|(1<<v)):continue
				if (u==0 and x==0) or (u==1 and x==width-1):continue
				var j:=i+steps[u]+steps[v]
				if j<0 or j>=limit:continue
				var other:=data[j*3]
				if (other<=1 or other==7) and absf(elevations[i]-elevations[j])<.01:
					label+=(32 if corner==0 or corner==3 else 64) if mask else 1<<corner
			if label:
				var ink:=layer.get_pixel(x,i/width)
				ink.a8=label
				layer.set_pixel(x,i/width,ink)
				count+=1
		at=data.find(19,at+1)
	for group in flora.catalog.values():
		for id in [2,3]:
			for tree:Transform3D in group.get(id,[]):
				var pt=Vector2(tree.origin.x,tree.origin.z)
				if not pt.is_equal_approx(pt.floor()+Vector2(.5,.5)):continue
				var pos=Vector2i(pt.floor())-offset
				if not Rect2i(Vector2i.ZERO,span).has_point(pos):continue
				var ink=layer.get_pixelv(pos)
				if ink.r8!=19:continue
				ink.a8=16 if ink.a8==255 else ink.a8|16
				layer.set_pixelv(pos,ink)
	return count

func orchard_pads(layer:Image)->int:
	var count=0
	for group in flora.catalog.values():
		for id in [8,9]:
			for t:Transform3D in group.get(id,[]):
				var pos=Vector2(t.origin.x,t.origin.z)
				if not pos.is_equal_approx(pos.round()):continue
				var pivot=Vector2i(pos.round())-offset
				for corner in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
					var cell=pivot-corner
					if cell.x<0 or cell.y<0 or cell.x>=span.x or cell.y>=span.y:continue
					if land[3*(cell.y*span.x+cell.x)]!=13:continue
					var texel=layer.get_pixelv(cell)
					texel.a8=16+corner.x+2*corner.y
					layer.set_pixelv(cell,texel)
					count+=1
	return count

func place_roots(data:PackedByteArray,layer:Image=null)->int:
	var count=0
	var ring=layer!=null and mat.shader.code.contains("#define ROOT_RING")
	var bytes=layer.get_data() if ring else PackedByteArray()
	var stride=4*span.x
	var end=bytes.size()-stride
	for stand in flora.stands.values():
		for tree:Transform3D in stand:
			var pt=tree.origin
			var base=3*index(pt.x,pt.z)
			if data[base]>2 or data[base+2]!=255:continue
			var nibble=(floori(pt.x*4.)&3)+4*(floori(pt.z*4.)&3)
			if ring:
				# Mark just the four possible neighbouring contacts so
				# unrelated grass needs no second texture lookup.
				var slot=4*(base/3)+3
				bytes[slot]=15-nibble
				bytes[slot-1]=flora.underfoot.get(base,0)
				if slot>=stride and bytes[slot-stride]==255:bytes[slot-stride]=254
				if slot<end and bytes[slot+stride]==255:bytes[slot+stride]=254
				if slot%stride>3 and bytes[slot-4]==255:bytes[slot-4]=254
				if slot%stride<stride-1 and bytes[slot+4]==255:bytes[slot+4]=254
			elif layer:
				var address=base/3
				# Alpha 255 is empty. Blue remains the actual soil, even
				# for bilinear samples near the edge of a pond.
				layer.set_pixel(address%span.x,address/span.x,Color8(data[base],data[base+1],flora.underfoot.get(base,0),15-nibble))
			else:
				data[base+2]=240+nibble
			count+=1
	if ring:layer.set_data(span.x,span.y,false,Image.FORMAT_RGBA8,bytes)
	return count

# A 2 m swatch of woodland and dry-grass coverage. Use the CPU survey,
# never a GPU read-back, so walking through a new page cannot change tint.
func woodline(margin:bool,compact:bool,lawns:bool,catchment:=false,skylight:=false):
	var size=span/2
	var pixels=PackedByteArray()
	pixels.resize(size.x*size.y*2)
	var dest=0
	for z in size.y:
		var point=6*z*span.x
		for x in size.x:
			var k=land[point]
			# Neutral padding prevents a gravel path from bleaching the
			# woodland mask as if it were bright meadow grass.
			pixels[dest]=255 if k==1 else 156 if margin and k>=3 and not (lawns and k==13) else 0
			pixels[dest+1]=255 if k==2 else 0
			dest+=2
			point+=6
	# Restore green under the same cut patches before downsampling. Only
	# Park has registered stamps here, other verges load with the viewer.
	if lawns and "dry_park" not in OS.get_cmdline_user_args():
		for key in flora.yard_cuts:
			var from=key-offset
			var cuts:PackedByteArray=flora.yard_cuts[key]
			for j in range(0,50,2):
				var row=(from.y+j)/2*size.x*2+from.x
				for i in range(0,50,2):
					var slot=row+i+1
					pixels[slot]=mini(pixels[slot],255-cuts[j*50+i])
	var sheet=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RG8,pixels)
	if compact:
		# Sample only the 4 m average. The existing fine details remain
		# at full density, without a second bilinear fetch per fragment.
		sheet.resize(size.x/2,size.y/2,Image.INTERPOLATE_BILINEAR)
		if catchment:paint_hollows(sheet,skylight)
		if skylight:paint_crowns(sheet)
	else:sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)

# Smooth estimate of diffuse sky lost to mature crowns, independent
# of the sun's moving shadow. Only used by the compact 4 m World map.
# B holds projected crown coverage, with dead snags excluded. Copy the
# existing forest and moisture channels verbatim.
var sky_air
func paint_crowns(sheet:Image):
	var start=Time.get_ticks_usec()
	sheet.convert(Image.FORMAT_RGBA8)
	var pixels:=sheet.get_data()
	var width:=sheet.get_width()
	var rows:=sheet.get_height()
	for stand:Dictionary in flora.catalog.values():
		for id in 5:
			if not stand.has(id):continue
			var gain:float=[82.,72.,125.,104.,68.][id]
			for tree:Transform3D in stand[id]:
				var x:float=(tree.origin.x-offset.x)*.25-.5
				var z:float=(tree.origin.z-offset.y)*.25-.5
				var col:=roundi(x)
				var row:=roundi(z)
				var size:=clampf(tree.basis.y.y,.26,1.36)
				var energy:=gain*size
				var reach:=1./(1.48+.77*size)
				for j in range(maxi(0,row-1),mini(rows,row+2)):
					var dy:float=(j-z)*(j-z)
					for i in range(maxi(0,col-1),mini(width,col+2)):
						var weight:=1.-(dy+(i-x)*(i-x))*reach
						if weight<=0.:continue
						var at:=(j*width+i)*4+2
						pixels[at]=mini(255,pixels[at]+roundi(energy*weight*weight))
	sheet.set_data(width,rows,false,Image.FORMAT_RGBA8,pixels)
	print("Diffuse sky us ",Time.get_ticks_usec()-start)
	if RenderingServer.get_rendering_device()!=null and "flat_crowns" not in OS.get_cmdline_user_args():
		mist_cover(width,rows,pixels)

# Reproject the existing top-down diffuse coverage to the native F5
# volume. Its Y coordinate is absolute, not relative to the camera.
# Taper from trunk to crown and keep the empty meadows completely open.
const SKY_LAYERS=21
const SKY_SPAN=33
var sky_plane=PackedByteArray()
var sky_start=Vector2i(-10000,-10000)
var sky_revision=0
var sky_us=0
func mist_cover(width:int,rows:int,pixels:PackedByteArray):
	var full="whole_sky" in OS.get_cmdline_user_args()
	sky_plane.resize(width*rows)
	for i in sky_plane.size():sky_plane[i]=pixels[i*4+2]
	sky_air=preload("res://scripts/mist_sky_field.gd").new()
	sky_air.spacing=Vector3.ONE*4.
	sky_window(Vector2i.ZERO,width if full else SKY_SPAN,rows if full else SKY_SPAN)
	if full:sky_plane.clear()

func follow_cover(foot:Vector3):
	if sky_plane.is_empty():return
	var pos=Vector2i(floori(foot.x),floori(foot.z))-offset
	var delta=pos-sky_start*4-Vector2i.ONE*(SKY_SPAN*2)
	# 16 m of hysteresis. The remaining 50 m border extends beyond the
	# orthographic scattering region even while backtracking across a cell.
	if maxi(absi(delta.x),absi(delta.y))<16:return
	var start=(pos/4-Vector2i.ONE*(SKY_SPAN/2)).clamp(Vector2i.ZERO,span/4-Vector2i.ONE*SKY_SPAN)
	if start!=sky_start:sky_window(start,SKY_SPAN,SKY_SPAN)

func sky_window(first:Vector2i,width:int,rows:int):
	var start=Time.get_ticks_usec()
	sky_start=first
	var slices:Array[Image]=[]
	for z in rows:
		var data=PackedByteArray()
		data.resize(width*SKY_LAYERS)
		var at=(((first.y+z)*4+2)*span.x+first.x*4+2)
		var stride=(first.y+z)*(span.x/4)+first.x
		for x in width:
			var shade:int=sky_plane[stride+x]
			if shade<2:continue
			var height:float=(top[at+x*4]+12.)*.25
			var base:int=floori(height)
			for y in range(maxi(0,base-1),mini(SKY_LAYERS,base+4)):
				var ratio:float=1.-smoothstep(.42,3.,y-height)
				data[width*y+x]=roundi(shade*ratio)
		slices.append(Image.create_from_data(width,SKY_LAYERS,false,Image.FORMAT_R8,data))
	if not sky_air.texture:
		var texture=ImageTexture3D.new()
		if texture.create(Image.FORMAT_R8,width,SKY_LAYERS,rows,false,slices)!=OK:
			sky_air=null
			sky_plane.clear()
			return
		sky_air.texture=texture
		print("SKYCOVER init ",Time.get_ticks_usec()-start," bytes ",width*SKY_LAYERS*rows)
	else:sky_air.texture.update(slices)
	sky_air.origin=Vector3(offset.x+first.x*4+2.,-12.,offset.y+first.y*4+2.)
	sky_revision+=1
	sky_us=Time.get_ticks_usec()-start

# The same RG sheet now carries a signed field in G. Neutral pasture
# sits at 128, straw above and cool seepage below. Keep R for forest.
func paint_hollows(sheet:Image,relief:bool):
	# Reuse the unused alpha of the shared 4 m crown sheet. A half
	# metre per code, sampled from the ground before trees or roofs.
	if relief:sheet.convert(Image.FORMAT_RGBA8)
	var stride:=4 if relief else 2
	var pixels:=sheet.get_data()
	var width:=sheet.get_width()
	var rows:=sheet.get_height()
	var at:=1
	var sources:=PackedInt32Array()
	for j in rows:
		var z:=offset.y+j*4+2
		var point:=(j*4+2)*span.x+2
		for i in width:
			var x:=offset.x+i*4+2
			var k:=land[point*3]
			if k>=3 and k<=5:sources.append(j*width+i)
			var straw:=pixels[at]>>1
			if x>438 and z>300 and x<951 and z<699:
				# Windrows in the eastern hay meadow run along the contour.
				var u:=(x-653.)/254.
				var v:=(z-492.+.23*(x-653.))/174.
				var swath:=sin(x*.056+z*.083+sin(x*.043)*1.7)+cos(z*.156-x*.021)
				var warmth:=(1.-smoothstep(.38,1.,u*u+v*v))*(.19+.81*smoothstep(-1.1,1.46,swath))
				straw=maxi(straw,roundi(127.*warmth))
			pixels[at]=128+straw
			if relief:pixels[at+2]=clampi(32+roundi(2.*top[point]),0,255)
			at+=stride
			point+=4
	# Stamp from water and gravel into pasture without a per-frame
	# shoreline search or a second sampler on the terrain.
	for idx in sources:
		var x:=idx%width
		var z:=idx/width
		for j in range(maxi(0,z-3),mini(rows,z+4)):
			for i in range(maxi(0,x-3),mini(width,x+4)):
				var d:=(x-i)*(x-i)+(z-j)*(z-j)
				if d>=13:continue
				var p:=(j*width+i)*stride+1
				pixels[p]=mini(pixels[p],d*14)
	sheet.set_data(width,rows,false,sheet.get_format(),pixels)

# Use only the renderer's rock pixels. The original green channel is
# quantised lee shelter. Store its three levels above four edge trits.
# Blue is unused on rock and records the real top, even on a tall drop.
func paint_shelves(data:PackedByteArray)->int:
	var count:=0
	var stride:=span.x
	var at:=data.find(15)
	while at>=0:
		if at%3==0:
			var idx:=at/3
			var high:=top[idx]
			var code:=mini(2,roundi(data[at+1]/107.))*81
			var bit:=1
			for other in [idx-1 if idx%stride>0 else idx,idx+1 if idx%stride<stride-1 else idx,idx-stride if idx>=stride else idx,idx+stride if idx+stride<top.size() else idx]:
				var gap:float=top[other]-high
				if absf(gap)>.31:code+=bit if gap>0. else bit*2
				bit*=3
			data[at+1]=code
			data[at+2]=clampi(128+roundi(high*2.),0,255)
			count+=1
		at=data.find(15,at+1)
	return count

# Footpaths carry no signed wheel coordinate. On the uploaded copy only,
# count the turf quadrants at each corner (4 x 2 bits). Crossing a 50 m
# cell changes neither the samples nor the placement of any blade.
func footpath_ink(data:PackedByteArray,steps:=true)->int:
	var count=0
	var stride=span.x
	var at=data.find(9)
	while at>=0:
		if at%3==0 and land[at+1]==0:
			var idx=at/3
			var x=idx%stride
			var z=idx/stride
			var nib=0
			for j in [-1,1]:
				for i in [-1,1]:
					var dx=clampi(x+i,0,stride-1)-x
					var dz=(clampi(z+j,0,span.y-1)-z)*stride
					var cover=int(land[(idx+dx)*3]<3)+int(land[(idx+dz)*3]<3)+int(land[(idx+dx+dz)*3]<3)
					nib=(nib<<2)|cover
			data[at+2]=nib
			if steps:
				# 20..27 are yard tiles. Reserve 28 on the GPU only.
				var digits=StepContacts.edge_mask(top,stride,idx)
				data[at]=28
				data[at+1]=digits+81*posmod(roundi(top[idx]*2.),3)
			count+=1
		at=data.find(9,at+1)
	return count

# Flow and physical depth stay intact. Store four shared foam corners as
# base-3 digits in the existing material byte, only around real drops.
# The falls are static. Reserve alpha only on the small set of water
# cells that can see a lip. Bits 0..3 are W/E/N/S and 4..7 NW/NE/SW/SE.
func fall_band(q:Vector2i)->int:
	if q.x<0 or q.y<0 or q.x>=span.x or q.y>=span.y:return 0
	var at=3*(q.y*span.x+q.x)
	return (land[at+1]>>6) if land[at]==4 else 0

func impact_bits(q:Vector2i)->int:
	# A cell upstream can share a flat side with the high lip. Only
	# reciprocal high/low pairs qualify. Keep splash arcs at lower corners.
	var reach=fall_band(q)
	var mask=0
	var pool=0
	var dirs=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
	for j in 4:
		match fall_band(q+dirs[j]):
			1:
				if reach==2:mask|=1<<j
			2:
				if reach==1:mask|=1<<j
				else:pool|=1<<j
	if reach==1:return mask
	for j in 4:
		var x=j&1
		var z=2+(j>>1)
		if pool&((1<<x)|(1<<z)) and fall_band(q+dirs[x]+dirs[z])==1:
			mask|=16<<j
	return mask

func print_rapids(data:PackedByteArray,impacts:Dictionary):
	var points={}
	var at=land.find(4)
	while at>=0:
		if at%3==0 and land[at+1]>=64:
			var id=at/3
			var p=Vector2i(id%span.x,id/span.x)
			var source=land[at+1]>>6
			var weight=[0.,.37,1.,.36][source]
			for delta in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
				var c=p+delta
				points[c]=points.get(c,0.)+weight
		at=land.find(4,at+1)
	var total=0
	for corner in points:
		for dir in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			var q=corner-dir
			if q.x<0 or q.y<0 or q.x>=span.x or q.y>=span.y:continue
			var i=3*(q.y*span.x+q.x)
			if data[i]!=4:continue
			if land[i+1]>=64:impacts[q]=true
			var packed=0
			for offset in [Vector2i.ONE,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.ZERO]:
				var strength=points.get(q+offset,0.)
				packed=3*packed+(2 if strength>=2.21 else 1 if strength>=.69 else 0)
			if packed>0:
				data[i]=29+packed
				if land[i+1]<64:impacts[q]=true
				total+=1
	return total

# Conifer influence from actual surveyed stands. The coarse 8 m swatch is
# stable across streaming and LOD transitions. Empty cells hold no needles.
func needle_cover():
	var dims=Vector2i(span.x/8,(span.y+7)/8)
	var field=PackedByteArray()
	field.resize(dims.x*dims.y)
	for group in flora.catalog.values():
		for species in [0,1]:
			for tree in group.get(species,[]):
				var p:Vector3=tree.origin
				var col=clampi(floori((p.x-offset.x)*.125),0,dims.x-1)
				var row=clampi(floori((p.z-offset.y)*.125),0,dims.y-1)
				var i=row*dims.x+col
				field[i]=mini(255,field[i]+95+roundi(73.*tree.basis.y.y))
	return ImageTexture.create_from_image(Image.create_from_data(dims.x,dims.y,false,Image.FORMAT_R8,field))

func farm_posts(plan)->Dictionary:
	var points={}
	for building in plan.homes:
		if "outdoor_posts" in building:
			for local in building.outdoor_posts:
				var at:Vector3=building.transform*local
				if absf(at.y-ground(at.x,at.z))<.24:
					points[Vector2(at.x,at.z)]=true
	return points

# Share the track range (21..100) only on non-track surfaces. A
# The .9 vertical cutoff limits the lattice to seven rows. Row eight
# (91..100) indexes pairs where two nearby post shadows share a cell.
var post_pairs:=PackedVector4Array()
func stamp_pole_feet(sheet:Image, poles:Dictionary,level_limit:=.02):
	for pole:Vector2 in poles:
		var home:=Vector2i(pole.floor())-offset
		if not Rect2i(Vector2i.ZERO,span).has_point(home):continue
		var level:=top[home.y*span.x+home.x]
		var pivot:=(pole*Vector2(5,4)).round()/Vector2(5,4)
		for z in range(maxi(0,home.y-1),mini(span.y,home.y+2)):
			for x in range(maxi(0,home.x-1),mini(span.x,home.x+2)):
				var local:=pivot-Vector2(offset+Vector2i(x,z))
				if absf(local.x-.5)>.91:continue
				if absf(local.y-.5)>.9 or absf(top[z*span.x+x]-level)>level_limit:continue
				var c:=sheet.get_pixel(x,z)
				if c.r8 not in [0,1,2,11,13,20,21,22,23,24,25,26,27]:continue
				if c.a8>=21 and c.a8<91 and post_pairs.size()<10:
					var id=c.a8-21
					var first=Vector2(id%10-2,floori(id/10.)-1)*Vector2(.2,.25)
					c.a8=91+post_pairs.size()
					post_pairs.append(Vector4(first.x,first.y,local.x,local.y))
					sheet.set_pixel(x,z,c)
					continue
				if c.a8!=255:continue
				c.a8=21+roundi(local.x*5.)+2+10*(roundi(local.y*4.)+1)
				sheet.set_pixel(x,z,c)

func upload_survey(plan):
	# Upload once, after both the canopy and building passes.
	var data:PackedByteArray=land
	if mode=="World" and "--no-plot-shade" not in OS.get_cmdline_user_args():
		data=preload("plot_shade.gd").new().bake(plan,self)
	if mat.shader.code.contains("#define HOMESTEAD"):
		if "--no-plot-shade" in OS.get_cmdline_user_args() or mode!="World":data=land.duplicate()
		if not mat.shader.code.contains("#define ROOT_CHANNEL"):place_roots(data)
	var args=OS.get_cmdline_user_args()
	if mode=="World" and mat.shader.code.contains("#define HOMESTEAD"):
		var strips=preload("earth_print.gd").edge_strip()
		for ground in [mat,park]:
			ground.set_shader_parameter("sod_ink",strips)
			if cover_profile and mat.get_shader_parameter("ground_motifs"):
				ground.set_shader_parameter("meadow_bank",cover_profile.bank_finish)
			ground.set_shader_parameter("seam_loam",-1. if "mud_lip" in args or "soil_flags" in args else .0 if "grass_lip" in args else .24)
			ground.set_shader_parameter("hanging","straight_sod" not in args)
			ground.set_shader_parameter("tuft_edge",0. if "trim_banks" in args else 1.17)
			ground.set_shader_parameter("mantle",0. if "bare_risers" in args else 1.14 if "sod_high" in args else .77)
	if mode=="World" and mat.shader.code.contains("#define HOMESTEAD") and "plain_rock" not in args:
		var start=Time.get_ticks_usec()
		var total=paint_shelves(data)
		var style=1. if "honey_rock" in args else 2. if "blue_rock" in args else 3.
		for ground in [mat,park]:
			ground.set_shader_parameter("shelves",style)
			if survey.has("quarry") and "plain_pit" not in args:
				ground.set_shader_parameter("slate_run",1.)
			if cover_profile and mat.get_shader_parameter("ground_motifs"):
				ground.set_shader_parameter("stone_print",cover_profile.stone_finish)
			ground.set_shader_parameter("foot_tone",0. if "flat_slate" in args else .32 if "slate_high" in args else .19)
		if style==3.:
			flora.mat.set_shader_parameter("slab_ink",mat.get_shader_parameter("relief"))
			flora.mat.set_shader_parameter("cut_stone",true)
		print("Shelves ",total," us ",Time.get_ticks_usec()-start)
	if mode=="World" and mat.shader.code.contains("#define HOMESTEAD") and "square_woods" not in args:
		var start=Time.get_ticks_usec()
		var version=1. if "woods_wash" in args else 2. if "woods_patches" in args else 3.
		var mowing="straight_lawns" not in args and "mow_lanes" not in args and "mow_pockets" not in args
		var compact=version==3. and "woods_path" not in args
		var climate=0. if not compact or "uniform_hay" in args else .55 if "pale_hay" in args else 1. if "gold_hay" in args else .84
		if version==3. and "block_paths" not in args:
			var count=footpath_ink(data,"dry_steps" not in args)
			var style=1. if "faint_paths" in args else 2. if "wild_paths" in args else 3.
			for ground in [mat,park]:
				ground.set_shader_parameter("footpath",style)
				ground.set_shader_parameter("path_face",0. if "clay" in args else 2. if "sun_clay" in args else 1.)
			print("Footpath edges ",count)
		flora.park_lawns(plan.yards)
		var shade=0. if not compact or climate<=0. or "clear_sky" in args else .81 if "deep_sky" in args else .48
		var cut=0. if not mowing or "plain_lawns" in args else 1. if "clover" in args else 2. if "stripes" in args else 3. if "lively" in args else 5. if "fescue" in args else 4.
		var mass=woodline(version==3.,compact,mowing,climate>0.,shade>0.)
		for ground in [mat,park]:
			ground.set_shader_parameter("catchment",climate)
			ground.set_shader_parameter("sky_block",shade)
			ground.set_shader_parameter("thicket",mass)
			ground.set_shader_parameter("lawn_edge",mowing)
			ground.set_shader_parameter("cut_print",cut)
			ground.set_shader_parameter("woodline",version)
		print("Woodline us ",Time.get_ticks_usec()-start)
	if mat.shader.code.contains("#define HOMESTEAD") and mat.get_shader_parameter("duff"):
		var cover=needle_cover()
		for ground in [mat,park]:
			ground.set_shader_parameter("needle_map",cover)
	var ripples=mode=="World" and mat.shader.code.contains("#define HOMESTEAD") and "old_stream" not in args
	var impacts={}
	if ripples:print("Shared whitewater cells ",print_rapids(data,impacts))
	var raster=Image.create_from_data(span.x,span.y,false,Image.FORMAT_RGB8,data)
	if survey.has("quarry") and "bare_tank" not in args:preload("slate_wagon.gd").paint(raster,offset)
	if not compact_world and mode=="World" and "bare_stand" not in args:preload("oakes_honor.gd").paint(raster,offset)
	if not compact_world and mode=="World" and "bare_gourd" not in args:preload("oakes_patch.gd").tread(raster,offset)
	if mat.shader.code.contains("#define ROOT_CHANNEL"):
		var started=Time.get_ticks_usec()
		raster.convert(Image.FORMAT_RGBA8)
		if cover_profile and cover_profile.track_relief>0. and mat.get_shader_parameter("ground_motifs") and not mat.shader.code.contains("#define ROOT_RING"):
			for ground in [mat,park]:ground.set_shader_parameter("track_relief",cover_profile.track_relief)
			var stamps=StepContacts.stamp_tracks(data,top,raster,PackedByteArray([9,10]))
			print("Track contacts ",stamps," us ",Time.get_ticks_usec()-started)
			started=Time.get_ticks_usec()
		if not compact_world and mode=="World" and mat.shader.code.contains("#define REFINED_SOIL") and "square_fields" not in args and "root_ring" not in args:
			started=Time.get_ticks_usec()
			var rims=headland_pads(data,raster)
			print("HEADLAND ",rims," us ",Time.get_ticks_usec()-started)
			started=Time.get_ticks_usec()
		var trunks=place_roots(data,raster)
		if survey.has("quarry") and "bare_slates" not in args:
			preload("slate_green.gd").soil(self,raster)
		if "clean_grove" not in args:
			print("Orchard pads ",orchard_pads(raster))
			if mode=="World" and not mat.shader.code.contains("#define ROOT_RING"):
				var pads=preload("res://scripts/lawn_tree_contacts.gd").new()
				var marked=0
				for group in flora.catalog.values():
					for species in [2,3,4,5]:
						for tree:Transform3D in group.get(species,[]):
							if kind(tree.origin.x,tree.origin.z)!=13:continue
							marked+=pads.stamp(raster,offset,top,tree.origin)
				print("Lawn tree cells ",marked," pair slots ",pads.pairs.size())
				pads.pairs.resize(pads.LIMIT)
				for ground in [mat,park]:ground.set_shader_parameter("lawn_pairs",pads.pairs)
		if mode=="World":
			post_pairs.clear()
			stamp_pole_feet(raster,plan.pole_positions)
			# Farm signs straddle the shallow verge, never bridge a half-block step.
			stamp_pole_feet(raster,farm_posts(plan),.15)
			post_pairs.resize(10)
			for surface in [mat,park]:surface.set_shader_parameter("post_pairs",post_pairs)
			# Tag 20 is the centred trail post between lawn pivots and pole codes.
			for cell:Vector2i in waymark_cells:
				var pixel=cell-offset
				if not Rect2i(Vector2i.ZERO,span).has_point(pixel):continue
				var mark=raster.get_pixelv(pixel)
				if mark.a8==255 and (mark.r8<=2 or mark.r8==28):
					mark.a8=20
					raster.set_pixelv(pixel,mark)
		print("STAIN ",trunks," exceptions ",flora.underfoot.size()," us ",Time.get_ticks_usec()-started)
	if mat.shader.code.contains("#define FOAM_MAP"):
			var tick=Time.get_ticks_usec()
			for q in impacts:
				var pixel=raster.get_pixelv(q)
				pixel.a8=impact_bits(q)
				raster.set_pixelv(q,pixel)
			print("Plunge cells ",impacts.size()," us ",Time.get_ticks_usec()-tick)
	var sheet=ImageTexture.create_from_image(raster)
	mat.set_shader_parameter("survey",sheet)
	if mat.shader.code.contains("#define HOMESTEAD"):
		for surface in [mat,park]:
			surface.set_shader_parameter("depth_wash",sheet)
			surface.set_shader_parameter("brook",0. if not ripples else 1. if "foam_caps" in args else 2. if "lace" in args else 3.)
			surface.set_shader_parameter("breakwater",0. if "no_lip" in args else .68 if "soft_lip" in args else 1.)
			if "freeze_river" in args:surface.set_shader_parameter("water_clock",4.17)

	if mode=="World" and "--flat-water" not in OS.get_cmdline_user_args():
		mat.set_shader_parameter("bank_rise",bank_rise())
	if backdrop and backdrop.ground_material.get_shader_parameter("printed"):
		for param in ["bank_rise","depth_wash","domain"]:
			backdrop.ground_material.set_shader_parameter(param,mat.get_shader_parameter(param))
	if park.shader:
		if mat.shader.code.contains("#define QUIET_SOIL"):
			for param in ["soil_tiles","soil_scale","soil_alt"]:
				park.set_shader_parameter(param,mat.get_shader_parameter(param))
		for param in ["bank_rise","survey","domain","fleck","plot_contact","aged","yard_shading","banks","aggregate"]:
			park.set_shader_parameter(param,mat.get_shader_parameter(param))
		if mat.shader.code.contains("#define PRINTED_EARTH"):
			if mat.shader.code.contains("#define BRUSH"):
				park.set_shader_parameter("wash_plate",mat.get_shader_parameter("wash_plate"))
			if mat.get_shader_parameter("ground_motifs"):
				for key in ["ground_motifs","broad_shoots","painted_ground","field_print","shore_print","asphalt_print","track_blend","trail_print"]:
					park.set_shader_parameter(key,mat.get_shader_parameter(key))
			for param in ["lawn","shade","seed_head","loam","bedrock","ink_strength","plate_scale","relief"]:
				park.set_shader_parameter(param,mat.get_shader_parameter(param))

# Willow low ground. Keep the two surveyed wheel tracks and use the old
# water proximity byte only inside the rested pasture, never on the banks.
func seed_paddock():
	for z in range(185,284):
		var start:=index(-460,z)
		for x in range(-460,-340):
			var idx:=start+x+460
			var at:=3*idx
			if land[at]!=17:continue
			var ripple:=sin(.19*x+.12*z)+.64*cos(.25*z-.103*x)+.32*sin(x*.54+z*.25)
			var pool:=maxf(land[at+2]/94.,smoothstep(.26,1.65,-top[idx]))
			var hummock:=smoothstep(-.9,1.2,ripple+.49*cos(x*.09-z*.09))
			var growth:=.26+.46*hummock+.39*pool+.18*smoothstep(.02,1.4,top[idx])
			# A stock trail forks at the end of the short drive, fades toward
			# the rise and curves down to the greener southern swale.
			var east:=absf(z-221.-.47*(x+394.)-sin(.14*(x+394.))*3.)
			var south:=absf(x+395.-sin((z-222.)*.127)*4.)
			var fork:=smoothstep(-401.,-393.,x)*(1.-smoothstep(-367.,-351.,x))*(1.-smoothstep(1.,5.,east))
			var track:=smoothstep(215.,223.,z)*(1.-smoothstep(249.,265.,z))*(1.-smoothstep(.87,4.,south))
			var worn:=1.-smoothstep(1.3,4.1,Vector2((x+391.)*.81,z-218.5).length())
			land[at+2]=roundi(255.*clampf(growth-.78*maxf(worn,maxf(fork,track)),0.,1.))

# Bishop Hill. Blue is unused on this dry fallow. Share one byte between
# ground paint and growth without changing the survey, heights or row seeds.
func seed_bishop():
	for x in range(-525,-224):
		var i:=index(x,-384)
		var wave:=sin(x*.059)*.61+sin(x*.134)*.27
		var rim:=minf(smoothstep(-510.,-470.,x),1.-smoothstep(-290.,-240.,x))
		for z in range(-384,-257):
			var at:=3*i
			var height:=top[i]
			i+=span.x
			if land[at]!=17:continue
			var tuft:=sin(z*.21+x*.11)*.38+cos(x*.24-z*.13)*.26
			var h:=height+wave*.55+tuft*.46
			var shoulder:=smoothstep(14.2,17.6,h)
			var toe:=1.-smoothstep(2.8,5.6,h)
			var edge:=minf(absf(h-7.1),absf(h-12.4))
			var band:=1.-smoothstep(.28,2.13,edge+.46*wave+.73*tuft)
			# A narrow head widens into a wet toe. Leave an unbroken strip
			# of loam over the crest and soften the two tapered ends.
			var drainage:=smoothstep(-344.,-280.,z)
			var wash:=absf(x+368.+(z+310)*.41+sin(z*.11)*6.)
			var swale:=(1.-smoothstep(2.,9.+drainage*15.+wave*4.,wash))*smoothstep(-350.,-318.,z)
			var patch:=smoothstep(.31,.94,tuft+.44*sin(x*.064-z*.09)+.76*(1.-rim))
			var cover:=maxf(maxf(shoulder,toe),maxf(band,swale))
			land[at+2]=roundi(255.*maxf(cover,patch))

func index(x,z)->int:
	return clampi(floori(z)-offset.y,0,span.y-1)*span.x+clampi(floori(x)-offset.x,0,span.x-1)
func ground(x,z)->float:
	return top[index(x,z)]
var lane_surface
func visible_ground(x,z)->float:
	var y=ground(x,z)
	return lane_surface.height(x,z,y) if lane_surface else y

func kind(x,z)->int:
	return land[3*index(x,z)]
# tiles.py appends four 50-quad skirts after the actual walkable faces.
# They span two different approximations of the same height, never two
# neighbouring detailed tiles. Draw only on the moving near/far boundary.
const ACROSS=[Vector2i(0,-50),Vector2i(0,50),Vector2i(-50,0),Vector2i(50,0)]
const SIDE_VERTS=50*4
var rim_data={}
var rim_node:MeshInstance3D
var rim_dirty=false
var old_rims="--fixed-skirts" in OS.get_cmdline_user_args()

func refresh_rim():
	if not rim_dirty:return
	rim_dirty=false
	var strip:=PackedVector3Array()
	for key in rim_data:
		for side in ACROSS.size():
			var other=key+ACROSS[side]
			if not near.has(other) and (sizes.has(other) or (backdrop and backdrop.visible)):
				strip.append_array(rim_data[key][side])
	if strip.is_empty():
		if rim_node:rim_node.hide()
		return
	if not rim_node:
		rim_node=mesh_for(strip,mat)
		rim_node.name="MixedDetailBoundary"
	else:
		rim_node.mesh=panels(strip)
		rim_node.show()

var trail_finish
func surface_points(key,detail:=false)->PackedVector3Array:
	var record:FileAccess=trail_finish.record(key) if detail and trail_finish else null
	var v:PackedVector3Array
	if record:
		# Keep the main reader aligned with the collision record following
		# this page. The overlay owns a separate, read-only mesh buffer.
		file.get_32()
		var skip:=file.get_32()
		file.seek(file.get_position()+skip)
		var size:=record.get_32()
		v=record.get_buffer(record.get_32()).decompress(size,FileAccess.COMPRESSION_DEFLATE).to_vector3_array()
	else:
		v=read().to_vector3_array()
	if detail and lane_surface and lane_surface.area.intersects(Rect2i(key,Vector2i(50,50))):
		v=lane_surface.fit(v,SIDE_VERTS*4)
	if detail and not old_rims:
		var edges=[]
		var first=v.size()-SIDE_VERTS*4
		for side in ACROSS.size():
			var start=first+side*SIDE_VERTS
			var edge=v.slice(start,start+SIDE_VERTS)
			if backdrop and not sizes.has(key+ACROSS[side]):backdrop.fit_shore(self,edge)
			edges.append(edge)
		v.resize(first)
		rim_data[key]=edges
		rim_dirty=true
	return v

func surface(key,detail:=false):
	var field=park.shader and field_bounds.intersects(Rect2i(key,Vector2i(50,50)))
	return mesh_for(surface_points(key,detail),park if field else mat)

func panels(v:PackedVector3Array):
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	while indices.size()<v.size()*1.5:
		var i=indices.size()/6*4
		indices.append_array(PackedInt32Array([i,i+1,i+2,i+2,i+3,i]))
	a[Mesh.ARRAY_INDEX]=indices.slice(0,v.size()/4*6)
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m

func mesh_for(v:PackedVector3Array,material:Material):
	var node=MeshInstance3D.new()
	node.mesh=panels(v)
	node.material_override=material
	add_child(node)
	return node

# Switch a whole page to separate coarse tiles only while one or more
# of its tiles are replaced by the walkable mesh.
var pressure={}
func contact(key,step:int):
	if not owners.has(key):return
	var group=owners[key]
	var count=pressure.get(group,0)+step
	pressure[group]=count
	if count==1 and step==1:
		pages[group].hide()
		for z in range(group.y,group.y+GROUP,50):
			for x in range(group.x,group.x+GROUP,50):
				var part=Vector2i(x,z)
				if not offsets.has(part):continue
				file.seek(offsets[part])
				far[part]=surface(part)
	elif count==0:
		pages[group].show()
		for z in range(group.y,group.y+GROUP,50):
			for x in range(group.x,group.x+GROUP,50):
				var part=Vector2i(x,z)
				if not far.has(part):continue
				far[part].free()
				far.erase(part)

func populate(key):
	if grouped:contact(key,1)
	file.seek(sizes[key])
	var n=surface(key,true)
	near[key]=n
	if backdrop and backdrop.lip:backdrop.lip.select(key,true)
	far[key].hide()
	var body=StaticBody3D.new()
	var col=CollisionShape3D.new()
	var shape=HeightMapShape3D.new()
	shape.map_width=51
	shape.map_depth=51
	shape.map_data=read().to_float32_array()
	col.shape=shape
	col.position=Vector3(key.x+25,0,key.y+25)
	body.add_child(col)
	n.add_child(body)
	hits[key]=body
	flora.trunks_for(key)
	pending[key]=[{},0,0]

# 0: complete, 1: large forms, 2: terrain. Keep collision and the stream
# alive in all three so a framing can be compared without reloading.
var nature_layer=0

func show_nature(layer:int):
	nature_layer=posmod(layer,3)
	for tile in near.values():set_floor_layer(tile)
	flora.visible=nature_layer!=2
	if flora.distant_wheat:flora.distant_wheat.visible=nature_layer==0
	if flora.distant_corn:flora.distant_corn.visible=nature_layer==0 and flora.corn_style!="old"
	if backdrop:
		backdrop.border.visible=nature_layer!=2
		if backdrop.grasses:backdrop.grasses.visible=nature_layer==0
		for node in backdrop.get_children():
			if node is MultiMeshInstance3D:node.visible=nature_layer!=2
	for ground in [mat,park]:
		if ground.shader:ground.set_shader_parameter("planted",nature_layer!=2)
		if flora.viewer and flora.viewer.tuft_map:
			ground.set_shader_parameter("leaf_bed",flora.viewer.contact_depth if nature_layer==0 else 0.)

func set_floor_layer(tile):
	for child in tile.get_children():
		if child is MultiMeshInstance3D:child.visible=nature_layer==0

# Project one short segment along a fast flight. Load its collision and land
# before starting more distant planting, but keep the inner collision ring first.
var last_eye:=Vector2.INF
var anticipate="fifo_cover" not in OS.get_cmdline_user_args()

func next_cover(target:Vector2)->Vector2i:
	var first:=Vector2i.ZERO
	var best:=INF
	for key:Vector2i in pending:
		if not target.is_finite() or pending.size()==1:return key
		var mid:=Vector2(key)+Vector2(25,25)
		# A partly planted tile may finish before a fresh job can catch up.
		var score:=target.distance_squared_to(mid)-float(pending[key][1])*24.
		if score<best:
			first=key
			best=score
	return first

# Walking loads at 139 m. Spread expensive independent work across
# frames when there is ample lead. Force, flight and urgent collision bypass it.
var split_walk_jobs:bool="stack_walk_jobs" not in OS.get_cmdline_user_args()
var yielded_walk_frame:=false
var pace_cover:bool="wide_walk_strips" not in OS.get_cmdline_user_args()

func refresh(pos:Vector3,force=false,on_foot:=false):
	var here:=Vector2(pos.x,pos.z)
	var travel:=Vector2.ZERO
	if anticipate and not force and last_eye.is_finite():travel=here-last_eye
	last_eye=here
	var boost:=travel.length_squared()>6.25
	var target:=here+(travel*13.).limit_length(65.) if anticipate and not force else Vector2.INF
	var lead:=here+(travel*17.).limit_length(85.)
	# Leave walking, regular flight and low canopy cost on the normal budget.
	var allowance:int=frame_budget_usec+(430 if boost and flora.viewer else 0)
	var before=Time.get_ticks_usec()
	flora.stream(here,force,pos.y)
	stand_usec=Time.get_ticks_usec()-before
	if force or anchor.distance_squared_to(here)>64.:
		anchor=here
		queue.clear()
		for key in near.keys():
			if here.distance_to(Vector2(key)+Vector2(25,25))>164:
				if flora.viewer and flora.viewer.tuft_map:flora.viewer.clear_imprint(key)
				if backdrop and backdrop.grasses:backdrop.grasses.unload(key)
				if backdrop and backdrop.lip:backdrop.lip.select(key,false)
				near[key].free()
				near.erase(key)
				if rim_data.erase(key):rim_dirty=true
				hits.erase(key)
				pending.erase(key)
				far[key].show()
				if grouped:contact(key,-1)
		var origin=Vector2i((here/50.).floor())*50
		for j in range(-3,4):
			for i in range(-3,4):
				var key=origin+Vector2i(i,j)*50
				if not sizes.has(key) or near.has(key):continue
				var mid:=Vector2(key)+Vector2(25,25)
				var dist:=here.distance_to(mid)
				if boost and lead.distance_squared_to(mid)<35.*35.:
					dist=minf(dist,76.)
				if dist<139:queue.append([dist,key])
		queue.sort_custom(func(a,b):return a[0]<b[0])
	var start=Time.get_ticks_usec()
	window_usec=start-before-stand_usec
	# At walking speed the next ring is several seconds away. Share the
	# tile allowance with unloads and tree work.
	var paced:bool=on_foot and pace_cover and not force and not boost and flora.viewer!=null and mode=="World"
	var split:bool=paced and split_walk_jobs and (queue.is_empty() or queue.front()[0]>=77.)
	if split:allowance=mini(allowance,680)
	if paced:allowance=maxi(1,allowance-stand_usec-window_usec)
	# Avoid a full unload and a mesh upload on the same step. Never defer
	# two consecutive frames, even when the device runs below budget.
	var postpone:=split and not yielded_walk_frame and stand_usec+window_usec>210
	yielded_walk_frame=false
	# Populate, sow, attach, imprint, join, strip count and attachment count.
	if trace_tiles:phases.fill(0)
	var tick=start
	while not queue.is_empty() or not pending.is_empty():
		var urgent:bool=not queue.is_empty() and queue.front()[0]<77.
		if postpone:
			yielded_walk_frame=true
			break
		if urgent or (not queue.is_empty() and pending.is_empty()):
			if split and tick>start:break
			populate(queue.pop_front()[1])
			if trace_tiles:phases[0]+=Time.get_ticks_usec()-tick
			if split:
				tick=Time.get_ticks_usec()
				break
		else:
			var key=next_cover(target)
			var state=pending[key]
			# The final strip also settles competing foliage across the
			# whole tile. Don't stack it on top of a nearly full slice.
			if paced and state[1]>=48 and tick-start>allowance/3:break
			if split and state[1]>=50 and tick>start:break
			if state[1]<50:
				flora.seed_strip(key,state,2 if paced else (5 if not force and flora.viewer else 10))
				if trace_tiles:
					phases[1]+=Time.get_ticks_usec()-tick
					phases[5]+=1
			else:
				flora.plant(near[key],state[0])
				if backdrop and backdrop.grasses and backdrop.grasses.buffer.has(key):
					backdrop.grasses.attach(key,flora.viewer,near[key],state[3] if state.size()>3 else {})
				elif state.size()>3:flora.viewer.attach_cover(near[key],state[3])
				if trace_tiles:
					phases[2]+=Time.get_ticks_usec()-tick
					tick=Time.get_ticks_usec()
				if flora.viewer and flora.viewer.tuft_map:
					flora.viewer.imprint(key,state[3] if state.size()>3 else {},state[0],self)
				if nature_layer!=0:set_floor_layer(near[key])
				pending.erase(key)
				if trace_tiles:
					phases[3]+=Time.get_ticks_usec()-tick
					phases[6]+=1
		if trace_tiles or not force:
			tick=Time.get_ticks_usec()
			if not force and tick-start>=allowance:break
	refresh_rim()
	if backdrop and backdrop.lip:backdrop.lip.sync()
	last_stream=Time.get_ticks_usec()-start
	if trace_tiles:phases[4]=last_stream-(tick-start)

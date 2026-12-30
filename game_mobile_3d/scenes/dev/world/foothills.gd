extends Node3D
## Silent scenery for the perspective camera. Never added to the survey,
## heightfield, street registry, navigation or chart. Only close trees cast.
const BANDS=[0.,6.,18.,39.,72.,112.,162.,232.,321.,445.,615.,836.,1100.]
# Same roots as the distant cards, only the near strip gets a volume.
# Never register these batches with the walkable survey or the atlas.
var grasses
var lip
var shore={}
var fringe={}
var loaded={}
var border=Node3D.new()
var ground_material=ShaderMaterial.new()

# CP14 has a single through road on each edge. Read its actual raster span,
# not the plan's fractional width. The two ends of the creek have independent
# widths, levels and flow bearings. Missing channels stay outside the mesh.
static func edge_profile(world,a:Vector2,along:Vector2,span:int)->Vector4:
	var road=Vector2(9000.,-9000.)
	var water=road
	for i in span:
		var p=a+along*i
		var t=p.dot(along)
		match world.kind(p.x,p.y):
			12:
				road.x=minf(road.x,t)
				road.y=t+1.
			4:
				water.x=minf(water.x,t)
				water.y=t+1.
	return Vector4((road.x+road.y)*.5,(road.y-road.x)*.5,
		(water.x+water.y)*.5 if water.x<water.y else 9000.,maxf(0.,(water.y-water.x)*.5))

# A single bright five-metre sample at the playable limit must not
# paint a straight strip hundreds of metres into the background. Keep
# the contact row exact, then widen the support with distance. Paint
# only, so the seeded trees, waterline and walking surface never move.
static func clearing_ink(weights:PackedFloat32Array,i:int,d:float)->float:
	if d<=0. or d>=160.:return weights[i]
	var width=minf(12.,1.+d*.31)
	var r=floori(width)
	var sum=0.
	for k in range(-r,r+1):
		sum+=weights[clampi(i+k,0,weights.size()-1)]*(width-absi(k))
	var avg=sum/(width*(1.+2.*r)-r*(r+1.))
	return lerpf(weights[i],avg,smoothstep(0.,17.,d))

func build(world):
	add_child(border)
	var shader=ground_material
	shader.shader=preload("foothills.gdshader")
	var compact:bool=world.compact_world
	var profiles=PackedVector4Array()
	var codes=Vector4.ZERO
	if compact:
		var flags="#define CP14_EDGE\n"
		var tiles=world.mat.get_shader_parameter("soil_tiles")
		var shared_soil=tiles and tiles.get_layers()>12
		if shared_soil:flags+="#define CP14_SOIL\n"
		var variant=Shader.new()
		variant.code=flags+shader.shader.code
		shader.shader=variant
		if shared_soil:
			shader.set_shader_parameter("soil_tiles",tiles)
			shader.set_shader_parameter("soil_scale",world.mat.get_shader_parameter("soil_scale"))
			shader.set_shader_parameter("soil_alt",world.mat.get_shader_parameter("soil_alt"))
	shader.set_shader_parameter("ink",world.mat.get_shader_parameter("fleck"))
	shader.set_shader_parameter("haze_field",world.flora.canopy_mat.get_shader_parameter("fleck"))
	var firs=ShaderMaterial.new()
	firs.shader=preload("skyline.gdshader")
	firs.set_shader_parameter("scenery",true)
	firs.set_shader_parameter("printed",true)
	firs.set_shader_parameter("fleck",world.flora.canopy_mat.get_shader_parameter("fleck"))
	var args=OS.get_cmdline_user_args()
	var paved=world.mat.shader.code.contains("#define HOMESTEAD") and "paper_ground" not in args
	shader.set_shader_parameter("paved",paved)
	if paved:
		shader.set_shader_parameter("printed","fold_checker" not in args)
		if "freeze_river" in args:shader.set_shader_parameter("water_clock",4.17)
		for key in ["plate_scale","relief","wash_plate","lawn","shade","seed_head","loam","bedrock","ink_strength"]:
			shader.set_shader_parameter(key,world.mat.get_shader_parameter(key))
	var level_water=paved and "fold_checker" not in args and "sloped_banks" not in args
	if level_water and OS.has_feature("editor") and "dry_fringe" not in args and "bare" not in args and "cp12-cover" not in args:
		grasses=preload("outer_grass.gd").new()
		grasses.density=.58 if "light_fringe" in args else 1.68 if "lush_fringe" in args else 1.
		add_child(grasses)
	if level_water and "coarse_shelf" not in args and not world.old_rims:
		lip=preload("lip.gd").new()
		lip.open(shader)
		if "long_shelf" in args:lip.length=4.
	var sparse="empty_folds" in args
	var span_3d=0. if "paper_edge" in args else 81. if "deep_edge" in args else 36. if "thin_edge" in args else 49.
	var card=QuadMesh.new()
	var lo=Vector2(world.offset)
	var hi=lo+Vector2(world.span)
	if compact and grasses:grasses.bounds=Vector4(lo.x,lo.y,hi.x,hi.y)
	for side in 4:
		var vertical=side<2
		var along=Vector2.DOWN if vertical else Vector2.RIGHT
		var away=[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][side]
		var a=lo if side==0 or side==2 else Vector2(hi.x,lo.y) if side==1 else Vector2(lo.x,hi.y)
		var span=(hi-lo).dot(along)
		var road=[24.,24.,-46.,37.][side]
		var stream=[-258.5,9000.,9000.,828.][side]
		var margin=6.5 if vertical else 6.
		var pool=-1.55 if vertical else -4.05
		var bend_scale=1.
		var fan_span=span*.15
		var turn_limit=143.
		if compact:
			var profile=edge_profile(world,a,along,int(span))
			profiles.append(profile)
			road=profile.x
			stream=profile.z
			margin=profile.w
			if margin>0.:
				var mouth=a+along*(stream-a.dot(along))
				var id=world.index(mouth.x,mouth.y)
				pool=world.water_height[id]
				codes[side]=world.land[3*id+1]&63
				var flow=Vector2.from_angle((codes[side]-1.)*TAU/62.-PI)
				# brook_turn'(0) = -.897. Match the incoming tangent even
				# where the southern channel runs near the corner fan.
				bend_scale=clampf(flow.dot(along)/flow.dot(away)/-.897,-.5,.5)
				var to_corner=minf(stream-a.dot(along),hi.dot(along)-stream)
				fan_span=minf(fan_span,to_corner-margin-8.)
				turn_limit=minf(turn_limit,to_corner)
		var points=PackedVector3Array()
		var paint=PackedVector2Array()
		var surface=PackedVector2Array()
		var rng=RandomNumberGenerator.new()
		rng.seed=1471+side
		if grasses and stream<9000. and "plain_banks" not in args:
			outflow(world.flora,a+along*(stream-a.dot(along)),along,away,vertical,args,pool,margin,bend_scale)
		var count=int(span/5.)+1
		var stride=400 if "wide_folds" in args else 80 if "short_folds" in args else int(span/10.)
		var openings=PackedFloat32Array()
		for i in count:
			var line=a+along*5.*i
			openings.append(0. if world.kind(line.x,line.y) in [1,15] else 1.)
		var near_roots={}
		var rows=[]
		for start in range(0,count-1,stride):rows.append(PackedFloat32Array())
		for band in BANDS.size():
			var d=BANDS[band]
			for i in count:
				var t=5.*i
				# Fan the ends, keeping the alignments near each
				# county road unchanged. Diagonal corners share positions.
				var delta=smoothstep(.7,1.,absf(2.*t/span-1.))*d*signf(t-span*.5)
				if compact:
					delta=(1.-smoothstep(0.,fan_span,minf(t,span-t)))*d*signf(t-span*.5)
				var line=a+along*t
				var bank=line.dot(along)-stream
				# Continue the angle of the stream on the survey. Bend the
				# bank as well as the water and leave the two roads straight.
				var bend=brook_turn(d)*bend_scale
				var turn=1.-smoothstep(14.,turn_limit,absf(bank))
				var p=line+away*d+along*(delta+turn*bend)
				var before=line-along
				var edge=.5*(world.ground(line.x,line.y)+world.ground(before.x,before.y))
				if i==count-1:edge=world.ground(line.x,line.y)
				var across=p.dot(along)
				var lane=absf(across-road)
				var brook=absf(bank)
				var spread=1.-smoothstep(21.,133.,d)
				if brook<41.:spread*=1.-.47*smoothstep(3.,73.,d)
				if spread>0.:spread*=1.-.27*smoothstep(0.,54.,d)*sin(.172*p.x+.087*p.y)
				var clearing=openings[i]*spread
				var ground_ink=clearing_ink(openings,i,d)*spread if spread>0. and brook>18. and lane>10. else clearing
				var water=pool if compact else -1.55 if side==0 else -4.05
				if world.kind(line.x,line.y)==4:edge=maxf(edge,water)
				var ridge=sin(.014*p.x+.024*p.y)+.69*cos(.022*p.x-.012*p.y)+.45*sin(.041*p.y+.039*p.x)
				var crest=sin(p.x*.007-p.y*.013)
				var rise=14.+18.*crest+ridge*7.+d*.033
				var channel=smoothstep(5.,152.,minf(lane,brook))
				var lift=smoothstep(0.,223.,d)
				var height=lerpf(edge,rise,lift*channel)
				height+=smoothstep(0.,75.,d)*(1.-lift)*ridge*2.5*channel
				if level_water and (d>0. or compact) and brook<=margin:height=water
				var j=points.size()
				points.append(Vector3(p.x,height,p.y))
				paint.append(Vector2(d,side))
				surface.append(Vector2(bank,ground_ink))
				if i>0 and band>0:
					if d<168. and not sparse:
						for sample in ceili((d-BANDS[band-1])*.102):
							var u=rng.randf()
							var v=rng.randf()
							var anchor=points[j-count-1]*(1.-maxf(u,v))+points[j]*minf(u,v)
							anchor+=points[j-count]*maxf(u-v,0.)+points[j-1]*maxf(v-u,0.)
							var coord=anchor.z if vertical else anchor.x
							var gap=minf(absf(coord-road),absf(bank-5.+u*5.))
							if compact and absf(bank-5.+u*5.)<margin+1.5:continue
							if gap<8. or rng.randf()<.21+.71*clearing+.155*sin(.072*anchor.x+.061*anchor.z):continue
							var s=rng.randf_range(.59,1.24)
							var xz=rng.randf_range(.77,1.18)
							var fir=anchor.y>16. or rng.randf()<.37
							var bits=absi(hash(Vector2i(floori(anchor.x),floori(anchor.z))))
							var variety=(bits%100)
							var clearing_age=.5+.5*cos(.082*anchor.x+.061*anchor.z+sin(anchor.x*.04))
							if variety<int(4.+clearing_age*10.):fir=false
							var red=not fir and variety<3
							var fade=clampf(d/172.,.0,1.)
							var shade=lerpf(.68,1.01,fade)*(.74+.6*(bits%51)/50.)
							var tone=Vector3(.32,.109,.017) if red else Vector3(.02,.071,.026) if fir else Vector3(.133,.186,.034)
							tone*=shade
							s*=.74+.38*clearing_age
							var marker=.1 if fir else .3
							var depth=(anchor.x-a.x)*away.x+(anchor.z-a.y)*away.y
							if depth<span_3d:
								var tile=Vector2i(floori(anchor.x/50.),floori(anchor.z/50.))*50
								if not fringe.has(tile):fringe[tile]={}
								var kind=0 if fir else 5 if red else 2
								marker=0. if fir else .2
								if not fringe[tile].has(kind):fringe[tile][kind]=[]
								var basis=Basis(Vector3.UP,(bits%4)*PI*.5).scaled(Vector3(xz,s,xz))
								if lip and band==1:
									if not near_roots.has(i-1):near_roots[i-1]=[]
									near_roots[i-1].append([fringe[tile][kind],fringe[tile][kind].size()])
								fringe[tile][kind].append(Transform3D(basis,anchor-Vector3.UP*.12))
							rows[(i-1)/stride].append_array(PackedFloat32Array([xz,0,0,anchor.x,0,s,0,anchor.y-.29,0,0,xz,anchor.z,
								tone.x,tone.y,tone.z,marker]))
		# The fan at each end has very different bounds. Split along
		# the edge for frustum culling without reseeding trees or splitting UVs.
		for start in range(0,count-1,stride):
			var cells=mini(stride,count-1-start)
			var vertices=PackedVector3Array()
			var primary=PackedVector2Array()
			var secondary=PackedVector2Array()
			var indices=PackedInt32Array()
			var heights=PackedFloat32Array()
			for b in BANDS.size():
				var first=b*count+start
				var last=first+cells+1
				vertices.append_array(points.slice(first,last))
				primary.append_array(paint.slice(first,last))
				secondary.append_array(surface.slice(first,last))
			# Insert the waterline only where the creek cuts one coarse quad.
			# Keep both the far mesh and the tree seeding lattice unchanged.
			for b in range(1,BANDS.size()):
				for i in cells:
					var k=(b-1)*(cells+1)+i
					var begin=indices.size()
					var l=k+cells+1
					var left=absf(secondary[k].x)
					var right=absf(secondary[k+1].x)
					if level_water and minf(left,right)<margin and maxf(left,right)>margin:
						var cut=inverse_lerp(left,right,margin)
						var q=vertices.size()
						for index in [k,l]:
							var waterline=vertices[index].lerp(vertices[index+1],cut)
							waterline.y=pool
							vertices.append(waterline)
							primary.append(primary[index])
							secondary.append(secondary[index].lerp(secondary[index+1],cut))
						indices.append_array(PackedInt32Array([k,q,q+1,k,q+1,l,q,k+1,l+1,q,l+1,q+1]))
						if b==1:
							# The streamed skirt is sampled at metre intervals.
							# Store only the three short runs changed by the cuts.
							for step in 5:
								var ends=Vector2.ZERO
								for end in 2:
									var r=(step+end)*.2
									ends[end]=lerpf(vertices[k].y,pool,r/cut) if r<cut else lerpf(pool,vertices[k+1].y,(r-cut)/(1.-cut))
								var base=vertices[k]
								shore[Vector2i(Vector2(base.x,base.z)+along*step)]=ends
					else:
						indices.append_array(PackedInt32Array([k,k+1,l+1,k,l+1,l]))
					if (grasses and b<=2) or (lip and b==1):
						var page=a+along*(5.*(start+i))-away*.5
						page=Vector2i((Vector2(page)/50.).floor())*50
						if lip and b==1:
							lip.fill(world,page,side,vertices,primary,secondary,indices,heights,begin)
							if near_roots.has(start+i):lip.seat(near_roots[start+i],vertices,indices,heights,begin)
						if grasses:
							if compact:grasses.record(page,side,vertices,secondary,indices,begin,profiles[side])
							else:grasses.record(page,side,vertices,secondary,indices,begin)
			var base=ArrayMesh.new()
			var trees=rows[start/stride]
			var arrays=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=vertices
			arrays[Mesh.ARRAY_TEX_UV]=primary
			arrays[Mesh.ARRAY_TEX_UV2]=secondary
			arrays[Mesh.ARRAY_INDEX]=indices
			if lip:
				heights.resize(vertices.size())
				arrays[Mesh.ARRAY_CUSTOM0]=heights
				base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_R_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			else:base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var panel=MeshInstance3D.new()
			panel.mesh=base
			panel.material_override=shader
			panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(panel)
			if not trees.is_empty():
				var mm=MultiMesh.new()
				mm.transform_format=MultiMesh.TRANSFORM_3D
				mm.use_colors=true
				mm.mesh=card
				mm.instance_count=trees.size()/16
				mm.buffer=trees
				var row=MultiMeshInstance3D.new()
				row.multimesh=mm
				row.material_override=firs
				row.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				row.extra_cull_margin=19.
				add_child(row)
	if compact:
		shader.set_shader_parameter("edge_profiles",profiles)
		shader.set_shader_parameter("flow_codes",codes)

func brook_turn(d):
	return -43.*sin(.015*d)-36.*sin(.007*d)

# The two openings of the channel use the exact piecewise-linear
# water edge of the mesh. No lookups past the end of the heightfield.
func outflow(flora,origin,along,away,west,args,pool,half,bend_scale):
	var groups={17:[],18:[]}
	var rng=RandomNumberGenerator.new()
	rng.seed=945 if west else 573
	for bank in [-1,1]:
		var shift=1.3 if west else 3.8
		for i in 33:
			var d=.55+.69*i+rng.randf_range(-.17,.17)
			var shelter=sin(.64*d+shift*bank)+.66*cos(.95*d+bank)
			if shelter<-.55:continue
			var reeds=shelter>.44
			var b=0 if d<6. else 1 if d<18. else 2
			var u=inverse_lerp(BANDS[b],BANDS[b+1],d)
			var bend=lerpf(brook_turn(BANDS[b]),brook_turn(BANDS[b+1]),u)*bend_scale
			var reach=rng.randf_range(.13,.71 if reeds else 1.34)
			var p=origin+away*d+along*(bend+bank*(half-reach))
			var s=rng.randf_range(.66,1.15)
			var scale=Vector3(s,s+.27,s) if reeds else Vector3(s*1.23,1.12,s*.89)
			var y=pool-(.44 if reeds else .285)
			if "thick_banks" in args:scale*=1.26
			var basis=Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(scale)
			groups[17 if reeds else 18].append(Transform3D(basis,Vector3(p.x,y,p.y)))
	flora.plant(grasses,groups,pool)

# tiles.py spans each detailed column up to the old five metre chord.
# Lower the top AND base of that vertical join to follow the new banks.
func fit_shore(world,strip:PackedVector3Array):
	if not lip and shore.is_empty():return
	for i in range(0,strip.size(),4):
		var key=Vector2i(roundi(strip[i].x),roundi(strip[i].z))
		var y=world.ground(key.x,key.y)
		if lip and world.kind(key.x,key.y)!=4:
			for j in 2:
				var p=strip[i+j]
				if (roundi(p.z) if strip[i].x==strip[i+1].x else roundi(p.x))%50:
					strip[i+j].y=y
					strip[i+3-j].y=y-.018
			continue
		if not shore.has(key):continue
		var levels=shore[key]
		for j in 2:
			strip[i+j].y=maxf(y,levels[j])
			strip[i+3-j].y=minf(y,levels[j])-.018

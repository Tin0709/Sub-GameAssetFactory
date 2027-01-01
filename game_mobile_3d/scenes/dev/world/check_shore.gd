extends SceneTree
## Verify loaded shore geometry against the same quantised bed used in tiles.py.
func _initialize():
	run.call_deferred()

# Read back the actual sheet for both ground passes. Reconstruct shared
# corner weights independently of the order used by the survey painter.
func check_rapids(v)->int:
	var survey=v.mat.get_shader_parameter("survey")
	if survey!=v.park.get_shader_parameter("survey"):return 1
	if not v.mat.shader.code.contains("#define HOMESTEAD"):return 0
	if survey!=v.mat.get_shader_parameter("depth_wash"):return 1
	var rgb:Image=survey.get_image()
	var baked=v.mat.shader.code.contains("#define FOAM_MAP")
	var rgba=rgb.get_data() if baked else PackedByteArray()
	if baked and rgb.get_format()!=Image.FORMAT_RGBA8:return 1
	var verified=0
	var false_edges=0
	var upper_edges=0
	var lower_edges=0
	# Tree offsets on land and plunge masks in rapids share alpha.
	if rgb.get_format()==Image.FORMAT_RGBA8:rgb.convert(Image.FORMAT_RGB8)
	var sheet:PackedByteArray=rgb.get_data()
	var errors=0
	var count=0
	var still=0
	var flowing=0
	var corners={}
	var falls=0
	var i=v.land.find(4)
	while i>=0:
		if i%3==0:
			var quiet=v.land[i+1]==0
			if quiet:still+=1
			else:flowing+=1
			if sheet[i+1]!=v.land[i+1] or sheet[i+2]!=v.land[i+2]:errors+=1
			var code=int(sheet[i])
			if code!=4:
				count+=1
				if quiet or code<30 or code>109:errors+=1
			var value=0 if code==4 else code-29
			var j=i/3
			var reach=sheet[i+1]>>6
			if baked and (reach!=0 or code!=4):
				var mask=rgba[4*j+3]
				var expected=0
				var side=[]
				for step in [-1,1,-v.span.x,v.span.x]:
					var adj=j+step
					if adj<0 or adj>=v.top.size() or abs(adj%v.span.x-j%v.span.x)>1:return 1
					var band=(v.land[3*adj+1]>>6) if v.land[3*adj]==4 else 0
					if v.land[3*adj]==4:
						# Reconstruct each physical water surface independently of reach labels.
						var height=v.top[j]+.5*roundf((v.land[i+2]-128.)/34.)
						var other=v.top[adj]+.5*roundf((v.land[3*adj+2]-128.)/34.)
						if absf(other-height)>.1:
							expected|=1<<side.size()
							if height>other:upper_edges+=1
							else:lower_edges+=1
						elif mask&(1<<side.size()):false_edges+=1
					side.append(band)
				for dz in ([] if reach==1 else [-1,1]):
					for dx in [-1,1]:
						var adj=j+dx+dz*v.span.x
						if v.land[adj*3]!=4 or v.land[adj*3+1]>>6!=1:continue
						if side[0 if dx<0 else 1]==2 or side[2 if dz<0 else 3]==2:
							expected|=1<<(4+int(dx>0)+2*int(dz>0))
				if mask!=expected:errors+=1
				verified+=1
			if not quiet:
				var h=v.top[j]+.5*roundf((v.land[i+2]-128.)/34.)
				for step in [1,-1,v.span.x,-v.span.x]:
					var q=j+step
					if q<0 or q>=v.top.size() or (abs(step)==1 and j/v.span.x!=q/v.span.x):continue
					if v.land[3*q]!=4:continue
					var nh=v.top[q]+.5*roundf((v.land[3*q+2]-128.)/34.)
					var painted=(sheet[i+1]>>6)==2 and (sheet[3*q+1]>>6)==1
					if painted!=(nh>h+.1):errors+=1
					if painted:
						falls+=1
						if absf(nh-h-.5)>.001:errors+=1
			var corner=j+j/v.span.x
			for offset in [0,1,v.span.x+1,v.span.x+2]:
				var key=corner+offset
				if corners.has(key) and corners[key]!=value%3:errors+=1
				corners[key]=value%3
				value=value/3
		i=v.land.find(4,i+1)
	if baked and (false_edges or upper_edges!=falls or lower_edges!=falls):errors+=1
	print("EDGES false ",false_edges," upper ",upper_edges," lower ",lower_edges)
	print("FLOW ",flowing," still ",still," whitewater ",count," lips ",falls," verified masks ",verified," corners ",corners.size()," errors ",errors)
	if (count>0)!=(v.mat.get_shader_parameter("brook")>0.):errors+=1
	return errors

# Exercise the live slider path on both camera modes. Stronger fog is
# optional, so the pool response must not depend on its setting.
func check_pool_hours(w)->int:
	var args=OS.get_cmdline_user_args()
	var enabled=w.mode=="World" and w.street.creek_light and w.lighting.lit
	for switch in ["water=A","water=B","water=C","cobalt","--flat-water"]:
		if switch in args:enabled=false
	var errors=0
	var mats=[w.valley.mat,w.valley.park]
	if w.valley.backdrop:mats.append(w.valley.backdrop.ground_material)
	var plunge=w.mode=="World" and "water=A" not in args and "water=B" not in args and "water=C" not in args
	var travel=plunge and "loop_river" not in args
	var glaze=plunge and "dry_ford" not in args
	var filtered=plunge and "point_crest" not in args
	for camera in [2,0]:
		w.set_camera(camera)
		for minute in [0,303,356,410,720,1085,1135,1184,1260,1439]:
			w.set_hour(minute)
			for m in mats:
				if m==w.valley.mat or m==w.valley.park:
					if m.get_shader_parameter("filter_crest")!=filtered:errors+=1
					if m.shader.code.contains("#define HOMESTEAD"):
						var widths=m.get_shader_parameter("jetty_width")
						if widths!=null and widths.x>0.:
							if m.get_shader_parameter("mirror_dock")!=("flat_dock" not in args):errors+=1
							var rows=m.get_shader_parameter("jetty_rows")
							var piles=preload("pond_walk.gd").PILES
							for j in 4:
								if absf(rows[j]-piles[j][1])>.001 or absf(widths[j>>1]-piles[j][0])>.001:errors+=1
					if m.get_shader_parameter("ford_glaze")!=(1. if glaze else 0.):errors+=1
				if m.get_shader_parameter("travelling_ripples")!=travel:errors+=1
				var weight=m.get_shader_parameter("pool_night")
				var night=minute<=303 or minute>=1184
				if weight==null:errors+=1
				elif not enabled or (minute>=410 and minute<=1085):
					if weight!=0.:errors+=1
				elif night:
					if weight!=1.:errors+=1
				elif weight<=0. or weight>=1.:errors+=1
	print("POOL HOURS ",mats.size()," materials enabled ",enabled," errors ",errors)
	return errors

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var valley=current_scene.valley
	var rocks=0
	var intrusions=0
	var contacts=0
	var stones=valley.flora.herbs[18].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var pools=0
	var reeds=0
	var clusters=0
	var errors=check_rapids(valley)+check_pool_hours(current_scene)
	var saplings=0
	var receiver=valley.flora.viewer
	var sample_pages=0
	var sample_roots=0
	var bank_roots=0
	# Wind weights must start at zero for all the roots. Bound the
	# number of triangles per clump independent of the density option.
	if valley.flora.sedge>0:
		for species in [3,17]:
			var data=valley.flora.herbs[species].surface_get_arrays(0)
			if data[Mesh.ARRAY_INDEX].size()>3*(24 if species==3 else 56):errors+=1
			# UV.x identifies the whole reed for the shoreline shader. Only the
			# paired leaf strips tilt. The crossed stalks and heads stay upright.
			var leaf_indices=12*(6 if species==3 else 8)
			var indices=data[Mesh.ARRAY_INDEX]
			if indices.size()!=leaf_indices+(72 if species==17 else 0):errors+=1
			for n in indices.size():
				var normal=data[Mesh.ARRAY_NORMAL][indices[n]]
				var tilt=current_scene.meadow_profile.rush_tilt if n<leaf_indices else 0.
				if normal.y<=0. or absf(Vector2(normal.x,normal.z).length()/normal.y-tilt)>.001:errors+=1
			for i in data[Mesh.ARRAY_VERTEX].size():
				var vertex=data[Mesh.ARRAY_VERTEX][i]
				var weight=data[Mesh.ARRAY_TEX_UV][i].y
				if absf(weight-maxf(vertex.y,0.)*.66)>.001:errors+=1
				if data[Mesh.ARRAY_TEX_UV][i].x!=1.3125:errors+=1
				if vertex.y<=0. and Vector2(vertex.x,vertex.z).length()>.25:errors+=1
	for tile in valley.sizes:
		var wet=false
		for z in range(tile.y,tile.y+50):
			var start=valley.index(tile.x,z)*3
			for index in range(start,start+150,3):
				if valley.land[index]==4:
					wet=true
					break
			if wet:break
		if not wet:continue
		clusters+=1
		for tree in valley.flora.stands[tile]:
			var p=tree.origin
			if valley.kind(p.x,p.z) in [3,5] and p.x==floorf(p.x)+.5 and p.z==floorf(p.z)+.5:
				saplings+=1
				if absf(p.y-valley.ground(p.x,p.z)+.08)>.001:errors+=1
				for axis in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
					for j in 4:
						var edge=p+axis*j
						if valley.kind(edge.x,edge.z) in [9,10,11,12,13,14]:
							print("VERGE ",p,edge)
							errors+=1
		var previous_errors=errors
		var state=[{},0,0]
		for step in 5:valley.flora.seed_strip(tile,state)
		# Exercise page replacement, including negative tile indices.
		if sample_pages<12 and receiver and receiver.tuft_map and state[0].has(17) and DisplayServer.get_name()!="headless":
			var plants=state[0][17]
			var slot=posmod(tile.x/50,7)+7*posmod(tile.y/50,7)
			var label=1+posmod(floori(tile.x/350.),7)+7*posmod(floori(tile.y/350.),7)
			var fans=state[0].get(3,[])
			receiver.imprint(tile,{},state[0],valley)
			var page=receiver.tuft_map.get_layer_data(slot)
			for plant in plants+fans:
				var point=Vector2(plant.origin.x,plant.origin.z)
				var mark=page.get_pixelv(Vector2i(point.floor())-tile)
				var soil=valley.kind(point.x,point.y)
				if soil not in [3,4,5]:
					if mark.g8!=0:errors+=1
					continue
				var base=(Vector2(mark.r8%16,mark.r8>>4)+Vector2(.5,.5))/16.
				if mark.g8!=(64+label if soil==4 else 192+label) or (point-point.floor()-base).length()>.045:errors+=1
				if soil==4:sample_roots+=1
				else:bank_roots+=1
			receiver.imprint(tile+Vector2i(350,0),{})
			if not receiver.tuft_map.get_layer_data(slot).get_data()==receiver.empty_bed.get_data():errors+=1
			sample_pages+=1
		if tile==Vector2i(-500,300) and valley.flora.sedge==3 and "bare_pond" not in OS.get_cmdline_user_args() and "old_shelf" not in OS.get_cmdline_user_args():
			var anchored=0
			for slot in preload("pond_meadow.gd").SHELF:
				var id=slot[0]
				for transform in state[0].get(id,[]):
					var p=transform.origin
					if absf(p.x-slot[1])>.001 or absf(p.z-slot[2])>.001:continue
					anchored+=1
					for point in valley.flora.herbs[id].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
						if point.y>0.:continue
						var foot=transform*point
						if absf(valley.ground(foot.x,foot.z)-p.y)>.001 or valley.kind(foot.x,foot.z)==4:
							print("BANK loose foot ",p," ",foot)
							errors+=1
			print("BANK supported shelf ",anchored)
			if anchored!=preload("pond_meadow.gd").SHELF.size():errors+=1
		var wet_marks=PackedByteArray()
		var owner=1+posmod(floori(tile.x/350.),7)+7*posmod(floori(tile.y/350.),7)
		if valley.flora.viewer and valley.flora.viewer.tuft_map:
			wet_marks.resize(5000)
			valley.flora.viewer.imprint_shore(wet_marks,2,tile,state[0],owner,valley)
		for id in [17,18]:
			for t in state[0].get(id,[]):
				var p=t.origin
				# Keep the casting line across the last dirt tread clear.
				if id==17 and p.x>=651. and p.x<656. and p.z>=49. and p.z<52. and "bare_landing" not in OS.get_cmdline_user_args():
					print("REED shoreline ",p)
					errors+=1
				var offset=2*(floori(p.x)-tile.x+50*(floori(p.z)-tile.y))
				if valley.kind(p.x,p.z)!=4:
					if not wet_marks.is_empty() and wet_marks[offset+1]!=0:errors+=1
					continue
				if not wet_marks.is_empty():
					var packed=wet_marks[offset]
					var center=Vector2((packed%16+.5)/16.,(floori(packed/16.)+.5)/16.)
					var delta=(Vector2(p.x,p.z).posmod(1.)-center).abs()
					if wet_marks[offset+1]!=owner+64*(id-16) or maxf(delta.x,delta.y)>.03126:errors+=1
					contacts+=1
				var index=3*valley.index(p.x,p.z)
				var still=valley.land[index+1]==0
				var bed=valley.top[index/3]
				var depth=roundf((valley.land[index+2]-128.)/34.)*.5-(0. if still else .05)
				var face=bed+depth
				if abs(p.z-390.)<5. and abs(p.x-682.)<20.:errors+=1
				if absf(p.x+474)<1.5 and p.z>=314 and p.z<321:
					print("DECK ",p)
					errors+=1
				if id==18:
					var size=t.basis.get_scale()
					if valley.flora.wet_stones:
						var mark=valley.flora.stone_contact(p)
						if absf(p.y+mark.r-face)>.0001 or (mark.g>.5)!=(valley.land[index+1]>=64):errors+=1
					if p.y-.84*size.y>bed or p.y+.403*size.y<face or still:errors+=1
					for vertex in stones:
						var point=t*vertex
						var adj=valley.index(point.x,point.z)
						if adj==index/3:continue
						var is_water=valley.land[adj*3]==4
						var neighbor=valley.top[adj]+(roundf((valley.land[adj*3+2]-128.)/34.)*.5-.05 if is_water else 0.)
						if (not is_water and point.y>=face-.041) or (is_water and absf(face-neighbor)>.1 and point.y>=minf(face,neighbor)-.041):
							if intrusions<3:print("LIP ",p," ",face," ",neighbor)
							intrusions+=1
							break
					rocks+=1
				else:
					if absf(bed-p.y)>.001 or depth>.51:errors+=1
					if current_scene.meadow_profile.block_planting and valley.flora.sedge>0:
						var size=t.basis.get_scale()
						var exposed=valley.flora.herbs[17].get_aabb().end.y*size.y-depth
						if absf(exposed-current_scene.meadow_profile.cattail_height)>.071 or absf(size.x-1.)>.041:errors+=1
					if still:pools+=1
					else:reeds+=1
		if errors>previous_errors:print("BANK FAULT ",tile)
	if valley.flora.wet_stones:errors+=intrusions
	print("REED ATLAS ",sample_pages," pages ",sample_roots," wet roots ",bank_roots," bank roots")
	if receiver and receiver.tuft_map and DisplayServer.get_name()!="headless" and (sample_roots==0 or bank_roots==0):errors+=1
	if "study" in OS.get_cmdline_user_args() and contacts!=rocks+pools+reeds:errors+=1
	print("BANKS ",clusters," contacts ",contacts," overlaps ",intrusions," stone ",rocks," pool ",pools," moving ",reeds," saplings ",saplings," errors ",errors)
	quit(int(errors>0 or rocks<10 or pools<10 or saplings<20 or reeds<10))

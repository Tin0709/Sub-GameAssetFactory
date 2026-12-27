extends RefCounted
## Inspection only. Compare visible blade bases to the actual ground under
## the same pixels, without canopy exposure, the clock or actor interaction.
const FRAMES={
	"shade":[331.,-69.],"pine":[-426.,-514.],"edge":[-210.,-420.],
	"meadow":[617.,422.],"straw":[643.,448.],"bank":[257.,-132.],
	"rill":[604.,392.],"hill":[326.,-71.]}

func run(review,w,path):
	var field=w.valley.flora.viewer
	assert(field and field.blades)
	review.still_grass(field,true)
	var mats=[]
	if "albedo" in w.args:
		# Mobile's unshaded viewport still includes material AO. Remove it
		# on both sides of the pair without disturbing baked print variation.
		for mat in [w.valley.mat,w.valley.park]:
			var flat=Shader.new()
			flat.code=mat.shader.code.replace("#ifdef TURF_PROOF","AO=1.; EMISSION=vec3(0.);\n#ifdef TURF_PROOF")
			field.use_variant(mat,flat)
	if "albedo" in w.args or "lit_pair" in w.args:
		var masks={}
		for mat in field._plants:
			if mat.get_shader_parameter("tinted_grass")!=true:continue
			var base=mat.shader
			if not masks.has(base):
				var mask=Shader.new()
				var src=base.code.replace("void fragment(){","uniform bool foot_mask=false; uniform bool hide_fans=false; uniform bool only_paint=false;\nvoid fragment(){")
				var last=src.find("\n#ifdef GAF_LAB_GRASS_STENCIL",src.find("void fragment(){"))
				assert(last>0)
				mask.code=src.insert(last,"""
	if(foot_mask || only_paint){EMISSION=vec3(0.);AO=1.;}
	if(hide_fans && !IN_SHADOW_PASS)discard;
	if(foot_mask)ALBEDO=height_fraction>.04 && height_fraction<.19?vec3(1.,0.,1.):vec3(0.);
""")
				masks[base]=mask
			field.use_variant(mat,masks[base])
			mat.set_shader_parameter("only_paint","albedo" in w.args)
			mats.append(mat)
	for tag in FRAMES:
		if "select" in w.args and tag not in w.args:continue
		var pair=FRAMES[tag]
		var h=w.valley.ground(pair[0],pair[1])+1.44
		review.pose(w,[pair[0],h,pair[1],pair[0]-.327,h-.78,pair[1]-1.])
		await review.wait_frames(24)
		for m in ([390,720,1050,1260] if "hours" in w.args else [720]):
			w.set_hour(m)
			if "albedo" in w.args:
				var env=w.camera.environment
				env.glow_enabled=false
				env.adjustment_enabled=false
				env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
				env.tonemap_exposure=1.
				env.fog_enabled=false
				w.get_viewport().debug_draw=Viewport.DEBUG_DRAW_UNSHADED
			await review.snap(w,path,tag+"-%04d"%m)
			if mats.is_empty():continue
			var blades=w.get_viewport().get_texture().get_image()
			for mat in mats:mat.set_shader_parameter("hide_fans",true)
			await review.wait_frames(5)
			var bare=w.get_viewport().get_texture().get_image()
			for mat in mats:
				mat.set_shader_parameter("hide_fans",false)
				mat.set_shader_parameter("foot_mask",true)
			var original=w.camera.environment
			var mode_before=w.get_viewport().debug_draw
			w.camera.environment=Environment.new()
			w.get_viewport().debug_draw=Viewport.DEBUG_DRAW_UNSHADED
			await review.wait_frames(3)
			var mask=w.get_viewport().get_texture().get_image()
			w.get_viewport().debug_draw=mode_before
			w.camera.environment=original
			for mat in mats:mat.set_shader_parameter("foot_mask",false)
			if "preview_mask" in w.args:mask.save_png(path+"/"+tag+"-mask.png")
			sample(tag,m,blades,mask,bare)

func sample(tag,m,blades,mask,bare):
	var channels=[[],[],[]]
	for y in range(100,mask.get_height()-12,3):
		for x in range(12,mask.get_width()-12,3):
			if not foot(mask,x,y) or not foot(mask,x+1,y) or not foot(mask,x-1,y) or not foot(mask,x,y-1) or not foot(mask,x,y+1):continue
			var grass=blades.get_pixel(x,y).srgb_to_linear()
			var soil=bare.get_pixel(x,y).srgb_to_linear()
			if minf(minf(soil.b,grass.b),minf(soil.g,grass.g))<.003 or minf(soil.r,grass.r)<.003:continue
			channels[0].append(log(grass.get_luminance()/soil.get_luminance())/log(2.))
			channels[1].append(log(grass.r*soil.g/(grass.g*soil.r))/log(2.))
			channels[2].append(log(grass.b*soil.g/(grass.g*soil.b))/log(2.))
	if channels[0].size()<30:push_error("Too few visible tuft roots in %s"%tag)
	var result=[]
	for group in channels:
		group.sort()
		result.append(snappedf(group[group.size()>>1],.001) if group.size()>10 else -99.)
	print("ROOT_EV ",tag," ",m," ",channels[0].size()," ",result)

func foot(mask:Image,x:int,y:int)->bool:
	var c:=mask.get_pixel(x,y)
	return c.r>.98 and c.b>.98 and c.g<.04

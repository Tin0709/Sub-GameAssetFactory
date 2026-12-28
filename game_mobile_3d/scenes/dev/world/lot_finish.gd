extends RefCounted
## The district creates its building kits before lighting starts. Index the
## finishes just once, including loft copies with independent light grids.
const Building=preload("res://scenes/dev/architecture/creek/kit.gd")
var surfaces:Array[ShaderMaterial]=[]
var strength:float=-1.

func collect(plan,ground,profile):
	surfaces.clear()
	strength=-1.
	var seen={}
	for site in plan.find_children("*","Node3D",true,false):
		if not site is Building:continue
		for key in ["mat","upper"]:
			if not key in site:continue
			var surface=site.get(key)
			# Homesteads derive an in-memory variant for porches and roof fill.
			if surface and surface.shader and not seen.has(surface):
				seen[surface]=true
				surfaces.append(surface)
	var motifs=ground.get_shader_parameter("ground_motifs")
	if not motifs:return
	for surface in surfaces:
		surface.set_shader_parameter("ground_motifs",motifs)
		surface.set_shader_parameter("paving_print",profile.paving_print)
	paint(ground.get_shader_parameter("painted_ground"))

func paint(value:float):
	if value==strength:return
	strength=value
	for surface in surfaces:surface.set_shader_parameter("painted_ground",value)

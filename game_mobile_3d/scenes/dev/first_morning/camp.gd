extends "res://scenes/dev/art_direction/blockwork.gd"
const Valley=preload("valley.gd")
var fire:=OmniLight3D.new()
var embers:Array[MeshInstance3D]=[]
var clock:=0.
var heat:=1.
var smoke_opacity:=.067
var beams:=Node3D.new()
var shafts:=ShaderMaterial.new()

func build(land:Valley)->Node3D:
	world=Node3D.new()
	world.name="Hearth"
	var solids:=StaticBody3D.new()
	solids.name="Solids"
	world.add_child(solids)
	var wood:=ShaderMaterial.new()
	wood.shader=preload("res://scenes/dev/wilderness/hearth.gdshader")
	mat=wood
	rng.seed=2558
	style=2
	batch("Bench")
	# Cut spruce, inset rings, bark strips and a shadow at the two supports.
	for i in [-1,1]:
		box(-3.35,0.,i*1.21,.44,.19,.37,"442a1f",.022)
		box(-3.35,.132,i*1.21,.46,.046,.4,"271910",.01)
	box(-3.35,.161,0.,.56,.54,3.6,"784324",.033)
	hit(-3.35,0.,0.,.56,.70,3.58)
	for i in [-1,1]:
		for j in 5:
			var w:=.46-.084*j
			box(-3.35,.43-w*.5,i*(1.802+.002*j),w,w,.008,["ce8d53","905d3b","e8ae72","c1824a","5c3622"][j])
		for k in 13:
			var length:=rng.randf_range(.18,.61)
			box(-3.35+i*.28,.235+rng.randi_range(0,5)*.068,rng.randf_range(-1.44,1.44),.009,.054,length,["9c5c35","512d20","60331f"][k%3])
		for k in 6:box(-3.35+i*.245,.695,k*.56-1.55,.04,.011,rng.randf_range(.08,.41),"bc7546")
	batch("Cinders")
	box(0.,.001,0.,1.17,.05,1.17,"302229",.01)
	for i in [-1,1]:
		box(.52*i,.018,0.,.225,.209,1.32,"593021",.024)
		box(0.,.091,i*.53,1.37,.213,.205,"744126",.028)
		box(0.,.235,i*.53,1.22,.044,.213,"3c201b")
		for j in [-1,1]:
			box(.685*i,.119,j*.53,.009,.135,.136,"ad6636")
			box(.688*i,.151,j*.53,.011,.073,.074,"5c311e")
		box(.165*i,.055,0.,.2,.13,.89,"38201d",.02)
	for i in 29:
		box(rng.randf_range(-.36,.36),.16,rng.randf_range(-.36,.36),.11,.061,.12,"ffbd44" if i%4==0 else "ae3d19",.012)
	hit(0.,0.,0.,1.16,.56,1.16)
	for j in 184:
		var a:=rng.randf()*TAU
		var r:=rng.randf_range(1.,5.36)
		var s:=rng.randf_range(.054,.26)
		box(cos(a)*r,-.01,sin(a)*r,s,.018+.13*s,s*.82,["967057","ae8961","c19565","806859"][j%4],.008)
	flush()
	for j in 125:
		var t:=rng.randf_range(14.,203.)
		var side:=1 if j%2 else -1
		var x:=land.trail(t)+side*(rng.randf_range(7.,30.) if j%3 else rng.randf_range(5.9,9.))
		if j>36:
			x=rng.randf_range(-238.,412.)
			t=rng.randf_range(-244.,443.)
		if Vector2(x,t).length()<11. or (t>0. and t<194. and absf(x-land.trail(t))<5.6):continue
		batch("Lichen")
		for i in rng.randi_range(4,9):
			var p:=land.point(floorf(x+rng.randfn(0,1.17))+.5,floorf(-t+rng.randfn(0,1.13))+.5)
			var w:=rng.randf_range(.5,1.31)
			var h:=w*rng.randf_range(.56,1.38)
			box(p.x,p.y-.35,p.z,w,h+.35,w,["8b8d91","7a7a75","979b91","7e828a"][i%4],.047)
			if i%3==1:box(p.x,p.y+h-.061,p.z,w-.016,.095,w-.025,"819038",.023)
			hit(p.x,p.y-.34,p.z,w,h+.34,w)
	flush()
	# Keep the first marker out of the walking line, on the right bank.
	batch("TrailMarker")
	for tile in [[13.,-4.,1.27,1.1],[14.,-4.,1.15,.74],[13.,-5.,.86,.52],
			[12.,-4.,.88,.61],[12.,-3.,.59,.33],[14.,-3.,.74,.43],[13.,-3.,.53,.27]]:
		var pos:=land.point(tile[0]+.5,tile[1]+.5)
		var w:float=tile[2]
		var h:float=tile[3]
		box(pos.x,pos.y-.21,pos.z,w,h+.21,w,"7e858e" if w>1. else "949494",.04)
		if w>.77:
			box(pos.x,pos.y+h-.032,pos.z,w*.91,.067,w*.94,"879743",.021)
		hit(pos.x,pos.y-.21,pos.z,w,h+.21,w)
	flush()
	fire.position=Vector3(0.,1.04,0.)
	fire.light_color=Color("ff9a37")
	fire.omni_range=7.2
	fire.omni_attenuation=1.32
	world.add_child(fire)
	for i in 40:
		var voxel:=MeshInstance3D.new()
		voxel.mesh=BoxMesh.new()
		var m:=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if i<32:
			m.albedo_color=Color(4.1,.41,.042) if i%3 else Color(5.,2.32,.61)
		else:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color=Color(.56,.59,.65,.14)
		voxel.material_override=m
		voxel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(voxel)
		embers.append(voxel)
	tick(0.)
	return world

func tick(dt:float)->void:
	clock+=dt
	fire.light_energy=heat*(6.7+.54*sin(clock*9.)+.32*cos(clock*17.))
	for i in embers.size():
		var phase:=i*2.4
		var f:=fposmod(clock*((1.04+.21*sin(i*1.9)) if i<20 else (.56 if i<32 else .29))+i*.4389,1.)
		var v:=embers[i]
		if i<20:
			var r:=(1.-f)*.284
			v.position=Vector3(cos(phase)*r+.081*sin(clock*5.+f*4.),.34+f*(.89+.32*sin(phase)),sin(phase)*r)
			v.scale=Vector3(.148,.278,.148)*(1.48-f)
		else:
			v.position=Vector3(.35*cos(phase+f*4.)-.53*f*f,.69+f*2.62,sin(phase+f*3.)*.28)
			v.scale=Vector3.ONE*(.045*(1.-.86*f) if i<32 else .21+.42*f)
			if i>=32:v.material_override.albedo_color.a=smoke_opacity*sin(f*PI)

func sunbreaks(land:Valley)->void:
	beams.name="SunlitMist"
	world.add_child(beams)
	shafts.shader=preload("sunbreak.gdshader")
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(4.,1.)
	var sites:=[Vector2(-6.,-5.),Vector2(4.,-6.),Vector2(1.,-16.),Vector2(-14.,3.)]
	for t in range(20,154,13):
		sites.append(Vector2(land.trail(t)+rng.randf_range(-6.,4.),-t))
	for site:Vector2 in sites:
		var beam:=MeshInstance3D.new()
		beam.mesh=sheet
		beam.material_override=shafts
		beam.position=land.point(site.x,site.y)
		beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.extra_cull_margin=25.
		beam.visibility_range_end=68.
		beams.add_child(beam)

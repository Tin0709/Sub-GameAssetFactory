extends "res://scenes/dev/wilderness/cottage.gd"
## A walkable shell in metres. Front faces +Z. Each facade is built in its own local frame.
const DECK:=.30
const BEAM:="67432e"
const IVORY:="edd4a3"
const SAGE:="527565"
const PAINT:=["edd7b0","ebd4ac","e6cda5"]
const TILE:=["454953","50515a","4b4950","434650","56545a"]
const OIL:=["b0794c","b97f4e","ae7547","b47b50","aa7248"]
var roof:Node3D
var glass:=StandardMaterial3D.new()
var lights:Array[OmniLight3D]=[]
var profile:=0

func dim(original:float,chunky:float,plus:float)->float:
	return original if profile==0 else chunky if profile==1 else plus

# One transient 16-cells/metre occupancy field for the static joinery.
# Z slices hold XY rectangles. Only straight boards occlude, so diagonal
# braces never cast box-shaped shadows into empty space.
const GRID:=Vector3i(256,144,256)
const LOW:=Vector3(-8.,-.5,-6.75)
const RATE:=16.
var slices:Array[Image]=[]

func block(p:Vector3,s:Vector3,col:Color,rot:=Basis.IDENTITY,edge:=0.)->void:
	var axes:=frame.basis*rot
	if aligned(axes.x) and aligned(axes.y) and aligned(axes.z):
		var center:=frame*p-LOW
		var half:=(axes*s).abs()*.5
		var lo:=Vector3i(((center-half)*RATE).round()).clamp(Vector3i.ZERO,GRID)
		var hi:=Vector3i(((center+half)*RATE).round()).clamp(Vector3i.ZERO,GRID)
		if hi.x>lo.x and hi.y>lo.y:
			var rect:=Rect2i(lo.x,lo.y,hi.x-lo.x,hi.y-lo.y)
			for z in range(lo.z,hi.z):slices[z].fill_rect(rect,Color.WHITE)
	# The exposed lip on lintels and ceiling beams faces down.
	if edge>0. and p.y>1.8 and p.y<3.5 and s.y<dim(.25,.34,.38) and maxf(s.x,s.z)>.7:
		rot=rot*Basis(Vector3.RIGHT,PI)
	super.block(p,s,col,rot,edge)

func aligned(axis:Vector3)->bool:
	return absf(axis[axis.abs().max_axis_index()])>.999

# Spare vertex channel identifies bevels in the board's own frame, even
# on turned posts. Broad flat faces retain the existing grain projection.
func pt(p:Vector3,n:Vector3,c:Color)->void:
	var bevel:=not aligned(_axes.transposed()*n)
	c.a=clampf(_size[_size.min_axis_index()]*6.,.14,1.) if bevel else 0.
	super.pt(p,n,c)

func construct(atlas:Texture2D,version:=0)->Node3D:
	profile=version
	assign_tiles()
	for hue in OIL+[SAGE,BEAM,"d8ae75","95653e","3b5848"]:tile_map[hue]=TIMBER
	for hue in PAINT+[IVORY]:tile_map[hue]=PLASTER
	for hue in TILE:tile_map[hue]=STONE_TILE
	rng.seed=76941
	world=Node3D.new()
	world.name="OrchardCottage"
	var solid:=StaticBody3D.new()
	solid.name="Solids"
	world.add_child(solid)
	var finish_mat:=ShaderMaterial.new()
	finish_mat.shader=preload("res://scenes/dev/architecture/orchard.gdshader")
	finish_mat.set_shader_parameter("atlas",atlas)
	finish_mat.set_shader_parameter("grain_size",dim(1.,1.,1.22))
	for z in GRID.z:slices.append(Image.create_empty(GRID.x,GRID.y,false,Image.FORMAT_R8))
	mat=finish_mat
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color("95d0dc31")
	glass.roughness=.31
	batch("OakFloor")
	hit(0,-.34,0,160.,.34,160.)
	box(0,-.04,0,14.29,.28,11.49,"908577")
	hit(0,0,0,14.29,DECK,11.49)
	hit(0,3.48,0,14.25,.16,11.46)
	for row in 40:
		var start:=-7.04
		while start<7.035:
			var length:=minf(7.04-start,rng.randf_range(2.2,4.6))
			box(start+length*.5,.227,-5.46+row*.28,length-.003,.073,.279,pick(OIL),.007)
			start+=length
	for side in 4:
		var rot:=Basis(UP,side*PI/2.)
		frame=Transform3D(rot,rot.z*(5.6 if side%2==0 else 7.))
		batch("Facade"+str(side))
		match side:
			0:wall_run(7.,[[-4.55,2.12], [0.,1.65,true], [4.4,2.12]])
			1:wall_run(5.6,[[-3.35,1.8],[3.03,1.75]])
			2:wall_run(7.,[[-4.48,1.75],[0.,1.93],[2.98,1.24]])
			3:wall_run(5.6,[[-3.42,1.72],[4.02,1.64]])
	frame=Transform3D.IDENTITY
	batch("Rooms")
	frame.origin.z=-.6
	wall_run(7.,[[-2.98,1.36,true],[0.,1.52,true],[4.48,1.4,true]],true)
	for x in [-1.88,1.88]:
		frame=Transform3D(Basis(UP,PI*.5),Vector3(x,0,-3.1))
		siding(-2.5,2.5,.3,3.48,true)
	frame=Transform3D.IDENTITY
	batch("Veranda")
	veranda()
	batch("Interiors")
	decorate()
	roof=batch("SlateAndTrusses")
	cover()
	flush()
	var occupancy:=ImageTexture3D.new()
	if occupancy.create(Image.FORMAT_R8,GRID.x,GRID.y,GRID.z,false,slices)==OK:
		finish_mat.set_shader_parameter("field",occupancy)
		finish_mat.set_shader_parameter("low",LOW)
		finish_mat.set_shader_parameter("inv_span",Vector3.ONE*RATE/Vector3(GRID))
		finish_mat.set_shader_parameter("occlude",true)
	slices.clear()
	return world

func siding(a:float,b:float,lo:float,hi:float,inside:bool)->void:
	var x:=(a+b)*.5
	var w:=b-a
	hit(x,lo,0,w,hi-lo,.20)
	box(x,lo,0,w,hi-lo,.18,BEAM)
	var n:=maxi(1,roundi((hi-lo)/.235))
	var rise:=(hi-lo)/n
	for j in n:
		var y:=lo+j*rise
		if not inside:box(x,y,.096,w,rise-.002,.085,pick(WOOD),.015)
		if y<1.02:
			for s in ([-1.,1.] if inside else [-1.]):
				box(x,y,s*.105,w,minf(rise,1.035-y),.052,pick(OIL),.006)
	# Limewash above the chair rail is continuous across each wall bay.
	var split:=maxf(lo,1.025)
	if hi>split:
		for s in ([-1.,1.] if inside else [-1.]):
			box(x,split,s*.105,w,hi-split,.052,pick(PAINT))
	for y in [.31,1.008,3.19]:
		if y<lo or y+.08>hi:continue
		for s in [-1.,1.]:
			box(x,y,.143*s,w,dim(.085,.135,.16),dim(.058,.084,.1),BEAM,dim(.011,.015,.018))

func wall_run(half:float,spans:Array,inside:=false)->void:
	var start:=-half
	for gap in spans:
		var x:float=gap[0]
		var w:float=gap[1]
		var door:bool=gap.size()==3
		var bottom:=.3 if door else 1.31
		var top:=2.68 if door else 2.84
		siding(start,x-w/2.,DECK,3.48,inside)
		if not door:siding(x-w/2.,x+w/2.,DECK,bottom,inside)
		siding(x-w/2.,x+w/2.,top,3.48,inside)
		start=x+w/2.
		# Fixed inner reveal and underside of lintel across all three studies.
		var jamb:=dim(.115,.21,.265) if door else dim(.115,.162,.195)
		var depth:=dim(.355,.415,.457)
		var lintel:=dim(.16,.255,.305) if door else dim(.16,.205,.24)
		for s in [-1.,1.]:
			box(x+s*(w+jamb-.115)*.5,bottom,0,jamb,top-bottom,depth,BEAM,dim(.018,.024,.029))
		box(x,top-.034,0,w+.33+2.*(jamb-.115),lintel,depth+.025,POST,dim(.022,.028,.034))
		if not door:casement(x,w,bottom,top)
	if start<half:siding(start,half,DECK,3.48,inside)
	if inside:return
	box(0,3.16,.15,2.*half,.29,.22,POST,.025)
	for s in [-1.,1.]:
		if absf(frame.origin.z)>5.:
			box(s*half,.17,0,.392,3.34,.392,BEAM,.026)
			box(s*half,.06,0,.49,.46,.49,pick(STONE),.036)
			box(s*half,.52,0,.43,.115,.43,END,.019)
			for y in [.79,2.99]:box(s*half,y,0,.418,.086,.418,IRON)
		for i in 3:
			box(s*(half-.52),2.71+i*.14,.148,.075,.081,.061,OAK)
	for i in range(1,ceili(half*2)):
		box(-half+i,3.22,.38,.135,.17,.68,FIR,.012)

func casement(x:float,w:float,bottom:float,top:float)->void:
	hit(x,bottom,0,w,top-bottom,.052)
	var pane:=MeshInstance3D.new()
	var cube:=BoxMesh.new()
	cube.size=Vector3(w,top-bottom,.019)
	pane.mesh=cube
	pane.material_override=glass
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.transform=frame*Transform3D(Basis.IDENTITY,Vector3(x,(bottom+top)*.5,0))
	group.add_child(pane)
	var sill:=dim(.14,.18,.205)
	box(x,bottom+.065-sill,0,w+dim(.34,.45,.51),sill,.54,"d8ae75",.018)
	for side in [-1.,1.]:
		var sx:float=x+side*(w*.5+dim(.305,.34,.375))
		box(sx,bottom,.19,.425,1.46,.081,"3b5848",.009)
		for j in 3:box(sx+(j-1)*.135,bottom+.02,.248,.127,1.41,.055,SAGE,.01)
		for y in [1.56,2.54]:box(sx,y,.294,.415,.079,.039,IRON,.007)
	for dx in [-.25,0.,.25]:box(x+w*dx,bottom,0,dim(.058,.084,.103) if dx else dim(.081,.109,.133),1.51,dim(.084,.115,.146),IVORY,.008)
	for y in [1.81,2.33]:box(x,y,0,w,dim(.057,.08,.1),dim(.093,.126,.155),IVORY,.008)
	if frame.origin.z< -5.:
		box(x,2.908,-.237,w+.65,.054,.061,FIR,.011)
		for s in [-1.,1.]:
			for i in 4:
				var offset:float=s*(w*.5+.04-i*.072)
				var depth:=-.235-.043*(i%2)
				box(x+offset,1.408,depth,.085,1.516,.068,"b77154" if i%2 else "944535",.012)
				box(x+offset,1.52,depth-.037,.084,.057,.012,IVORY)
	if frame.origin.z>5. or frame.origin.x< -6.:
		box(x,.98,.349,w+.04,.253,.39,FIR,.024)
		box(x,1.18,.349,w+.09,.063,.45,OAK,.014)
		for i in 11:
			var xx:=x+w*(i-5)/11.
			box(xx,1.24,.36,.16,rng.randf_range(.12,.24),.18,pick(["628441","89984a","446039"]),.03)
			box(xx,rng.randf_range(1.34,1.48),.39,.11,.11,.11,pick(["db5943","ffb558","fff3d1","bb4538"]),.015)

func veranda()->void:
	box(0,.01,6.67,6.6,.231,2.14,POST)
	hit(0,0,6.64,6.58,.30,2.22)
	for j in 10:box(0,.235,5.77+j*.21,6.6,.065,.209,pick(OIL),.009)
	for j in 2:
		box(0,0,7.932+j*.37,2.84,.196-j*.098,.38,pick(STONE),.02)
		box(0,.155-j*.098,7.932+j*.37,2.87,.052,.4,"c4b7a0",.019)
	hit(0,-.038,8.12,2.82,.20,.85,.25)
	for s in [-1.,1.]:
		for k in [1.56,3.12]:
			var x:float=s*k
			var post:=dim(.203,.267,.31)
			box(x,.3,7.46,post,2.69,post+.007,BEAM,.026)
			hit(x,.30,7.46,post+.005,2.69,post+.011)
			box(x,.3,7.46,post+.079,.24,post+.077,pick(STONE),.017)
			rod(Vector3(x,2.32,7.46),Vector3(x+.52*s*(1. if k<2. else -1.),2.91,7.46),dim(.135,.175,.21),Color(FIR))
		for i in 6:box(s*(1.77+i*.23),.31,7.46,dim(.078,.103,.129),.82,dim(.08,.105,.13),FIR,.012)
		for y in [.44,1.12]:box(s*2.34,y,7.46,1.53,dim(.1,.136,.16),dim(.176,.209,.23),OAK,.017)
		hit(s*2.34,.3,7.46,1.53,.93,.15)
		frame.origin.z=5.6
		lamp(s*1.19,2.53)
		frame.origin.z=0.
	# Propped open against the inner wall.
	for i in 8:box(-.82,.31,5.43-i*.183,.084,2.297,.182,pick(WOOD),.009)
	for y in [.54,2.23]:box(-.765,y,4.79,.056,.112,1.49,POST)
	box(-.714,1.38,4.21,.117,.085,.094,"c99551",.017)
	hit(-.807,.30,4.79,.126,2.33,1.48)
	for i in 8:
		for j in 3:
			box((j-1)*.803+rng.randf_range(-.025,.025),-.02,8.8+i*.586,.78,.039,.558,pick(STONE),.017)
	logs(-5.92,6.36,1.56,4)
	hit(-5.92,0,6.36,1.49,.92,.82)
	barrel(5.94,6.25)
	crate(5.,6.34,.77)

func cover()->void:
	box(0,3.48,0,14.45,.14,11.5,POST)
	for i in 38:box(0,3.45,-5.55+i*.3,14.1,.058,.298,pick(OIL))
	var beam:=dim(.19,.275,.325)
	for i in 8:box(-6.3+i*1.8,3.46-beam,0,beam,beam+.004,11.22,FIR,.031)
	for row in 13:
		var z:=6.14-row*.49
		var y:=3.45+row*.239
		for side in [-1.,1.]:
			box(0,y-.084,z*side,15.26,.28,.524,POST)
			for k in 18:
				var color:=pick(TILE)
				box((k-8.5)*.85,y,z*side,.847,.278,.521,color,.022)
			box(side*7.,3.44+row*.239,0,.195,.249,2.*z,pick(WOOD))
			for end in [-1.,1.]:
				box(side*7.68,y-.075,z*end,.2,.36,.53,BEAM,.015)
				box(side*7.29,y-.14,z*end,.8,.167,.197,FIR,.013)
	for i in 18:box((i-8.5)*.864,6.52,0,.861,.185,.473,pick(TILE),.023)
	for side in [-1.,1.]:
		for u in [-1.,1.]:
			rod(Vector3(7.18*side,6.18,0),Vector3(7.18*side,3.49,5.54*u),.14,Color(POST))
		box(side*7.15,3.46,0,.21,2.83,.232,POST)
		for j in [-1.,1.]:
			box(side*7.16,4.12,j*.59,.14,.93,.72,SHADE)
			for y in range(5):box(side*7.24,4.14+y*.19,j*.59,.12,.105,.73,SAGE)
	# Veranda canopy and front gable.
	box(0,2.89,7.46,6.88,.202,.26,POST)
	for row in 8:
		var w:=3.36-row*.44
		var y:=3.+row*.22
		box(0,y,7.45,2.*w,.224,.24,pick(WOOD))
		for s in [-1.,1.]:
			box(s*w,y,6.81,.493,.268,2.46,pick(TILE),.022)
			box(s*w,y-.041,8.07,.493,.28,.15,"d8ae75",.018)
	box(0,4.76,6.38,.38,.2,3.52,BEAM)
	box(0,3.09,7.61,.15,1.57,.135,POST)
	for s in [-1.,1.]:rod(Vector3(0,3.09,7.65),Vector3(s*1.51,3.86,7.65),.123,Color(POST))
	for j in 14:
		box(-5.25,3.45+j*.284,-.13,1.12,.286,.88,pick(STONE),.018)
	box(-5.25,7.43,-.13,1.32,.17,1.08,"655b59",.027)
	for x in [-5.51,-4.99]:
		box(x,7.6,-.13,.395,.41,.412,"8e5340",.014)
		box(x,8.,-.13,.447,.089,.46,"633f33")
	for p in [Vector2(3.24,2.38),Vector2(-4.,2.72),Vector2(0,-2.85),Vector2(-4.25,-2.76),Vector2(4.52,-2.84)]:
		box(p.x,2.85,p.y,.044,.61,.044,IRON)
		box(p.x,2.56,p.y,.308,.3,.31,LIGHT,.022)
		for y in [2.51,2.85]:box(p.x,y,p.y,.398,.052,.4,IRON,.013)

func rug(x:float,z:float,w:float,d:float,c:String,trim:String)->void:
	box(x,.302,z,w,.011,d,c)
	for s in [-1.,1.]:
		box(x+s*(w*.5-.13),.313,z,.05,.004,d-.2,trim)
		box(x,.313,z+s*(d*.5-.13),w-.2,.004,.05,trim)
		for i in int(w/.12):box(x-w/2.+.063+i*.12,.303,z+s*(d*.5+.047),.058,.009,.108,trim)
		for t in [-1.,1.]:
			box(x+s*(w*.5-.29),.314,z+t*(d*.5-.29),.15,.005,.15,trim)

func pot(x:float,y:float,z:float,k:float)->void:
	if y==DECK:hit(x,y,z,k*.69,k*1.16,k*.69)
	box(x,y,z,k*.65,k*.7,k*.65,"ad593e",.027)
	box(x,y+.59*k,z,k*.76,k*.18,k*.76,"d88858",.021)
	for j in 6:
		var a:=TAU*j/6.
		rod(Vector3(x,y+.71*k,z),Vector3(x+k*.57*cos(a),y+k*(1.18+.13*(j%3)),z+k*.57*sin(a)),k*.21,Color(pick(["556932","7b9b46","42623d"])))
	box(x,y+k,z,k*.22,k*.67,k*.22,"93ae4a")

func decorate()->void:
	rug(0,4.61,1.28,1.38,"944933","d7ae6e")
	rug(-4.24,2.79,4.25,3.75,"436567","e0ba7a")
	rug(3.18,2.55,3.74,2.79,"95604b","eed29c")
	rug(-4.64,-3.62,3.08,3.37,"5b6d84","d5b783")
	rug(4.48,-2.84,1.26,3.87,"54715a","e5c280")
	rug(0,-2.72,2.12,2.56,"884731","d69b60")
	# Hearth built into the partition. Fireplace face looks into the lounge.
	box(-5.25,.31,-.13,1.71,3.16,.65,"85796b")
	hit(-5.25,.30,-.13,1.78,3.18,.72)
	box(-5.25,.32,.203,1.22,1.044,.095,SHADE)
	for s in [-1.,1.]:
		for j in 5:box(-5.25+s*.758,.31+.234*j,.16,.338,.232,.412,pick(STONE),.015)
	for j in 6:
		for i in 3:box(-5.81+i*.56,1.47+j*.31,.203,.554,.311,.148,pick(STONE),.014)
	box(-5.25,1.42,.205,1.98,.178,.67,BEAM,.026)
	box(-5.25,.308,.41,1.86,.103,.66,pick(STONE),.017)
	for j in 4:box(-5.25,.417+.085*j,.34,.74-.096*j,.086,.219,FIR,.018)
	pot(-5.92,1.598,.31,.31)
	for j in 3:box(-4.65+j*.14,1.598,.31,.083,.21+j*.06,.093,"f3d6a1",.008)
	# Shelves above the hob and an enamel splashback.
	for i in 11:
		for j in 3:box(6.831,1.265+.187*j,-.13+i*.188,.05,.182,.182,"c7d7c9",.008)
	for y in [1.91,2.46]:
		var shelf:=dim(.084,.119,.14)
		box(6.672,y+.084-shelf,.804,.35,shelf,1.995,BEAM,.012)
		for z in [.22,1.49]:
			rod(Vector3(6.87,y-.21,z),Vector3(6.54,y,z),dim(.052,.075,.091),Color(FIR))
		for i in 5:
			var z:=.061+i*.298
			var h:=rng.randf_range(.18,.317)
			box(6.643,y+.084,z,.156,h,.157,pick(["c6d7bc","8b502e","f4dfbf","66898c"]),.018)
			box(6.643,y+.084+h,z,.17,.04,.172,FIR)
	# Tray, stoneware and a plant on the dining table.
	box(3.24,1.106,2.55,.53,.043,.41,BEAM,.017)
	pot(3.25,1.149,2.56,.275)
	for s in [-1.,1.]:
		box(3.24+.58*s,1.105,2.55,.303,.028,.29,"f6e2bf",.019)
		box(3.24+.55*s,1.134,2.55,.192,.031,.197,"c3d4c8",.009)
	# A small reading corner.
	box(-3.97,.862,2.91,.43,.055,.32,"823a32",.009)
	box(-3.97,.917,2.91,.387,.054,.312,"edd6ac",.007)
	pot(-4.24,.861,2.39,.28)
	pot(-6.29,.3,4.88,.71)
	pot(1.36,.3,-4.92,.62)
	pot(6.29,.3,4.97,.59)
	for s in [-1.,1.]:
		var x:float=s*1.68
		box(x,dim(1.63,1.6,1.588),-3.28,.117,dim(.96,1.02,1.044),dim(1.48,1.54,1.564),BEAM,.016)
		box(x-s*.065,1.7,-3.28,.033,.819,1.34,"edd3a1")
		for j in 12:
			var h:=.11+.029*absf(6.-j)
			box(x-s*.089,1.756,-3.873+j*.107,.022,h,.11,"608179")
	landscape(2.67,1.56,-.405)
	landscape(-4.59,1.87,-5.404)
	for u in [3.04,5.89]:
		box(u,dim(2.08,2.05,2.038),-5.403,dim(.65,.71,.734),dim(.69,.75,.774),.098,BEAM,.018)
		box(u,2.14,-5.348,.534,.564,.044,"e6cba1")
		for i in 4:
			box(u,2.21+i*.083,-5.319,.38-.086*i,.085,.025,SAGE)
		box(u,2.156,-5.319,.045,.063,.025,FIR)

func landscape(x:float,y:float,z:float)->void:
	var lip:=dim(0.,.03,.042)
	box(x,y-lip,z,1.57+lip*2.,.91+lip*2.,.094,BEAM,.024)
	box(x,y+.058,z+.049,1.45,.79,.026,"e9b57c")
	box(x+.29,y+.544,z+.068,.184,.178,.024,"ffe6b9",.012)
	for i in 22:
		var dx:=(i-10.5)*.061
		var far_h:=.374+.128*cos(6.7*dx+1.)
		var near_h:=.202+.091*cos(5.6*dx-2.)
		box(x+dx,y+.111,z+.066,.062,far_h,.016,"709090")
		box(x+dx,y+.111,z+.081,.062,near_h,.016,"3e6060")

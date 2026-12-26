extends "res://scenes/dev/architecture/creek/living.gd"
## One hand-authored lot. Per-level masks keep all collision and shadow geometry live.
const SunMap=preload("res://scenes/dev/architecture/creek/daylight.gd")
const Fade=preload("res://scenes/dev/architecture/creek/cover.gd")
const H:=3.2
const NAMES:=["Miller","Laurel","Hawkins"]
var style:=0
var width:=5.7
var depth:=4.9
var paint:="ac5943"
var trim:="ffeccc"
var accent:="30544e"
var paper:="dfd4b4"
var cover:=Fade.new()
var storey:=Fade.new()
var upper:ShaderMaterial
var field:Image
var high_field:Image
var aged:=false
var cut:=false
var low:=false
var floor_index:=0
var lamps_at:=[[],[]]
var rooms:=[]
var stops:=[]
var shots:=[]
var entrance:=0.
var glass_above:=Node3D.new()
var floor_y:=0.
var interior_shown:=true

func build(index:int)->void:
	style=index
	name=NAMES[index]
	width=[5.7,5.15,5.5][style]
	depth=[4.9,4.5,5.6][style]
	paint=["ae5d46","eddaad","75949d"][style]
	accent=["2e564c","476953","723c36"][style]
	paper=["e2d4b5","f1ddb5","cad7c9"][style]
	entrance=[-.68,.12,0.][style]
	cover.footprint=Rect2(-width,-depth,width*2,depth*2+.24)
	begin()
	add_child(glass_above)
	if style==0:ranch()
	if style==1:porch_home()
	if style==2:colonial()
	garden()
	if "--cp04-shell" not in OS.get_cmdline_user_args():
		furnish()
		mementos()
	decay()
	finish()
	condition(false)
	field=SunMap.bake(illumination.bind(0))
	use_light(mat,field)
	cover.setup(mat,[layers.roof])
	if style==2:
		upper=mat.duplicate()
		high_field=SunMap.bake(illumination.bind(1))
		use_light(upper,high_field)
		upper.set_shader_parameter("loft",true)
		for key in ["up","decor_up"]:
			if not layers.has(key):continue
			for part in layers[key].get_children():part.material_override=upper
		storey.channel="upper_fade"
		storey.setup(upper,[layers.up])
	mat.set_shader_parameter("residence",true)
	print("HOME ",name," parts=",count," batches=",shared_batches.size()-1," hit=",solid.get_child_count())

func use_light(material,img)->void:
	material.set_shader_parameter("irradiance",ImageTexture.create_from_image(img))
	material.set_shader_parameter("use_zones",true)
	material.set_shader_parameter("use_spill",true)
	material.set_shader_parameter("spill_start",depth-.1)
	material.set_shader_parameter("residence",true)

func illumination(x:float,z:float,level:int)->Color:
	var edge:=minf(width-absf(x),depth-absf(z))
	if edge<-.6 and z<depth:return Color(1,0,0,0)
	var sky:=.18+.47*exp(-maxf(0,edge)*.76)
	var fill:=.085
	for p:Vector2 in lamps_at[level]:fill+=.518/(1.+.83*p.distance_squared_to(Vector2(x,z)))
	var spill:=exp(-.44*(z-depth)*(z-depth)-.48*(x-entrance)*(x-entrance))
	return Color(sky,minf(.89,fill),spill,smoothstep(-.12,.25,edge))

func param(key:String,value)->void:
	mat.set_shader_parameter(key,value)
	if upper:upper.set_shader_parameter(key,value)

func condition(value:bool)->void:
	aged=value
	for key in ["wear","greenery","story"]:layers[key].visible=value
	param("power",not aged)

func _process(dt:float)->void:
	cover.advance(cut,dt)
	if upper:
		storey.advance(low,dt)
		glass_above.visible=storey.amount<.45
		if layers.has("decor_up"):layers.decor_up.visible=interior_shown and not storey.hidden
	if not transitioning():set_process(false)

func transitioning()->bool:
	return cover.amount!=float(cut) or (upper!=null and storey.amount!=float(low))

func observe(loc:Vector3,follow:bool,force:bool,inspect_lower:bool,dist:float,close:bool)->void:
	var f:=to_local(loc)
	if f.y>2.35:floor_index=1
	if f.y<1.95:floor_index=0
	var inside:=cover.crosses(f)
	cut=force or (follow and inside)
	low=upper!=null and ((follow and inside and floor_index==0) or (force and inspect_lower))
	if transitioning():set_process(true)
	param("cutaway",follow)
	param("eye_distance",dist)
	if glass_mat:
		glass_mat.set_shader_parameter("following",follow)
		glass_mat.set_shader_parameter("eye_distance",dist)
	var show_inside:=cut or close or cover.amount>0.
	if interior_shown!=show_inside:
		interior_shown=show_inside
		if layers.has("decor"):layers.decor.visible=show_inside
		if upper and layers.has("decor_up"):layers.decor_up.visible=show_inside and not storey.hidden

func room(p:Vector3)->String:
	if style==2 and absf(p.x)<.95 and absf(p.z)<2.69:return "Cầu thang"
	for entry in rooms:
		if entry[1]==floor_index and entry[0].has_point(Vector2(p.x,p.z)):return entry[2]
	return "Sân"

func zone(x,z,w,d,title,l:=0)->void:
	rooms.append([Rect2(x-w*.5,z-d*.5,w,d),l,title])
	lamps_at[l].append(Vector2(x,z))
	var prev:=layer
	layer="roof" if style<2 or l==1 else "up"
	at(x,l*H,z)
	box(0,2.942,0,.528,.09,.525,CORD,WOOD,.012)
	box(0,2.856,0,.414,.133,.415,BULB,CHINA,.034,1.45)
	layer=prev

func cladding(x:float,lo:float,hi:float,w:float)->void:
	if w<.001:return
	var h:=hi-lo
	var y:=(lo+hi)*.5
	box(x,y,0,w,h,.274,paint,BRICK if style==0 else WOOD)
	box(x,y,-.148,w,h,.035,paper,CLOTH)
	if lo==0.:box(x,.103,-.184,w,.206,.06,CEDAR,WOOD,.009)
	if style>0:
		for j in range(1,13):
			var yy:=j*.231
			if yy>lo and yy<hi:box(x,yy,.147,w,.039,.048,Color(paint).darkened(.121),WOOD,.008)

func facade(x,z,yaw:float,half:float,holes:Array)->void:
	at(x,floor_y,z,yaw)
	var last:=-half
	for opening in holes:
		var cx:float=opening[0]
		var w:float=opening[1]
		var door:bool=opening.size()==2
		var a:=cx-w*.5
		var b:=cx+w*.5
		var lo:float=0. if door else opening[2]
		assert(a>=last and b<=half)
		cladding((a+last)*.5,0,3.05,a-last)
		hit((a+last)*.5,1.5,0,a-last,3.,.29)
		cladding(cx,2.364,3.05,w)
		for s in [-1,1]:
			box(cx+s*(w*.5+.083),(lo+2.36)*.5,0,.191,2.36-lo,.463,trim,WOOD,.018,0.,true)
		box(cx,2.465,0,w+.488,.216,.486,trim,WOOD,.019)
		if door:
			var old:=frame
			frame=old.translated_local(Vector3(a+.082,0.,0.)).rotated_local(Vector3.UP,-PI*.5)
			var dw:=w-.151
			base(dw/2.,1.162,0,dw,2.315,.107,accent,WOOD)
			for s in [-1,1]:
				for j in 2:box(dw*(.5+.208*s),.567+j*1.09,0,dw*.364,.922,.142,Color(accent).lightened(.061),WOOD,.014)
			box(dw-.111,1.,0,.099,.11,.239,"d7a865",METAL,.024)
			frame=old
		else:
			hit(cx,1.5,0,w,3.,.29)
			cladding(cx,0,lo,w)
			box(cx,lo,0,w+.48,.139,.581,trim,WOOD,.017)
			pane(cx,(lo+2.36)*.5,0,w,2.36-lo)
			if floor_y>0:layers.glass.get_child(-1).reparent(glass_above)
			box(cx,lo+(2.36-lo)*.5,0,w,.065,.123,trim,WOOD,.009)
			var n:=3 if w>2.2 else 2
			for j in range(1,n):box(a+w*j/n,(lo+2.36)*.5,0,.074,2.36-lo,.134,trim,WOOD,.008)
			if yaw==0. and w<2.3:
				for s in [-1,1]:
					var tx:=cx+s*(w*.5+.396)
					box(tx,(lo+2.36)*.5,.207,.376,2.36-lo,.139,accent,WOOD,.016)
					for k in 6:box(tx,lo+.16+k*(2.06-lo)/5.,.289,.291,.076,.048,Color(accent).lightened(.094),WOOD,.008)
			if yaw==0.:
				box(cx,2.468,-.299,w+.59,.066,.071,WALNUT,WOOD,.01)
				for s in [-1,1]:
					for i in 3:box(cx+s*(.5*w-.123+i*.118),1.608,-.281-i%2*.075,.139,1.629,.107,LINEN if i!=1 else "ddbd8f",CLOTH,.028)
		last=b
	cladding((last+half)*.5,0,3.05,half-last)
	hit((last+half)*.5,1.5,0,half-last,3.,.29)

func envelope(front:Array,rear:Array,left:Array,right:Array)->void:
	layer="up" if floor_y>0 else "walls"
	facade(0,depth,0.,width,front)
	facade(0,-depth,180.,width,rear)
	facade(-width,0,-90.,depth,left)
	facade(width,0,90.,depth,right)
	at(0,floor_y,0)
	for s in [-1,1]:
		for j in [-1,1]:box(width*s,1.538,depth*j,.376,3.079,.376,trim,WOOD,.016,0.,true)
		box(0,2.932,s*depth,width*2,.225,.419,trim,WOOD,.015)
	if floor_y==0:
		box(0,-.177,0,width*2+.42,.29,depth*2+.42,"837769",BLOCK,.017)
		box(0,-.041,0,width*2-.12,.086,depth*2-.12,"bf8d61",WOOD,.003)
	else:
		for j in [-1,1]:
			base(j*3.175,-.112,0,4.65,.224,depth*2,"bc966f",WOOD,.004)
			base(0,-.112,j*4.1,1.7,.224,3.,"bc966f",WOOD,.004)
		box(0,-.154,0,11.41,.267,11.565,trim,WOOD,.01) # rim only below

func partition(x,z,yaw,w,door:=100.)->void:
	at(x,floor_y,z,yaw)
	var left:float=-w*.5
	var right:float=w*.5
	if door<90:
		for k in [-1,1]:
			var end:float=k*w*.5
			var edge:float=door+k*.745
			var span:=absf(end-edge)
			base((edge+end)*.5,1.512,0,span,3.024,.162,paper,CLOTH,.004)
			box((edge+end)*.5,.093,0,span,.186,.217,CEDAR,WOOD,.009)
			box(door+k*.743,1.171,0,.213,2.349,.28,CEDAR,WOOD,.014,0.,true)
		box(door,2.699,0,1.51,.658,.161,paper,CLOTH)
		box(door,2.381,0,1.821,.229,.322,HONEY,WOOD,.013)
	else:
		base(0,1.51,0,right-left,3.02,.164,paper,CLOTH,.005)
		box(0,.104,0,w,.208,.22,CEDAR,WOOD,.01)

func gable(x,z,half,span,base_y,rise,c,steps:int,hip:=0.,yaw:=0.)->void:
	layer="roof"
	at(x,base_y,z,yaw)
	var run:float=span/steps
	var dy:float=rise/steps
	for i in steps:
		var a:float=half-hip*i/steps
		for k in [-1,1]:
			var f:float=k*(span-run*(i+.5))
			box(0,dy*i,f,2*a,dy+.085,run+.04,c,TAR,.014)
			box(0,dy*i+.017,f+k*run*.5,2*a+.022,.076,.079,Color(c).lightened(.076),TAR,.011)
			if i<steps-1:
				for s in [-1,1]:
					box(s*(a-.498),dy*i-.08,f,.184,dy+.052,run+.022,trim,WOOD,.009)
		if i>0:
			for s in [-1,1]:box(s*(a-.509),dy*i-.152,0,.151,dy+.036,(span-run*(i+1))*2+.02,paint,WOOD)
	for k in [-1,1]:box(0,-.181,k*(span-.094),half*2+.04,.199,.213,trim,WOOD,.016)
	box(0,rise-dy*.54,0,(half-hip)*2+.134,.196,.319,Color(c).darkened(.142),TAR,.022)

func cap()->void:
	layer="roof"
	at(0,floor_y,0)
	box(0,3.014,0,width*2+.421,.097,depth*2+.421,trim,WOOD)

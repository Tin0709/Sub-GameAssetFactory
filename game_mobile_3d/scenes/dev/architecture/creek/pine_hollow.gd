extends "res://scenes/dev/architecture/creek/residential.gd"
## Pine Hollow, 1961 court with a 1988 wash annex. +Z faces old Mill Road.
const PINE="23514c"
const SEA="42837a"
const RUSSET="bd5034"
const CHALK="ffe3ac"
const SLATE="324849"
const BAY=4.6
const LEFT=-15.5
const BREAK=7.5
const FRONT=4.2
const BAY_SRC="pine_hollow.gd::guest"
const DESK_SRC="pine_hollow.gd::reception"
const LOT_SRC="pine_hollow.gd::court"
const ROOMS=["101","102","103","104","105"]
const QUILTS=["bc6539","4a8084","9e4540","57785e","bd853b"]

func build(index:int)->void:
	name="Pine Hollow"
	style=index
	width=15.5
	depth=FRONT
	entrance=11.05
	cover.footprint=Rect2(-16.,-4.78,32.,11.95)
	begin()
	add_child(glass_above)
	exterior()
	for i in ROOMS.size():guest(i,5.2-i*BAY)
	reception()
	court()
	memories()
	batch_glass(layers.glass)
	finish()
	for node in batch_nodes.values():
		if node.multimesh.mesh==chamfer:bevel_batches.append(node.multimesh)
	plants.planting=planting
	plants.setup(self)
	field=SunMap.bake(illumination.bind(0))
	use_light(mat,field)
	cover.setup(mat,[layers.roof])
	condition(false)
	stops=[["Nhận phòng",11.05,7.5],["Sổ khách",10.9,3.03],["Phòng 101",4.18,2.24],["Phòng 103",-5.1,1.59],["Phòng tắm",-5.13,-2.05],["Giặt ủi",13.8,-1.25],["Biển đường",8.,11.],["Hiên",-11.,5.22]]
	shots=[["Sân xe",18,2.5,19,2,1.82,4],["Lễ tân",11.6,1.59,3.84,9.3,1.21,1.15],["Phòng 101",3.26,1.61,3.44,6.2,.91,.51],["Bàn viết",-4.5,1.57,.05,-3.1,1.05,3.59],["Phòng tắm",-5.2,1.59,-1.13,-3.8,1.02,-3.72],["Giặt ủi",15.,1.62,-.1,13.5,1.03,-3.26],["Biển hiệu",16.,2.08,20.,5.,4.,15.],["Dãy hiên",-13.,1.57,5.64,1.,1.47,5.26]]

func illumination(x:float,z:float,_level:int)->Color:
	var edge:=minf(width-absf(x),depth-absf(z))
	var sky:=.12+.44*exp(-maxf(0.,FRONT-z)*.61)+.16*exp(-absf(z+FRONT))
	var fill:=.14
	if edge>-.35:
		for p:Vector2 in lamps_at[0]:fill+=.72/(1.+.58*p.distance_squared_to(Vector2(x,z)))
	var door:=entrance if x>BREAK else 3.95-BAY*clampf(roundf((3.95-x)/BAY),0.,4.)
	var spill:=.61*exp(-.26*(z-5.0)**2-.63*(x-door)**2)
	spill+=.69*exp(-.18*(z-15.65)**2-.22*(x-5.5)**2)
	return Color(sky,minf(.99,fill),spill,smoothstep(-.08,.22,edge))

func planting(f,stage:int)->void:
	for j in 11:
		var x:=2.95+j*.51
		if stage==0:f.shrub(Vector3(x,.18,15.49+.34*sin(j*3.)),.39+.21*cos(j*1.7),j%2==0)
		else:f.shrub(Vector3(-14.5+j*.75,.02,7.13+.37*sin(j*2.)),.32,j%4==0)
	for j in 8:f.shrub(Vector3(-16.33,.015,stage*6.-4.+j*.83),.59,j%3==0)

func pier(x,z):
	box(x,1.50,z,.376,3.,.376,CORD,WOOD,.012,0.,true)
	hit(x,1.5,z,.34,3.,.34)

# Each span owns its two ends. The interior and exterior faces meet at the jamb.
func run_panel(a:float,b:float,lo:=0.,hi:=3.):
	var w:=b-a
	if w<.001:return
	var y:=(lo+hi)*.5
	var x:=(a+b)*.5
	box(x,y,0,w,hi-lo,.254,"e0b976",WOOD)
	box(x,y,-.142,w,hi-lo,.03,"f0d6aa",CLOTH)
	if lo==0.:
		box(x,.326,.151,w,.652,.048,"99503c",BRICK)
		box(x,.69,.16,w,.076,.072,CHALK,STONE)
		box(x,.096,-.175,w,.192,.036,CEDAR,WOOD)
	hit(x,y,0,w,hi-lo,.314)

func portal(x:float,caption:String):
	run_panel(x-.91,x+.91,2.52,3.)
	for s in [-1,1]:
		box(x+s*.78,1.13,0,.26,2.26,.376,PINE,WOOD,.012,0.,true)
		hit(x+s*.78,1.13,0,.26,2.26,.36)
	box(x,2.39,0,1.82,.26,.397,PINE,WOOD,.012)
	# Open panel parked against the inside face on the left.
	box(x-.542,1.116,-.804,.104,2.232,1.268,RUSSET,ink(23,WOOD),.014,0.,true)
	box(x-.457,1.051,-1.305,.085,.137,.126,SUN,METAL,.012)
	hit(x-.542,1.116,-.804,.104,2.232,1.268)
	box(x,2.416,.219,1.06,.251,.056,SLATE,METAL,.012)
	if caption.is_valid_int():
		for i in 3:word(caption[i],x+(i-1)*.164,2.416,.25,.027,BULB,1.41)
	else:word(caption,x,2.416,.25,.023,BULB,1.25)
	box(x,2.69,.221,.428,.166,.25,CORD,WOOD,.018)
	box(x,2.558,.24,.358,.103,.197,BULB,CHINA,.023,1.1)
	emitter(x,2.37,.63,3.72,1.28,3)

func casement(x:float,w:float,curtain:String):
	run_panel(x-w*.5,x+w*.5,0.,.93)
	run_panel(x-w*.5,x+w*.5,2.39,3.)
	hit(x,1.66,0,w,1.46,.16)
	for side in [-1,1]:
		box(x+side*(w*.5-.078),1.66,0,.156,1.46,.371,PINE,WOOD,.012,0.,true)
		box(x,1.66+side*.649,0,w-.312,.162,.371,PINE,WOOD,.011)
		box(x+side*(w*.5-.365),1.653,-.246,.49,1.526,.145,curtain,ink(45,CLOTH),.024)
	box(x,1.66,0,.081,1.136,.156,CHALK,WOOD)
	box(x,1.81,0,w-.312,.065,.125,CHALK,WOOD)
	box(x,.88,.203,w+.113,.105,.177,CHALK,WOOD,.012)
	pane(x,1.66,0,w-.315,1.135)

func partition(x,z,w,angle,door:=INF):
	at(x,0,z,angle)
	var a:float=-w*.5
	if door!=INF:
		var l:float=door-.83
		base((l+a)*.5,1.5,0,l-a,3.,.18,"eacda4",CLOTH,0.)
		for side in [-1,1]:
			base(door+side*.728,1.134,0,.204,2.268,.264,WALNUT,WOOD,.009)
		box(door,2.386,0,1.66,.236,.288,WALNUT,WOOD)
		box(door,2.752,0,1.66,.496,.18,"eacda4",CLOTH)
		a=door+.83
	base((a+w*.5)*.5,1.5,0,w*.5-a,3.,.18,"eacda4",CLOTH,0.)


func exterior():
	layer="walls"
	at(0,0,0)
	for side in [-1,1]:
		for k in [-1,1]:pier(side*width,k*FRONT)
	base(0,-.086,0,31.31,.16,8.714,"8f7865",STONE,0.)
	at(0,0,-FRONT,180.)
	run_panel(-15.312,15.312)
	at(LEFT,0,0,-90.)
	run_panel(-4.012,4.012)
	at(width,0,0,90.)
	run_panel(-4.012,.29)
	portal(1.2,"LAUNDRY")
	run_panel(2.11,4.012)
	for j in 5:
		var x:float=5.2-BAY*j
		at(x,0,FRONT)
		run_panel(-2.112 if j==4 else -2.3,-2.16 if j!=4 else -2.07)
		portal(-1.25 if j!=4 else -1.16,ROOMS[j])
		run_panel(-.34 if j!=4 else -.25,-.19)
		casement(.91,2.2,"dba15b" if j%2==0 else "7b9a87")
		run_panel(2.01,2.3)
		partition(x+2.3,0.,8.086,90.)
		partition(x,-1.42,4.42,0.,-1.18)
	at(0,0,FRONT)
	run_panel(BREAK,7.85)
	casement(9.,2.3,"ba5e38")
	portal(11.06,"OFFICE")
	run_panel(11.97,15.312)
	partition(11.5,-.55,7.686,0.,-.56)
	partition(11.8,-2.341,3.402,90.)
	at(0,0,0)
	box(11.456,-.002,0.,7.774,.016,8.086,"d7b880",TILE)
	# Continuous porch and rhythm of brick pier bases.
	layer="yard"
	box(0,-.051,5.634,31.8,.116,2.555,"c6ae8b",STONE)
	for j in 6:
		var x:float=LEFT+j*BAY
		base(x,.396,6.48,.578,.778,.558,"a95c42",BRICK)
		box(x,.837,6.48,.618,.104,.60,CHALK,STONE,.014)
		base(x,1.817,6.48,C_POST,1.856,C_POST,SEA,WOOD,.016)
		box(x,2.68,6.48,.602,.13,.385,PINE,WOOD,.013)
	for x in [12.16,15.5]:
		base(x,1.376,6.48,.34,2.738,.34,PINE,WOOD)
	layer="roof"
	at(0,0,0)
	box(0,2.8975,6.48,31.82,C_LINTEL,.367,CORD,WOOD,.012)
	box(0,3.083,1.07,31.9,.166,11.66,"f1ce92",WOOD)
	# 1961 standing-seam main ridge and gabled reception cross wing.
	for j in 10:
		var d:float=11.92-j*1.16
		box(0,3.277+j*.222,1.07,32.04,.222,d,SLATE if j==0 else PINE,RIB)
		for side in [-1,1]:
			box(side*15.53,3.278+j*.222,1.07,.28,.219,d-.41,"8a5733",WOOD)
	box(0,5.427,1.07,32.17,.082,.68,"568876",METAL,.011)
	box(0,3.257,7.058,32.13,.182,.103,SEA,METAL)
	box(0,3.173,7.074,32.13,.041,.139,SUN,METAL)
	for j in 8:
		var w:float=9.48-j*1.126
		box(11.47,3.528+j*.321,4.57,w,.321,5.81,RUSSET if j==0 else "914032",RIB)
		box(11.47,3.53+j*.321,7.486,w-.43,.319,.091,"bb7946",WOOD)
		for side in [-1,1]:box(11.47+side*(w*.5-.108),3.53+j*.321,7.49,.216,.319,.112,CHALK,WOOD)
	box(11.47,6.016,4.57,.49,.162,5.95,RUSSET,METAL)
	box(11.47,4.355,7.58,4.36,.978,.133,PINE,WOOD,.023)
	word("PINE HOLLOW",11.47,4.36,7.651,.06,BULB,.42)
	box(11.47,3.151,7.28,9.45,.462,.57,CORD,WOOD)
	for x in [-11.5,-2.3,4.7]:
		box(x,4.85,-.45,.44,1.08,.435,IRON,METAL)
		box(x,5.417,-.45,.58,.104,.551,SILVER,METAL,.013)


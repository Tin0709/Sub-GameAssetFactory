extends "res://scenes/dev/architecture/creek/retail.gd"
## Alder Foods, c. 1996. Receiving and utility entrance on the north apron.
const CLAY:="aa5941"
const BUFF:="dbc398"
const TRIM:="ede0bd"
const ENTRY:=-6.
const EXIT:=5.
const BACK:=-4.35
var aged:=false
var opened:=false

func build()->void:
	name="AlderFoods"
	begin()
	envelope()
	fascia()
	plant()
	yard()
	interior()
	age()
	finish()
	condition(false)
	open_roof(false)
	print("ALDER modules=",count," batches=",find_children("*","MultiMeshInstance3D",true,false).size()," colliders=",solid.get_child_count())

func condition(value:bool)->void:
	aged=value
	for key in ["wear","story","greenery"]:
		if layers.has(key):layers[key].visible=value
	if layers.has("fresh"):layers.fresh.visible=not value
	for lamp in lamps:lamp.visible=not value
	mat.set_shader_parameter("power",not value)

func open_roof(value:bool)->void:
	opened=value
	for key in ["roof","ceiling","crown"]:layers[key].visible=not value
	layers.goods.visible=true

func envelope()->void:
	layer="shell"
	at(0,0,0)
	box(0,-.055,0,34.2,.125,20.1,"dbcba8",TILE)
	for x in [-15.9,15.9]:box(x,.011,0,.28,.012,19.8,GREEN,TILE)
	for s in [-1,1]:
		at(s*16.82,0,0,s*90.)
		base(0,2.53,0,20,5.1,.36,BUFF,BLOCK)
		box(0,.72,.195,20,1.52,.12,CLAY,BRICK)
		box(0,1.52,.24,20,.13,.21,TRIM,STONE,.022)
		for i in [-9.7,-4.,2.,8.9]:
			box(i,2.45,.24,.48,5.,.38,"9b503c",BRICK,.029)
			box(i,.25,.29,.59,.53,.46,"968776",STONE,.03)
		for h in [3.85,4.16]:
			box(0,h,.218,20,.21,.132,RED if h<4 else SUN,METAL,.01)
		box(0,4.85,.28,20,.52,.32,GREEN,RIB,.024)
		for x in [-6,4.9]:
			box(x,2.43,.35,.165,4.92,.17,IRON,METAL,.018)
			box(x,.22,.45,.21,.29,.37,IRON,METAL,.02)
			for h in [.64,2.6,4.4]:box(x,h,.365,.245,.11,.22,SILVER,METAL)
		if s==1:
			box(.5,2.74,.46,7.4,1.62,.14,GREEN,WOOD,.035)
			word("ALDER FOODS",.5,2.79,.56,.095)
		else:
			for j in 3:
				box(-7.+j,2.6,.31,.85,1.06,.13,IRON,METAL)
				for k in 7:box(-7.+j,2.19+k*.13,.42,.77,.06,.11,SILVER,METAL)
	at(0,0,-9.82,180.)
	# Open loading shutter and separate staff exit.
	for seg in [[-17.,-11.7],[-10.1,9.],[12.6,17.]]:
		var w:float=seg[1]-seg[0]
		var x:float=seg[0]+w*.5
		base(x,2.5,0,w,5.,.36,"c1ad8a",BLOCK)
		box(x,.63,.21,w,1.28,.12,CLAY,BRICK)
	for p in [[-10.9,1.6,2.6],[10.8,3.6,3.4]]:
		base(p[0],(5.+p[2])*.5,0,p[1],5.-p[2],.36,BUFF,BLOCK)
		for sign_x in [-1,1]:box(p[0]+sign_x*(p[1]*.5+.06),p[2]*.5,.2,.18,p[2],.27,IRON,METAL,.018)
	box(10.8,3.22,.21,3.65,.49,.26,SILVER,RIB,.02,0.,true)
	box(10.8,3.93,.42,6.9,.24,1.5,GREEN,RIB,.04)
	word("RECEIVING",10.8,4.43,.24,.077,DARK)
	word("EXIT",-10.9,2.99,.22,.063,RED)
	for i in [-13.,-4.,3.,10.8]:
		box(i,3.58,.44,.87,.32,.6,IRON,METAL,.024)
		box(i,3.46,.66,.69,.13,.28,BULB,0,.014,1.1)
	at(0,0,9.8)
	for x in [-15.45,15.45]:base(x,2.52,0,3.1,5.08,.42,CLAY,BRICK,.025)
	base(0,4.05,0,28,2.0,.4,BUFF,BLOCK)
	for section in [[-14.,-7.32],[-4.68,3.68],[6.32,14.]]:
		var w:float=section[1]-section[0]
		var cx:float=section[0]+w*.5
		hit(cx,1.56,0,w,3.12,.33)
		box(cx,.25,0,w,.53,.45,CLAY,BRICK)
		box(cx,.56,0,w,.11,.54,TRIM,STONE,.02)
		pane(cx,1.86,0,w,2.56)
		for h in [.65,2.54,3.03]:box(cx,h,0,w,.104,.24,DARK,METAL,.012)
		var n:=ceili(w/2.4)
		for i in n+1:box(section[0]+w*i/n,1.83,0,.118,2.6,.24,DARK,METAL,.013)
		box(cx,1.23,.03,w,.097,.045,SUN)
	for x in [ENTRY,EXIT]:
		for sign_x in [-1,1]:
			box(x+sign_x*1.39,1.51,0,.21,3.06,.34,GREEN,METAL,.024)
			box(x+sign_x*1.04,1.25,-.15,.47,2.49,.12,IRON,METAL,.014)
		box(x,2.82,0,2.88,.52,.43,GREEN,METAL,.02)
		word("IN" if x<0 else "OUT",x,2.82,.232,.05)
		box(x,.017,-1.24,2.93,.041,2.15,"40554b",RIB,.01)
	at(0,0,0)

func fascia()->void:
	for x in [-15.65,-9.65,-2.65,2.39,9.62,15.55]:
		base(x,1.7,12.55,C_POST,3.48,.34,GREEN,METAL,.029)
		box(x,.46,12.55,.62,.94,.62,CLAY,BRICK,.037)
		box(x,.956,12.55,.69,.14,.68,TRIM,STONE,.028)
		box(x,3.23,12.55,.56,.25,.5,DARK,METAL,.026)
	layer="crown"
	box(0,4.13,9.99,34.6,1.98,.46,"e6d2ad",RIB,.036)
	box(0,4.89,10.28,34.63,.28,.26,GREEN,METAL,.022)
	box(0,3.52,11.51,33.,C_LINTEL,3.6,"f3dfbb",METAL,.04)
	for i in 3:
		box(0,3.54+.175*i,13.25-.22*i,33.32,.205,.66,[GREEN,"398176","50907a"][i],METAL,.023)
	box(0,3.379,13.28,33.35,.13,.69,SUN,METAL,.017)
	box(0,3.251,13.28,33.35,.15,.64,RED,METAL,.015)
	for i in 9:box(-14+i*3.5,3.33,11.6,2.48,.092,.24,BULB,0,.016,1.45)
	# Enamel sign, stepped sunset and two firs.
	box(-2.,5.41,10.4,16.4,3.06,.58,DARK,METAL,.082)
	box(-2.,5.41,10.73,16.18,2.85,.18,CREAM,METAL,.025)
	box(-2.,5.41,10.84,15.94,2.61,.1,GREEN,METAL,.018)
	for s in [-1,1]:
		box(-2.+s*11.8,4.47,10.3,7.1,.31,.10,RED,METAL)
		box(-2.+s*11.8,4.21,10.3,7.1,.16,.11,SUN,METAL)
	word("ALDER",-2.7,5.46,11.,.276,"fff0c4",.53)
	word("FOODS",3.26,5.24,10.96,.137,"ffe08d",.56)
	for h in [4.49,6.14]:box(3.28,h,10.99,4.05,.108,.13,SUN,METAL,.009,.32)
	badge(-8.33,5.45,11.,1.)
	for x in [-6,5]:
		box(x,2.95,12.63,2.13,.54,.14,RED,METAL,.018)
		word("ENTER" if x<0 else "EXIT",x,2.95,12.724,.051,BULB,.64)
	layer="shell"

func badge(x,y,z,s:float)->void:
	for j in 9:
		var width:float=[.72,1.4,1.78,1.98,2.,1.98,1.78,1.4,.72][j]
		box(x,y+(.88-j*.22)*s,z,width*s,.221*s,.09,RED if j>5 else SUN,0,0.,.4)
	for i in 2:
		var k:=s*(1.-i*.29)
		for j in 4:
			box(x+(-.23+i*.66)*s,y+(.51-.34*j)*k-i*s*.22,z+.07+i*.052,(.2+j*.31)*k,.35*k,.09,DARK)

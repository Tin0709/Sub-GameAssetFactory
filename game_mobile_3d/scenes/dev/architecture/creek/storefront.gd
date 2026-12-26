extends "res://scenes/dev/architecture/creek/kit.gd"
## Modules in the active local frame. The face of a shop points along +Z.
const CLAY:="aa5941"
const BUFF:="dbc398"
const TRIM:="ede0bd"

func store_window(left:float,right:float)->void:
	var w:float=right-left
	var cx:float=left+w*.5
	hit(cx,1.56,0,w,3.12,.33)
	box(cx,.25,0,w,.53,.45,CLAY,BRICK)
	box(cx,.56,0,w,.11,.54,TRIM,STONE,.02)
	pane(cx,1.86,0,w,2.56)
	for h in [.65,2.54,3.03]:box(cx,h,0,w,.104,.24,DARK,METAL,.012)
	var n:=ceili(w/2.4)
	for i in n+1:box(left+w*i/n,1.83,0,.118,2.6,.265,DARK,METAL,.013)
	box(cx,1.23,.03,w,.097,.045,SUN)

func sliding_entry(x:float)->void:
	for sign_x in [-1,1]:
		box(x+sign_x*1.39,1.51,0,C_JAMB,3.06,.34,GREEN,METAL,.024)
		box(x+sign_x*1.04,1.25,-.15,.47,2.49,.12,IRON,METAL,.014)
	var old:=layer
	layer="crown"
	box(x,2.82,0,2.88,.52,.43,GREEN,METAL,.02)
	for i in 2:box(x+(-1.+i*2.),2.82,.226,.23,.078,.048,SUN,METAL)
	layer=old
	for s in [-1,1]:hit(x+s*1.04,1.25,-.15,.47,2.49,.14)
	box(x,.017,-1.24,2.93,.041,2.15,"40554b",RIB,.01)

func condenser()->void:
	box(0,.12,0,4.65,.26,2.73,IRON,METAL,.04)
	box(0,.74,0,4.3,1.13,2.48,"b8b3a3",METAL,.048)
	box(0,1.31,0,4.42,.13,2.58,"e3d8bd",METAL,.022)
	for x in [-1.08,1.08]:
		box(x,.77,1.25,1.83,.82,.087,DARK,METAL)
		for i in 6:box(x,.43+i*.129,1.31,1.78,.048,.09,"8b8c82",METAL)
		box(x,1.423,0,1.65,.12,1.65,IRON,METAL,.038)
		box(x,1.494,0,1.37,.05,1.37,INK)
		for i in range(-3,4):
			box(x+i*.194,1.535,0,.044,.046,1.44,SILVER,METAL)
		box(x,1.57,0,.4,.081,.4,"87877c",METAL,.024)
	box(.88,.45,-1.86,.96,.68,1.6,SILVER,METAL,.035)

func parapet(s:float,width:float,depth:float)->void:
	box(0,5.28,s*(depth*.5-.16),width+.24,.46,.42,"bcb09b",BLOCK)
	box(0,5.53,s*(depth*.5-.16),width+.38,.12,.53,IRON,METAL,.024)
	box((width*.5-.14)*s,5.28,0,.42,.46,depth-.74,BUFF,BLOCK)
	box((width*.5-.14)*s,5.53,0,.53,.12,depth-.89,IRON,METAL,.018)

func bollard(x,z)->void:
	base(x,.53,z,.196,1.08,.198,SUN,METAL,.029)
	box(x,.84,z,.202,.105,.21,INK,METAL)

func cart(x,z)->void:
	for a in [-1,1]:
		for b in [-1,1]:
			box(x+.32*a,.115,z+.409*b,.12,.23,.15,IRON,METAL,.022)
			box(x+.32*a,.61,z+.409*b,.045,.94,.045,SILVER,METAL)
		for k in 3:
			box(x,.651+k*.192,z+.41*a,.66,.032,.033,SILVER,METAL)
			box(x+.32*a,.651+k*.192,z,.034,.034,.84,SILVER,METAL)
		for k in range(-1,2):
			box(x+k*.158,.812,z+.41*a,.022,.448,.023,IRON,METAL)
			box(x+.32*a,.812,z+.209*k,.022,.448,.023,IRON,METAL)
		box(x+.32*a,.26,z,.061,.053,.84,IRON,METAL)
	box(x,.58,z,.7,.07,.9,DARK,METAL)
	box(x,1.08,z+.46,.82,.09,.096,RED,METAL,.02)

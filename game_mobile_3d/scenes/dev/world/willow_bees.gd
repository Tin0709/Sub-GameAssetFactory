extends RefCounted
## Small hayfield apiary. The landing boards face the lane (+Z).
const PLANK="835e3c"
const END="ac8151"
const JOINT="51422f"
const GALV="999e97"
const CREAM="dfd1a6"

static func build(p):
	var origin=p.frame
	# Different super counts, alternating entrance colours and a slight
	# stagger help a returning worker recognise her own colony.
	for i in 3:
		p.frame=origin.translated_local(Vector3([-1.547,-.547,.432][i],0.,[-.098,.081,-.163][i]))
		hive(p,i)
	p.frame=origin.translated_local(Vector3(1.396,0.,.107))
	kit(p)
	p.frame=origin

static func hive(p,i):
	var paint=["6e928d","c69848","a15a3d"][i]
	var count=[3,4,2][i]
	for x in [-.218,.218]:
		for z in [-.242,.242]:
			p.box(x,.053,z,.114,.346,.126,JOINT)
		p.box(x,.245,0,.138,.101,.801,PLANK)
	p.box(0,.318,.048,.606,.068,.791,END)
	p.box(0,.378,.015,.525,.054,.575,JOINT)
	p.box(0,.346,.486,.561,.053,.191,paint)
	var y=.401
	for j in count:
		var h=.248 if j==0 else .18
		var tint=paint if j==0 or (i==1 and j==2) else CREAM if j%2 else "bfae82"
		p.box(0,y+.5*h,0,.565,h-.009,.621,tint)
		p.box(0,y+h-.005,0,.561,.014,.616,JOINT)
		# Routed grip in the long face and a lip to catch the morning sun.
		p.box(0,y+h*.545,.312,.207,.033,.009,"745d42")
		p.box(0,y+h*.545+.022,.317,.23,.016,.022,tint)
		y+=h
	p.box(0,y+.035,0,.653,.076,.702,"656f6b")
	p.box(0,y+.082,0,.667,.039,.714,GALV)
	# A salvaged half brick keeps the tin lid down.
	p.box(.079 if i==1 else -.069,y+.151,.031,.252,.102,.136,["835443","a36142","806351"][i],.21-.32*i)
	p.wall(0,y*.5+.041,.06,.63,y+.091,.883)

static func kit(p):
	# Low work stand, slatted carry tray and ash-darkened hand smoker.
	for x in [-.359,.359]:
		for z in [-.18,.18]:
			p.box(x,.063,z,.099,.366,.101,PLANK)
	p.box(0,.283,0,.94,.087,.515,END)
	p.box(.194,.354,0,.506,.057,.33,JOINT)
	for s in [-1,1]:
		p.box(.194,.427,.151*s,.507,.123,.036,"97583b")
		p.box(.194+.235*s,.493,0,.039,.249,.26,PLANK)
	p.box(.194,.603,0,.492,.043,.052,END)
	p.box(.237,.513,.079,.308,.053,.038,"596669")
	p.box(.353,.534,.079,.048,.081,.049,GALV)
	p.box(-.271,.364,0,.212,.078,.211,"565850")
	p.box(-.271,.509,0,.188,.233,.184,GALV)
	for y in [.425,.588]:
		p.box(-.271,y,0,.201,.024,.196,"6c7064")
	p.box(-.271,.639,0,.162,.054,.158,"797c70")
	p.box(-.294,.688,0,.111,.052,.119,"615f53")
	var deck=p.frame
	p.frame=deck*Transform3D(Basis(Vector3.BACK,.69),Vector3(-.358,.741,0))
	p.box(0,0,0,.067,.145,.078,"45443e")
	p.frame=deck
	p.box(-.134,.507,0,.101,.162,.133,"703f2b")
	p.box(-.076,.52,0,.023,.229,.15,END)
	p.wall(0,.338,0,.944,.678,.525)

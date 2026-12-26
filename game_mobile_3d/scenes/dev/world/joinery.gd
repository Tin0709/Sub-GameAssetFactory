extends RefCounted
## The front gables are solid, cold attics above the roof cut. All trim
## follows the same roof layer so it cannot hover over the floor plan.
const WINDOWS={"Elm-5":[3,.81,1.19],"Elm-2":[3,.69,1.18],"Mill-1":[2,.87,.914],"Oak-3":[1,1.281,1.18],"Ridge-5":[3,.553,.832]}
const TRUSSES={"Ridge-0":[3.9,2.1],"Six-1":[3.35,1.88],"Elm-6":[3.83,2.06],"Laurel-2":[4.53,2.56]}
const BRICK=["Oak-3","Laurel-2","Elm-2","Park-2","Mill-1","Elm-0"]
const TIMBER=["Ridge-0","Ridge-5","Six-1","Mill-3","Ridge-6"]
const LOG="73472e"

static func beam(k,x,y,u,v,z,w,c):
	var before=k.frame
	k.frame=before*Transform3D(Basis(Vector3.BACK,atan2(v-y,u-x)),Vector3((x+u)*.5,(y+v)*.5,z))
	k.box(0,0,0,Vector2(u-x,v-y).length()+.026,w,w,c,k.WOOD,.011)
	k.frame=before

static func gable_end(k):
	var name=k.address
	var rise=k.spec[5]
	k.at(0,3.063,k.depth+.543)
	if WINDOWS.has(name):
		var data=WINDOWS[name]
		var n=data[0]
		var w=data[1]
		var h=data[2]
		var center=.508+h*.5
		var width=n*w+.198
		k.box(0,center,.055,width,h+.152,.156,k.trim,k.WOOD,.014)
		for i in n:
			var x=w*(i-(n-1)*.5)
			var height=h-.28 if i!=1 and n==3 and name=="Elm-2" else h
			k.box(x,center,.149,w-.1,height,.049,"334b54",k.GLAZE)
			k.box(x,center+.073,.18,w-.075,.062,.041,k.trim,k.WOOD)
			if w>.68:k.box(x,center,.183,.061,height,.044,k.trim,k.WOOD)
		k.box(0,.42,.12,width+.239,.132,.325,k.trim,k.WOOD,.009)
		k.box(0,center+.5*h+.12,.112,width+.245,.162,.233,k.accent,k.WOOD,.013)
		if name=="Oak-3":
			for s in [-1,1]:
				for j in 5:k.box(s*(width*.5+.343),center+.207*(j-2),.074,.493,.184,.119,k.accent,k.WOOD,.008)
		if name=="Elm-2" or name=="Mill-1":
			for j in range(-2,3):
				if j==0 and name=="Mill-1":continue
				var x=j*1.886
				var y=(1.-absf(x)/(k.width+.49))*rise-.424
				k.box(x,y,.197,.169,.204,.421,LOG,k.WOOD,.01)
				k.box(x,y-.226,.043,.115,.282,.135,LOG,k.WOOD,.009)
	elif TRUSSES.has(name):
		var r=TRUSSES[name][0]
		var h=TRUSSES[name][1]
		var c="543220" if name in TIMBER else k.accent
		k.box(0,.382,.061,r*2.+.49,.216,.208,c,k.WOOD,.012)
		k.box(0,(h+.32)*.5,.073,.237,h-.18,.184,c,k.WOOD,.014)
		for s in [-1,1]:
			beam(k,.0,h,s*r,.382,.071,.172,c)
			if name in ["Six-1","Ridge-0"]:
				beam(k,.0,.382,s*r*.5,(h+.382)*.5,.067,.136,c)
			elif name=="Laurel-2":
				for j in range(1,4):
					var y=(1.-j*.21)*(h-.382)
					k.box(r*s*j*.21,.382+y*.5,.065,.119,y,.129,c,k.WOOD)
			else:beam(k,s*r*.4,.382,0,h,.061,.119,c)
			k.box(r*s,.374,.134,.253,.262,.231,LOG,k.WOOD,.011)
	else:
		var count=2 if name=="Laurel-4" else 1
		for i in count:
			var x=(i-(count-1)*.5)*1.67
			k.box(x,1.04,.044,1.241,.92,.144,k.trim,k.WOOD,.014)
			for j in 5:k.box(x,.765+.142*j,.129,1.05,.089,.057,k.accent,k.WOOD,.005)
		k.box(0,.241,.021,1.46*k.width,.152,.131,k.trim,k.WOOD,.012)

static func pier(k,x,side,half,length):
	if k.address in BRICK:
		var c="925441" if k.address!="Elm-0" else "7a7262"
		k.base(x,.444,0,.598,.888,.576,c,k.BRICK)
		k.box(x,.906,0,.684,.146,.676,"c6b7a2",k.STONE,.014)
		k.hit(x,1.69,0,.402,1.458,.402)
		if k.address in ["Oak-3","Mill-1"]:
			for s in [-1,1]:k.box(x+.179*s,1.672,0,.16,1.47,.266,k.trim,k.WOOD,.013)
		else:
			for j in 4:
				var d=.454-.054*j
				k.box(x,1.143+.365*j,0,d,.366,d,k.trim,k.WOOD,.009)
		k.box(x,2.341,0,.554,.163,.422,k.trim,k.WOOD,.016)
	elif k.address in TIMBER:
		k.base(x,.225,0,.508,.45,.489,"827564",k.STONE)
		k.base(x,1.436,0,.298,2.012,.296,LOG,k.WOOD)
		k.box(x,.489,0,.331,.132,.324,"46403d",k.METAL)
		beam(k,x,1.787,x-side*.836,2.487,0,.176,LOG)
	else:return false
	if half<2.:k.box(x,2.622,-length*.5,.204,.2,length+.175,k.trim,k.WOOD,.012)
	return true

extends "res://scenes/dev/art_direction/blockwork.gd"
## One indexed mesh per silhouette. Colour channels encode needle value, bark
## and local occlusion. UV.y measures height above the bottom of each bough.
var low:=0.
var depth:=1.

func pt(p:Vector3,n:Vector3,c:Color)->void:
	geo.set_uv(Vector2(0.,clampf((p.y-low)/depth,0.,1.)))
	super.pt(p,n,c)

func mass(x:float,y:float,z:float,w:float,h:float,d:float,value:float,bark:=false,lip:=0.)->void:
	low=y-h
	depth=h
	block(Vector3(x,y-h*.5,z),Vector3(w,h,d),Color(value,1. if bark else 0.,0.),Basis.IDENTITY,lip)

func grow(id:int,width:float,distant:=false)->ArrayMesh:
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed=311+73*id
	style=2
	var levels:=4+id%3
	var base:=6.7+.4*(id%2)
	var step:=(16.3-base)/float(levels-1)
	var broad:=rng.randf_range(3.62,4.38)
	mass(0.,9.7,0.,width,9.7,width,.81,true,0. if distant else .045)
	mass(0.,16.,0.,width*.7,7.,width*.7,.79,true)
	for i in range(0 if distant else 4):
		var a:=Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)
		mass(a.x*width*.48,1.52+.24*i,a.z*width*.48,width*.44,1.52+.24*i,width*.44,.68,true,.032)
	for tier in levels:
		var f:=float(tier)/(levels-1)
		var y:=base+tier*step
		var r:=broad*(1.-.63*f)
		var thick:=1.27-.54*f
		var value:=.61+.25*f
		if distant:
			# Same tier heights and spread. The small tips merge into two
			# bars beyond the clearing, where the mist hides individual twigs.
			mass(0.,y-.21,0.,1.93*r,thick,1.07*r,value)
			mass(0.,y-.27,0.,1.07*r,thick,1.93*r,value)
			mass(0.,y+.59,0.,.81*r,1.06,.81*r,value*.91)
			continue
		mass(0.,y,0.,1.32*r,thick*1.19,1.32*r,value)
		mass(0.,y+.65,0.,.81*r,1.03,.81*r,value*.89,false,.038)
		for turn in 4:
			var side:=Vector3.RIGHT.rotated(Vector3.UP,turn*PI*.5).round()
			var tangent:=side.cross(Vector3.UP)
			var spread:=rng.randf_range(.91,1.12)
			for j in range(-1,2):
				var end:=r*spread*(1. if j==0 else rng.randf_range(.72,.91))
				var length:=end-.48*r
				var w:=.445*r
				var axis:=side*(end-length*.5)+tangent*j*w
				var top:=y-rng.randf_range(.21,.48)-.13*absf(j)
				var drop:=thick*rng.randf_range(.78,1.24)
				var dims:=side.abs()*length+tangent.abs()*w
				mass(axis.x,top,axis.z,dims.x,drop,dims.z,value*rng.randf_range(.84,1.13))
				if j==0 or (tier<levels-1 and rng.randf()<.43):
					var tip:=axis+side*length*.52+tangent*w*.18
					var s:=w*rng.randf_range(.38,.61)
					mass(tip.x,top-.34,tip.z,s,drop*.92,s,value*.95)
	if distant:
		mass(0.,18.39,0.,.79,1.62,.79,.89)
	else:
		mass(0.,17.67,0.,.87,1.25,.87,.84,false,.043)
		mass(0.,18.39,0.,.48,.78,.48,.95,false,.035)
	geo.index()
	return geo.commit()

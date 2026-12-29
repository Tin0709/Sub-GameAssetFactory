extends RefCounted
## Individual planting plans. Positive and negative signs denote street-facing
## foundation beds on the right or left. A zero leaves the whole lawn open.
const SOURCE="../../world/front_garden.gd::"
const BEDS={
	"Mill-0":-3,"Mill-2":2,"Mill-3":1,"Mill-4":-4,
	"Laurel-1":-1,"Laurel-2":4,"Laurel-3":-2,"Laurel-4":3,
	"Elm-1":-1,"Elm-3":-2,"Elm-4":3,"Elm-6":-4,"Elm-7":2,"Elm-8":-3,
	"Ridge-1":2,"Ridge-2":-1,"Ridge-5":-4,"Ridge-6":-2,"Ridge-7":3,
	"Oak-1":-3,"Oak-2":1,"Oak-4":-1,"Oak-6":-2,
	"Park-1":2,"Park-2":4,"Park-4":-1,"Six-1":3,"Six-2":-2,"Six-3":-4}
const BASKETS={"Mill-1":[-1],"Laurel-0":[1],"Elm-0":[-1,1],"Elm-2":[1],
	"Elm-5":[-1],"Elm-9":[1],"Ridge-0":[-1],"Ridge-3":[-1,1],"Ridge-4":[1],
	"Oak-3":[-1],"Oak-4":[1],"Oak-5":[-1,1],"Park-3":[1],"Six-4":[-1]}
const CLAY=["Elm-0","Elm-1","Laurel-0","Laurel-1","Oak-3","Oak-4","Park-1","Mill-2","Ridge-2","Six-1"]
const FLAGS=["Elm-2","Elm-5","Oak-6","Laurel-4","Park-2","Ridge-3","Ridge-7","Mill-4","Six-3"]

static func path(k,face):
	var run=11.-face
	if k.address in CLAY:
		for side in [-1,1]:
			k.box(k.entrance+.812*side,-.053,face+run*.5,.14,.135,run-.018,"935340",k.BRICK,.008)
		var n=ceili(run/.42)
		for i in n:
			k.box(k.entrance,-.059,face+run*(i+.5)/n,1.474,.139,run/n-.012,"bc7d55" if i%3 else "b17650",k.BRICK,.008)
	elif k.address in FLAGS:
		for i in 5:
			var left=[.87,1.17,.66,1.04,.74][i]
			var z=face+run*(i+.5)/5.
			k.box(k.entrance-.872+left*.5,-.059,z,left,.137,run*.2-.026,"aba18c",k.STONE,.012)
			k.box(k.entrance+left*.5+.013,-.059,z,1.718-left,.137,run*.2-.026,"8f8d81",k.STONE,.012)
	else:
		for j in 4:
			k.box(k.entrance,-.065,face+(j+.5)*run/4.,1.77,.137,run/4.-.022,"c3b598",k.STONE,.006)

static func plant(k):
	k.layer="outside"
	var p=k.spec[6]
	if k.address in BEDS:
		var code=BEDS[k.address]
		var side=signi(code)
		var slot=k.window_spans[side]
		var start=p[1 if side==1 else 0]+.47
		var end=k.width-.51
		var x=side*(start+end)*.5
		var z=slot[2]+.563
		k.at(x,0.,z)
		var kind=absi(code)
		k.tag_item("front_border","Bồn cây trước nhà","decor","border",str(kind),SOURCE+"plant","Sân trước")
		var w=end-start
		k.box(0,-.045,0,w,.168,.921,"634931",k.TAR)
		var edging=k.BRICK if kind==1 else k.WOOD if kind==2 else k.STONE
		var hue=["","9e6142","97724e","a29b80","7b775e"][kind]
		if kind!=4:
			for s in [-1,1]:
				k.box(s*(w*.5-.058),.068,0,.116,.195,.97,hue,edging,.01)
				k.box(0,.066,s*.427,w-.233,.19,.113,hue,edging,.01)
		var count=roundi(w/.875)
		for j in count:
			var span=(w-.156)/count
			var u=span*(j+.5-count*.5)
			var h=.53+sin(j*2.49+kind)*.115
			if kind==1:h=.723
			if kind==4:h+=.47 if j==0 else -.14
			if k.leaf_trays:
				# Keep soil, rim and dark low growth in the tagged object.
				# The outer leaves stream in the existing meadow batches.
				var foot=Vector3(x+u,.039,z)
				var crown=clampf(span*.998,.68,.91)
				var yaw=((j+kind)%4)*PI*.5
				ground_leaves(k,u,span,j+kind)
				k.tray_planting.append([foot,-2,crown,yaw,h+.12])
				k.tray_planting.append([foot+Vector3(.129,0,.23),-1,.54,yaw+.42,.39])
				if kind in [2,3] and (j%3!=1 or count<3):
					for side_shoot in [-1,1]:
						var tip=foot+Vector3(side_shoot*.044,0,.047)
						var turn=side_shoot*PI*.5
						if kind==3:
							var centre=Vector3(x,.039,z)
							var fit=fit_daisy(k.transform.translated_local(centre),tip-centre,turn,w*.5-.116)
							tip=centre+fit[0]
							turn=fit[1]
						k.tray_planting.append([tip,0 if kind==2 else 2,h+.203+side_shoot*.066,turn])
				continue
			k.box(u,h*.5,.0,span*.875,h,.602,"3e592e" if kind!=4 else "354e37",0)
			k.box(u+.083,h*.74,.057,span*.716,h*.697,.687,"607c3e" if kind!=4 else "426344",0)
			k.box(u-.115,h*.84,-.044,span*.494,h*.593,.604,"748646" if kind!=4 else "597348",0)
			if kind in [2,3]:blooms(k,u,h,.17,"dd8d89" if kind==2 else "ece1b7",j)
			if kind==4 and j==0:k.box(u,1.065,0,span*.51,.632,.47,"487344",0)
		k.end_item()
	for side in BASKETS.get(k.address,[]):
		var reach=p[1 if side==1 else 0]
		var x=side*(reach-.69 if reach>2. else reach-.026)
		k.at(x,0.,k.depth+p[2]+.235)
		k.tag_item("porch_basket","Giỏ hoa hiên nhà","decor","basket"+str(side),"ivy",SOURCE+"plant","Hiên")
		k.box(0,2.516,-.2,.058,.052,.468,k.IRON,k.METAL)
		for s in [-1,1]:
			k.box(s*.11,2.284,0,.024,.459,.028,k.IRON,k.METAL)
		k.box(0,2.485,0,.251,.041,.039,k.IRON,k.METAL)
		k.box(0,1.937,0,.363,.245,.339,"a34e34",k.CHINA,.03)
		k.box(0,2.027,0,.423,.072,.395,"bf6b46",k.CHINA)
		hanging_leaves(k,side)
		k.end_item()
	k.at(0,0,0)

# Keep decorations in the existing exterior batch and cutaway group.
# Short overlapping steps break up the straight edge under the tall stems.
const PIXEL:=1./16.
static func ground_leaves(k,x,span,phase):
	var side=1 if phase%2 else -1
	var width=clampi(roundi(span*.70/PIXEL),7,10)*PIXEL
	k.box(x,.132,0,width,3*PIXEL,5*PIXEL,"324c2c")
	k.box(x-side*PIXEL,.255,-PIXEL,width-3*PIXEL,2*PIXEL,4*PIXEL,"4f7137")
	k.box(x+side*2*PIXEL,.227,2*PIXEL,4*PIXEL,PIXEL,3*PIXEL,"60803c")
	k.box(x-side*2*PIXEL,.176,3*PIXEL,3*PIXEL,2*PIXEL,2*PIXEL,"425f32")
	k.box(x+side*PIXEL,.308,-PIXEL,2*PIXEL,PIXEL,2*PIXEL,"749047")

static func hanging_leaves(k,side):
	k.box(0,2.114,0,8*PIXEL,2*PIXEL,6*PIXEL,"425d31")
	for i in 3:
		var x=(i-1)*3*PIXEL*side
		var rise=[0,1,-1][i]*PIXEL
		var z=(2 if i==1 else 3)*PIXEL
		k.box(x,2.092+rise,z,2*PIXEL,4*PIXEL,2*PIXEL,"62853b")
		k.box(x+side*PIXEL,1.984+rise,z+PIXEL,2*PIXEL,2*PIXEL,PIXEL,"426330")
		k.box(x-side*PIXEL,2.175+rise*.48,z-PIXEL,2*PIXEL,PIXEL,2*PIXEL,"849c48")
		# Square petals folded around a raised centre.
		var y=2.213+rise
		var tone="f5c264" if i==0 else "e87965" if side>0 else "efbfbd"
		k.box(x,y,z,2.6*PIXEL,PIXEL,PIXEL,tone)
		k.box(x,y+.012,z,PIXEL,PIXEL,2.6*PIXEL,tone)
		k.box(x,y+.042,z,PIXEL,.6*PIXEL,PIXEL,"ffdf83")

# At 59 cm high the white cluster's feet span [-.196,.269] x
# [-.312,.390] m. Try the original then mirrored orientation before
# turning across the strip. Evaluate on the actual contact texel.
static func fit_daisy(frame:Transform3D,tip:Vector3,yaw:float,edge:float)->Array:
	var inverse:=frame.affine_inverse()
	for turn in [yaw,-yaw,0.,PI]:
		var across=turn==0. or turn==PI
		var offset:=tip
		if across:offset.z=-.039 if turn==0. else .039
		var q:=inverse*preload("yard_borders.gd").soil_texel(frame*offset)
		# Opposite corners bound both axes at quarter turns.
		var lo:=Vector3(-.196,0,-.312).rotated(Vector3.UP,turn)
		var hi:=Vector3(.269,0,.390).rotated(Vector3.UP,turn)
		var reach:=(q+lo).abs().max((q+hi).abs())
		if reach.x<=edge and reach.z<=.3705:return [offset,turn]
	# No orientation fits at this anchor. Point the short side outwards
	# and reserve half a texel diagonally for the final snap.
	var limit:=edge-.312-.045
	return [Vector3(clampf(tip.x,-limit,limit),0,tip.z),-signf(tip.x)*PI*.5]

static func blooms(k,x,h,z,tone,phase):
	for i in 4:
		var u=x+(i-1.5)*.131
		var y=h+.047+.056*sin(phase+i*1.43)
		k.box(u,y+.031,z+.134*(i%2),.152,.144,.16,tone if i%3 else "f4c776",k.CLOTH)

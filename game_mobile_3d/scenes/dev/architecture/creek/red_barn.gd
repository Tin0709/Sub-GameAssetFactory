extends "res://scenes/dev/architecture/creek/farm_kit.gd"
# 1940 hay and feed barn. Four five-metre bays, an open drive and rear mow.
func build(index:int):
	name="Holloway Red Barn"
	prepare_lot(index,7.35,10.)
	layer="walls"
	at(0,0,0)
	box(0,-.102,0,14.991,.218,20.31,"938576",STONE)
	for s in [-1,1]:
		at(s*7.35,0,0,90*s)
		base(0,.262,0,20.36,.524,.339,"978b78",STONE)
		for j in 4:
			var x=j*5.-7.5
			base(x,1.019,0,5.,.99,.27,BARN,WOOD,0.)
			box(x,4.474,0,5.,1.633,.27,BARN,WOOD)
			for k in [-1,1]:
				base(x+k*1.876,2.586,0,1.248,2.144,.27,BARN,WOOD,0.)
				box(x+k*1.312,2.59,.15,.145,2.337,.174,IVORY,WOOD)
			for y in [1.518,3.64]:box(x,y,.151,2.762,.143,.147,IVORY,WOOD)
			for k in 7:box(x+(k-3)*.337,2.577,0,.223,2.126,.14,OAK,WOOD)
			hit(x,1.956,0,2.51,1.08,.174)
		at(0,0,s*10.,0. if s>0 else 180.)
		for k in [-1,1]:
			base(k*4.944,2.61,0,5.13,5.22,.318,BARN,WOOD,0.)
			box(k*4.944,.27,.106,5.117,.54,.211,"a79b85",STONE)
			box(k*7.319,2.64,.138,.338,5.28,.369,IVORY,WOOD)
			box(k*2.4,2.089,.141,.285,4.178,.491,IVORY,WOOD)
			box(k*1.893,4.67,0,1.03,1.1,.315,BARN,WOOD)
		var clear=4.131 if s==1 else 2.89
		box(0,(clear+4.262)*.5,0,4.778,4.262-clear,.309,BARN,WOOD)
		box(0,clear,.138,5.071,.289,.45,IVORY,WOOD)
		box(0,clear+.215,.407,10.69,.113,.132,IRON,METAL)
		var hold=frame
		for k in [-1,1]:
			var slip=s==1 and k==1
			if slip:layer="slide"
			frame=hold.translated_local(Vector3(k*3.682,0,.336))
			box(0,clear*.49,0,2.449,clear*.98,.193,SHADE,WOOD)
			for q in [-1,1]:
				box(q*1.129,clear*.49,.12,.137,clear*.978,.097,IVORY,WOOD)
				box(0,clear*(.487+q*.448),.12,2.219,.168,.096,IVORY,WOOD)
				box(q*.81,clear+.058,.136,.12,.351,.08,IRON,METAL)
				box(-k*.978,1.12+q*.142,.13,.067,.067,.093,INK,METAL)
			beam(Vector3(-1.074,.172,.124),Vector3(1.074,clear-.218,.124),.109,IVORY)
			beam(Vector3(1.074,.172,.123),Vector3(-1.074,clear-.218,.123),.111,IVORY)
			box(-k*.978,1.12,.211,.097,.381,.104,INK,METAL)
			layer="walls"
	at(0,0,0)
	for z in [-9.69,-5.,0.,5.,9.69]:
		for s in [-1,1]:
			layer="walls"
			for x in [3.42,7.038]:
				base(s*x,2.61,z,.32,5.22,.324,OAK,WOOD)
				box(s*x,.211,z,.429,.422,.43,"978b78",STONE)
			layer="roof"
			var tie=5.684 if z==-5. else 5.024
			beam(Vector3(s*3.42,3.299,z),Vector3(s*1.924,tie,z),.236,PINE)
			beam(Vector3(s*3.42,3.299,z),Vector3(s*5.139,tie,z),.236,PINE)
		if z==-5.:
			box(0,5.694,z,13.86,.329,.354,OAK,WOOD)
			for x in [-3.42,3.42]:
				box(x,5.425,z,.28,.727,.28,OAK,WOOD)
		else:box(0,5.078,z,14.342,.329,.354,OAK,WOOD)
	for s in [-1,1]:
		for x in [3.42,7.036]:box(x*s,5.297,0,.331,.197,20.14,PINE,WOOD)
	layer="walls"
	mow()
	gambrel()
	store()
	layer="yard"
	at(0,0,0)
	for j in 3:
		at(9.618,-.09,2.+j*1.431,90)
		bale("field"+str(j),true)
	layer="wear"
	at(0,0,0)
	beam(Vector3(7.1,5.228,7.477),Vector3(5.401,4.124,7.477),.19,HONEY)
	beam(Vector3(6.766,0.,7.433),Vector3(5.46,4.171,7.477),.143,OAK)
	for j in 3:
		frame=Transform3D(Basis(Vector3.UP,-.67+.19*j),Vector3(5.796,.0585+.103*j,6.399))
		box(0,0,0,2.051,.103,.434,ROOFING,METAL)
	at(6.654,0,9.23)
	for j in 4:
		frame=Transform3D(Basis(Vector3.UP,j*.346),Vector3(5.409,.078+.142*j,8.739))
		box(0,0,0,1.988,.142,.376,SHADE,WOOD)
	layer="story"
	at(-3.91,0,7.572,-23.)
	box(0,.298,0,1.031,.595,.819,STRAW,360*32+CLOTH)
	finish_lot(true)
	high_field=field
	upper.set_shader_parameter("loft",true)
	cover.setup(mat,[layers.crown])
	rooms=[[Rect2(-7.3,-10.,14.6,7.4),1,"Gác cỏ"],[Rect2(-7.3,-10.,14.6,20.),0,"Kho nông trại"]]
	stops=[["Cửa trượt",0,13.],["Lối xe",0,4.],["Cám",-3.972,6.],["Xưởng",4.91,2.],["Thang",-5.59,3.8],["Gác cỏ",-5.59,-4.,H],["Cửa sau",0,-12.],["Bờ ruộng",9.41,7.]]
	shots=[["Chuồng đỏ",14.,1.58,29.84,0,4.421,2.65],["Lối xe",.87,1.551,9.279,-1.,2.318,-4.134],
		["Thang",-4.121,1.631,5.78,-5.512,2.183,.3],["Gác cỏ",-4.972,4.709,-6.344,.47,4.128,-7.624],
		["Vì kèo",1.024,4.883,-3.098,-.41,5.121,6.709],["Bàn dụng cụ",4.247,1.727,2.987,6.512,1.247,1.062],
		["Kho cám",-4.121,1.57,5.879,-6.097,.873,7.84],["Sân sau",-12.529,2.05,-24.903,0,4.,-6.],
		["Gió qua nan",1.289,1.579,4.855,5.957,1.53,1.128],["Góc hỏng",4.426,1.565,5.521,5.905,6.312,7.312],
		["Từ hàng rào",-11.615,1.526,27.232,0,3.12,5.05],["Hồi mái",6.706,7.122,19.292,0,6.,9.5],
		["Lối vào trại",-21.237,1.52,38.016,-10.71,2.216,12.49],["Sau dãy cột",-2.627,1.837,-2.268,.792,.814,4.103]]

func mow():
	stairs(-5.59)
	layer="up"
	at(0,0,0)
	base(0,H-.112,-6.205,14.344,.224,7.21,HONEY,WOOD)
	for x in [-7.,-3.416,3.416,7.]:box(x,2.875,-6.183,.26,.263,7.183,OAK,WOOD)
	for z in [-9.66,-5.,-2.767]:box(0,2.847,z,14.328,.27,.27,OAK,WOOD)
	# Both sides of the stair landing need a guard. Derive rails and collider from the same ends.
	for run in [[-4.754,7.104,11],[-7.104,-6.426,1]]:
		var centre:float=(run[0]+run[1])*.5
		var span:float=run[1]-run[0]+.116
		for j in run[2]+1:box(lerpf(run[0],run[1],float(j)/run[2]),H+.533,-2.687,.116,1.066,.133,OAK,WOOD)
		for y in [H+.543,H+1.037]:box(centre,y,-2.687,span,.152,.156,PINE,WOOD)
		hit(centre,H+.5,-2.687,span,1.,.18)
	for i in 5:
		for j in (2 if i%2==0 else 1):
			at(-2.09+1.32*i,H+j*.64,-8.724)
			bale("loft"+str(i,"-",j))
	for j in 3:
		at(5.56,H,-4.079-j*1.422)
		bale("row"+str(j))

func gambrel():
	layer="roof"
	at(0,0,0)
	for side in [-1.,1.]:
		for j in 15:
			var x=side*(7.25-j*.5)
			var y=5.27+min(j,5)*.664+max(j-5,0)*.216
			var thick=.729 if j<5 else .287
			if side>0 and j in [2,3,4]:
				box(x,y+thick*.5,-2.704,.5,thick,15.972,ROOFING,METAL)
				layer="crown"
				box(x,y+thick*.5,7.324,.5,thick,4.084,ROOFING,METAL)
				layer="roof"
				box(x,y+thick*.5,10.028,.5,thick,1.324,ROOFING,METAL)
			else:box(x,y+thick*.5,0,.5,thick,21.38,ROOFING,METAL)
			for s in [-1,1]:
				var sill=7.915 if j>=12 else 5.218
				if y>sill:box(x,(y+sill)*.5,s*10.,.5,y-sill,.308,BARN,WOOD)
				box(x,y+.074,s*10.633,.5,thick,.164,IVORY,WOOD)
		for s in [-1,1]:
			box(side*1.45,6.083,s*10.116,.162,3.796,.233,IVORY,WOOD)
			box(side*1.112,9.,s*10.19,.327,.82,.104,BARN,WOOD)
		for z in [-9.698,-5.,0.,5.,9.698]:
			beam(Vector3(side*7.101,5.198,z),Vector3(side*4.752,8.174,z),.264,PINE)
			beam(Vector3(side*4.752,8.174,z),Vector3(0,10.212,z),.253,PINE)
			beam(Vector3(side*3.421,5.19,z),Vector3(side*4.753,8.139,z),.201,OAK)
		box(side*4.768,8.164,0,.277,.289,19.89,OAK,WOOD)
	for s in [-1,1]:
		box(0,7.916,10.132*s,3.257,.22,.244,IVORY,WOOD)
		box(0,4.351,10.132*s,3.062,.181,.236,IVORY,WOOD)
		box(0,8.973,s*10.167,1.417,.962,.124,IRON,METAL)
		for j in 5:box(0,8.606+j*.182,s*10.261,1.482,.097,.132,PINE,WOOD)
	box(0,10.791,0,.476,.224,21.48,STEEL,METAL)
	box(0,10.442,0,.295,.599,19.923,OAK,WOOD)
	for z in [0.,5.]:pendant(0,4.532,z,4.98)
	pendant(0,2.491,-5.,2.776)
	pendant(0,8.102,-5.,10.18)

func store():
	layer="decor"
	at(6.592,0,1.75,-90)
	bench("barn")
	for j in 4:
		at(-6.144+j%2*.71,0,7.367+floor(j*.5)*.611,180)
		feed(str(j))
	for j in 3:
		at(5.61,.593*(j/2),-6.968+j%2*.828)
		crate(str(j))
	at(-5.231,0,-6.498)
	barrel("rear")
	at(-6.737,0,8.802,90)
	tag_item("hayfork","Dụng cụ và dây thừng","utility","west","oak","red_barn.gd::store")
	box(.605,.183,0,1.643,.366,.493,CEDAR,WOOD)
	box(.605,1.162,0,1.635,.118,.229,PINE,WOOD)
	for j in 10:
		var a=TAU*j/10.
		beam(Vector3(1.188+.198*cos(a),.866+.356*sin(a),.14),Vector3(1.188+.198*cos(a+.628),.866+.356*sin(a+.628),.14),.067,"d2aa68",CLOTH)
	for j in 3:
		box(.31*j,.909,0,.084,1.818,.088,HONEY,print_face(61,WOOD,Faces.WRAP))
		if j==1:sculpt(Form.AXE,.369,1.882,0,.282,.317,.112,STEEL,print_face(82,METAL,Faces.PAIR))
		else:
			box(.31*j,1.791,0,.215,.071,.102,STEEL,print_face(81,METAL))
			for k in [-1,0,1]:box(.31*j+k*.09,1.959,0,.032,.287,.042,STEEL,METAL)
	end_item()
	layer="walls"
	at(0,0,10.531)
	box(0,4.198,0,.548,.125,.45,STEEL,METAL)
	box(0,4.069,0,.276,.195,.263,BULB,CHINA,.034,1.6)
	emitter(0,3.894,.087,5.3,1.228,3)

func damage(on:bool):
	layers.crown.visible=not on
	layers.slide.position=Vector3(-.944,-.034,.012) if on else Vector3.ZERO

func condition(value:bool):
	super.condition(value)
	if layers.has("crown"):damage(value)

func sun_patch(focus,eye,lens,sun):
	var d=position.distance_to(eye if lens==2 or lens==3 else focus)
	param("parish_sun",sun)
	param("glass_gain",1.-smoothstep(22.,39.,d) if shafts and lens!=0 else 0.)

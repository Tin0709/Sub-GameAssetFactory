extends "res://scenes/dev/architecture/creek/farm_kit.gd"
# Former tobacco drying shed, converted to equipment storage. Local +Z is downhill.
const OLD="6d5040"
const ASH="95816a"
const SOURCE="mercer.gd::"
func build(index):
	name="Old Mercer Barn"
	prepare_lot(index,5.5,7.)
	layer="walls"
	at(0,0,0)
	box(0,-.13,0,11.556,.276,14.441,"797062",STONE)
	for s in [-1,1]:
		base(s*5.5,.247,0,.383,.483,14.21,"948778",STONE)
		for j in 37:
			var z=-6.814+j*.378
			if s==1 and z>1. and z<5.2 and j%3:continue
			var h=3.02+.11*cos(j*2.)-(.94 if j in [6,8,22] else 0.)
			box(s*5.485,3.492-h*.5,z,.144,h,.363,[OLD,ASH,"846d51","806349"][j%4],WOOD,0.,0.,true)
		# Nailers sit behind the siding. Leave the collapsed bay open.
		if s<0:box(-5.37,3.382,0,.131,.176,14.03,OLD,WOOD)
		else:
			box(5.37,3.382,-3.058,.131,.176,7.91,ASH,WOOD)
			box(5.37,3.382,6.081,.131,.176,1.96,OLD,WOOD)
			beam(Vector3(5.366,3.39,.61),Vector3(5.366,3.39,5.349),.128,ASH)
		for z in [-6.83,-3.44,0.,3.44,6.83]:
			var bad=s==1 and z==3.44
			base(s*5.22,1.19 if bad else 1.84,z,.31,2.38 if bad else 3.68,.318,OLD,WOOD)
			box(s*5.22,.277,z,.472,.54,.466,"767568",STONE)
		at(0,0,s*7.)
		for j in 29:
			var x=(j-14)*.379
			if absf(x)<1.78 and s>0:continue
			var h=6.096-.456*absf(x)
			if j%11!=1:box(x,h*.5,0,.363,h,.182,ASH if j%4 else OLD,WOOD,0.,0.,true)
		for j in [-1.,1.]:
			base(3.65*j,1.269,0,3.56,2.541,.103,OLD,WOOD)
			box(1.78*j,1.752,0,.238,3.51,.331,OLD,WOOD)
		box(0,3.496,0,11.38,.277,.32,OLD,WOOD)
		at(0,0,0)
	base(0,1.413,-6.89,3.811,2.831,.13,OLD,WOOD)
	box(0,3.586,7.237,7.61,.135,.158,IRON,METAL)
	box(-3.357,3.357,7.237,.148,.508,.114,IRON,METAL)
	at(-2.363,0,7.258)
	frame=frame.translated_local(Vector3(0,1.702,0)).rotated_local(Vector3.BACK,-.167)
	base(0,0,0,2.576,2.95,.188,"75402b",WOOD)
	for j in [-1,1]:box(0,1.232*j,.119,2.588,.186,.097,ASH,WOOD)
	beam(Vector3(-1.161,-1.173,.127),Vector3(1.16,1.155,.127),.144,ASH)
	at(0,0,0)
	for j in 8:
		for s in [-1.,1.]:
			var x=(j+.5)*.217*s
			var h=6.12-.45*absf(x)-3.55
			box(x,3.55+h*.5,7.,.211,h,.163,OLD,WOOD)
	layer="roof"
	for z in [-6.83,-3.44,0.,3.44,6.83]:
		if z!=3.44:box(0,3.671,z,10.718,.281,.263,OLD,WOOD)
		else:box(-2.572,3.671,z,5.52,.281,.263,OLD,WOOD)
		for s in [-1.,1.]:
			if s>0 and z==3.44:continue
			beam(Vector3(0,6.113,z),Vector3(s*5.89,3.464,z),.251,ASH)
			beam(Vector3(s*5.22,2.45,z),Vector3(s*3.82,3.67,z),.172,OLD)
	box(0,6.12,0,.274,.241,14.77,OLD,WOOD)
	for s in [-1,1]:
		for j in 12:
			var x=(j+.5)*s*.51
			var h=6.379-absf(x)*.447
			var c=["635756","827771","674436","814e39"][j%4]
			if s>0 and j>=3 and j<=10:
				box(x,h,-3.76,.51,.238,7.637,c,METAL)
				box(x,h,6.518,.51,.238,2.119,c,METAL)
			else:box(x,h,0,.51,.238,15.174,c,METAL)
	box(-5.225,3.636,0,.306,.317,14.493,OLD,WOOD)
	box(5.225,3.636,-3.512,.306,.317,7.251,OLD,WOOD)
	box(5.225,3.636,6.107,.306,.317,1.94,OLD,WOOD)
	layer="walls"
	beam(Vector3(5.211,2.277,3.44),Vector3(2.29,.106,2.11),.224,OLD)
	beam(Vector3(5.21,3.61,.03),Vector3(5.211,2.277,3.44),.282,ASH)
	for i in 5:
		at(3.89,0,.776+i*.811,-17.+9.*i)
		box(0,.077,0,2.03,.148,.487,"825441",METAL)
		box(.22,.179,0,1.73,.058,.126,"6b4c31",WOOD)
	at(0,0,0)
	hit(3.809,.674,2.18,2.47,1.26,5.49)
	layer="yard"
	for i in 11:
		at(-5.66,0,i*.654-5.866)
		box(0,1.424-.537*cos(i),0,.243,1.22+.312*sin(i),.43,"60642d",12)
		box(0,.317,0,.366,.375,.776,"616a38",12)
	at(0,0,0)
	for i in 9:
		var x=-5.614
		var z=-5.12+i*.693
		var t=1.52+1.26*sin(i*.62)
		for k in 4:box(x-.071*(k%2),t+k*.225,z+.128*sin(k+i),.313,.36,.37,["465229","53602f","6a763a","828840"][k],12)
	for j in 6:
		at(-3.94+.347*j,0,4.77+.25*sin(j),-22.+j*5.)
		box(0,.074,0,.315,.114,2.93,ASH if j%2 else OLD,WOOD)
	at(-4.54,0,-4.52,90.)
	bench("loose")
	at(4.,0,-5.48,11.)
	barrel("tin")
	at(-4.07,-.011,-.454,24.)
	tag_item("plough","Cày kéo rỉ sét","utility","iron","two",SOURCE+"build")
	hit(0,.59,0,1.316,1.182,2.75)
	for s in [-1,1]:
		beam(Vector3(s*.561,.394,-1.202),Vector3(0,.595,1.422),.136,"864327",METAL)
		beam(Vector3(s*.442,1.469,-1.257),Vector3(s*.331,.452,-.226),.108,OLD)
		box(.435*s,.246,-.83,.212,.454,.646,"5a3f2e",METAL,.04)
	box(0,.478,-.13,1.216,.121,.165,IRON,METAL)
	end_item()
	at(2.994,0,-4.662,-17.)
	crate("merc")
	at(-8.,0,7.62)
	rails("lane",2)
	layer="wear"
	at(-6.4,0,8.29,18.)
	box(0,.121,0,2.67,.171,.149,ASH,WOOD)
	layer="story"
	at(-1.858,0,-3.533,-12.)
	tag_item("bivouac","Túi ngủ cũ","bedroom","north","olive",SOURCE+"build")
	box(0,.107,0,.91,.209,2.06,"535737",print_face(99,CLOTH,Faces.TOP),.054)
	box(0,.264,-.702,.895,.138,.526,"c5aa78",print_face(43,CLOTH,Faces.COVER),.041)
	end_item()
	at(.286,0,-2.952)
	for j in 8:box(.635*sin(j*PI/4),.139,.635*cos(j*PI/4),.311,.252,.341,"67625b",STONE,.033)
	box(0,.044,0,.863,.074,.897,"332b26",STONE)
	at(-1.22,-.011,-4.67,-14.)
	box(0,.162,0,.486,.286,.292,"70502e",WOOD,.04)
	box(0,.287,.04,.508,.071,.342,"936138",WOOD)
	for i in [-1,1]:box(i*.166,.187,.158,.046,.244,.026,"472a21",WOOD)
	box(.341,.043,.168,.218,.042,.27,"d0b587",CLOTH)
	for s in [-1,1]:
		at(.262,0,-2.947,39*s)
		box(0,.17+.064*s,0,1.031,.122,.145,"3d3028",WOOD)
	at(-1.17,0,-4.28)
	for j in 3:
		box(.204*j,.153,0,.143,.274,.136,STEEL,METAL)
		box(.204*j,.134,0,.15,.146,.144,IVORY if j else BARN,METAL)
	rooms=[[Rect2(-5.54,-7.,11.08,14.),0,"Kho Mercer"]]
	stops=[["Cửa sập",0,11.],["Nhà kho",0,3.75],["Cày",-2.25,.04],["Sạt mái",1.35,1.2],["Bếp nguội",0,-1.45],["Bàn",-2.44,-4.41],["Thùng",1.87,-4.71],["Bờ rào",-5.,8.12]]
	shots=[["Mercer",-9.41,4.48,16.71,0,2.831,1.84],["Lều tạm",.12,1.62,1.31,-.98,.36,-3.37],["Sập mái",.14,1.523,4.987,3.713,3.86,2.13],["Cày kéo",-1.695,1.723,2.393,-4.1,.677,.079],["Cửa gãy",4.672,1.517,12.34,-2.,1.68,7.08],["Vách dây leo",-8.442,1.38,-8.872,-5.287,1.74,1.729]]
	finish_lot(false)
	param("mercer",true)

func sun_patch(focus,eye,lens,sun):
	var d=global_position.distance_to(eye if lens==2 or lens==3 else focus)
	param("parish_sun",global_basis.inverse()*sun)
	param("glass_gain",1.-smoothstep(26.,42.,d) if shafts and lens!=0 else 0.)

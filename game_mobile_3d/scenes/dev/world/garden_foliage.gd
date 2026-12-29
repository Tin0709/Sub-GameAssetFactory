extends RefCounted
## Local garden silhouettes for a box builder. All dimensions in metres.
## The caller owns the soil, transform, material batch and collisions.

# Keep decorations in the existing exterior batch and cutaway group.
# Short overlapping steps break up the straight edge under the tall stems.
# Inset hidden backing faces by a few mm to avoid coincident surfaces.
const PIXEL:=1./16.
static func ground_leaves(k,x,span,phase):
	var side=1 if phase%2 else -1
	var width=clampi(roundi(span*.70/PIXEL),7,10)*PIXEL-.006
	k.box(x,.132,0,width,3*PIXEL,5*PIXEL,"324c2c")
	k.box(x-side*PIXEL,.255,-PIXEL,width-3*PIXEL,2*PIXEL,4*PIXEL,"4f7137")
	k.box(x+side*2*PIXEL,.227,2*PIXEL,4*PIXEL,PIXEL,3*PIXEL,"60803c")
	k.box(x-side*2*PIXEL,.176,3*PIXEL,3*PIXEL,2*PIXEL,2*PIXEL,"425f32")
	k.box(x+side*PIXEL,.308,-PIXEL,2*PIXEL,PIXEL,2*PIXEL,"749047")

static func hanging_leaves(k,side):
	k.box(0,2.114,0,8*PIXEL-.008,2*PIXEL,6*PIXEL-.008,"425d31")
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
		k.box(x,y+.042,z,PIXEL*.81,.6*PIXEL,PIXEL*.81,"ffdf83")

static func tomato(k,x,z,index):
	k.box(x,.764,z,PIXEL,1.125,PIXEL,"48602e")
	for n in 4:
		var side=1 if n%2==0 else -1
		var y=.45+4*PIXEL*n
		var bearing=(index+n)%3
		var shade=["568033","42692e","60893a"][bearing]
		# Stagger the blade and tip across the stake. Leave the fruit exposed.
		k.box(x+side*PIXEL,y,z,4*PIXEL,PIXEL,3*PIXEL,shade)
		k.box(x+side*3*PIXEL,y+.05,z-side*PIXEL,2*PIXEL,PIXEL,2*PIXEL,"88a84c")
		if bearing:
			var fruit=x+side*PIXEL
			k.box(fruit,y-.08,z+side*2*PIXEL,2*PIXEL,2*PIXEL,2*PIXEL,"c24225" if index%2 else "df8031")
			k.box(fruit,y+.009,z+side*1.75*PIXEL,PIXEL,PIXEL,PIXEL,"648038")

static func greens(k,x,z,index):
	var side=1 if index%2 else -1
	k.box(x,.29,z,5*PIXEL-.008,3*PIXEL,5*PIXEL,"41682e")
	for s in [-1,1]:
		k.box(x+s*2*PIXEL,.38,z,3*PIXEL,2*PIXEL,4*PIXEL,"59803b")
		k.box(x+s*side*PIXEL,.408,z+s*2*PIXEL,3*PIXEL,2*PIXEL,2*PIXEL,"779c42")
	k.box(x,.46,z,3*PIXEL,2*PIXEL,3*PIXEL,"97b653")

static func seedling(k,x,y,z):
	k.box(x,y+.35,z,PIXEL,.18,PIXEL,"506930")
	for s in [-1,1]:
		k.box(x+s*PIXEL,y+.40+.03*s,z,2*PIXEL,PIXEL,2*PIXEL,"96b24e" if s>0 else "60873c")

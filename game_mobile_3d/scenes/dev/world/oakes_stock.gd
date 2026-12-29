extends RefCounted
## Two reusable bushel crates on the Oakes counter. Only the crop is perishable.
static func build(k):
	var root=k.frame
	var shell=k.layer
	for side in [-1.,1.]:
		k.frame=root.translated_local(Vector3(.432*side,0.,0.))
		k.layer=shell
		k.box(0.,.016,0.,.74,.032,.55,"895832",k.WOOD)
		for s in [-1.,1.]:
			for end in [-1.,1.]:
				k.box(.345*s,.12,.25*end,.05,.24,.05,"966039",k.WOOD,.005,0.,true)
			for row in 2:
				var y=.069+.113*row
				k.box(0.,y,s*.29,.8,.093,.03,"c58e54" if row else "ae7441",k.WOOD,.004)
				k.box(s*.385,y,0.,.03,.093,.55,"b77f4d",k.WOOD,.004)
			k.box(s*.345,.19,.307,.016,.016,.006,k.IRON,k.METAL)
		k.layer="market"
		if side<0.:tomatoes(k)
		else:corn(k)
	k.frame=root
	k.layer=shell

static func tomatoes(k):
	# Packed lower tier is only visible between slats.
	k.box(0.,.098,0.,.64,.132,.486,"943522")
	var shades=["cf4326","b53022","e05a2c","bb3922","d74724"]
	for row in 4:
		for col in 5:
			var x=(col-2)*.128
			var z=(row-1.5)*.122
			var h=.107+.006*((col+row*2)%3)
			k.box(x,.163+h*.5,z,.124,h,.119,shades[(col+row*3)%5],k.BLOCK,.024)
			if (col+row)%2==0:k.box(x+.008,.168+h,z,.055,.017,.042,"50652c")
	for i in 3:
		var x=(i-1)*.137
		var z=-.044 if i!=1 else .041
		k.box(x,.326,z,.123,.108,.121,shades[i],k.BLOCK,.025)
		k.box(x,.384,z,.045,.018,.06,"647535")

static func corn(k):
	k.box(0.,.113,0.,.636,.162,.492,"5b712d")
	for row in 6:
		var z=(row-2.5)*.082
		for s in [-1.,1.]:
			var x=s*.164
			var y=.229+.006*((row+int(s)+1)%3)
			# Butt ends face the uprights. Split husks reveal the kernels.
			k.box(x,y,z,.309,.078,.079,"83963c" if row%2 else "678337",k.BLOCK,.009)
			k.box(x-s*.038,y+.039,z,.22,.048,.056,"f1bd3b" if row%3 else "efcb58",k.BLOCK,.009)
			k.box(x+s*.078,y+.047,z+.013,.105,.031,.041,"9caf4d",k.BLOCK,.005)

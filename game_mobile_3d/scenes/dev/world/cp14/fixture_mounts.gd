extends RefCounted
## Mounts for the CP14 furniture kit. Emit inside each original catalog
## item, before end_item closes its mesh ranges. No new slots, bodies or
## nodes. The originals remain available to the standalone building labs.
static func kitchen_back(k,prior):
	# Unit depth is measured from the worktop frame, not from the wall
	# centre. The inner plaster face is 165.5 mm in from the facade axis.
	var side=absf(k.frame.basis.z.x)>.9
	var gap=k.width-absf(k.frame.origin.x) if side else k.depth-absf(k.frame.origin.z)
	return maxf(prior,gap-.1655)

static func fix(k):
	var id=k.tagged.id
	match id:
		"creek.sink_valance":
			var back=kitchen_back(k,.4585)
			for s in [-1,1]:
				k.box(.226+s*.742,2.637,-(back+.433)*.5,.056,.056,back-.433,k.IRON,k.METAL)
		"creek.mirror":
			if k.address=="Oak-4":k.box(0,1.891,-.479,.712,.988,.041,k.CEDAR,k.WOOD)
		"creek.bobbins":
			for j in 4:k.box((j-1.5)*.116,.871,0,.066,.028,.069,k.HONEY,k.WOOD)
		"creek.wall_sampler":
			for s in [-1.,1.]:k.box(.812*s,2.349,.007,.102,.102,.047,k.CEDAR,k.WOOD)
		"creek.star_sampler":
			for s in [-1.,1.]:k.box(.788*s,.736,-.048,.078,.077,.069,k.CEDAR,k.WOOD)
		"creek.star_top":
			k.box(1.13,.149,.319,.36,.013,.382,k.LINEN,k.CLOTH)
		"creek.creek_sheet":
			# Hold the folded map off the wall, on two narrow battens.
			for s in [-1.,1.]:k.box(s*.759,0.,-.002,.107,1.129,.026,k.HONEY,k.WOOD)
			for i in [1,5,9,13]:
				k.box((i-7.5)*.109,.162+roundi(sin(.58*i)*2.)*.077,.131,.028,.029,.029,k.IRON,k.METAL)
		"creek.turntable":
			for s in [-1.,1.]:k.box(.102+s*.23,.004,0,.089,.017,.35,k.IRON,k.METAL)
		"creek.portable_type":
			k.box(0,.156,.069,.558,.02,.065,k.IRON,k.METAL)
		"creek.pennant":
			# Rod mounts, lacing and numbered cloth substrate.
			for s in [-1,1]:k.box(-.68,2.+s*.31,.009,.084,.058,.035,k.CEDAR,k.WOOD)
			k.box(-.619,2.,.05,.043,.479,.021,k.CORD,k.CLOTH)
			k.box(-.314,2.,.075,.392,.247,.016,preload("../junior.gd").ROOMS[k.address][3],k.CLOTH)
		"creek.school_art":
			# Original paper collage. Add a backing strip, tacks and a
			# shallow raised layer under the paper, never across the face.
			k.box(0,1.921,.009,1.185,.891,.031,k.CORD,k.WOOD)
			for s in [-1.,1.]:k.box(s*.537,2.306,.071,.021,.023,.043,k.IRON,k.METAL)
			if k.tagged.variant=="orbit":
				k.box(.286,1.99,.105,.079,.051,.063,k.CORD,k.CLOTH)
			else:
				k.box(0,1.67,.08,1.105,.211,.015,k.MOSS,k.CLOTH)
				if k.tagged.variant=="barn":k.box(-.377,1.852,.091,.04,.138,.036,k.CORD,k.CLOTH)
				else:
					for i in 5:k.box((i-2)*.209,1.714,.097,.025,.073,.036,"46704d",k.CLOTH)

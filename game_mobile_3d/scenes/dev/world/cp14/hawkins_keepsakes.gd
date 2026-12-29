extends RefCounted
## CP14 Hawkins. The family built a backyard stage, and stays up late
## at the telescope. Keep wall-mounted details inside the streamed batches.
static func fit(k):
	var old=k.frame
	var layer=k.layer
	k.layer="decor_up"
	# Stitched bedside banner, facing away from the bright west window.
	k.at(-4.34,k.H+1.963,-.081,180.)
	k.box(0,0,.027,1.46,.931,.054,"284563",k.CLOTH)
	k.box(0,.487,.043,1.63,.061,.086,k.HONEY,k.WOOD)
	for x in [-.612,.612]:
		k.box(x,.451,.096,.097,.18,.02,k.LINEN,k.CLOTH)
		k.box(x,-.502,.031,.081,.106,.046,"c88946",k.CLOTH)
	k.box(0,-.39,.059,1.46,.037,.01,"bd8044",k.CLOTH)
	# Six steps in the crescent silhouette, on the garden pixel grid.
	for row in [[0,4,1],[1,2,2],[2,1,3],[3,0,4],[4,0,6],[5,1,6],[6,2,4]]:
		var u=.056
		k.box((row[1]+row[2]*.5-9.)*u,(3.63-row[0])*u,.06,row[2]*u,u,.012,"ffcf64",k.CLOTH)
	for star in [[-.026,.216],[.21,-.146],[.464,.116],[-.55,-.17]]:
		k.box(star[0],star[1],.06,.168,.056,.012,k.LINEN,k.CLOTH)
		for side in [-1.,1.]:k.box(star[0],star[1]+side*.056,.06,.056,.056,.012,k.LINEN,k.CLOTH)
	# Corkboard above the CRT. Pinned observing notes and two instant prints.
	k.at(3.882,k.H+1.979,-.081,180.)
	k.box(0,0,.03,1.839,.859,.06,k.WALNUT,k.WOOD)
	k.box(0,0,.065,1.733,.754,.01,"ac7046",k.CLOTH)
	for i in 4:
		var x=(i-1.5)*.395
		var y=[.073,-.045,.02,.09][i]
		k.box(x,y,.076,.339,.433,.012,k.LINEN if i!=2 else "efdf98",k.CLOTH)
		k.box(x,y+.178,.095,.041,.041,.026,k.WINE,k.PLASTIC)
		if i in [1,2]:
			for j in 3:k.box(x-.02,y+.081-.074*j,.085,.237-.032*j,.025,.006,"856353",k.CLOTH)
		else:
			k.box(x,y+.008,.085,.281,.253,.006,"324c65",k.CLOTH)
			k.box(x+.034,y+.024,.091,.119,.119,.006,"d79349" if i else "e9e1ca",k.CLOTH)
	k.layer="decor"
	# One short kitchen shelf on solid wall between the two east windows.
	k.at(5.3345,1.612,.377,-90.)
	k.box(0,0,.182,1.53,.091,.364,k.CEDAR,k.WOOD,.008)
	for s in [-1,1]:k.box(s*.54,-.149,.071,.113,.207,.142,k.WALNUT,k.WOOD)
	for i in 4:
		var x=(i-1.5)*.341
		var h=[.368,.276,.326,.246][i]
		k.box(x,.0455+h*.5,.166,.244,h,.238,["79613e","ba6142","9c773f","757844"][i],k.CHINA,.014)
		k.box(x,h+.0745,.166,.263,.058,.256,"e6cb9a",k.METAL)
		k.box(x,h*.52+.046,.29,.145,.095,.01,k.LINEN,k.CLOTH)
	k.frame=old
	k.layer=layer

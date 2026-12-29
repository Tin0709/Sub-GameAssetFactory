extends RefCounted
## Shallow fittings & woven pieces. The caller supplies an actual wall face
## in house space. All depths measured into the room, clear of the jambs.
## No new interaction IDs or independent nodes. Furniture stays in its slots.
static func cloth(k,x,z,w,d,color,stripe,height=0.):
	k.at(x,height+.011,z)
	k.box(0,0,0,w,.018,d,color,k.print_face(35,k.CLOTH,k.Faces.TOP))
	for side in [-1.,1.]:
		for band in [.10,.18]:
			k.box(0,.011,side*(d*.5-band),w-.048,.004,.043,stripe,k.CLOTH)

static func hooks(k,w,y):
	k.box(0,y,.036,w,.156,.072,k.CEDAR,k.WOOD,.008)
	for s in [-1.,1.]:
		k.box(s*(w*.5-.09),y,.08,.052,.052,.016,k.IRON,k.METAL)

static func ledge(k,w,y,depth=.235):
	k.box(0,y-.044,depth*.5,w,.088,depth,k.CEDAR,k.WOOD,.009)
	for s in [-1.,1.]:
		k.box(s*(w*.5-.148),y-.18,.057,.079,.184,.114,k.WALNUT,k.WOOD)

static func field_guides(k,x,y,colors):
	for i in colors.size():
		var h=.258+.041*((i+1)%3)
		k.box(x,y+h*.5,.106,.084,h,.192,colors[i],k.CLOTH)
		k.box(x,y+.073,.208,.067,.053,.012,k.LINEN,k.CLOTH)
		x+=.091

# Inset frame with a matte and flush pixel art. The drawings are run-length
# strips, in 1/16 m steps. Small edges share a single non-bevel batch.
static func frame(k,x,y,w,h,paper):
	k.box(x,y,.027,w+.14,h+.14,.054,k.WALNUT,k.WOOD,.008)
	k.box(x,y,.059,w+.047,h+.047,.01,k.LINEN,k.CLOTH)
	k.box(x,y,.068,w,h,.008,paper,k.CLOTH)

static func motif(k,x,y,depth,rows,palette):
	for j in rows.size():
		var line=rows[j]
		var i=0
		while i<line.length():
			var start=i
			var color=line[i]
			i+=1
			while i<line.length() and line[i]==color:i+=1
			if color==".":continue
			k.box(x+(i+start-line.length())/32.,y+(rows.size()-1-2*j)/32.,depth,(i-start)/16.,.0625,.008,palette[color],k.CLOTH)

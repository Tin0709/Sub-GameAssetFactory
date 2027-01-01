extends RefCounted
## Sycamore Valley · plant steel, in metres relative to the caller's frame.
## Uses the existing kit primitives, contacts, materials and visibility layer.
## Only walkable guard lines get a collider; pipe racks belong to the host.
const GOLD="e5a333"
const DARK="39464a"
const RED="ab4029"

# Align X with a member. A vertical wide-flange column presents its flanges
# to either side of the hall. Keep the basis orthonormal even on sloped runs.
static func _span(a:Vector3,b:Vector3)->Transform3D:
	var x=(b-a).normalized()
	var z=x.cross(Vector3.UP if absf(x.y)<.999 else Vector3.LEFT).normalized()
	return Transform3D(Basis(x,z.cross(x),z),(a+b)*.5)

static func beam(k,a:Vector3,b:Vector3,depth:=.55,width:=.32,c:="475559"):
	var length=a.distance_to(b)
	if length<.001:return
	var home=k.frame
	k.frame=home*_span(a,b)
	var flange=minf(.115*depth,.21*width)
	k.box(0,0,0,length,depth-flange*2.,flange*1.21,Color(c).darkened(.14),k.METAL)
	for side in [-1.,1.]:
		k.box(0,side*(depth-flange)*.5,0,length,flange,width,c,k.METAL)
	k.frame=home

# Toe board, two rails and one physics span. A few millimetres of overhang
# hide end grain and make butt joints legible around gallery corners.
static func rail(k,a:Vector3,b:Vector3,solid:=true):
	var length=a.distance_to(b)
	if length<.001:return
	var home=k.frame
	k.frame=home*_span(a,b)
	var count=maxi(1,ceili(length/2.15))
	for j in count+1:
		var x=length*(float(j)/count-.5)
		k.box(x,.51,0,.076,1.02,.076,GOLD,k.METAL)
	k.box(0,.084,0,length,.168,.086,"bd7d24",k.METAL)
	k.box(0,.566,0,length,.065,.069,GOLD,k.METAL)
	k.box(0,1.049,0,length+.083,.082,.088,"f2b842",k.METAL)
	if solid:k.hit(0,.544,0,length+.068,1.088,.128)
	k.frame=home

# All pipe sections use the same octagonal mesh. A relief band at each
# flange retains the painted iron profile without a necklace of bolt meshes.
static func pipe(k,a:Vector3,b:Vector3,d:=.34,c:="95a7a0",flanges:=true):
	var length=a.distance_to(b)
	if length<.001:return
	var home=k.frame
	k.frame=home*_span(a,b).rotated_local(Vector3.FORWARD,PI*.5)
	k.sculpt(k.Form.ROLL,0,0,0,d,length,d,c,k.METAL)
	if flanges and length>d*.76:
		for side in [-1.,1.]:
			k.sculpt(k.Form.ROLL,0,side*(.5*length-.119*d),0,d*1.32,d*.195,d*1.32,DARK,k.METAL)
			k.sculpt(k.Form.ROLL,0,side*(.5*length-.219*d),0,d*1.235,d*.104,d*1.235,c,k.METAL)
	k.frame=home

# Connected runs have a cast, bevelled bend. Maintain one socket per turn,
# including the exposed ends of a line. Long straight runs get one ferrule.
static func run(k,points:Array,d:=.43,c:="95a7a0"):
	if points.size()<2:return
	var offset=points[0]
	for i in range(1,points.size()):
		var end:Vector3=points[i]
		var joint=i+1<points.size()
		var axis:Vector3=(end-offset).normalized()
		var next=end
		if joint:
			var step=minf(.87*d,.4*minf(offset.distance_to(end),end.distance_to(points[i+1])))
			var other:Vector3=end.direction_to(points[i+1])
			next=end+other*step
			end-=axis*step
			if axis.dot(other)<.999:
				var tangent=end.direction_to(next)
				var lap=minf(step*.46,d*.239)
				pipe(k,end-tangent*lap,next+tangent*lap,d*1.046,c,false)
			else:next=end
		var straight=offset.distance_to(end)
		pipe(k,offset,end,d,c)
		if straight>maxf(d*9.,5.2):
			var mid:Vector3=(offset+end)*.5
			pipe(k,mid-axis*d*.108,mid+axis*d*.108,d*1.115,DARK,false)
		offset=next

# Four-spoke wheel and recessed hub. Front faces local +Z.
static func valve(k,center:Vector3,yaw:=0.,diameter:=.4):
	var home=k.frame
	k.frame=home.translated_local(center).rotated_local(Vector3.UP,deg_to_rad(yaw))
	var rim=k.frame
	for j in 8:
		k.frame=rim.rotated_local(Vector3.BACK,PI*.25*j)
		k.box(0,.452*diameter,0,diameter*.393,diameter*.096,diameter*.107,RED,k.METAL)
	k.frame=rim
	for j in 2:
		k.frame=rim.rotated_local(Vector3.BACK,PI*(.25+.5*j))
		k.box(0,0,-.012*diameter,diameter*.887,diameter*.068,diameter*.077,"8e382c",k.METAL)
	k.frame=rim
	pipe(k,Vector3(0,0,-.655*diameter),Vector3(0,0,.084*diameter),.183*diameter,DARK,false)
	k.box(0,0,.091*diameter,.113*diameter,.113*diameter,.035*diameter,"bfa87e",k.METAL)
	k.frame=home

static func ladder(k,foot:Vector3,h:float,yaw:=0.):
	if h<.21:return
	var home=k.frame
	k.frame=home.translated_local(foot).rotated_local(Vector3.UP,deg_to_rad(yaw))
	for s in [-1.,1.]:
		k.box(s*.32,h*.5,.185,.062,h,.088,GOLD,k.METAL)
		var brackets=ceili(h/2.5)
		for j in brackets+1:
			k.box(s*.32,.09+(h-.18)*float(j)/brackets,.083,.081,.071,.179,DARK,k.METAL)
	var n=maxi(1,roundi(h/.306))
	for i in n:
		k.box(0,(i+.5)*h/n,.186,.58,.052,.061,"dcac53",k.METAL)
	k.frame=home

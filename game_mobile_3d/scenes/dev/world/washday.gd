extends RefCounted
## World-only. Reuse the 1996 yard batches and leave the studio recipes,
## collision shapes, inspector rows and the distant house shell at rest.
const Yards=preload("backyard.gd")
const BREEZE=Vector3(.45,0,.82)
var lines=[]
var quality=0
var nearby=false
var clock=0.

class Rail:
	var home
	var frame:Transform3D
	var pivot:Vector3
	var axis:Vector3
	var center:Vector3
	var wind:float
	var phase:float
	var moved=false
	var clothes=[[],[],[],[],[]]

	func _init(b,item):
		home=b
		frame=item.frame
		axis=frame.basis.x
		pivot=frame*Vector3(0,1.948,0)
		center=b.to_global(pivot)
		var crosswind=(b.global_basis*frame.basis.z).dot(BREEZE)
		wind=-signf(crosswind)*(.18+.82*absf(crosswind))
		phase=fposmod(center.dot(BREEZE)*.31,TAU)
		var inv=frame.affine_inverse()
		for span in item.bins.values():
			var mesh:MultiMesh=b.shared_batches[span[4]]
			for j in range(span[0],span[1]):
				if roundi(mesh.get_instance_custom_data(j).g)!=b.CLOTH:continue
				var rest=mesh.get_instance_transform(j)
				if rest.basis.x.length()>1.1:continue # Both horizontal ropes stay taut.
				var x=(inv*rest.origin).x
				clothes[roundi(x/.848)+2].append([mesh,j,rest])

	func reset():
		if not moved:return
		for group in clothes:
			for p in group:p[0].set_instance_transform(p[1],p[2])
		moved=false

	func swing(t:float,strength:float):
		# A gust travels across both lines. Sleeves and trim follow the
		# exact same hinge as the rest of each garment to keep seams shut.
		var pressure=.5+.5*sin(t*1.38+phase)
		for i in 5:
			var a=t-.124*i+phase
			var weight=[.95,.73,1.14,.86,1.03][i]
			var wave=sin(a*(3.14+weight)+i*.19)+.42*sin(a*6.12+.73*i)
			var angle=wind*strength*weight*(.046+pressure*.108+(.022+pressure*.036)*wave)
			var hinge=pivot+frame.basis.z*(.38 if i%2 else -.38)
			var tilt=Basis(axis,angle)
			var turn=Transform3D(tilt,hinge-tilt*hinge)
			for p in clothes[i]:p[0].set_instance_transform(p[1],turn*p[2])
		moved=true

func setup(yards,args):
	if DisplayServer.get_name()=="headless":return
	quality=2 if "still_cloth" in args else 0
	for row in yards:
		if not Yards.LINES.has(row[0]):continue
		for item in row[2].furniture_rows:
			if item.id=="creek.washline":lines.append(Rail.new(row[2],item))

func update(dt:float,eye:Vector3,forward:Vector3,overview:bool):
	clock+=dt
	nearby=false
	for rail in lines:
		if overview or not rail.home.active:
			rail.reset()
			continue
		var offset:Vector3=rail.center-eye
		var d=offset.length()
		if d>=24. or offset.dot(forward)<d*.27-2.4:
			rail.reset()
			continue
		nearby=true
		if quality==2:rail.reset()
		else:rail.swing(clock,(1.-smoothstep(14.,24.,d))*(1. if quality==0 else .43))

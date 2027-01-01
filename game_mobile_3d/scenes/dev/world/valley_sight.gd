extends RefCounted
## A street cluster can disappear only behind a contiguous strip of ground.
## Independent of heading, so turning never reveals an uncached direction.
const STEP=25
const SEG=5
const BUFFER=1.25
var last=Vector3.INF
var groups=[]
var sections=[]
var origin:Vector2i
var span:Vector2i

class Cluster:
	var nodes=[]
	var box:AABB
	var masked=false
	func mask(value:bool):
		if masked==value:return
		masked=value
		for node in nodes:node.layers=0 if value else 1

func collect(node,table):
	if node.layers!=1:return
	var box:AABB=node.global_transform*node.get_aabb()
	if not box.has_volume():return
	var center=box.get_center()
	var key=Vector3i(floori(center.x/48.),floori(box.end.y/4.),floori(center.z/48.))
	if not table.has(key):
		table[key]=Cluster.new()
		table[key].box=box
	var cluster=table[key]
	cluster.box=cluster.box.merge(box)
	cluster.nodes.append(node)

func build(v,plan):
	var start=Time.get_ticks_usec()
	var table={}
	for child in plan.get_children():
		if child is MultiMeshInstance3D and child.multimesh and child.multimesh.mesh is BoxMesh and child.multimesh.mesh.material==plan.clay:
			collect(child,table)
	for row in plan.yards:
		if row[2].silhouette:collect(row[2].silhouette,table)
	groups=table.values()
	for group in groups:group.box=group.box.grow(.45)
	origin=v.offset
	span=v.span
	# Min on both sides, including both endpoints of each coarse edge.
	# This bounds the whole fine surface and its far linear interpolation.
	var heights:PackedFloat32Array=v.top
	for axis in 2:
		var lines={}
		var step=1 if axis==0 else span.x
		var stride=span.x if axis==0 else 1
		for i in range(STEP,span[axis],STEP):
			var profile=PackedFloat32Array()
			for t in range(SEG,span[1-axis]-SEG,SEG):
				var k=i*step+(t-1)*stride
				var low=INF
				for j in SEG+2:
					low=minf(low,minf(heights[k],heights[k-step]))
					k+=stride
				profile.append(low-.37)
			lines[i]=profile
		sections.append(lines)
	print("SIGHT ",groups.size()," groups ",Time.get_ticks_usec()-start," us")

func covered(box:AABB,point:Vector2,ceiling:float)->bool:
	var delta=box.get_center()
	var axis=0 if absf(delta.x-point.x)>absf(delta.z-point.y) else 1
	var side=1-axis
	var sign_dir=1 if delta[axis*2]>point[axis] else -1
	var near=(box.position[axis*2] if sign_dir==1 else box.end[axis*2])
	var dist=absf(near-point[axis])
	if dist<155. or sign_dir*(near-point[axis])<0.:return false
	var reach=dist+box.size[axis*2]
	var eye=point[axis]-origin[axis]
	var center=point[side]-origin[side]
	var lo=box.position[side*2]-point[side]
	var hi=box.end[side*2]-point[side]
	var low_slope=lo/(dist if lo<0. else reach)
	var high_slope=hi/(dist if hi>0. else reach)
	var lift=box.end.y-ceiling
	var slope=lift/(dist if lift>0. else reach)
	var first=roundi(eye/STEP)*STEP
	for n in range(1,14):
		var line=first+n*STEP*sign_dir
		if line<=0 or line>=span[axis]:break
		var offset=absf(line-eye)
		if offset>=dist-BUFFER:break
		# For any eye in the cached square, the change at the crossing
		# is bounded by lateral drift plus axial drift times ray slope.
		var a=floori((center+offset*low_slope-BUFFER*(1.+absf(low_slope)))/SEG)-1
		var b=floori((center+offset*high_slope+BUFFER*(1.+absf(high_slope)))/SEG)-1
		var profile:PackedFloat32Array=sections[axis][line]
		if a<0 or b>=profile.size():continue
		var threshold=ceiling+offset*slope+BUFFER*absf(slope)
		var solid=true
		for j in range(a,b+1):
			if profile[j]<=threshold:
				solid=false
				break
		if solid:return true
	return false

var stable=0
var cursor=0
var hidden=[]
var spent=0
var peak=0
var trace=false
func restore():
	for group in hidden:group.mask(false)
	hidden.clear()
	stable=0
	cursor=0
	last=Vector3.INF

func update(camera:Camera3D):
	var eye=camera.global_position
	if camera.projection!=Camera3D.PROJECTION_PERSPECTIVE or eye.y>22.:
		if last.is_finite():restore()
		return
	var start=Time.get_ticks_usec()
	var gap=(last-eye).abs()
	if gap.x>BUFFER or gap.z>BUFFER or gap.y>.35:
		restore()
		last=eye
		spent=0
		peak=0
	# A control-speed flight crosses the reuse box in three frames.
	# Keep the normal frustum there instead of masking and immediately
	# restoring the first few groups over and over.
	if stable<4:
		stable+=1
		return
	if cursor==groups.size():return
	var point=Vector2(last.x,last.z)
	for i in 18:
		var group=groups[cursor]
		if covered(group.box,point,last.y+.35):
			group.mask(true)
			hidden.append(group)
		cursor+=1
		if cursor==groups.size():break
	if trace:
		var elapsed=Time.get_ticks_usec()-start
		spent+=elapsed
		peak=maxi(peak,elapsed)
		if cursor==groups.size():print("SIGHT ",eye," cut ",hidden.size()," us ",spent," peak ",peak)

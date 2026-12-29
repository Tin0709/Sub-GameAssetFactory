extends RefCounted
## Each location is authored in Plan 02 metres. Frames are transformed once
## into the county street-sector batch, with coarse physical blockers only.
const Gate=preload("../slate_gate.gd")
const Shovel=preload("../slate_digger.gd")
const Belt=preload("../slate_belt.gd")
const Spoil=preload("../slate_spoil.gd")
const Tandem=preload("../paddle_boat.gd")
const WOOD=["946943","9c7852","966e4b","876340","8f704e"]
const IRON="484847"

# The 3 km? industrial modules set their frames in absolute space. Keep them
# unchanged, including local boom rotations and label offsets.
class Relocate:
	var district
	var shift:Vector3
	var frame:=Transform3D.IDENTITY:
		set(value):
			frame=value
			district.frame=value.translated(shift)
	func _init(p,delta:Vector3):
		district=p
		shift=delta
	func box(x,y,z,w,h,d,color,angle:=0.):
		district.box(x,y,z,w,h,d,color,angle)
	func wall(x,y,z,w,h,d):
		district.wall(x,y,z,w,h,d)
	func add_child(label):
		label.position+=shift
		district.add_child(label)

func build(p,terrain):
	var saved=p.frame
	_quarry(p)
	_landing(p,terrain,311.,843.,false)
	_landing(p,terrain,1025.,732.,true)
	_blazes(p,terrain)
	p.frame=saved

func _quarry(p):
	# Haul road remains open. The yard overlooks the flooded pit and is
	# reached via the gap behind the scale house, on the original 4 m bench.
	var rig=Relocate.new(p,Vector3(406.,4.,-223.)-Vector3(706.35,2.,-193.15))
	Belt.build(rig)
	Spoil.build(rig)
	Shovel.build(rig)
	Gate.build(Relocate.new(p,Vector3(504.,3.5,-153.)-Vector3(741.,0.,8.)))
	# A short run of misaligned sleepers ends at a clear gap to the ramp.
	p.frame=Transform3D(Basis.IDENTITY,Vector3(415.,4.,-227.))
	for k in [-2,-1,0,1,2]:
		p.box(k*6.,.063,0.,.53,.136,.52,"8a8171")
		p.box(k*6.,.52,0.,.17,1.11,.17,"56483a")
		p.box(k*6.,.992,0.,.207,.047,.217,"b4a67c")
		p.box(k*6.,.658,.092,.139,.116,.027,"e0ad46")
	for h in [.43,.891]:
		p.box(0,h,-.106,24.14,.116,.072,"8d5536" if h>.5 else "754d37")
	p.wall(0,.5,0.,24.3,1.,.29)
	# Rusted warning plate facing the approach, with twin bolts.
	p.box(-2.87,.692,.047,1.503,.72,.051,"5d3c2c")
	p.box(-2.87,.692,.084,1.43,.654,.026,"c79641")
	Gate.letter(p,"DEEP WATER",Vector3(-2.87,.761,.101),.0054,"372d2a")
	Gate.letter(p,"NO DIVING",Vector3(-2.87,.578,.101),.004,"512c22")

func _pier_post(p,t,loc:Vector3):
	var at=p.frame*loc
	var bed=t.ground(at.x,at.z)-.14
	var h=at.y-bed+.47
	p.box(loc.x,loc.y+.47-h*.5,loc.z,.226,h,.226,"614532")
	p.box(loc.x,loc.y+.46,loc.z,.242,.069,.242,"a58252")
	p.box(loc.x,loc.y+.351,loc.z,.242,.071,.242,IRON)

func _landing(p,t,u,v,camp:bool):
	# The bridge rails end before this T. A short sideways stair at camp
	# descends from the high-water pier to the canoe platform.
	var level=t.deck[t.index(u-600.,v-450.-.45)]
	var surface=t.water_height[t.index(u-600.,v-450.)]
	var origin=Vector3(u-600.,level+.021,v-450.)
	var root=Transform3D(Basis.IDENTITY,origin)
	p.frame=root
	var width=5.6 if camp else 6.8
	var length=3.12 if camp else 2.61
	var lip=width*.5-.186
	var pitch=length/10.
	p.box(0,-.217,length*.5+.013,width,.214,length,"664931")
	for j in 10:
		p.box(0,-.059,(j+.5)*pitch+.013,width,.118,pitch-.007,WOOD[(j*3+(j>>2))%5])
	p.wall(0,-.157,length*.5+.013,width,.314,length)
	for side in [-1,1]:
		for z in [.226,length-.18]:
			_pier_post(p,t,Vector3(lip*side,0,z))
		p.box(lip*side,-.372,length*.5,.258,.239,length,"62412c")
	if not camp:
		# A narrow backless fishing bench with two bait tins and a tackle box.
		p.frame=root.translated_local(Vector3(-1.69,0,1.395))
		for side in [-1,1]:
			p.box(side*.71,.211,0,.119,.417,.403,IRON)
			p.box(side*.71,.035,0,.214,.07,.534,"67503d")
			p.box(0,.429,side*.119,1.837,.096,.218,"ac7743")
		p.wall(0,.229,0,1.811,.46,.45)
		p.box(-.599,.594,0.,.337,.226,.269,"3d5858")
		p.box(-.599,.733,0.,.35,.064,.28,"618076")
		p.box(-.599,.692,.145,.077,.077,.029,"ceb573")
		for i in 2:
			p.box(-.249+.133*i,.525,.017,.108,.102,.108,"93422f")
			p.box(-.249+.133*i,.582,.017,.113,.02,.113,"c6b690")
		return
	var low=surface+.344-origin.y
	var run=.36
	for i in 6:
		var floor_y=low*(i+1)/6.
		var cx=width*.5+run*(i+.5)
		p.box(cx,floor_y-.084,1.56,run-.005,.168,1.706,WOOD[i%5])
		p.wall(cx,floor_y-.142,1.56,run,.284,1.706)
		for side in [-1,1]:
			p.box(cx,floor_y-.315,1.56+side*.668,.384,.36,.134,"573c2b")
	var cx=width*.5+6*run+1.305
	p.box(cx,low-.214,1.56,2.61,.208,4.74,"5e4334")
	p.wall(cx,low-.142,1.56,2.61,.284,4.74)
	for i in 8:p.box(cx+(i-3.5)*.326,low-.061,1.56,.317,.122,4.74,WOOD[i%5])
	for side in [-1,1]:
		for sign_z in [-1,1]:
			_pier_post(p,t,Vector3(cx+side,low,1.56+sign_z*2.176))
	# Handrail beside the launch stair. Leave the near side open for paddles.
	var slope=atan2(low,6*run)
	for j in [0,6]:
		var foot=low*j/6.
		p.box(width*.5+j*run,foot+.391,.772,.107,.875,.107,"77543a")
		p.box(width*.5+j*run,foot+.262,.772,.121,.053,.121,"a68b58")
	p.frame=root*Transform3D(Basis(Vector3.BACK,slope),Vector3(width*.5+3*run,.813+low*.5,.772))
	p.box(0,0,0,Vector2(low,6*run).length()+.233,.117,.13,"a17b51")
	# Moor the canoe at both ends. The line runs from post to bow thwart.
	for s in [-1,1]:
		var a=Vector3(cx+1.,low+.302,1.56+s*2.176)
		var b=Vector3(cx+2.,surface-origin.y+.375,1.56+s*1.715)
		var direction=b-a
		p.frame=root*Transform3D(Basis.looking_at(direction),a.lerp(b,.5))
		p.box(0,0,0,.033,.033,direction.length(),"c7aa72")
		p.frame=root
		for wrap in [-1,1]:p.box(a.x,a.y+.027*wrap,a.z,.253,.04,.253,"c1a66f")
	p.frame=root*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(cx+2.,surface-origin.y,1.56))
	Tandem.build(p)
	p.wall(0.,.129,0.,3.72,.409,.96)

func _blazes(p,t):
	# Colors mirror the plan's six route loops. The quarry already has its
	# own two-panel gate and retired-works sign.
	for data in [[426,383,"MARKET",-.64],[536,175,"PINE KNOB",.82],[827,443,"HOLLOWAY",.3],
		[979,574,"HEMLOCK",-.74],[357,770,"WEST POND",.56]]:
		var i=int(t.layout.routes.find_custom(func(r): return str(r[0]).to_upper().begins_with(data[2])))
		var at=Vector3(data[0]-600.,0.,data[1]-450.)
		at.y=t.ground(at.x,at.z)
		var color=Color(t.layout.routes[i][1]).darkened(.12)
		p.frame=Transform3D(Basis(Vector3.UP,data[3]),at)
		p.box(0,.627,0,.156,1.847,.161,"66482f")
		p.box(0,1.568,0,.182,.054,.187,"99764c")
		p.box(0,1.246,.125,1.248,.376,.103,"543727")
		p.box(0,1.267,.183,1.202,.284,.022,"39483d")
		p.box(0,1.096,.188,1.172,.042,.032,color)
		p.box(0,.855,.082,.111,.118,.022,color)
		# Small trail blaze, two countersunk heads and a rain cap.
		p.box(0,1.439,.13,1.294,.051,.177,"9e7652")
		for side in [-1,1]:
			p.box(side*.54,1.263,.2,.032,.032,.013,"ada780")
			p.box(0,.102*side+.708,.088,.106,.041,.029,"d8c38d")
		p.wall(0,.813,.037,.222,1.629,.247)
		Gate.letter(p,data[2],Vector3(0,1.263,.201),.00461,"eadcb6")


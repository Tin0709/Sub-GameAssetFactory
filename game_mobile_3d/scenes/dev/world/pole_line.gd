extends RefCounted
## World-specific overhead line, stamped into the existing street batches.
## Preserve the street kit's pole registry for lamp locations and exclusion.
const GREY="737e7c"
const DARK="404b4b"
const GLASS="a4bfac"
const TAPS=[-533,-296,-164,-58,31,92,164,275,506,672,678,909]
var spans=[]

# IDs 160..169 encode shaft, insulator and transformer offsets.
func fixture(p,x,y,z,w,h,d,tint,angle:=0.,tag:=160):
	p.box(x,y,z,w,h,d,Color(Color(tint),tag/255.),angle)

func place(p,points:Array):
	var restore=p.frame
	p.frame=Transform3D.IDENTITY
	for i in range(1,points.size()):
		var a:Vector2=points[i-1]
		var b:Vector2=points[i]
		# Normalise direction at shared endpoints, even across survey sections.
		var across=Vector2.DOWN if absf(a.x-b.x)>absf(a.y-b.y) else Vector2.RIGHT
		for pos in [a,b]:
			if not p.pole_positions.has(pos):
				p.pole_positions[pos]=true
				p.wall(pos.x,3,pos.y,.24,6,.24)
				p.reserve(pos.x,pos.y,1,1)
				fixture(p,pos.x,4.14,pos.y,.228,8.76,.228,p.TIMBER)
				fixture(p,pos.x,8.53,pos.y,.232,.036,.232,"a37c54")
				fixture(p,pos.x,5.72,pos.y,.26,.23,.26,DARK)
				if pos.x in TAPS or pos==Vector2(8,-44):transformer(p,pos)
			var key=Vector3(pos.x,pos.y,across.x)
			if p.arm_axes.has(key):continue
			p.arm_axes[key]=true
			var h=7.98-.36*across.x
			fixture(p,pos.x,h,pos.y,2.36,.164,.182,"966c47",-across.angle())
			for s in [-1,1]:
				var u=pos+across*s*.98
				var tag=161+int(across.y)*2+int(s>0)
				fixture(p,u.x,h+.144,u.y,.112,.175,.112,DARK,0.,tag)
				fixture(p,u.x,h+.225,u.y,.182,.119,.182,GLASS,0.,tag)
				fixture(p,u.x,h+.305,u.y,.13,.051,.13,"56817c",0.,tag)
		spans.append([a,b])
		var sag=minf(.96,a.distance_to(b)*.024)
		for k in [-1,0,1]:
			var tel=k==0
			var y=5.72 if tel else 8.32-.36*across.x
			var prev=Vector3.ZERO
			for j in 7:
				var t=j/6.
				var u=a.lerp(b,t)+across*k*.98
				var v=Vector3(u.x,y-sag*4*t*(1.-t)*(.69 if tel else 1.),u.y)
				if j:beam(p,prev,v,.063 if tel else .041,"363634")
				prev=v
	p.frame=restore

func beam(p,a,b,size,color):
	var axis=Basis.looking_at(b-a).scaled_local(Vector3(size,size,a.distance_to(b)+.012))
	# The street kit reserves 0.5 for leaf clusters and 0.79 for luminaires.
	# Mark cable spans only. Crossarms and transformers stay solid.
	p.batch(Transform3D(axis,(a+b)*.5),Color(Color(color),.945))

func transformer(p,u):
	p.place(u.x,u.y,0.)
	for h in [6.43,6.99]:
		fixture(p,.205,h,0,.476,.102,.277,DARK,0.,165)
	fixture(p,.51,6.73,0,.55,.798,.55,GREY,0.,166)
	fixture(p,.51,6.73,0,.429,.789,.429,"939c94",PI/4.,166)
	for h in [6.32,7.14]:fixture(p,.51,h,0,.586,.083,.586,"56615f",0.,166)
	for s in [-1,1]:
		fixture(p,.51,7.257,.174*s,.115,.18,.115,GLASS,0.,167+int(s>0))
	fixture(p,.51,6.71,-.28,.222,.134,.019,"d3af67",0.,169)
	p.frame=Transform3D.IDENTITY

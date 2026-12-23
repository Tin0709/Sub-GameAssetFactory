extends "res://scenes/dev/greyford_v2/interiors.gd"
## Mixed-use lots. One local frame for both floors, always approached from +Z.
const SHOPS=["BOOKS","BREAD","LAUNDRY","RECORDS","FLORA","TAILOR","PHOTO","DELI"]
const LEVEL:=3.96
const CX:=-6.68
const RUN:=6.82
const LANDING:=RUN*.5
var duplex:=false

func high_street_shop() -> void:
	var left:=-3.13
	var right:=4.67
	# Staff service door from the central aisle. The stair has a separate lobby.
	divide_door(true,1.39,-8.,-3.42,-5.46,1.48)
	divide(4.69,-3.42,6.62,.158)
	divide(-5.46,.01,.14,RUN+.22)
	divide(CX,-LANDING-.12,2.29,.122)
	woven(0,6.39,2.98,1.42,"784736")
	visit("service room",3.54,-5.62)
	visit("stair foot",CX,4.44)
	visit("counter",2.11,4.33)
	visit("aisle",left,2.46)
	visit("window",5.21,6.91)
	dispatch(right,4.26,4.56,accent)
	mug(right+1.52,1.07,4.28)
	facing(7.36,3.96,-1,cubbies.bind(0.,0.,4,accent))
	dresser(-3.67,-7.41,4.68,.9,5,PINE)
	notes(-2.37,.9,-7.38)
	freight_box(-6.72,-7.11,1.,2)
	freight_box(-6.72,-5.81,.96,1,true)
	if kind in ["BREAD","DELI"]:
		pantry(2.33,-7.34)
		for j in 3:
			box(3.1+j*1.47,1.,-3.99,.92,.061,.536,STEEL)
			for k in 3:box(2.83+j*1.47+k*.267,1.061,-3.99,.21,.149,.357,"cb934d" if kind=="BREAD" else "a04b3b",.045)
		basin(-2.23,-4.22,1.89)
		facing(4.51,-3.99,2,dresser.bind(0.,0.,5.26,1.,5,"829899"))
	elif kind in ["TAILOR","PHOTO","RECORDS"]:
		workstation(3.67,-7.28)
		visit("workbench",5.23,-6.18)
		cubbies(6.41,-7.4,4,"596879")
		facing(4.81,-3.96,2,dresser.bind(0.,0.,4.34,.92,4,"886956"))
		toolcase(5.97,.92,-3.96)
	else:
		for i in 4:freight_box(2.69+i*1.31,-7.,1.13,1+i%2)
		facing(5.18,-4.03,2,basin.bind(0.,0.,1.34))
	# Each trade has a different customer route and a distinct working area.
	match kind:
		"BOOKS":
			for x in [-4.69,-1.62,2.07,5.94]:
				for j in 3:facing(x,-2.34+j*1.51,1,library_case.bind(0.,0.))
			woven(left,5.82,3.93,3.13,"31675a")
			facing(-4.62,5.67,1,lounge.bind(0.,0.,2))
			facing(left,5.61,1,low_table.bind(0.,0.))
			volumes(right+.53,1.07,4.21,5)
			visit("reading corner",-2.,5.22)
		"BREAD","DELI":
			for i in 3:
				dining_set(left,-1.97+3.26*i)
				mug(left+.53,.872,-1.91+3.26*i)
				notes(left-.45,.872,-1.97+3.26*i)
			for i in 2:
				var z:=-1.87+i*2.59
				dresser(right,z,4.61,.81,5,"876045")
				for j in 7:
					var x:=right+(j-3)*.591
					box(x,.813,z,.531,.037,.531,IVORY)
					if kind=="BREAD":
						for k in 2:
							box(x,.85,z-.118+k*.231,.445,.166,.191,"c77a33",.049)
							for n in 3:box(x+(n-1)*.102,1.015,z-.118+k*.231,.037,.009,.124,"efb660")
					else:
						for k in 3:box(x,.85+.051*k,z,.416,.051,.314,["c7ac55","a04531","d5ad7e"][k])
				visit("display",right,z+.92)
			facing(-3.78,7.39,2,bench_row.bind(0.,0.,3.12,accent))
			pot(-1.62,.028,7.21,1.25)
			facing(7.35,-.54,-1,soda.bind(0.,0.))
		"LAUNDRY":
			for j in 5:
				for side in [-1.,1.]:
					facing(-4.72 if side<0 else 7.29,-2.51+1.031*j,-int(side),washer.bind())
			for x in [-2.12,4.02]:
				dresser(x,.16,2.41,.872,3,STEEL)
				for i in 4:box(x,.872+.074*i,.16,.636,.073,.418,DAIRY[i+1])
			bench_row(left,6.26,3.08,accent)
			facing(-4.67,4.04,1,soda.bind(0.,0.))
		"FLORA":
			for x in [left,right]:
				for j in 3:
					var z:=-2.32+j*1.94
					dresser(x,z,3.38,.72,4,"607948")
					for k in 4:
						var px:float=x+(k-1.5)*.811
						pot(px,.72,z,.72+.18*((k+j)%3))
						box(px,1.34,z,.137,.121,.16,DAIRY[(k+j*2)%6])
			facing(-3.23,7.36,2,basin.bind(0.,0.,2.17))
		"TAILOR":
			divide(-3.33,-1.06,3.98,.155)
			divide_door(true,-1.35,-4.66,-1.06,-2.41)
			woven(-3.47,-2.64,2.81,2.37,"834954")
			bench_row(-3.36,-4.19,2.27,WALNUT)
			visit("fitting",-3.01,-2.21)
			for j in 2:
				dresser(right,-1.87+j*2.75,4.45,.852,5,WALNUT)
				for k in 10:
					var x:=right+(k-4.5)*.403
					post(x,.852,-1.87+j*2.75,.18,.612,DAIRY[(k+j)%6])
					post(x,1.464,-1.87+j*2.75,.061,.035,IVORY)
			workstation(-3.14,3.71,false)
		"PHOTO":
			woven(-3.21,-.34,3.75,4.46,"6e655e")
			barrier(-3.21,.03,-2.41,3.84,2.46,.13,"7b9098")
			chair_at(-3.21,-1.39,"8c5744")
			post(-3.21,.04,3.35,.054,1.35,FRAME)
			for x in [-.37,.37]:rod(Vector3(-3.21+x,.042,3.35),Vector3(-3.21,1.23,3.35),.055,FRAME)
			box(-3.21,1.37,3.35,.38,.31,.26,FRAME)
			hit(-3.21,0,3.35,.66,1.6,.36)
			workstation(right,-2.54)
			bench_row(right,1.16,3.41,accent)
		"RECORDS":
			for x in [left,right]:
				for j in 2:
					var z:=-1.89+j*2.51
					dresser(x,z,3.66,.85,4,"844a39")
					for k in 8:
						for m in 4:
							box(x+(k-3.5)*.438,.85,z-.191+m*.13,.391,.32+.027*m,.045,DAIRY[(m+j+k)%6])
			lounge(left,4.08,2)
			facing(left,7.38,2,tv_unit.bind(0.,0.))
	# Stair flight on a single collidable slope under the nosings.
	start("Stair")
	var pitch:=atan(LEVEL/RUN)
	var length:=sqrt(LEVEL*LEVEL+RUN*RUN)
	hit(CX,LEVEL*.5-.07/cos(pitch)-.07,0,2.14,.14,length+.054,pitch)
	for i in 22:
		var y:=(i+.5)*LEVEL/22.
		var z:=LANDING-(i+.5)*RUN/22.
		box(CX,0,z,2.16,y,.311,"795038")
		box(CX,y-.043,z,2.18,.046,.313,"c18451")
		if i%2==0:box(CX+1.035,y,z,.073,.92,.073,FRAME)
	rod(Vector3(CX+1.035,.919,LANDING),Vector3(CX+1.035,LEVEL+.919,-LANDING),.075,WALNUT)

func loft() -> void:
	# The floor plate wraps around the stairwell, with no invisible ceiling above the flight.
	visits=[]
	partitions=[]
	lintels=[]
	start("Upper")
	fixture_frame.origin.y=LEVEL
	for strip in [[1.215,0.,13.57,16.],[CX,-5.705,2.23,4.59],[CX,5.705,2.23,4.59]]:
		barrier(strip[0],-.166,strip[1],strip[2],.166,strip[3],"9f6847")
		for j in ceili(strip[3]/.369):
			var step:float=strip[3]/ceili(strip[3]/.369)
			box(strip[0],0,strip[1]-strip[3]*.5+(j+.5)*step,strip[2],.014,step-.009,shade(Color("bb8458"),rng.randf_range(.91,1.1)))
	for j in 11:box(-5.54,.01,-3.22+j*.628,.061,.99,.065,FRAME)
	barrier(-5.54,.95,0,.11,.082,6.86,PINE)
	hit(-5.54,0,0,.11,.89,6.86)
	barrier(CX,.02,3.48,2.22,.96,.126,PINE)
	visit("landing",CX,-4.57)
	divide_door(true,1.22,-8,8,-1.19,1.64)
	divide_door(false,-2.44,1.22,8,2.56)
	divide_door(false,.42,1.22,4.32,2.74)
	divide_door(false,.42,4.32,8,5.65)
	divide(4.32,2.13,.15,3.42)
	divide_door(false,3.84,1.22,8,5.71)
	facing(2.77,2.12,2,bathroom.bind(0.,0.))
	facing(7.24,1.38,-1,washer.bind())
	facing(7.44,2.92,-1,dresser.bind(0.,0.,1.28,1.,2,STEEL))
	visit("utility",5.82,2.4)
	facing(6.54,-5.21,-1,bedding.bind(0.,0.,1.98))
	for z in [-6.66,-3.74]:
		dresser(7.29,z,.71,.72,1,PINE)
		reading_light(7.29,.72,z,.59)
	facing(1.73,-6.07,1,dresser.bind(0.,0.,2.94,2.09,4,PINE))
	woven(4.6,-5.14,1.08,3.14,accent)
	visit("bed",4.54,-5.14)
	if variant%2==0:
		facing(1.78,5.92,1,library_case.bind(0.,0.))
		facing(4.73,7.32,2,workstation.bind(0.,0.,true))
		pot(7.12,.03,6.99,1.19)
	else:
		bedding(2.39,5.38,1.49)
		facing(7.36,5.99,-1,workstation.bind(0.,0.,false))
	if variant%2:
		dresser(3.73,4.362,.71,.648,1,PINE)
		reading_light(3.73,.648,4.362,.61)
	else:
		woven(4.33,5.96,2.91,2.09,"84635b")
	visit("study",4.42,4.92)
	pantry(-5.74,-7.31)
	dining_set(-2.53,-4.59)
	visit("kitchen",-2.53,-5.83)
	# Short return screens the dining area while preserving a route past the stair.
	divide(-3.82,-2.32,3.36,.15)
	facing(-3.81,-1.85,0,dresser.bind(0.,0.,2.62,.86,4,accent))
	pot(-3.28,.86,-1.85,.65)
	woven(-2.31,3.92,4.41,4.12,accent)
	lounge(-2.35,2.07,3)
	low_table(-2.35,3.66)
	facing(-2.35,7.39,2,tv_unit.bind(0.,0.))
	facing(-4.64,4.31,1,lounge.bind(0.,0.,1))
	facing(.728,6.18,-1,dresser.bind(0.,0.,2.67,.87,4,accent))
	if variant%3==0:
		volumes(.77,.872,5.23,4)
		notes(.73,.873,6.56)
	else:
		pot(.71,.87,6.69,.72)
		reading_light(.73,.87,5.3,.62)
	visit("living",-.54,4.08)
	facing(-7.38,5.89,1,library_case.bind(0.,0.))
	reading_light(-6.13,.034,6.84,1.57)
	world.set_meta("upper_targets",visits)
	start("UpperPartition")
	close_walls(3.18,"e0c6a0")
	for i in 4:
		start(["LoftWest","LoftEast","LoftNorth","LoftSouth"][i])
		facing(0,0,[-1,1,2,0][i],loft_wall.bind(i))
	fixture_frame=Transform3D.IDENTITY

func loft_wall(index:int) -> void:
	var brick:String=["ad5841","bc8c5e","878e89","a66948","99604c","976557","b49373","ac6347"][variant]
	finish=FinishType.WALL
	hit(0,0,7.91,16,3.16,.18)
	box(0,0,7.91,16,.88,.18,brick)
	box(0,2.52,7.91,16,.64,.18,brick)
	finish=FinishType.STONE
	box(0,.026,8.024,16.08,.178,.32,"dfc8a7")
	box(0,2.96,8.021,16.08,.175,.33,accent)
	for j in 4:
		var x:float=-6.+j*4.
		finish=FinishType.WALL
		if index<2 or (index==2 and j>=2):
			box(x,.88,7.91,4.,1.64,.18,brick)
			for k in 7:box(x-1.62,.48+k*.375,8.05,.28,.31,.17,shade(Color(brick),.77))
			continue
		for s in [-1.,1.]:
			box(x+s*1.52,.88,7.91,.96,1.64,.18,brick)
			box(x+s*1.068,.87,7.91,.128,1.66,.278,IVORY)
		finish=FinishType.STONE
		box(x,.862,7.93,.078,1.72,.115,FRAME)
		box(x,1.86,7.93,2.12,.068,.114,FRAME)
		for y in [.842,2.48]:box(x,y,7.93,2.41,.094,.412,IVORY)
		if index==3 and (j+variant)%3==0:
			box(x,.59,8.25,2.12,.32,.52,WALNUT)
			for k in 7:box(x-.87+k*.29,.91,8.25,.311,.24+.106*(k%3),.435,LEAF[k%3],.027)
		if index==3:
			broken_panes(x,.93,7.936,2.04,1.54,2,j+variant)
			if j==0 or j==3:
				finish=FinishType.WOOD
				for k in 3:
					var angle:=.12 if k%2==0 else -.154
					block(Vector3(x,1.22+k*.38,8.165+k*.064),Vector3(2.18,.15,.074),Color("805131" if k==1 else "96623c"),Basis(Vector3.BACK,angle),.02)
					for end in [-1.,1.]:box(x+end*.965,1.19+k*.38+end*.965*sin(angle),8.21+k*.064,.046,.046,.018,FRAME)
	if index==3:
		for side in [-1,1]:trailing_ivy(side*7.85,3.22,8.21,3.24)
	finish=FinishType.PLAIN

# Each remnant lives on the corresponding wall batch, so the cutaway and
# the angled broken tips have identical visibility in every camera orbit.
func broken_panes(x:float,y:float,z:float,w:float,h:float,count:int,seed_id:int) -> void:
	var pane_width:=w/count
	for i in count:
		var left:=x-w*.5+i*pane_width
		var seed_value:=float(i+seed_id*13)
		for top in [false,true]:
			var bottom:=y+h if top else y
			var sign_y:float=-1. if top else 1.
			# Leave irregular openings between the surviving panes.
			var span:float=h*((.21 if top else .28)+.104*sin(seed_value*7.14+sign_y))
			var a:=Vector3(left,bottom,z)
			var ta:=a+UP*span*sign_y
			for j in 7:
				var t:=float(j+1)/7.
				var noise:=sin(seed_value*12.7+j*(2.5+.6*sin(seed_value))+sign_y)
				var length:=span*(1.+.24*noise+.33*cos(t*5.+seed_value))
				var b:=Vector3(left+t*pane_width,bottom,z)
				var tb:=b+UP*sign_y*length
				var tint:=Color("333940" if top else "424f58",1.-float(FinishType.GLASS)/15.)
				var lip:=UP*sign_y*(.008 if j%3==0 else .021)
				var edge:=Color("b9aa8b")
				if top:
					quad(fixture_frame*b,fixture_frame*a,fixture_frame*ta,fixture_frame*tb,tint)
					quad(fixture_frame*tb,fixture_frame*ta,fixture_frame*(ta+lip),fixture_frame*(tb+lip),edge)
				else:
					quad(fixture_frame*a,fixture_frame*b,fixture_frame*tb,fixture_frame*ta,tint)
					quad(fixture_frame*ta,fixture_frame*tb,fixture_frame*(tb+lip),fixture_frame*(ta+lip),edge)
				a=b
				ta=tb

func trailing_ivy(x:float,y:float,z:float,drop:float) -> void:
	var state:=rng.state
	finish=FinishType.LEAF
	# Stagger the tips and leave patches of bare masonry along the corner.
	for i in 4:
		var root:=Vector3(x-signf(x)*i*.193,y-.082*i,z+.018*i)
		var reach:float=drop*[.96,.58,.32,.16][i]
		var step:=.128
		for j in int(reach/step):
			var a:=root+Vector3(.069*sin(j*.92+i),-j*step,.031)
			box(a.x,a.y,a.z,.022,step*1.39,.027,"535524")
			for s in [-1.,1.]:
				if j>1 and rng.randf()<.36:continue
				var tilt:=Basis(Vector3.BACK,s*rng.randf_range(.19,.73))
				var size:=rng.randf_range(.109,.203)
				var col:=Color(LEAF[rng.randi_range(0,3)])
				block(a+Vector3(s*.087,.026*s,.028),Vector3(size,size*.81,.042),col,tilt)
	rng.state=state
	finish=FinishType.PLAIN

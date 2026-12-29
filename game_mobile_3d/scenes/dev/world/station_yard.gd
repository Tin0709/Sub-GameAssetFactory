extends RefCounted
## West river station. Roadbeds, service walks and staff parking.
const GATE=preload("station_entry.gd")
const COOL=preload("station_cooling.gd")
const COAL=preload("station_fuel.gd")
const STACK=preload("station_stack.gd")
const EAST=preload("station_switch.gd")
const Cars=preload("mill_cars.gd")
const Paint="e2d5b3"
const Lane="696867"
const HEIGHT=1.50
var p
var lay=preload("main_paving.gd").new()
var datum=Transform3D(Basis.IDENTITY,Vector3(0,HEIGHT,0))

func build(plan):
	p=plan
	p.frame=datum
	lay.p=p
	lay.mortar=.008
	lay.wearing=.019
	roads()
	shift_parking()
	striping()
	p.frame=Transform3D.IDENTITY
	GATE.build(p)
	COOL.build(p)
	COAL.build(p)
	STACK.build(p)
	EAST.build(p)
	p.frame=Transform3D.IDENTITY

func pave(x0,x1,z0,z1,c=Lane):
	lay.slab(x0,x1,z0,z1,c,.012)

func roads():
	# Mill Road to the time gate. One continuous physics plane on
	# the stepped hillside keeps the entrance free of snags.
	var d=Vector2(42.,1.5).length()
	p.frame=Transform3D(Basis(Vector3.RIGHT,atan2(1.5,42.)),Vector3(-768.,.77,-8.))
	p.patch(0,0,12.,d,Lane,.0)
	p.wall(0,-.31,0,12.,.62,d)
	for s in [-1.,1.]:
		p.box(s*.168,.006,0,.121,.013,d-.04,"e5ad43")
		p.box(s*5.24,.006,0,.128,.013,d-.06,Paint)
		p.box(s*5.814,-.295,0,.366,.675,d-.02,"b6a589")
	p.frame=Transform3D.IDENTITY
	lay.slab(-774.,-762.,13.,20.,Lane,.016)
	p.frame=datum
	pave(-778,-758,-61,-29)
	pave(-774,-762,-94,-61)
	pave(-758,-675,-61,-52)
	pave(-685,-675,-94,-61)
	pave(-814,-651,-102,-94)
	pave(-814,-805,-178,-102)
	pave(-814,-805,-94,-77)
	pave(-845,-814,-90,-77)
	pave(-805,-724,-175,-167)
	pave(-734,-724,-167,-102)
	pave(-734,-724,-182,-175)
	pave(-724,-645,-136,-128)
	pave(-724,-674,-107,-102,"a69985")
	lay.walk(-706,-704,-125,-107,true)
	lay.walk(-704,-676,-127.5,-125)
	pave(-696,-678,-128,-127.5)
	pave(-774,-763,-184,-175,"908979")
	pave(-790,-778,-190,-186,"908979")
	pave(-759,-734,-186,-178,"8c887c")
	pave(-724,-678,-186,-179,"8c887c")
	lay.walk(-795.98,-740.02,-104,-102)
	lay.walk(-798.45,-796,-136,-102,true)
	lay.walk(-740,-737.4,-136,-102,true)
	lay.walk(-737.4,-734,-125,-115)
	lay.walk(-796,-740,-141,-136)
	lay.walk(-746,-734,-156,-150)
	lay.walk(-739.95,-729,-92,-89)
	lay.walk(-732,-729,-89,-69,true)
	lay.walk(-729,-697,-69,-66.45)
	lay.walk(-715.2,-710.8,-66.45,-61,true)
	lay.walk(-714.3,-711.7,-94,-89,true)
	for x in [-768.,-713.,-699.]:
		for j in 11:
			p.patch(x,-101.6+j*.709,2.938,.34,Paint,.023)
	for j in 11:p.patch(-733.55+j*.82,-120,.42,3.56,Paint,.023)

func shift_parking():
	# Leave the front doors, corner and eastern turning head clear.
	for x in [-738.,-725.5,-702.,-691.5]:
		pave(x-5.15,x+5.15,-66.45,-61,"847f77")
		for j in 4:p.box(x-4.74+j*3.16,.027,-63.72,.097,.013,5.174,Paint)
		for j in 3:p.box(x+(j-1)*3.16,.093,-65.908,1.903,.152,.187,"c7ba9f")
	for j in 5:p.patch(-713.,-59.98+j*1.54,3.592,.641,Paint,.024)
	var i=0
	for row in [[-741.16,"355968"],[-734.84,"9f6b43"],[-725.5,"913c2a"],[-705.16,"bfb690"],[-691.5,"4e605c"],[-688.34,"394551"]]:
		p.place(row[0],-63.64,179. if i%2 else 0.)
		p.frame.origin.y=HEIGHT+.012
		if not p.get("rural_contacts"):p.box(0,.004,0,1.88,.01,4.41,"494441")
		if i==1 or i==4:preload("mill_pickup.gd").pickup(p,row[1])
		else:Cars.wagon(p,row[1],i==0)
		i+=1
	p.frame=datum

func striping():
	for x in [-809.5,-729.]:
		for j in 8:p.patch(x,-163.5+7.83*j,.125,3.794,"d6aa54",.024)
	for j in 10:p.patch(-720.+j*7.56,-132.,3.41,.115,"d6aa54",.024)
	for x in [-768.,-680.]:
		for j in 4:p.patch(x,-89.91+7.62*j,.118,3.512,"dabb65",.024)
	for x in [-804.,-780.,-755.,-735.,-713.,-693.,-672.]:
		for z in [-93.68,-102.37]:
			if x==-713. or (x==-693. and z< -98.):continue
			p.box(x,.036,z,1.12,.074,.396,"585856")
			for j in 9:p.box(x+.111*(j-4),.078,z,.053,.014,.331,"262e33")
	for x in [-801.,-736.,-670.]:
		for z in [-93.,-126.]:
			p.box(x,.298,z,.54,.611,.54,"a9987a")
			p.box(x,4.36,z,.175,7.92,.184,"485158")
			p.wall(x,2.,z,.422,4.,.422)
			p.box(x,8.318,z,.169,.168,2.74,"4c5d5f")
			for s in [-1.,1.]:
				p.box(x,8.271,z+s*1.447,.451,.289,.879,"355551")
				p.box(x,8.103,z+s*1.447,.359,.105,.745,Color(1.,.928,.745,.79))

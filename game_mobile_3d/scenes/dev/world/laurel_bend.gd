extends "../architecture/creek/kit.gd"
## A quiet stop on the county fire road. The sight points across the Willow draw.
const BEND_GREEN="31534b"
const TEAL="54776b"
const BEND_OAK="986139"
const COPPER="c18c4f"

func install(p):
	name="Laurel Bend"
	p.add_child(self)
	position=Vector3(-685.,p.terrain.ground(-685.,331.),331.)
	joint_span=8
	joint_origin=Vector3(4.,1.,4.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.125,1./12.,.125))
	layer="walls"
	# Salvaged flagstones follow worn foot traffic from the inside of the bend.
	for tile in [[.23,3.615,.818,.674],[-.118,2.922,1.183,.666],
			[.125,2.291,.959,.581],[-.125,1.642,1.139,.671],
			[.108,.883,1.284,.801],[-.192,.082,1.049,.726],
			[.113,-.678,.804,.746],[-.578,-.527,.541,.452]]:
		var slate="958574" if tile[0]>0 else "a3967f"
		box(tile[0],-.043,tile[1],tile[2],.127,tile[3],slate,BLOCK,.013)
	for chip in [[-.51,3.59],[.719,2.71],[-.637,2.045],[.698,1.81],[-.719,.661],[.854,.497]]:
		box(chip[0],-.018,chip[1],.162,.068,.137,"817463",BLOCK,.009)
	# The tread reaches the first dirt cell at Z 335.
	for strip in [[-.418,4.01,.811,1.06],[.282,4.21,.58,.868],[.711,4.27,.262,.539]]:
		box(strip[0],-.043,strip[1],strip[2],.098,strip[3],"937047",BLOCK)
	seat()
	viewer()
	# Field stones at the terrace edge are seated on the lower half-step.
	for j in 5:
		at(2.31,0.,-2.33+j*.918)
		var h=.31+[.09,.0,.05,.14,.02][j]
		base(0.,(h-.68)*.5,0.,.534,h+.68,.907,["867e6a","797464"][j%2],BLOCK,.018)
		box(0.,h+.048,0.,.619,.101,.909,"a79b81",BLOCK,.016)
	at(0,0,0)
	finish()
	for piece in find_children("*","GeometryInstance3D",true,false):
		piece.visibility_range_end=86.
	p.outbreak.visibility_changed.connect(refresh.bind(p.outbreak))
	refresh(p.outbreak)

func seat():
	at(-1.34,0.,1.,90.)
	for s in [-1,1]:
		var x=.813*s
		box(x,.072,0.,.237,.22,.674,"756a55",BLOCK,.017)
		box(x,.259,0.,.114,.361,.486,BEND_GREEN,METAL,.014)
		box(x,.392,0.,.132,.099,.66,BEND_GREEN,METAL,.013)
		box(x,.666,-.288,.112,.743,.091,BEND_GREEN,METAL,.011)
		box(x,.548,.217,.079,.227,.074,TEAL,METAL)
		box(x,.673,0.,.116,.071,.548,TEAL,METAL,.01)
	for i in 3:
		box(0,.474,-.18+.196*i,2.076,.078,.184,[BEND_OAK,"ab7043","a36c40"][i],WOOD,.01)
	for i in 2:
		box(0,.79+.167*i,-.197,2.071,.152,.085,BEND_OAK,WOOD,.011)
		for s in [-1,1]:box(.812*s,.79+.167*i,-.147,.035,.034,.022,SILVER,METAL)
	box(0,.956,-.143,.579,.13,.034,COPPER,METAL,.007)
	word("1978",0,.957,-.12,.013,INK,0.)
	hit(0,.28,0.,2.06,.53,.614)
	hit(0,.778,-.21,2.06,.506,.123)
	# A surveyor left a thermos and the folded county road sheet behind.
	layer="story"
	box(.446,.532,.061,.436,.035,.302,"ded3ab",CLOTH,.005)
	for i in 3:box(.368,.556,-.031+.087*i,.234,.013,.036,"829263",CLOTH)
	box(-.23,.688,.014,.172,.349,.172,"944037",METAL,.019)
	box(-.23,.86,.014,.183,.104,.183,SILVER,METAL,.012)
	box(-.23,.632,.014,.178,.061,.178,CREAM,METAL)
	layer="walls"

func viewer():
	# Local +Z faces the user. The paired objectives face east-northeast.
	at(.88,0.,-1.38,-63.435)
	box(0.,.042,0.,.91,.152,.941,"918674",BLOCK,.019)
	box(0.,.165,0.,.506,.099,.501,IRON,METAL,.011)
	for s in [-1,1]:
		for t in [-1,1]:box(.189*s,.225,.188*t,.046,.041,.046,SILVER,METAL)
	box(0.,.601,0.,.206,.821,.206,BEND_GREEN,METAL,.018)
	box(0.,.373,0.,.234,.034,.234,TEAL,METAL)
	box(0.,.846,0.,.269,.32,.249,TEAL,METAL,.017)
	box(0.,.854,.136,.152,.23,.039,IRON,METAL,.007)
	box(0.,.914,.161,.084,.018,.012,SILVER,METAL)
	word("25",0.,.813,.16,.01,CREAM,0.)
	box(0.,1.061,0.,.276,.115,.256,COPPER,METAL,.014)
	box(0.,1.16,0.,.663,.125,.184,BEND_GREEN,METAL,.018)
	for s in [-1,1]:
		box(.297*s,1.312,0.,.081,.33,.186,BEND_GREEN,METAL,.013)
		box(.351*s,1.425,0.,.068,.127,.12,COPPER,METAL,.009)
		box(.389*s,1.281,.013,.06,.293,.073,IRON,METAL,.009)
	box(0.,1.409,0.,.51,.327,.432,TEAL,METAL,.038)
	box(0.,1.575,0.,.426,.046,.463,BEND_GREEN,METAL,.012)
	for s in [-1,1]:
		box(.128*s,1.422,-.264,.213,.214,.172,BEND_GREEN,METAL,.022)
		box(.128*s,1.422,-.354,.156,.152,.02,"254155",CHINA,.009)
		box(.09*s,1.429,.252,.139,.147,.093,INK,METAL,.017)
		box(.09*s,1.429,.302,.089,.091,.018,"536978",CHINA,.006)
	hit(0.,.823,0.,.51,1.626,.573)

func refresh(event):
	layers.story.visible=event.visible

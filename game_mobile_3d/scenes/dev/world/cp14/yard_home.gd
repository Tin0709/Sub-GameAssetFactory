extends "../homestead.gd"
const Outdoor=preload("../backyard.gd")
# Snap inherited yard placements before generating geometry, shadows and hits.
const Ridge=preload("ridge_interiors.gd")
const Park=preload("park_interiors.gd")
const Elm=preload("elm_interiors.gd")
const Laurel=preload("laurel_interiors.gd")
const Mounts=preload("fixture_mounts.gd")
var mounts="--prior-fittings" not in OS.get_cmdline_user_args()
var prior_trim="--prior-trim" in OS.get_cmdline_user_args()
var original_layout="--prior-aisles" in OS.get_cmdline_user_args()

# Move each whole assembly before creating any of its meshes, slots or
# colliders. Leave the CP11 sources and the approved furniture intact.
func dining()->void:
	var old=frame
	if not original_layout:
		# Clear the pulls along the east counter. Keep a second lane
		# on the bathroom side for the rear service door.
		match address:
			"Mill-3":frame.origin.x-=.315
			"Elm-2":frame.origin.x-=.283
			"Ridge-0":frame.origin.x-=.375
	var family_table=address=="Laurel-4" and Laurel.enabled()
	if family_table:
		# Pull the setting forward out of the work triangle. Restore the
		# builder frame afterwards so the galley and its appliances stay put.
		frame.origin=Vector3(3.327,0.,-.887)
	var extra=address in Elm.FAMILY and Elm.enabled()
	if extra:Elm.set_table(self)
	var with_kids=address in Park.CHILDREN and Park.enabled()
	if with_kids:frame.origin=Vector3(3.87,0.,-1.704) if address=="Park-1" else Vector3(3.381,0.,-2.591)
	var ridge_table=address in Ridge.FAMILY and Ridge.enabled()
	if ridge_table:
		frame.origin=Ridge.FAMILY[address]
		if address=="Ridge-4":frame.basis=Basis.IDENTITY
	super.dining()
	if extra or with_kids or ridge_table:Laurel.add_place(self,address,spec[11],spec[12])
	if family_table:Laurel.add_place(self)
	frame=old

func wardrobe()->void:
	var old=frame
	if not original_layout and address in ["Ridge-1","Ridge-4"]:
		# In these two short front bedrooms the bed foot was opposite
		# the pulls. Turn the open side of the aisle into dressing space.
		frame.origin.x=-3.44 if address=="Ridge-1" else -4.512
	if not prior_trim and address=="Elm-8":frame.origin.x+=.061
	super.wardrobe()
	frame=old

# Clear the thick inside pleats of the street-facing curtains. Move the
# full bed, bedding and hits together, leaving the window unaltered.
func bed(c,w:=1.89)->void:
	var old=frame
	if not prior_trim:
		if furnishing_slot=="master" and address in FRONT_BEDS:frame.origin.z-=.086
		if furnishing_slot=="child" and address in ["Mill-3","Elm-8"]:frame.origin.z-=.042
	super.bed(c,w)
	frame=old

func at(x,y,z,angle:=0.)->void:
	if layer=="decor" and furnishing_slot=="child" and "--prior-pullout" not in OS.get_cmdline_user_args():
		# Reeves: offset the entire homework setting from the footboard.
		# Carry the school picture along the same wall, clear of the jamb.
		if address=="Elm-8":
			if is_equal_approx(z,split_z()+.661):x+=.976
			elif is_equal_approx(z,split_z()+.086):x+=.574
		# Pruitt: keep the rocket under the window. Slide the writing
		# station along its partition until it clears the chest.
		elif address=="Mill-1":
			if is_equal_approx(z,split_z()-.661) or is_equal_approx(z,split_z()-.086):x+=.241
	# The station cabinet and its route board use the right-hand end of
	# Cobb's study wall. Centre the original landscape above his typewriter.
	if address=="Six-1" and layer=="decor" and furnishing_slot=="study" and Park.enabled():
		if is_equal_approx(y,1.932) and is_equal_approx(z,split_z()+.119):x=-4.828
	if not prior_trim and layer=="decor":
		# Back off from the reveal before placing books, fabric and records.
		if address in ["Oak-5","Park-2","Six-1"] and furnishing_slot=="study" and angle==180.:
			if is_equal_approx(z,depth-.84) or is_equal_approx(z,depth-.66):z-=.073
		if address in ["Mill-2","Elm-6","Ridge-0"] and furnishing_slot=="den" and is_equal_approx(z,depth-.637):z-=.094
		if address in ["Elm-4","Park-3"] and furnishing_slot=="sew" and is_equal_approx(z,depth-.614):z-=.117
		if address=="Ridge-1" and is_equal_approx(z,depth+.856) and is_equal_approx(x,width-.809):z-=.288
		if address=="Ridge-4" and is_equal_approx(y,.009) and z>depth:y=.022
	if not original_layout and address=="Ridge-4" and layer=="decor":
		# Leave an approach to the window sofa. The mug follows the table.
		if furnishing_slot=="sunroom" and is_equal_approx(x,-5.61):x=-5.215
		if furnishing_slot=="sunroom_armchair":
			x=-3.894
			angle=-90.
	# Keep the Foster aid crate beside the entrance, clear of both
	# the raised brick planter and the pedestrian path.
	if address=="Park-4" and layer=="story" and is_equal_approx(x,entrance-2.02):
		x=entrance-1.38
	# Park the Monroe wagon beside the porch rather than on the pitch.
	if address=="Oak-6" and layer=="outside":
		var wagon=Outdoor.WAGONS[address]
		if Vector2(x,z).is_equal_approx(Vector2(wagon[0],-depth-wagon[1])):
			x=4.88
			z=10.88
	super.at(x,y,z,snappedf(angle,90.) if layer in ["outside","story"] else angle)

func build_wing():
	super.build_wing()
	if address!="Oak-1" or "--bare-bowen" in OS.get_cmdline_user_args():return
	layer="outside"
	at(-4.236,0,-9.3515,0.)
	Outdoor.picnic(self)
	at(-8.12,0,-8.15,90.)
	Outdoor.potting(self)
	at(6.86,0,-10.77,0.)
	Outdoor.kitchen_garden(self,2)
	at(0,0,0)

func room(p:Vector3)->String:
	var title=super.room(p)
	if title!="Sân":return title
	# Unzoned space between the bedroom jamb and the bathroom is indoors.
	if absf(p.x)<width and absf(p.z)<depth:return "Hành lang"
	if spec[7]=="woodshed" and p.x>width and p.x<width+2.64 and p.z> -depth and p.z<3.84-depth:
		return "Kho củi"
	if p.z>=depth and p.z<depth+spec[6][2] and p.x> -spec[6][0] and p.x<spec[6][1]:
		return "Hiên"
	return title

func fit():
	super.fit()
	if address=="Oak-1" and "--bare-bowen" not in OS.get_cmdline_user_args() and "--prior-bowen-interior" not in OS.get_cmdline_user_args():
		preload("bowen_keepsakes.gd").fit(self)
	elif address.begins_with("Oak-") and address!="Oak-1":
		preload("oak_keepsakes.gd").fit(self)
	elif address.begins_with("Mill-"):
		preload("mill_keepsakes.gd").fit(self)
	elif address.begins_with("Laurel-"):
		Laurel.fit(self)
	elif address.begins_with("Elm-"):
		Elm.fit(self)
	elif address.begins_with("Park-") or address.begins_with("Six-"):
		Park.fit(self)
	elif address.begins_with("Ridge-"):
		Ridge.fit(self)

func quilt(x,z,w,d,c,trim)->void:
	if "--prior-rug" in OS.get_cmdline_user_args():super.quilt(x,z,w,d,c,trim)
	else:preload("house_floor.gd").woven(self,x,z,w,d,c)

func finish()->void:
	preload("house_floor.gd").attach(self)
	super.finish()

func kitchen(c,fit_x:=1.,back_depth:=.48)->void:
	super.kitchen(c,fit_x,Mounts.kitchen_back(self,back_depth) if mounts else back_depth)

func end_item():
	if mounts:Mounts.fix(self)
	super.end_item()

extends "../hall_house.gd"
## Keep the upper storey, independent roof fade and furniture slots.
const Mounts=preload("fixture_mounts.gd")
var mounts="--prior-fittings" not in OS.get_cmdline_user_args()
var prior_trim="--prior-trim" in OS.get_cmdline_user_args()
var original_layout="--prior-aisles" in OS.get_cmdline_user_args()

# Keep the medicine mirror against plaster. The high privacy sash
# belongs above the toilet, well clear of the mirror and its lamp.
func facade(x,z,yaw:float,half:float,holes:Array)->void:
	if not prior_trim and yaw==180. and floor_y==0. and is_equal_approx(z,-depth):
		holes=holes.duplicate(true)
		holes[2]=[4.38,1.08,1.64]
	super.facade(x,z,yaw,half,holes)

func at(x,y,z,angle:=0.)->void:
	# The Tyler writing chair must pull back clear of the window armchair.
	if address=="Oak-4" and layer=="decor_up" and furnishing_slot=="spare" and is_equal_approx(z,4.83) and "--prior-pullout" not in OS.get_cmdline_user_args():
		x-=.362
	if not prior_trim and layer=="decor_up":
		if furnishing_slot=="master" and is_equal_approx(z,depth-.916):z-=.302
		if address=="Ridge-7" and furnishing_slot=="study" and is_equal_approx(z,.678-depth):z+=.054
	if not original_layout:
		# The book and mug remain on their own tables. Do not narrow
		# the hallway or move the sofa under the window.
		if layer=="decor" and furnishing_slot=="lounge" and is_equal_approx(x,2.47-width) and is_equal_approx(z,2.39):
			x+=.304
		if layer=="decor_up" and address=="Ridge-7" and furnishing_slot=="spare" and is_equal_approx(x,width-2.44):
			x-=.273
	super.at(x,y,z,snappedf(angle,90.) if layer in ["outside","story"] else angle)

# Rowe has a partition where the other houses have an open kitchen.
# A cased opening links dining and kitchen without routing via the yard.
func partition(x,z,yaw,w,door:=100.)->void:
	if address=="Six-4" and floor_y==0. and x>0. and z==0. and yaw==0. and door>=90.:
		door=2.29-x
	super.partition(x,z,yaw,w,door)

func room(p:Vector3)->String:
	# The east rooms on the upper level start beyond the stair bypass.
	if floor_index==1 and p.x>.99 and p.x<2.313 and absf(p.z)<depth-.1655:
		return "Hành lang"
	return super.room(p)

func upper_east()->void:
	super.upper_east()
	if address=="Oak-4" and "--prior-pullout" not in OS.get_cmdline_user_args() and "--prior-oak-interior" not in OS.get_cmdline_user_args():
		# HallHouse finishes in the window desk's own frame.
		preload("oak_keepsakes.gd").field_notes(self)

# Rowe's two upstairs beds and guest room have four dining places.
func dining()->void:
	if address=="Ridge-7" and preload("ridge_interiors.gd").enabled():
		super.dining()
		preload("laurel_interiors.gd").add_place(self,"bishop",spec[11],spec[12],"seat-c","Phòng ăn")
		return
	if address!="Six-4" or not preload("park_interiors.gd").enabled():
		super.dining()
		return
	var old=frame
	frame.origin=Vector3(3.953,0.,2.408)
	super.dining()
	var seats=preload("laurel_interiors.gd")
	seats.add_place(self,"rowe",spec[11],spec[12],"seat-c","Phòng ăn")
	frame=frame.rotated_local(Vector3.UP,PI)
	seats.add_place(self,"rowe",spec[11],spec[12],"seat-d","Phòng ăn")
	frame=old

func fit():
	super.fit()
	if address=="Oak-4":preload("oak_keepsakes.gd").fit(self)
	elif address=="Six-4":preload("park_interiors.gd").fit(self)
	elif address=="Ridge-7":preload("ridge_interiors.gd").fit(self)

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

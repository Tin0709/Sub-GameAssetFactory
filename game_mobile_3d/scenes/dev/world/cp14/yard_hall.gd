extends "../hall_house.gd"
## Keep the upper storey, independent roof fade and furniture slots.
var original_layout="--prior-aisles" in OS.get_cmdline_user_args()

func at(x,y,z,angle:=0.)->void:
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

func fit():
	super.fit()
	if address=="Oak-4":preload("oak_keepsakes.gd").fit(self)

func finish()->void:
	preload("house_floor.gd").attach(self)
	super.finish()

extends "../hall_house.gd"
## Keep the upper storey, independent roof fade and furniture slots.
func at(x,y,z,angle:=0.)->void:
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

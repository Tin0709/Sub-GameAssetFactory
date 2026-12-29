extends "../hall_house.gd"
## Keep the upper storey, independent roof fade and furniture slots.
func at(x,y,z,angle:=0.)->void:
	super.at(x,y,z,snappedf(angle,90.) if layer in ["outside","story"] else angle)

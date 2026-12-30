extends RefCounted
## CP14 only. Keep the original tagged assets, the source lots in the
## ArchitectureLab and the Farmhouse's own service ell intact.
class TownHouse extends "res://scenes/dev/architecture/creek/residential.gd":
	func furnish()->void:
		super.furnish()
		preload("heritage_interiors.gd").fit(self,NAMES[style])

	func dining()->void:
		var old=frame
		if style==2 and preload("heritage_interiors.gd").enabled():
			frame=frame.rotated_local(Vector3.UP,PI)
		super.dining()
		preload("heritage_interiors.gd").places(self,NAMES[style])
		frame=old

	func quilt(x,z,w,d,c,trim)->void:
		if "--prior-rug" in OS.get_cmdline_user_args():super.quilt(x,z,w,d,c,trim)
		else:preload("house_floor.gd").woven(self,x,z,w,d,c)

	func finish()->void:
		preload("house_floor.gd").attach(self)
		super.finish()

	func _init():
		television_lift=.0125

	# Match the two pieces of Miller's strip light to the carport roof.
	# Leave its illumination, columns and workshop on their original layers.
	func at(x,y,z,angle:=0.)->void:
		if style==0 and layer=="outside" and is_equal_approx(x,7.86) and is_equal_approx(z,-.5):
			layer="roof"
		if style==1 and layer=="outside" and is_equal_approx(x,-3.369) and is_equal_approx(z,5.355) and "--prior-trim" not in OS.get_cmdline_user_args():
			y=.007
		if style==1 and furnishing_slot=="shed" and is_equal_approx(x,-3.879) and is_equal_approx(z,-7.628) and "--prior-fittings" not in OS.get_cmdline_user_args():
			y=-.005
		super.at(x,y,z,angle)

	func emitter(x,y,z,r,energy,group:int)->void:
		super.emitter(x,y,z,r,energy,group)
		if style==0 and layer=="roof" and is_equal_approx(frame.origin.x,7.86) and is_equal_approx(frame.origin.z,-.5):
			layer="outside"

	func planter(x,y,z,floral:=true)->void:
		# Laurel's pots were almost entirely inside the foundation hedge.
		if style==1 and layer=="outside" and "--prior-trim" not in OS.get_cmdline_user_args():
			if furnishing_slot in ["entry-1","entry1"]:
				x=signf(x)*1.735
				z=6.073
				y=.007
			elif furnishing_slot=="porch":y=.007
		super.planter(x,y,z,floral)

	func hearth(art_depth:=.38)->void:
		# Back of the picture frame touches the face of the chimney.
		super.hearth(maxf(art_depth,.3565+.0375))

	func mug(x,y,z,c)->void:
		var saved=frame
		if furnishing_slot=="seat-b":
			frame=frame.rotated_local(Vector3.UP,PI)
			x=-x
			z=-z
		super.mug(x,y,z,c)
		frame=saved

	func quilting()->void:
		super.quilting()
		# The sewing machine sole needs to sit on, not pass through,
		# the .793 m table. Leave the quilt and the needle height alone.
		for item in furniture_rows:
			if item.id!="creek.sewing":continue
			for span in item.bins.values():
				var key=Vector3i(0,span[2],0)
				var parts=batches[span[3]][key]
				for idx in range(span[0],span[1]):
					var tr:Transform3D=parts[idx*3]
					if not is_equal_approx(tr.origin.y,.833):continue
					tr.origin.y=.84125
					tr.basis.y=Vector3.UP*.0965
					parts[idx*3]=tr

	func upper_east()->void:
		super.upper_east()
		# Bottom of the observatory's interaction hull rests on the slab.
		for item in furniture_rows:
			if item.id!="creek.telescope":continue
			var shape=solid.get_child(item.first)
			var inset=H-(shape.position.y-shape.shape.size.y*.5)
			shape.position.y+=inset*.5
			shape.shape.size.y-=inset
		if "--prior-hawkins-interior" not in OS.get_cmdline_user_args():
			preload("hawkins_keepsakes.gd").fit(self)

class FarmHouse extends "res://scenes/dev/architecture/creek/farmhouse.gd":
	func furnish()->void:
		super.furnish()
		preload("heritage_interiors.gd").fit(self,"Holloway")

	func dining()->void:
		var old=frame
		if preload("heritage_interiors.gd").enabled():at(3.711,0.,2.654,90.)
		super.dining()
		preload("heritage_interiors.gd").places(self,"Holloway")
		frame=old

	func quilt(x,z,w,d,c,trim)->void:
		if "--prior-rug" in OS.get_cmdline_user_args():super.quilt(x,z,w,d,c,trim)
		else:preload("house_floor.gd").woven(self,x,z,w,d,c)

	func finish()->void:
		preload("house_floor.gd").attach(self)
		super.finish()

	func _init():
		television_lift=.0125

	func mug(x,y,z,c)->void:
		var saved=frame
		if furnishing_slot=="seat-b":
			frame=frame.rotated_local(Vector3.UP,PI)
			x=-x
			z=-z
		super.mug(x,y,z,c)
		frame=saved

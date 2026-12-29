extends RefCounted
# Dual-paraboloid lamps project long triangles poorly at close range.
# Keep the visible boards intact and tessellate only a buried blocker.
static func add_to(p:Node3D,frame:Transform3D,length:float,width:float,thickness:float):
	var slab:=BoxMesh.new()
	slab.size=Vector3(length-.04,thickness,width-.04)
	slab.subdivide_width=ceili(length/1.2)-1
	slab.subdivide_depth=ceili(width/1.2)-1
	var blocker:=MeshInstance3D.new()
	blocker.name="DeckOccluder"
	blocker.mesh=slab
	blocker.transform=frame
	blocker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	p.add_child(blocker)

# Project rail shadows between posts, not across the entire crossing.
static func rail(p,level:float,z:float,length:float,height:float,width:float,tint:String):
	var count:=ceili(length if height>=.2 else length*.5)
	var step:=length/count
	for i in count:
		p.box((i+.5)*step-length*.5,level,z,step,height,width,tint)

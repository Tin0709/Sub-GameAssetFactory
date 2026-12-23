extends RefCounted
## Soft, camera-independent ground occlusion from the finished static layout.
## A single R8 channel covers a 64 m square in the caller's local frame.
const SIDE:=768
const DENSITY:=12.
const CENTER:=Vector2(0.,-4.)

static func field(solids:Array, center:=CENTER) -> ImageTexture:
	var image:=Image.create(SIDE,SIDE,false,Image.FORMAT_R8)
	for box:CollisionShape3D in solids:
		if not box.shape is BoxShape3D:continue
		var size:Vector3=box.shape.size
		if box.position.y-size.y*.5>.5 or size.y<.12 or maxf(size.x,size.z)>20.:continue
		# The opacity is light under raised objects, strongest under solid bases.
		var strength:=clampf(size.y*.27,.14,.42)
		var width:=clampf(size.y*.24,.22,.59)
		var half_size:=Vector2(size.x,size.z)*.5
		var at:=Vector2(box.position.x,box.position.z)
		var local_x:=Vector2(box.basis.x.x,box.basis.x.z)
		var local_z:=Vector2(box.basis.z.x,box.basis.z.z)
		var extent:=local_x.abs()*half_size.x+local_z.abs()*half_size.y+Vector2.ONE*width
		var start:=((at-extent-center)*DENSITY+Vector2.ONE*SIDE*.5).floor().max(Vector2.ZERO)
		var end:=((at+extent-center)*DENSITY+Vector2.ONE*SIDE*.5).ceil().min(Vector2.ONE*SIDE)
		for z in range(int(start.y),int(end.y)):
			for x in range(int(start.x),int(end.x)):
				var d:Vector2=(Vector2(x+.5,z+.5)-Vector2.ONE*SIDE*.5)/DENSITY+center-at
				var outer:=(Vector2(local_x.dot(d),local_z.dot(d)).abs()-half_size).max(Vector2.ZERO)
				var distance:=outer.length()
				if distance>=width:continue
				var falloff:=1.-distance/width
				var value:=maxf(image.get_pixel(x,z).r,strength*falloff*falloff)
				image.set_pixel(x,z,Color(value,0,0))
	return ImageTexture.create_from_image(image)

static func bake(world:Node3D, shader:Shader) -> void:
	var atlas:=field(world.get_node("Solids").get_children())
	for node:MeshInstance3D in world.find_children("*","MeshInstance3D",true,false):
		var material:=node.material_override as ShaderMaterial
		if material and material.shader==shader:
			material.set_shader_parameter("contact",atlas)
			material.set_shader_parameter("contact_field",Vector3(CENTER.x,CENTER.y,DENSITY/SIDE))

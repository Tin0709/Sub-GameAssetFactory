extends RefCounted
## 64 plots share one 1.125 MiB RG8 atlas. Each footprint occupies a 32 m tile.
## Stamp only fixed outdoor solids before deferred furniture streams in.
const PITCH=3
const SIDE=32
const SIZE=SIDE*PITCH
var page:Image
var corner:Vector2i
var origin:Vector2
var plan
var downtown:bool

func rect(center:Vector2,half:Vector2,angle:float,fade:float,value:float):
	if downtown:
		plan.frame=Transform3D(Basis(Vector3.UP,angle),Vector3(center.x,0.,center.y))
		plan.shade(0.,0.,2.*half.x,2.*half.y,fade,value)
		return
	var c:Vector2=(center-origin)*PITCH
	var extent=absf(cos(angle))*half+absf(sin(angle))*Vector2(half.y,half.x)
	var r:Vector2=(extent+Vector2.ONE*fade)*PITCH
	var axes=Transform2D(angle,Vector2.ZERO)
	for y in range(maxi(0,floori(c.y-r.y)),mini(SIZE,ceili(c.y+r.y))):
		for x in range(maxi(0,floori(c.x-r.x)),mini(SIZE,ceili(c.x+r.x))):
			var delta:Vector2=(axes*(Vector2(x+.5,y+.5)-c)).abs()-half*PITCH
			var d:float=delta.max(Vector2.ZERO).length()
			var opacity:float=value*(1.-smoothstep(0.,fade*PITCH,d))
			if opacity>page.get_pixel(corner.x+x,corner.y+y).r:
				page.set_pixel(corner.x+x,corner.y+y,Color(opacity,0.,0.))

# Lab only. A single pad follows the active sample, so rebuilding the
# selection also releases the last contact texture (9 KiB, no extra light).
func review_floor(b):
	page=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_R8)
	origin=-Vector2.ONE*16.
	rect(Vector2.ZERO,Vector2(b.width,b.depth),0.,1.32,.82)
	for part in b.solid.get_children():
		var tx:Transform3D=part.transform
		var half:Vector3=part.shape.size*.5
		if tx.origin.y-half.y>.18:continue
		if absf(tx.origin.x)+half.x<b.width and absf(tx.origin.z)+half.z<b.depth:continue
		rect(Vector2(tx.origin.x,tx.origin.z),Vector2(half.x,half.z),tx.basis.get_euler().y,.59,.51)
	var pad=MeshInstance3D.new()
	pad.name="ReviewLawn"
	pad.mesh=BoxMesh.new()
	pad.mesh.size=Vector3(34.32,.19,28.6)
	pad.position.y=-.121
	pad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var turf=ShaderMaterial.new()
	turf.shader=preload("review_lawn.gdshader")
	turf.set_shader_parameter("contact",ImageTexture.create_from_image(page))
	pad.material_override=turf
	b.add_child(pad)

func stamp_tile(base:Vector2,tile:int,pixels:PackedByteArray,land):
	assert(tile<64)
	origin=base
	corner=Vector2i(tile%8,tile>>3)*SIZE
	for z in range(2,30):
		var idx:int=land.index(origin.x+2.,origin.y+z)*3
		for x in range(2,30):
			if pixels[idx]==13:
				# Render-only address; keep physical land classes untouched.
				pixels[idx]=20+roundi(pixels[idx+2]*7./255.)
				pixels[idx+1]=int(corner.x/PITCH)+x
				pixels[idx+2]=int(corner.y/PITCH)+z
			idx+=3

# Project window light onto the existing lawn chart. One channel for
# fixed occlusion, one for warm light. No extra lamp nodes or shadow maps.
# Stable per opening. Keep the colour on the MultiMesh so a distant
# camera or a rotated house never rounds a pane into a different circuit.
static func bulb(pane:Transform3D)->Color:
	var at=pane.origin
	var key=hash(Vector3i((at*8.).round()))
	var setting=posmod(key,23)
	var low=setting<9
	var watts=.0 if setting<4 else .114 if low else .39 if setting<14 else .715 if setting<19 else 1.
	var colour=Color(1.,.32,.046) if low else Color(1.,.449,.082) if (key&32)!=0 else Color(1.,.558,.154)
	colour.a=watts
	return colour

static func on_trim(image:Image,house):
	# The same blue channel as the existing doorway. Project only onto
	# the short return, with a narrow penumbra above the casing.
	var ppm=float(image.get_width())/48.
	# Carry the porch return onto the existing brick/flagstone walk.
	# Its mesh joins the separate street apron at local z=11 m.
	if not house.counter_front:
		var door=house.entrance
		var edge=house.depth+house.spec[6][2]
		var reach=minf(11.,edge+3.8)
		var x0=floori((door+21.)*ppm)
		var x1=ceili((door+27.)*ppm)
		var gain=.46
		for j in range(floori((house.depth+20.)*ppm),ceili((reach+20.)*ppm)):
			var z=(j+.5)/ppm-20.
			var near=smoothstep(house.depth-.2,edge,z)
			var fall=1.-smoothstep(edge-.24,reach,z)
			for i in range(x0,x1):
				var x=absf((i+.5)/ppm-24.-door)
				var side=1.-smoothstep(.25,1.51+near*.63,x)
				var texel=image.get_pixel(i,j)
				texel.b=maxf(texel.b,gain*side*fall*(.66+.34*near))
				image.set_pixel(i,j,texel)
	var back=house.transform.affine_inverse()
	for pane in house.porch_panes:
		var flux=1. if house.counter_front else bulb(pane).a
		if flux==0.:continue
		var local=back*pane
		var centre=Vector2(local.origin.x,local.origin.z)
		var facing=Vector2(local.basis.z.x,local.basis.z.z).normalized()
		if facing.dot(centre)<0.:facing=-facing
		var half=local.basis.x.length()*.5
		var reach=ceili((half+3.3)*ppm)
		var base=(centre+Vector2(24.,20.))*ppm
		for j in range(maxi(0,int(base.y)-reach),mini(image.get_height(),int(base.y)+reach)):
			for i in range(maxi(0,int(base.x)-reach),mini(image.get_width(),int(base.x)+reach)):
				var rel=(Vector2(i+.5,j+.5)-base)/ppm
				var d=rel.dot(facing)
				if d<-.4 or d>3.2:continue
				var side=absf(rel.cross(facing))
				var core=half+.22*d
				if side>core+1.:continue
				var light=flux*(1.-smoothstep(core*.54,core+1.,side))
				light*=smoothstep(-.42,.18,d)*(1.-smoothstep(.42,3.2,d))
				var texel=image.get_pixel(i,j)
				texel.b=maxf(texel.b,light*(.97 if house.counter_front else .67))
				image.set_pixel(i,j,texel)

# Along Park, the clipped lawns end only a metre behind the sills.
# Include the adjoining meadow in the same footprint. Leave roads out.
const MEADOW=Rect2(-75.,106.,112.,7.)
var road_edge=false
func receiver(pos:Vector2,land):
	var kind=land.kind(pos.x,pos.y)
	return kind==13 or (road_edge and (kind==0 or kind==2) and MEADOW.has_point(pos))

func pool(pane:Transform3D,home:Vector2,land):
	var at=Vector2(pane.origin.x,pane.origin.z)
	var facing=Vector2(pane.basis.z.x,pane.basis.z.z).normalized()
	if facing.dot(at-home)<0.:facing=-facing
	var flux=bulb(pane).a
	if flux==0.:return
	var width=pane.basis.x.length()*.47
	# A shaded lamp spreads close to the wall. An open sash throws
	# a longer, softer trapezoid at a slight angle to the sill.
	var skew=sin(at.x*1.23+at.y*2.54)*.195
	var reach=2.7+1.7*flux+1.5*width
	var mid=(at+facing*(reach*.5)-origin)*PITCH
	var extent=ceili((reach*.5+width+1.68)*PITCH)
	for z in range(maxi(0,int(mid.y)-extent),mini(SIZE,int(mid.y)+extent)):
		for x in range(maxi(0,int(mid.x)-extent),mini(SIZE,int(mid.x)+extent)):
			var rel=origin+Vector2(x+.5,z+.5)/PITCH-at
			var d=facing.dot(rel)
			if d<0. or d>=reach:continue
			var crossfall=absf(rel.cross(facing)+skew*d)
			var core=width+.16*d
			var soft=.64+.52*d
			if crossfall>=core+soft:continue
			var fade=1.-smoothstep(.14*core,core+soft,crossfall)
			var power=flux*fade*smoothstep(0.,.64,d)*(1.-smoothstep(.45,reach,d))/(1.+d*d*.06)
			# Feather over the last metre of grass. Asphalt, concrete and
			# other survey classes retain their own road-light treatment.
			var world=origin+Vector2(x+.5,z+.5)/PITCH
			if not receiver(world,land):continue
			var f=world-world.floor()
			if not receiver(world+Vector2.RIGHT,land):power*=smoothstep(.07,.95,1.-f.x)
			if not receiver(world+Vector2.LEFT,land):power*=smoothstep(.07,.95,f.x)
			if not receiver(world+Vector2.DOWN,land):power*=smoothstep(.07,.95,1.-f.y)
			if not receiver(world+Vector2.UP,land):power*=smoothstep(.07,.95,f.y)
			var p=page.get_pixel(corner.x+x,corner.y+z)
			p.g=1.-(1.-p.g)*(1.-power)
			page.set_pixel(corner.x+x,corner.y+z,p)

# Only fixed uprights touching the porch. The approach is flush with
# the lawn, so a single dark rectangle across the doorway would read
# as a false step. Bake before the window pass writes the green channel.
func porch_feet(home):
	# Civic buildings use the same entry dimensions and local solid frame.
	if home.address not in home.LOTS and home.address not in home.CIVIC:return
	var reach:float=home.depth+home.spec[6][2]
	for part in home.solid.get_children():
		if not part.shape is BoxShape3D:continue
		var local:Vector3=part.position
		if local.z<=home.depth+.1 or local.z>reach+.1:continue
		var half:Vector3=part.shape.size*.5
		if local.y-half.y>.08 or local.y+half.y<.1:continue
		if maxf(half.x,half.z)>.32:continue
		var tx:Transform3D=home.transform*part.transform
		rect(Vector2(tx.origin.x,tx.origin.z),Vector2(half.x,half.z),tx.basis.get_euler().y,.53,.73)

# Ground contact follows the rendered supports in backyard.gd. The
# collision box of a picnic set includes air below the seats.
const LEG_OFFSETS={
	"creek.picnic_set":Vector2(.784,.635),
	"creek.potting_bench":Vector2(.945,.303),
	"creek.pull_wagon":Vector2(.336,.294),
}
func yard_objects(b):
	for item in b.furniture_rows:
		if item.room!="Sân sau" and item.id!="creek.firewood":continue
		for i in range(item.first,item.last):
			var part=b.solid.get_child(i)
			var tx:Transform3D=b.transform*part.transform
			var half:Vector3=part.shape.size*.5
			if item.id=="creek.swing_frame":
				# Project each splayed upright down its own local Y axis.
				if half.y<1.:continue
				var foot=tx.origin-tx.basis.y*half.y
				rect(Vector2(foot.x,foot.z),Vector2(.116,.119),tx.basis.get_euler().y,.46,.72)
				continue
			if tx.origin.y-half.y-b.position.y>.22:continue
			var pos=Vector2(tx.origin.x,tx.origin.z)
			var angle=tx.basis.get_euler().y
			var size=Vector2(half.x,half.z)
			if not LEG_OFFSETS.has(item.id):
				rect(pos,size,angle,.64,.56)
				continue
			var wheel=item.id=="creek.pull_wagon"
			rect(pos,size*.76,angle,.58,.37 if wheel else .25)
			var offset:Vector2=LEG_OFFSETS[item.id]
			for x in [-offset.x,offset.x]:
				for z in [-offset.y,offset.y]:
					var foot=tx*Vector3(x,0.,z)
					rect(Vector2(foot.x,foot.z),Vector2(.125,.05) if wheel else Vector2(.065,.075),angle,.42,.75)

# Oak, Sixth and Park have narrower yards than the outlying houses.
# Page by street, not by owner. The two-metre apron on each tile receives
# the same windows as its neighbour so interpolation crosses the join.
func street_lawns(rows:Array,tile:int,pixels:PackedByteArray,land)->int:
	var bases=[]
	for i in 5:bases.append(Vector2(-45.+28*i,-82.))
	for i in 3:bases.append(Vector2(-78.,-92.+28*i))
	for i in 4:bases.append(Vector2(MEADOW.position.x+28*i,85.))
	if tile+bases.size()>64:
		push_warning("Street lawns need 12 free chart tiles")
		return tile
	var lamps=preload("lamps.gd")
	downtown=false
	if not "--old-lamps" in OS.get_cmdline_user_args() and "dark_counter" not in OS.get_cmdline_user_args():
		plan.porch_strip=Image.create_empty(lamps.DIM.x,lamps.DIM.y,false,Image.FORMAT_R8)
	for base in bases:
		road_edge=base.y==85.
		if road_edge and base.x==MEADOW.position.x:
			land.mat.set_shader_parameter("park_back",Vector4(base.x,base.y,tile,MEADOW.position.y))
		var core=Rect2(base,Vector2(28.,28.))
		var edge=core.grow(2.)
		# Preserve contiguous addresses even on an unoccupied parcel.
		stamp_tile(base-Vector2(2.,2.),tile,pixels,land)
		tile+=1
		# Urban lawn geometry reads this chart, not the road contact
		# texture. Stamp all root shade before writing the second channel.
		for home in rows:
			if edge.grow(16.).has_point(Vector2(home.position.x,home.position.z)):
				# Match the street-side footprint in county.lot_home. This
				# chart owns lawn pixels, including the adjacent tile apron.
				rect(Vector2(home.position.x,home.position.z),Vector2(home.width,home.depth),home.rotation.y,1.4,.74)
				porch_feet(home)
				yard_objects(home)
				land.flora.borders.contact(home,self)
				yard_contacts(home)
		for home in rows:
			var pos=Vector2(home.position.x,home.position.z)
			if not edge.grow(16.).has_point(pos):continue
			for pane in home.porch_panes:pool(pane,pos,land)
		# Continue exactly the same pool across asphalt, concrete or pavers.
		# Each 28 m core owns its street pixels exclusively. Leave the texture
		# perimeter dark so distant clamped samples cannot inherit the glow.
		if plan.porch_strip:
			var start=Vector2i((base+lamps.OFFSET)*2.)
			for j in mini(56,lamps.DIM.y-1-start.y):
				var y=corner.y+6+floori((j+.5)*1.5)
				for i in 56:
					var x=corner.x+6+floori((i+.5)*1.5)
					var flux=page.get_pixel(x,y).g
					if flux>.0:plan.porch_strip.set_pixel(start.x+i,start.y+j,Color(flux*.95,0.,0.))
	if plan.porch_strip:
		for home in rows:
			if home.spec[7]=="car":cross_drive(home,lamps.OFFSET)
	return tile

# A garage apron belongs to its house as far as z=11 m. Catch light
# from the adjacent house as well as from its own wall.
func cross_drive(home,offset:Vector2):
	var changed=false
	for j in range(floori((20.+home.depth)*2.),63):
		for i in range(floori((24.+home.width)*2.),ceili((28.+home.width)*2.)):
			var at=home.transform*Vector3((i+.5)*.5-24.,0.,(j+.5)*.5-20.)
			var px=Vector2i((Vector2(at.x,at.z)+offset)*2.)
			var flux=plan.porch_strip.get_pixelv(px).r*.48
			if flux<.004:continue
			var c=home.field.get_pixel(i,j)
			if c.b>=flux:continue
			c.b=flux
			home.field.set_pixel(i,j,c)
			changed=true
	if changed:home.mat.get_shader_parameter("irradiance").update(home.field)

func yard_contacts(b):
	for item in b.furniture_rows:
		if item.room!="Sân sau" and item.id!="creek.firewood":continue
		for i in range(item.first,item.last):
			var part=b.solid.get_child(i)
			var tx:Transform3D=b.transform*part.transform
			var half:Vector3=part.shape.size*.5
			if tx.origin.y-half.y-b.position.y>.22:continue
			var post=item.id=="creek.washline"
			var foot=Vector2(.142,.142) if post else Vector2(half.x,half.z)
			rect(Vector2(tx.origin.x,tx.origin.z),foot,tx.basis.get_euler().y,.51 if post else .64,.94 if post else .56)

func bake(district,land):
	page=Image.create_empty(8*SIZE,8*SIZE,false,Image.FORMAT_RG8)
	plan=district
	var tile=0
	var saved=district.frame
	var street=[]
	var pixels:PackedByteArray=land.land.duplicate()
	for row in district.yards:
		# These courts have their own paving and spill. A 28 m lawn tile
		# would be entirely hidden and could evict 12 existing street pages.
		# Camp turf and trail have no class-13 lawn addresses. A page
		# here would evict the residential night lighting for no readers.
		if row[0] in ["Camp-H","Camp-L","Camp-A","Camp-W","Pine-T","Gap-R","Camp-S"]:continue
		if row[0]=="Mill-M" or row[0].begins_with("SV-"):continue
		var b=row[2]
		var pos:Vector2=row[1]
		# Keep the shared 8 x 8 contact atlas for lawns, not the paved
		# lumber yard. CP14's downtown is west of the old ink mask.
		if land.compact_world and (row[0]=="Mill-Y" or tile>=64):continue
		downtown=not land.compact_world and land.ground(pos.x,pos.y)<-.10 and absf(pos.x)<102. and absf(pos.y)<106.
		if not downtown:
			stamp_tile(pos.floor()-Vector2(16,16),tile,pixels,land)
			tile+=1
			rect(pos,Vector2(b.width,b.depth),b.rotation.y,1.32,.82)
			porch_feet(b)
			land.flora.borders.contact(b,self)
		yard_objects(b)
		if not downtown:
			for pane in b.porch_panes:pool(pane,pos,land)
		elif not b.porch_panes.is_empty():street.append(b)
	# The farm lots share the existing 8x8 atlas. Tile only occupied
	# segments of the two verges, with two extra border metres per edge.
	var shelter=land.flora.borders.windbreak
	if not shelter.is_empty():
		downtown=false
		for z in [-62.,28.]:
			for x in [106.,134.,162.,190.]:
				var base=Vector2(x,z)
				var area=Rect2(base,Vector2(28.,28.)).grow(2.35)
				var hits=false
				for root in shelter:
					var pos=Vector2(root.x,root.z)
					if not area.has_point(pos):continue
					if not hits:
						stamp_tile(base-Vector2(2.,2.),tile,pixels,land)
						tile+=1
						hits=true
					rect(pos,Vector2(.28,.28),0.,1.88,.86)
	if not street.is_empty() and "unlit_lawn" not in OS.get_cmdline_user_args():
		tile=street_lawns(street,tile,pixels,land)
	district.frame=saved
	if "lamp_data" in OS.get_cmdline_user_args():print("GREEN tiles ",tile)
	land.mat.set_shader_parameter("plot_contact",ImageTexture.create_from_image(page))
	return pixels

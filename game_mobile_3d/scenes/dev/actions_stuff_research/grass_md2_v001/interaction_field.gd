extends RefCounted
## Local active-cell spring work; one bulk texture upload serves all foliage.
const SIZE:=64
const EXTENT:=34.
const CELL:=EXTENT/SIZE
const STEP:=1./60.
const RADIUS:=1.40
const RESPONSE:=23.
const RECOVERY:=7.8
const DAMPING:=.14
var size:=SIZE
var extent:=EXTENT
var cell:=CELL
var x:=PackedFloat32Array()
var z:=PackedFloat32Array()
var vx:=PackedFloat32Array()
var vz:=PackedFloat32Array()
var marked:=PackedByteArray()
var contact_weights:=PackedFloat32Array()
var pixels:=PackedByteArray()
var previous_pixels:=PackedByteArray()
var active:=PackedInt32Array()
var image:Image
var texture:ImageTexture
var previous_image:Image
var previous_texture:ImageTexture
var revision:=0
var uploaded_revision:=-1
var reuse_previous_upload := false
var accumulator:=0.
var previous:=Vector3.ZERO
var initialized:=false
var update_usec:=0
var surface_height_provider:Callable # Optional original stepped-terrain adapter.
var _texture_format := Image.FORMAT_RGBAH
var _pixel_stride := 8

func _init(covered_extent:float=EXTENT,two_channels:=false)->void:
	if two_channels:
		_texture_format = Image.FORMAT_RGH
		_pixel_stride = 4
	extent=maxf(EXTENT,covered_extent)
	size=maxi(SIZE,roundi(extent/CELL))
	cell=extent/float(size)
	# Packed arrays have value semantics; allocate each member explicitly.
	x.resize(size*size);z.resize(size*size);vx.resize(size*size);vz.resize(size*size)
	contact_weights.resize(size*size)
	marked.resize(size*size);marked.fill(0)
	pixels.resize(size*size*_pixel_stride);pixels.fill(0)
	previous_pixels=pixels.duplicate()
	image=Image.create_from_data(size,size,false,_texture_format,pixels)
	texture=ImageTexture.create_from_image(image)
	previous_image=Image.create_from_data(size,size,false,_texture_format,previous_pixels)
	previous_texture=ImageTexture.create_from_image(previous_image)

func reset()->void:
	x.fill(0.);z.fill(0.);vx.fill(0.);vz.fill(0.);contact_weights.fill(0.);marked.fill(0);pixels.fill(0);active.clear()
	previous_pixels=pixels.duplicate();revision+=1
	accumulator=0.;initialized=false
	upload(true)

## Move a travelling field by whole texels. Keep both interpolation
## endpoints, spring velocity and the previous actor sample in world sync.
func move_origin(offset: Vector2i) -> void:
	if offset == Vector2i.ZERO:
		return
	if absi(offset.x) >= size or absi(offset.y) >= size:
		reset()
		return
	var old_x := x.duplicate()
	var old_z := z.duplicate()
	var old_vx := vx.duplicate()
	var old_vz := vz.duplicate()
	var weights := contact_weights.duplicate()
	var old_pixels := pixels.duplicate()
	var old_previous := previous_pixels.duplicate()
	x.fill(0.)
	z.fill(0.)
	vx.fill(0.)
	vz.fill(0.)
	marked.fill(0)
	contact_weights.fill(0.)
	pixels.fill(0)
	previous_pixels.fill(0)
	var kept := 0
	for i in active.size():
		var src := active[i]
		var col := src % size - offset.x
		var row := src / size - offset.y
		if col < 0 or row < 0 or col >= size or row >= size:
			continue
		var dst := row * size + col
		x[dst] = old_x[src]
		z[dst] = old_z[src]
		vx[dst] = old_vx[src]
		vz[dst] = old_vz[src]
		contact_weights[dst] = weights[src]
		marked[dst] = 1
		active[kept] = dst
		kept += 1
		for channel in _pixel_stride:
			pixels[dst * _pixel_stride + channel] = old_pixels[src * _pixel_stride + channel]
			previous_pixels[dst * _pixel_stride + channel] = old_previous[src * _pixel_stride + channel]
	active.resize(kept)
	previous -= Vector3(offset.x * cell, 0., offset.y * cell)
	revision += 1
	uploaded_revision = -1


func _stamp(point:Vector3)->void:
	if point.y>1.25 and not surface_height_provider.is_valid():return
	var a:=Vector2(point.x,point.z)
	var minimum:=Vector2i(floori((a.x-RADIUS+extent*.5)/cell),floori((a.y-RADIUS+extent*.5)/cell))
	var maximum:=Vector2i(floori((a.x+RADIUS+extent*.5)/cell),floori((a.y+RADIUS+extent*.5)/cell))
	for row in range(maxi(0,minimum.y),mini(size-1,maximum.y)+1):
		for col in range(maxi(0,minimum.x),mini(size-1,maximum.x)+1):
			var index:=row*size+col
			if marked[index]==0:marked[index]=1;active.append(index)

func advance(delta:float,point:Vector3,velocity:Vector3)->void:
	var start:=Time.get_ticks_usec()
	# Existing editor play sessions can hot-reload this new state member.
	if contact_weights.size()!=size*size:contact_weights.resize(size*size);contact_weights.fill(0.)
	if not initialized:previous=point;initialized=true
	if point.distance_squared_to(previous)>16.:reset();previous=point;initialized=true
	var duration:=clampf(delta,0.,.1333333)
	accumulator+=duration
	var steps:=floori((accumulator+.0000001)/STEP)
	if steps==0:return
	accumulator-=steps*STEP
	var planar:=Vector2(velocity.x,velocity.z)
	var speed:=planar.length();var forward:=planar/maxf(speed,.00001)
	for step in steps:
		# Independent snapshot of the final two FIXED ticks, even at30FPS.
		# The renderer follows the same delayed interpolation as the actor.
		previous_pixels=pixels.duplicate()
		var at:=previous.lerp(point,float(step+1)/float(steps))
		_stamp(at)
		var ground_gain:=1.-smoothstep(.25,1.25,maxf(0.,at.y))
		var maximum_amplitude:=minf(.96,.46+.085*speed)
		var movement_gain:=.90*speed/(speed+.4)
		var i:=active.size()-1
		while i>=0:
			var index:=active[i];var row:=index/size;var col:=index%size
			var root_point:=Vector2((col+.5)*cell-extent*.5,(row+.5)*cell-extent*.5)
			var receiver_gain:=ground_gain
			if surface_height_provider.is_valid():
				var support:float=surface_height_provider.call(root_point.x,root_point.y)
				receiver_gain=1.-smoothstep(.5,1.5,absf(at.y-support)) if is_finite(support) else 0.
			var amplitude:=maximum_amplitude*receiver_gain
			var away:=root_point-Vector2(at.x,at.z);var distance:=away.length()
			var q:=clampf(1.-distance/RADIUS,0.,1.);var falloff:=q*q*(3.-2.*q)
			var direction:=away/maxf(distance,.00001)*.70+forward*movement_gain
			direction=direction/maxf(direction.length(),.12)
			var desired:=direction*(amplitude*falloff)
			var omega:=lerpf(RECOVERY,RESPONSE,falloff*receiver_gain)
			# Only newly increasing contact supplies a kick. Resting contact never
			# restarts the oscillation, and repeated brushes remain velocity-bounded.
			var contact:=falloff*receiver_gain
			var rise:=maxf(0.,contact-contact_weights[index]);contact_weights[index]=contact
			var kick:=direction*rise*(8.0+2.4*minf(speed/7.55,1.))
			var velocity_now:=(Vector2(vx[index],vz[index])+kick).limit_length(8.5)
			vx[index]=velocity_now.x;vz[index]=velocity_now.y
			# Closed-form underdamped spring: clear bend, soft reversals, fading energy.
			var damping:=DAMPING*omega;var frequency:=omega*sqrt(1.-DAMPING*DAMPING)
			var decay:=exp(-damping*STEP);var cosine:=cos(frequency*STEP);var sine:=sin(frequency*STEP)
			var ex:=x[index]-desired.x;var ez:=z[index]-desired.y
			var tx:=(vx[index]+damping*ex)/frequency;var tz:=(vz[index]+damping*ez)/frequency
			x[index]=desired.x+(ex*cosine+tx*sine)*decay;z[index]=desired.y+(ez*cosine+tz*sine)*decay
			vx[index]=(vx[index]*cosine-(damping*vx[index]+omega*omega*ex)/frequency*sine)*decay
			vz[index]=(vz[index]*cosine-(damping*vz[index]+omega*omega*ez)/frequency*sine)*decay
			if falloff==0. and absf(x[index])+absf(z[index])+absf(vx[index])+absf(vz[index])<.00002:
				x[index]=0.;z[index]=0.;vx[index]=0.;vz[index]=0.;contact_weights[index]=0.;marked[index]=0
				active[i]=active[active.size()-1];active.resize(active.size()-1)
			var pixel_offset := index * _pixel_stride
			pixels.encode_half(pixel_offset,x[index]);pixels.encode_half(pixel_offset+2,z[index])
			i-=1
	revision+=steps
	previous=point;update_usec=Time.get_ticks_usec()-start

## True means the caller must rebind the current and previous texture handles.
func upload(force_pair := false) -> bool:
	if uploaded_revision == revision:
		return false
	# After one fixed tick, the uploaded current texture is already our previous tick.
	var reuse := reuse_previous_upload and not force_pair and uploaded_revision >= 0 and revision == uploaded_revision + 1
	if reuse:
		var recycled_texture := previous_texture
		previous_texture = texture
		texture = recycled_texture
		var recycled_image := previous_image
		previous_image = image
		image = recycled_image
	else:
		previous_image.set_data(size, size, false, _texture_format, previous_pixels)
		previous_texture.update(previous_image)
	image.set_data(size, size, false, _texture_format, pixels)
	texture.update(image)
	uploaded_revision = revision
	return reuse

func sample_at(point:Vector2)->Vector2:
	var coordinate:=(point+Vector2.ONE*extent*.5)/cell-Vector2.ONE*.5
	var a:=Vector2i(floori(coordinate.x),floori(coordinate.y));var f:=coordinate-Vector2(a)
	var result:=Vector2.ZERO
	for dy in 2:
		for dx in 2:
			var col:=clampi(a.x+dx,0,size-1);var row:=clampi(a.y+dy,0,size-1);var i:=row*size+col
			result+=Vector2(x[i],z[i])*(f.x if dx==1 else 1.-f.x)*(f.y if dy==1 else 1.-f.y)
	return result

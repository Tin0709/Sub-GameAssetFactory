extends Node3D
## Single-round shoulder launcher. One reusable flight and blast per lab.
signal ground_burst(ground: Dictionary)
const WAVE_SHADER := preload("res://materials/mechanic_lab_rocket_wave.gdshader")
const HALO_SHADER := preload("res://materials/mechanic_lab_rocket_halo.gdshader")
const DEBRIS_SHADER := preload("res://materials/mechanic_lab_rocket_debris.gdshader")
const WAVE_LIFT := 0.32
const LABEL := "Rocket Jumper"
const FLIGHT_SPEED := 30.0
const FLIGHT_RANGE := 24.0
const WAVE_BOUNDS := 4.2
const NOSE_LENGTH := 0.52
# Mesh and rigid-arm solver share local grip centers (Y along the barrel).
const REAR_GRIP := Vector3(0, -0.218, -0.218)
const FORE_GRIP := Vector3(-0.087, 0.039, -0.208)
const TIP := Vector3(0, 0.72, 0)
const Field := preload("res://scripts/mechanic_lab_field_set.gd")
const CombatAudio := preload("res://scripts/mechanic_lab_combat_audio.gd")
const PRIVATE_PCM := {
    "draw": "4a8ebf165a9cb35014381e4445d832d8c50822212255c3425d76380a65bc1b15",
    "dry_fire": "57b8d4431d03406c4ab11a22b59591e917b6014a275cc2166d94ae5e4f1333c9",
    "impact": "ff9b7a94979eac0999b00440459d8b00972c15badc4adfc84831d1db427eeafc",
    "put_away": "2b87f3a9d8b747246c5995103287db0407aa988619df5edd95426ae30541568c",
    "reload_empty_0": "05f2b50f1d808613344a8c6d6e51985000297222e553d34ebbf144f7e6a1fc8f",
    "reload_empty_1": "dc3c72e7bae6fbedf9b66b4e6e91ed9a49d8af6ec99bebda4b513fe7d7b01b16",
    "reload_empty_2": "6ab026dc05d320785796d15b31933c3d83466c5929dcc5dbd1dbc52c385dfa0c",
    "reload_empty_3": "ec23362ad66b3e6f788d970ea3d561b0dd51e276fdcb9c8aafdb1331f475ecb8",
    "shoot": "083a45974e779bfa5bd5b571b2bc3e403d4b53734928c29072fb7dd87e7650a3",
    "space": "2785c121e91977a6021d4d68ec3fdd527b9f03a916701a691b69fa606078c4c4",
}

# Publish only complete sets. A missing local library keeps the previous
# launcher fallback, never a dry 100 ms detonation without its decay.
static func prepare_sounds(folder: String, bank: Dictionary) -> bool:
    var clips := {}
    for cue: String in PRIVATE_PCM:
        var file := Field.Source.verified_path(folder, LABEL + "/" + cue + ".wav", PRIVATE_PCM[cue])
        if file.is_empty():
            return false
        var stream := AudioStreamWAV.load_from_file(file)
        if stream == null:
            return false
        clips[cue] = stream
    clips.impact.set_meta(&"lab_space", clips.space)
    clips.impact.set_meta(&"lab_blast_cover", true)
    Field.Reflections.prepare(clips.impact)
    Field.Reflections.prepare(clips.shoot)
    clips.erase("space")
    for cue: String in clips:
        bank[Field.sound_group(LABEL, cue)] = [clips[cue]]
    return true

const STATS := {
    "modes":["semi"], "capacity":1, "rpm":100.0, "aim":0.20, "rays":1,
    "spread":{"move":0., "aim":0., "stand":0.},
    "mag":{"empty":{"feed":1.25,"cooldown":1.65}},
    "sequences":{"reload_empty":[[0.08,"reload_empty_0"],[0.39,"reload_empty_1"],
        [0.71,"reload_empty_2"],[0.92,"reload_empty_3"]]}
}
const PALETTE := ["281a18","473027","69452c","93613a","bc702d","df963c","ffc565","39343b","61575b","91827b","c7b5a0","fff0cf"]
static func icon() -> Texture2D:
    var image:=Image.create(24,24,false,Image.FORMAT_RGBA8)
    for x in range(2,22):
        var edge:=x<4 or x>19
        for y in range(-3 if edge else -2,4 if edge else 2):
            var k:=5 if edge else (3 if x<10 else (11 if x==17 else 8))
            image.set_pixel(x,17-x/2+y,Color(PALETTE[k-int(y>0)]))
        if x in [10,11,15,16]:
            image.fill_rect(Rect2i(x,19-x/2,1,3),Color(PALETTE[2]))
    return ImageTexture.create_from_image(image)

static func model() -> Mesh:
    var atlas:=Image.create(16,1,false,Image.FORMAT_RGBA8)
    for k in PALETTE.size():
        atlas.set_pixel(k,0,Color(PALETTE[k]))
    var material:=StandardMaterial3D.new()
    material.albedo_texture=ImageTexture.create_from_image(atlas)
    material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
    material.roughness=0.69
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    # x across, y along barrel, z upwards. Stepped bronze rims frame a dark bore.
    var parts: Array=[
        [0,-0.85,0,0.37,0.08,0.37,4],[0,-0.896,0,0.27,0.015,0.27,1],
        [0,-0.754,0,0.305,0.12,0.305,5],[0,-0.64,0,0.287,0.115,0.287,11],
        [0,-0.533,0,0.27,0.10,0.27,4],[0,-0.45,0,0.236,0.08,0.236,7],
        [0,-0.228,0,0.29,0.37,0.29,2],[0,-0.23,0.147,0.15,0.24,0.012,3],
        [0,-0.022,0,0.26,0.05,0.26,7],[0,0.27,0,0.235,0.54,0.235,8],
        [0,0.31,0.12,0.14,0.32,0.012,9],[0.12,0.22,0,0.014,0.36,0.21,4],
        [0.13,0.22,0,0.012,0.14,0.09,11],[0.13,0.22,0.07,0.012,0.07,0.05,11],
        [0,0.557,0,0.26,0.055,0.26,3],[0,0.61,0,0.28,0.07,0.28,5],
        [0,0.646,0,0.31,0.025,0.31,0],[0,0.27,0.177,0.105,0.03,0.13,5],
        [0,0.252,0.179,0.068,0.012,0.08,11],
        [REAR_GRIP.x,REAR_GRIP.y,REAR_GRIP.z,0.105,0.11,0.23,1],
        [FORE_GRIP.x,FORE_GRIP.y,FORE_GRIP.z,0.12,0.105,0.22,2]]
    for sign_i in [-1,1]:
        parts.append([sign_i*0.152,0.68,0,0.056,0.08,0.248,4])
        parts.append([0,0.68,sign_i*0.152,0.36,0.08,0.056,5])
        parts.append([sign_i*0.147,-0.23,0.045,0.009,0.25,0.045,3])
    # One unit cube supplies every hard edge and winding. Reading a fresh
    # PrimitiveMesh per block can synchronize repeatedly with a busy renderer.
    var cube := BoxMesh.new().get_mesh_arrays()
    var vertices: PackedVector3Array = cube[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = cube[Mesh.ARRAY_NORMAL]
    var indices: PackedInt32Array = cube[Mesh.ARRAY_INDEX]
    for item in parts:
        var size := Vector3(item[3],item[4],item[5])
        var origin := Vector3(item[0],item[1],item[2])
        st.set_uv(Vector2((item[6]+0.5)/16.,0.5))
        for j in indices:
            st.set_normal(normals[j])
            st.add_vertex(origin + vertices[j] * size)
    st.index()
    return st.commit()

const Zombie := preload("res://scripts/mechanic_lab_zombie.gd")
# Positions stay indexed by the same children until the group changes.
# On a spawn/removal preserve surviving histories by identity, not by slot.
var _previous := PackedVector3Array()
var _children_dirty := true
var _motion := PackedVector3Array()
var _live: Array[Zombie] = []
var _cover_query := PhysicsRayQueryParameters3D.new()

static func entry(p:Vector3,q:Vector3,dims:Vector2)->float:
    var top=Vector3.UP*dims.y
    var r2=dims.x*dims.x
    if p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,-top,top))<=r2:
        return 0.
    if p.is_equal_approx(q): return INF
    var pair=Geometry3D.get_closest_points_between_segments(p,q,-top,top)
    if pair[0].distance_squared_to(pair[1])>r2+1e-8: return INF
    var lo=0.
    var hi=clampf((pair[0]-p).dot(q-p)/p.distance_squared_to(q),0.,1.)
    for i in 18:
        var t=0.5*(hi+lo)
        var at=p.lerp(q,t)
        if at.distance_squared_to(Geometry3D.get_closest_point_to_segment(at,-top,top))<=r2:
            hi=t
        else:
            lo=t
    return hi

# Compare both ends in the moving capsule's frame. Neither endpoint
# alone is sufficient for a fast crossing. Keep tangencies for entry().
func cast(space: PhysicsDirectSpaceState3D, p: Vector3, q: Vector3, live: Array[Zombie]) -> Dictionary:
    _cover_query.from = p
    _cover_query.to = q
    _cover_query.collision_mask = 1
    _cover_query.hit_from_inside = true
    var result := space.intersect_ray(_cover_query)
    var best := INF if result.is_empty() else p.distance_to(result.position) / maxf(p.distance_to(q), 1e-9)
    if not result.is_empty() and result.normal.is_zero_approx():
        result.normal = (p - q).normalized()
    for i in live.size():
        var a := live[i]
        if a.health <= 0 or not (a.collision_layer & Zombie.LIVING_ZOMBIE_LAYER) or a.is_queued_for_deletion():
            _previous[i] = Vector3.INF
            continue
        var now := a._live_collision.global_position
        var prior := _previous[i]
        if not prior.is_finite():
            prior = now
        _motion[i] = prior - now
        _previous[i] = now
        var local_from := p - prior
        var end := q - now
        var radius := a._live_capsule.radius + 0.00001
        # A closer contact already bounds the part of this segment worth testing.
        var limit := local_from.lerp(end, best) if best < 1.0 else end
        if minf(local_from.x, limit.x) > radius or maxf(local_from.x, limit.x) < -radius \
                or minf(local_from.z, limit.z) > radius or maxf(local_from.z, limit.z) < -radius:
            continue
        var dims := a.contact_capsule_dimensions()
        if minf(local_from.y, limit.y) > dims.y + radius or maxf(local_from.y, limit.y) < -dims.y - radius:
            continue
        var t := entry(local_from, end, dims)
        if t >= best:
            continue
        var offset := local_from.lerp(end, t)
        offset.y -= clampf(offset.y, -dims.y, dims.y)
        best = t
        result = {"position":p.lerp(q,t), "normal":offset.normalized() if not offset.is_zero_approx() else (p-q).normalized(), "collider":a}
    if not result.is_empty():
        result["fraction"] = best
    return result


const R := 2.688
const CORE_DAMAGE := 105
const SPLASH_DAMAGE := 32
const IMPACT_OFFSET := 0.035
# The swept tip hits the capsule surface. Include the cover-ray offset
# and a millimetre of tolerance so a direct torso hit gets the full 105.
const CORE_RADIUS := Zombie.ADULT_RADIUS + IMPACT_OFFSET + 0.001
const CORE_FADE_END := R * 0.25 # Keep the outer three quarters on the original splash curve.
const COVER_HEIGHTS := [0.25, 0.55, 0.85]

# Only a detonation needs a snapshot. Take it before damage callbacks
# can move or remove a neighbour. Use interpolated feet even for the
# horizontal rejection so a fast crossing at the rim still gets hit.
func blast_feet(origin: Vector3, live: Array[Zombie], fraction: float) -> Dictionary:
    var feet := {}
    var rewind := 1.0 - fraction
    for i in live.size():
        if not _previous[i].is_finite():
            continue
        var actor := live[i]
        var at := actor.global_position + _motion[i] * rewind
        var x := at.x - origin.x
        var z := at.z - origin.z
        if x * x + z * z <= R * R + 0.00001:
            feet[actor] = at
    return feet

# Project the highest obstructing edge onto the target's vertical line.
# A blast above the cap grazes the far edge, a lower blast the near one.
# The original 25/55/85% samples are the centers of three equal bands.
static func _visible_body(origin: Vector3, feet: Vector3, height: float, boxes: Array[AABB]) -> float:
    var lower := feet.y + height * 0.1
    var upper := feet.y + height
    var delta := feet - origin
    for box in boxes:
        var top := box.end.y
        if top < minf(origin.y, lower):
            continue
        var near_t := 0.0
        var far_t := 1.0
        for axis in [Vector3.AXIS_X, Vector3.AXIS_Z]:
            if absf(delta[axis]) < 0.000001:
                if origin[axis] < box.position[axis] or origin[axis] > box.end[axis]:
                    far_t = -1.0
                    break
                continue
            var a := (box.position[axis] - origin[axis]) / delta[axis]
            var b := (box.end[axis] - origin[axis]) / delta[axis]
            near_t = maxf(near_t, minf(a, b))
            far_t = minf(far_t, maxf(a, b))
        if near_t > far_t or far_t <= 0.0:
            continue
        var t := far_t if origin.y > top else near_t
        if t <= 0.0:
            return 0.0
        lower = maxf(lower, origin.y + (top - origin.y) / t)
        if lower >= upper:
            return 0.0
    return minf(1.0, (upper - lower) / (height * 0.9))

func burst(origin: Vector3, candidates, fallback: Vector3, feet):
    var radial_distance_sq := {}
    var survivors: Array[Zombie] = []
    # All cover samples share this blast's origin and terrain mask.
    var floor_top: float = zombies.open_blast_floor_top()
    var boxes: Array[AABB] = []
    if floor_top == INF and not candidates.is_empty():
        boxes = zombies.blast_cover_boxes(origin)
    var ray: PhysicsRayQueryParameters3D
    for a in candidates:
        if a.health <= 0:
            continue
        var at_contact: Vector3 = feet[a]
        var delta := at_contact - origin
        delta.y = 0
        var height: float = a._body_height
        var gap := origin.y - clampf(origin.y, at_contact.y, at_contact.y + height)
        var horizontal_sq := delta.length_squared()
        var distance_sq := horizontal_sq + gap * gap
        if distance_sq >= R * R or radial_distance_sq.has(a):
            continue
        radial_distance_sq[a] = horizontal_sq
        # On a verified open floor every ray is clear if both the blast
        # and the lowest sample are above its conservative upper bound.
        var exposure := 1.0
        if not boxes.is_empty() and at_contact.y >= -0.001:
            exposure = _visible_body(origin, at_contact, height, boxes)
        elif origin.y <= floor_top or at_contact.y + height * COVER_HEIGHTS[0] <= floor_top:
            if ray == null:
                ray = PhysicsRayQueryParameters3D.create(origin, origin, 1)
                ray.hit_from_inside = true
            var space: PhysicsDirectSpaceState3D = a.get_world_3d().direct_space_state
            var exposed := 0
            for fraction in COVER_HEIGHTS:
                ray.to = at_contact + Vector3.UP * height * fraction
                if space.intersect_ray(ray).is_empty():
                    exposed += 1
            exposure = exposed / float(COVER_HEIGHTS.size())
        if exposure <= 0.0:
            continue
        var distance := sqrt(distance_sq)
        var falloff := 1.0 - smoothstep(0.0, R, distance)
        var w := falloff * exposure
        # Blend only damage. Cover attenuates the whole hit once, and
        # the original radial weight still drives knockback and spin.
        var amount := SPLASH_DAMAGE * falloff
        if distance < CORE_FADE_END:
            amount = lerpf(CORE_DAMAGE, amount, smoothstep(CORE_RADIUS, CORE_FADE_END, distance))
        var damage := maxi(1, roundi(amount * exposure))
        var radial := fallback.slide(Vector3.UP).normalized() if horizontal_sq < 0.000001 else delta.normalized()
        var scale=a.BABY_DEATH_LAUNCH_SCALE if a.is_baby else 1.0
        var lift=clampf(1.-(origin.y-at_contact.y)/0.9,0.,1.)
        # Reinforce centre impulses without changing grazing strides.
        var power := smoothstep(0.15, 0.80, w)
        var kick: Vector2 = Vector2(8.0 * (1.0 + 0.38 * power), (4.5 + 5.5 * lift) * (1.0 + 0.14 * power)) * w * scale
        # Live targets slide to rest. A lethal contact uses the impulse
        # instead, so it cannot receive both the slide and a second kick.
        var travel := 1.6 * w * (1.0 + 0.38 * power)
        var strength=500.
        var stagger=0.
        if damage<a.health:
            var speed=sqrt(2.*a.KNOCKBACK_DECELERATION*travel)
            if a.is_baby:
                speed*=a._knockback_resistance*scale
            strength=speed*80./zombies.IMPULSE_PER_STRENGTH
            if travel>=0.01:
                stagger=a._max_poise if w>0.2 else 0.1
        # Keep the close blast tumble, but let gravity take over a glancing
        # kill. The exposed fraction is already included in w.
        var spin := lerpf(0.48, 1.0, smoothstep(0.0, 0.82, w))
        var strike={"damage":damage,"angle":0.,"strength":strength,
            "blast_velocity":kick,"blast_spin":spin,"stagger":stagger,"push_duration":0.35}
        var hit: bool = zombies.strike_bolt({"position":a.combat_center(),"collider":a,"shot_origin":start},radial,serial,strike,"LabRifleFire")
        if hit and stagger > 0.0 and a.health > 0:
            survivors.append(a)
    if survivors.size() > 1:
        # Freeze the radial order at contact. A moving target can be in a
        # different place by the time the next physics step begins.
        survivors.sort_custom(func(a: Zombie, b: Zombie) -> bool:
            var da: float = radial_distance_sq[a]
            var db: float = radial_distance_sq[b]
            return feet[a] < feet[b] if da == db else da < db)
        zombies.order_blast_pushes(survivors)

var zombies
var audio
var camera:Camera3D
var fx:=Node3D.new()
var ring:MeshInstance3D
var halo:MeshInstance3D
var debris_material: ShaderMaterial
var mat:ShaderMaterial
var glow:ShaderMaterial
var mm:MultiMesh
var stream:MultiMesh
var seeds: Array
var cursor:Vector3
var start:Vector3
var heading:Vector3
var ahead:Vector3
var contact_normal:Vector3
var serial:int
var age:=0.
var _blast_mix_generation := -1
var _reload_trim_db := 0.0

# Ease the inverse-distance loss beyond the close combat zone. The spatial
# player still supplies its range fade, direction and moving-listener gain.
static func blast_lift_db(distance: float) -> float:
    return minf(10.0, 0.8 * linear_to_db(maxf(1.0, distance / 6.0)))

func reload_trim_db() -> float:
    if not detonated or _blast_mix_generation != audio.playback_generation:
        return 0.0
    return _reload_trim_db * (1.0 - smoothstep(0.21, 0.49, age))

var elapsed:=0.
var detonated:=false
var wall_mode:=false
const FLASH_TIME := 0.072
var _flashing := false
var _dust_height := 0.0
var _dust_enabled := false
var distance_left:=0.

var _spark_age := 0.0
var _wave_age := 0.0
var _spark_count := 64
var _spark_gain := 1.0
var _spark_duration := 1.0
var _trail_gain := 1.0
var _wave_gain := 1.0
var _wave_duration := 1.0
var _show_dust := true

func configure_fx(budget: float, opacity: float, duration: float, trail_gain: float,
        wave_gain: float, wave_duration: float, dust: bool, neon: bool) -> void:
    _spark_count = roundi(64 * budget) if opacity > 0.0 else 0
    _spark_gain = opacity * (1.0 if neon else 0.48)
    _spark_duration = duration
    _trail_gain = trail_gain
    _wave_gain = wave_gain
    _wave_duration = wave_duration
    _show_dust = dust
    mat.set_shader_parameter("wave_gain", wave_gain)

func setup(group,mixer,view):
    zombies=group
    zombies.child_order_changed.connect(_invalidate_children)
    audio=mixer
    camera=view
    add_child(fx)
    ring=MeshInstance3D.new()
    ring.mesh=PlaneMesh.new()
    ring.mesh.size=Vector2.ONE * (2.0 * WAVE_BOUNDS)
    ring.position.y=WAVE_LIFT
    mat=ShaderMaterial.new()
    mat.shader = WAVE_SHADER
    # Above foliage and contact sparks, below combat glyphs.
    mat.render_priority = 100
    ring.material_override=mat
    fx.add_child(ring)
    halo=MeshInstance3D.new()
    halo.mesh=QuadMesh.new()
    halo.mesh.size=Vector2(5.,5.)
    halo.basis=camera.global_basis
    halo.position=Vector3.UP*0.78+halo.basis.z*0.85
    glow=ShaderMaterial.new()
    glow.shader = HALO_SHADER
    glow.render_priority = 101
    halo.material_override=glow
    fx.add_child(halo)
    var bits=MultiMeshInstance3D.new()
    mm=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_colors=true
    mm.mesh=BoxMesh.new()
    mm.instance_count=84
    bits.multimesh=mm
    var fire=ShaderMaterial.new()
    fire.shader = DEBRIS_SHADER

    debris_material=fire.duplicate() as ShaderMaterial
    bits.material_override=debris_material
    bits.cast_shadow=0
    fx.add_child(bits)
    fx.hide()
    ring.cast_shadow=0
    halo.cast_shadow=0
    var rng=RandomNumberGenerator.new()
    rng.seed=812
    seeds=[]
    for i in 84:
        seeds.append(Vector3(rng.randf(),rng.randf(),rng.randf()))
    var trail=MultiMeshInstance3D.new()
    stream=MultiMesh.new()
    stream.transform_format=MultiMesh.TRANSFORM_3D
    stream.use_colors=true
    stream.mesh=BoxMesh.new()
    stream.instance_count=18
    stream.visible_instance_count=0
    trail.multimesh=stream
    trail.cast_shadow=0
    fire.set_shader_parameter("flight_batch", true)
    trail.material_override=fire
    add_child(trail)

    clear()

# Isolated meshes share the live shader variants without touching the
# projectile buffers. The halo is fully faded and the trail has no area.
func make_halo_sample() -> MeshInstance3D:
    var sample := MeshInstance3D.new()
    sample.name = "RocketHaloPipelineSample"
    sample.mesh = halo.mesh
    var material := glow.duplicate() as ShaderMaterial
    material.set_shader_parameter("age", 1.0)
    sample.material_override = material
    return sample

func make_trail_sample() -> MultiMeshInstance3D:
    var sample := MultiMeshInstance3D.new()
    sample.name = "RocketTrailPipelineSample"
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    batch.mesh = stream.mesh
    batch.instance_count = 1
    batch.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
    batch.custom_aabb = AABB(Vector3.ONE * -0.5, Vector3.ONE)
    sample.multimesh = batch
    sample.material_override = debris_material
    return sample

func make_wave_sample() -> MeshInstance3D:
    var sample := MeshInstance3D.new()
    sample.name = "RocketWavePipelineSample"
    sample.mesh = ring.mesh
    var material := mat.duplicate() as ShaderMaterial
    material.set_shader_parameter("wave_gain", 0.0)
    sample.material_override = material
    return sample

func clear():
    debris_material.set_shader_parameter("clipped", false)
    _flashing = false
    _dust_enabled = false
    mm.visible_instance_count = 0
    fx.hide()
    stream.visible_instance_count=0
    _previous.clear()
    _children_dirty = true
    _live.clear()
    detonated=false
    _blast_mix_generation = -1
    _reload_trim_db = 0.0
    set_physics_process(false)

func _invalidate_children() -> void:
    _children_dirty = true

func actors() -> Array[Zombie]:
    if _children_dirty:
        var history := {}
        for i in _live.size():
            if is_instance_valid(_live[i]):
                history[_live[i]] = _previous[i]
        _live.clear()
        _previous.clear()
        for child in zombies.get_children():
            var a := child as Zombie
            if a != null and is_instance_valid(a._live_collision):
                _live.append(a)
                _previous.append(history.get(a, Vector3.INF))
        _motion.resize(_live.size())
        _children_dirty = false
    return _live

func _active_view() -> Camera3D:
    var view := get_viewport().get_camera_3d()
    return view if view != null else camera

# For a downhill shot the runner can pass under the original convergence
# point. Lead only along the selected lane, once, before the rocket leaves.
func _downhill_contact(target: Zombie, origin: Vector3, tip: Vector3, direction: Vector3, contact: Vector3) -> Vector3:
    if direction.y >= -0.001 or not target.is_on_floor():
        return contact
    var lane := direction.slide(Vector3.UP).normalized()
    var closing := -target.get_real_velocity().dot(lane)
    if closing <= 0.0 or closing >= FLIGHT_SPEED:
        return contact
    var center := target.combat_center()
    var depth := (center - origin).dot(lane)
    var point := origin + lane * depth
    point.y = center.y
    var offset := point - tip
    var along := offset.dot(lane)
    if along <= 0.0:
        return contact
    # Solve |offset - lane * closing * t| = FLIGHT_SPEED * t.
    var speed_sq := FLIGHT_SPEED * FLIGHT_SPEED - closing * closing
    var b := along * closing
    var time := offset.length_squared() / (sqrt(b * b + speed_sq * offset.length_squared()) + b)
    return point - lane * minf(closing * time, along * 0.8)

# Only auto-aim can lead a crossing runner. Estimate the facing
# before the pose is applied, then solve from the actual tube at release.
func crossing_point(target: Zombie, tip: Vector3) -> Vector3:
    if target == null or not target.is_on_floor() or target.is_on_wall():
        return Vector3.INF
    var center := target.combat_center()
    var offset := center - tip
    var velocity := target.get_real_velocity().slide(Vector3.UP)
    var speed_sq := velocity.length_squared()
    if speed_sq < 0.04 or speed_sq > Zombie.BABY_SPEED * Zombie.BABY_SPEED + 0.01:
        return Vector3.INF
    # Ignore near-radial motion. The existing downhill solver covers it.
    var lateral := absf(offset.x * velocity.z - offset.z * velocity.x)
    if lateral < FLIGHT_SPEED * target._live_capsule.radius * 0.35:
        return Vector3.INF
    var a := FLIGHT_SPEED * FLIGHT_SPEED - speed_sq
    var b := offset.dot(velocity)
    var time := (b + sqrt(b * b + a * offset.length_squared())) / a
    # The shoulder estimate can put the centre just beyond range even
    # though the actual muzzle can reach the near face. Lead up to the
    # fuse time and let the normal sweep and blast decide contact.
    var predicted := center + velocity * minf(time, FLIGHT_RANGE / FLIGHT_SPEED)
    var space := get_world_3d().direct_space_state
    _cover_query.collision_mask = 1
    _cover_query.hit_from_inside = true
    _cover_query.to = predicted
    _cover_query.from = center
    if not space.intersect_ray(_cover_query).is_empty():
        return Vector3.INF
    _cover_query.from = tip
    if not space.intersect_ray(_cover_query).is_empty():
        return Vector3.INF
    return predicted

func launch(origin:Vector3,tip:Vector3,direction:Vector3,id:int,barrel_axis := Vector3.ZERO, follow_decline := false, assisted: Zombie = null):
    clear()
    serial=id
    start=tip
    cursor=tip
    heading=direction
    _spark_age = 0.0
    _wave_age = 0.0
    age=0.
    elapsed=0.
    distance_left=FLIGHT_RANGE
    detonated=false
    set_physics_process(true)
    var live=actors()
    var space=get_world_3d().direct_space_state
    var close=cast(space,origin,tip,live)
    # The shoulder tube sits off the centre line. A narrow corner may
    # cross the bore while both the chest-to-tip and aim rays are clear.
    # Only test forward of the shooter, never the flared rear of the tube.
    if close.is_empty() and not barrel_axis.is_zero_approx():
        var reach := minf((tip-origin).dot(barrel_axis), TIP.y + 0.85)
        if reach > 0.001:
            _cover_query.from = tip - barrel_axis * reach
            _cover_query.to = tip
            # At launch both endpoints share a physics tick. Include living
            # bodies in this existing ray without sweeping the crowd again.
            _cover_query.collision_mask = 1 | Zombie.LIVING_ZOMBIE_LAYER
            close = space.intersect_ray(_cover_query)
            var blocker := close.get("collider") as Zombie
            if blocker != null and (blocker.health <= 0 or blocker.is_queued_for_deletion()):
                close = cast(space, _cover_query.from, tip, live)
            if not close.is_empty() and close.normal.is_zero_approx():
                close.normal = -barrel_axis
    if not close.is_empty():
        explode(close,live)
    else:
        # Converge to the reticle at the first visible target, then fly freely.
        var aim=cast(space,origin,origin+direction*FLIGHT_RANGE,live)
        var dest:Vector3=aim.get("position",origin+direction*FLIGHT_RANGE)
        var target := aim.get("collider") as Zombie
        if target != null:
            var predicted := crossing_point(target, tip) if target == assisted else Vector3.INF
            dest = predicted if predicted.is_finite() else _downhill_contact(target, origin, tip, direction, dest)
            # At a ledge the muzzle can overhang a short target. Converging
            # back to its near face would fire behind the tube. Keep a
            # forward component and let the normal sweep find body or floor.
            if dest.y < tip.y and direction.y < 0.0:
                var lane := direction.slide(Vector3.UP).normalized()
                var depth := (dest - tip).dot(lane)
                var forward := maxf(0.06, barrel_axis.dot(lane) * 0.32)
                var minimum := (tip.y - dest.y) * forward
                if depth < minimum:
                    dest += lane * (minimum - depth)
        # With no crosshair contact, pitch down towards the end of the lane
        # instead of detonating the rocket at chest height in empty air.
        if aim.is_empty() and absf(direction.y)<0.001:
            # The Lab floor stays at y=0 even on the step or during a jump.
            dest.y = -0.15
        if (dest-tip).dot(direction)>0.05:
            heading=tip.direction_to(dest)
            # A runner may vanish while the shoulder is still rising. Avoid
            # sending an empty manual shot sideways out of a lowered tube.
            if follow_decline and aim.is_empty() and barrel_axis.y < heading.y:
                var weight := smoothstep(0.0, 0.065, heading.y - barrel_axis.y)
                heading = heading.slerp(barrel_axis, weight).normalized()
        elif not aim.is_empty():
            explode(aim,live)
    if not detonated:
        ahead = Vector3.UP.cross(heading).normalized()
        _flashing = true
        fx.global_position = start
        ring.hide()
        halo.show()
        glow.set_shader_parameter("wall_plane",Vector4(0,0,0,1))
        fx.show()
    draw_flight()

func _physics_process(delta):
    elapsed+=delta
    if detonated:
        age+=delta
        # Integrate independently so changing a live slider cannot rewind the blast.
        _spark_age += delta / _spark_duration
        _wave_age += delta / _wave_duration
        if age >= 0.60 and (_spark_count == 0 or _spark_age >= 0.58) and (_wave_gain == 0.0 or _wave_age >= 0.32):
            clear()
            return
        draw_blast(age,_active_view().size)
    else:
        var live=actors()
        var step=minf(distance_left,FLIGHT_SPEED*delta)
        var dest=cursor+heading*step
        var impact=cast(get_world_3d().direct_space_state,cursor,dest,live)
        distance_left-=step
        if not impact.is_empty():
            explode(impact,live)
        elif distance_left<=0.0001:
            explode({"position":dest,"normal":Vector3.UP},live)
        else:
            cursor=dest
    draw_flight()

func explode(hit,live):
    _flashing = false
    detonated=true
    cursor=hit.position
    contact_normal=hit.normal
    wall_mode=hit.get("collider") is StaticBody3D and contact_normal.y<0.7
    var origin := cursor + contact_normal * IMPACT_OFFSET
    var feet := blast_feet(origin, live, hit.get("fraction", 1.0)) if not live.is_empty() else {}
    burst(origin, feet.keys(), heading, feet)
    if audio.enabled:
        var boom := Field.sound_group(LABEL, "impact")
        if not audio._groups.has(boom):
            audio.slam_landed(cursor)
        else:
            var ear: Vector3 = audio._zombie_listener_position()
            var lift := blast_lift_db(cursor.distance_to(ear)) if ear.is_finite() else 0.0
            if audio._play_weapon_cue(boom, cursor, -9.0 + lift, CombatAudio.WeaponCue.CONTACT):
                # Only soften overlapping mechanical clicks of this launcher.
                _blast_mix_generation = audio.playback_generation
                _reload_trim_db = -0.55 * lift
    fx.global_position=cursor
    halo.basis=_active_view().global_basis * Basis.from_scale(Vector3.ONE * 1.48)
    halo.position=Vector3.UP*0.46+halo.basis.z*0.75
    glow.set_shader_parameter("wall_plane",Vector4(contact_normal.x,contact_normal.y,contact_normal.z,-cursor.dot(contact_normal)) if wall_mode else Vector4(0,0,0,1))
    var ground=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cursor+Vector3.UP*0.08,cursor-Vector3.UP*1.85,1))
    ring.position.y=ground.position.y-cursor.y+WAVE_LIFT if ground else -10.
    _dust_enabled = not ground.is_empty() and not wall_mode and ground.normal.y > 0.8
    _dust_height = ring.position.y - WAVE_LIFT
    if _dust_enabled:
        ground_burst.emit(ground)
    fx.show()
    draw_blast(0.,_active_view().size)

# The flash and the detonation never overlap. Reuse the same halo and
# instance buffer. Suppress the flash when the barrel starts behind cover.
func _draw_muzzle() -> void:
    if elapsed >= FLASH_TIME:
        _flashing = false
        fx.hide()
        mm.visible_instance_count = 0
        return
    var t := elapsed / FLASH_TIME
    var view := _active_view()
    var scale_factor := clampf(view.size / 12.0, 1.0, 1.6)
    var aperture := (0.42 - 0.20*t) * scale_factor
    halo.basis = view.global_basis * Basis.from_scale(Vector3.ONE * aperture)
    halo.position = heading * 0.16 + view.global_basis.z * 0.14
    glow.set_shader_parameter("age", 0.27*t)
    var basis := Basis.looking_at(heading)
    var phase := 0.31 * sin(float(serial))
    for i in 7:
        var seed_point: Vector3 = seeds[i]
        var angle := TAU * (i + 0.38*seed_point.x) / 7.0 + phase
        var spoke := basis.x * cos(angle) + basis.y * sin(angle)
        var dir := (spoke + heading * (0.42 + 0.65*seed_point.y)).normalized()
        var length := (0.21 + 0.37*seed_point.z) * (1.0-t*t) * scale_factor
        var width := (0.08 + 0.05*seed_point.x) * (1.0-t) * scale_factor
        var root := heading*0.12 + dir*(0.055 + t*0.27)
        var axes := Basis.looking_at(dir, heading)
        var base := axes * Basis.from_scale(Vector3(width,width,length*0.54))
        var tip := axes * Basis.from_scale(Vector3(width*0.38,width*0.38,length*0.46))
        mm.set_instance_transform(2*i,Transform3D(base,root+dir*length*0.27))
        mm.set_instance_color(2*i,Color("fff3ac").lerp(Color("f94409"),t))
        mm.set_instance_transform(2*i+1,Transform3D(tip,root+dir*length*0.77))
        mm.set_instance_color(2*i+1,Color("ffb530").lerp(Color("df3704"),t))
    mm.visible_instance_count = 14

static func nose_pose(rotation: Basis, point: Vector3, length: float) -> Transform3D:
    # The mesh faces local -Z. Put the vertex at the swept contact, even
    # while the tail is still emerging from the muzzle.
    var axes := rotation * Basis.from_scale(Vector3(0.29, 0.29, length))
    return Transform3D(axes, point + axes.z * 0.5)

func draw_flight():
    if _flashing:
        _draw_muzzle()
    var n=0
    # A blocked muzzle can be beyond the contact. Never turn that
    # backwards distance into a fresh smoke trail on later impact frames.
    var travelled := (cursor - start).dot(heading)
    if age<0.16 and travelled >= 0.0:
        var local_tip=to_local(cursor)
        var rotation=Basis.looking_at(heading)
        var nose := minf(NOSE_LENGTH, travelled + 0.08)
        if not detonated:
            stream.set_instance_transform(0, nose_pose(rotation, local_tip, nose))
            stream.set_instance_color(0, Color(1.0, 0.98, 0.76, 0.5))
            n=1
        for k in range(4 if detonated else 1, 18 if _trail_gain > 0.0 else 1):
            var offset := NOSE_LENGTH + (k-1)*0.115
            if offset > travelled: break
            var fade=1.0-age/0.16-k*0.035
            if fade<=0: break
            var pos=local_tip-heading*offset
            var width=0.23*fade
            var color := Color("ff7614")
            if k < 4:
                width *= 1.14 - 0.15*k
                color = Color("ffbd37") if k==1 else Color("ff7614")
            if k>=4:
                var drift=elapsed*60.0-0.35*k
                pos+=ahead*0.066*sin(drift)+Vector3.UP*(0.07*cos(drift)+age)
                color=Color("494148").lerp(Color("3a333c"),k/18.0)
                width*=1.15 if k<8 else (0.8 if k%2 else 0.35)
            width *= sqrt(_trail_gain)
            stream.set_instance_transform(n,Transform3D(rotation*Basis.from_scale(Vector3(width,width,width*1.45)),pos))
            stream.set_instance_color(n,color)
            n+=1
    stream.visible_instance_count=n

func draw_blast(t: float, zoom: float) -> void:
    halo.visible=t<0.27
    glow.set_shader_parameter("age",t)
    ring.visible=_wave_gain > 0.0 and ring.position.y>-5. and not wall_mode and _wave_age<0.32
    mat.set_shader_parameter("age",_wave_age)
    var count=0
    for i in (20 + _spark_count):
        var u=seeds[i]
        var axis=Vector3(cos(u.x*TAU),0,sin(u.x*TAU))
        if wall_mode and axis.dot(contact_normal)<0: axis=axis.bounce(contact_normal)
        var pos=Vector3.ZERO
        var b=Basis.IDENTITY
        var c=Color.WHITE
        if i<20:
            var life=t/(0.12+u.z*0.15)
            if life>=1: continue
            var extent=(0.28+0.64*u.y)*(1.-life*life)
            pos=axis*(0.14+1.55*u.z*minf(t*9.,1.))+Vector3.UP*(0.42+u.y*(0.42+t*7.2))
            b=Basis(Vector3.UP,u.x*4.+t*3.).scaled(Vector3.ONE*extent)
            c=Color("fff9ca").lerp(Color("ef3908"),clampf(life+u.z*0.55,0,1))
        else:
            var life=_spark_age/(0.26+u.y*0.32)
            if life>=1: continue
            var v=axis*(5.5+u.y*6.2)+Vector3.UP*(1.9+u.z*8.)
            pos=Vector3.UP*0.42+v*_spark_age-Vector3.UP*15.*_spark_age*_spark_age
            if pos.y<0.1: continue
            var w=(0.05+0.045*u.z)*maxf(1.,zoom/13.)*(1.-life)
            b=Basis.looking_at(v-Vector3.UP*30.*_spark_age)*Basis.from_scale(Vector3(w,w,w*6.0))
            c=Color("fff7a1").lerp(Color("fc450d"),life) * _spark_gain
        if wall_mode:
            var support=0.5*(absf(b.x.dot(contact_normal))+absf(b.y.dot(contact_normal))+absf(b.z.dot(contact_normal)))
            pos+=contact_normal*maxf(0.,support-pos.dot(contact_normal))
        mm.set_instance_transform(count,Transform3D(b,pos))
        mm.set_instance_color(count,c)
        count+=1
    # Reuse expired flame slots. Dust trails the wave at floor height
    # and stays outside the centre where damage and bodies are read.
    if _show_dust and _dust_enabled and t > 0.095 and t < 0.52:
        for i in 18:
            if count >= mm.instance_count:
                break
            var seed_point: Vector3 = seeds[i]
            var life := (t - 0.095 - 0.055*seed_point.x)/(0.26 + 0.11*seed_point.y)
            if life <= 0.0 or life >= 1.0:
                continue
            var angle := (floori(i/3.0) + seed_point.z*0.48) * TAU / 6.0 + 0.61*serial
            var axis := Vector3(cos(angle),0,sin(angle))
            var radius := 1.25 + (1.32 + 0.96*seed_point.x)*life*(2.0-life)
            var height := _dust_height + 0.15 + (0.38+0.26*seed_point.z)*life*(2.0-life)
            var extent := (0.085+0.21*seed_point.y)*sin(PI*life)
            var axes := Basis(Vector3.UP,-angle) * Basis.from_scale(Vector3(1.1,0.52,0.78)*extent)
            mm.set_instance_transform(count,Transform3D(axes,axis*radius+Vector3.UP*height))
            # Alpha is a ground-dust tag in this opaque material.
            mm.set_instance_color(count,Color(Color("6c5c4a").lerp(Color("393532"),life),0.0))
            count+=1
    mm.visible_instance_count=count

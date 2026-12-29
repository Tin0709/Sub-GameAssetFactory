extends RefCounted
## Read-only listener on the actor's existing sole contacts. No new physics.
const EMPTY=Vector4(0.,-990.,0.,0.)
const EXPIRED=Vector4(0.,-990.,0.,1.)
var valley
var quality:=0
var nearby:=false
var active:=false
var events:=0
var cursor:=0
var boots:=EMPTY
var ripples:=PackedVector4Array([EXPIRED,EXPIRED,EXPIRED])
const DURATION=.72
var player
var last_step:=-10.
var raised:=[false,false]

func setup(v,actor,args):
	if not v.mat.get_shader_parameter("brook") or not actor.has_signal("surface_contact"):return
	valley=v
	player=actor
	if "dry_boots" in args:quality=2
	elif "quiet_boots" in args:quality=1
	actor.surface_contact.connect(strike)

func level(p:Vector3)->float:
	var i=valley.index(p.x,p.z)
	if valley.land[3*i]!=4:return -990.
	if valley.compact_world:return valley.water_height[i] if is_nan(valley.deck[i]) else -990.
	var offset=0. if valley.land[3*i+1]==0 else .05
	return valley.top[i]+roundf((valley.land[3*i+2]-128.)/34.)*.5-offset

func strike(point:Vector3,landed:bool):
	if not valley or quality!=0:return
	if not landed and player.simulation_clock-last_step<.17:return
	var h=level(point)
	if h<point.y-.025 or h>point.y+1.55:return
	ripples[cursor]=Vector4(point.x,h,point.z,-.064 if landed else 0.)
	cursor=(cursor+1)%3
	last_step=player.simulation_clock
	events+=1
	active=true

func reset():
	nearby=false
	last_step=-10.
	raised.fill(false)
	if not active:return
	active=false
	boots=EMPTY
	ripples.fill(EXPIRED)
	send()

func send():
	for surface in [valley.mat,valley.park]:
		surface.set_shader_parameter("wading",active)
		surface.set_shader_parameter("boots",boots)
		surface.set_shader_parameter("footfalls",ripples)

# This walk lifts a foot about 6–10 cm, below the controller's 11 cm
# release threshold. Read the sampled feet on the way down and use the
# actual sole only at contact. Never advance the rig or the player's clock.
func slow_step():
	var meter=player.movement_meter
	if not player.direction_adapter or meter.speed<.25 or meter.speed>2.75 or player.jump_active:
		raised.fill(false)
		return
	for i in 2:
		var y=meter.sole_height[i]
		if y>.051:
			raised[i]=true
		elif y<.018 and raised[i]:
			raised[i]=false
			if player.simulation_clock-last_step<.17:continue
			var feet=player.direction_adapter.observe_soles(player.global_position.y,true)
			if feet.size()==2:strike(feet[i].center,false)

func update(p:Vector3,visible:bool,dt:float):
	if not valley:return
	if not visible:
		reset()
		return
	var h=level(p)
	var depth=h-p.y
	var submerged=depth>-.025 and depth<1.55
	if submerged and quality==0:slow_step()
	elif raised[0] or raised[1]:raised.fill(false)
	var next=Vector4(p.x,h,p.z,clampf((depth+.025)*8.,0.,1.)) if submerged and quality<2 else EMPTY
	var changed=next!=boots
	nearby=h> -900. and depth>-.8
	if not changed and not active:return
	boots=next
	var pulses=false
	for i in 3:
		var hit=ripples[i]
		if hit.w>=1.:continue
		hit.w+=dt/DURATION
		if quality>0 or hit.w>=1.:hit=EXPIRED
		else:pulses=true
		ripples[i]=hit
		changed=true
	active=pulses or next.w>0.
	if changed:send()

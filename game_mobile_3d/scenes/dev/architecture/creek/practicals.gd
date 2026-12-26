extends Node3D
## Local direct lights for occupied rooms. Keep a stable slot on each fixture
## until a challenger is substantially closer. Never run in district views.
const LIMIT:=3
var fixtures:Array=[]
var slots:Array[OmniLight3D]=[]
var owners:Dictionary={}
var last:=Vector3.INF
var shadows:=true
var enabled:=true

func register(buildings:Array)->void:
	for b in buildings:
		for row in b.emitters:
			fixtures.append([b.to_global(row[0]),row[1],row[2],row[3],row[4],b.get_meta("retail_bulb",Color.WHITE)])
	for i in LIMIT:
		var bulb:=OmniLight3D.new()
		bulb.hide()
		bulb.shadow_bias=.035
		bulb.shadow_normal_bias=.28
		bulb.omni_attenuation=1.36
		add_child(bulb)
		slots.append(bulb)

func focus(pos:Vector3,active:bool,circuit:int,dusk:float)->void:
	if not active or not enabled or circuit==4:
		if not owners.is_empty():
			for bulb in slots:bulb.hide()
			owners.clear()
		last=Vector3.INF
		return
	if pos.distance_squared_to(last)<.018:return
	last=pos
	var choices:=[]
	for i in fixtures.size():
		var f:Array=fixtures[i]
		if circuit and f[3]!=circuit:continue
		var dist:float=pos.distance_squared_to(f[0])
		var radius:float=9.5 if f[3]!=3 else 19.
		if dist>radius*radius:continue
		# Compare source distance to the floor the observer is on.
		var v:float=pos.y-f[4]
		if f[3]!=3 and (v<-.63 or v>3.1):continue
		var score:=dist*(.8 if owners.has(i) else 1.)
		choices.append([score,i,1.-smoothstep(.52,1.,dist/(radius*radius))])
	choices.sort()
	choices.resize(mini(LIMIT,choices.size()))
	var free:=slots.duplicate()
	var current:={}
	for row in choices:
		if owners.has(row[1]):
			current[row[1]]=owners[row[1]]
			free.erase(current[row[1]])
	for row in choices:
		var i:int=row[1]
		if not current.has(i):current[i]=free.pop_back()
		var light:OmniLight3D=current[i]
		var f:Array=fixtures[i]
		light.global_position=f[0]
		light.light_color=Color("ffbf76" if f[3]==2 else "ffdda2")*f[5]
		light.omni_range=f[1]
		light.light_energy=f[2]*row[2]*lerpf(.47,1.,dusk)
		light.shadow_enabled=shadows
		light.show()
	for bulb in free:bulb.hide()
	owners=current

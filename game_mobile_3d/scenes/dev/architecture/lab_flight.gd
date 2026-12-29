extends RefCounted
## Lab flight follows the world camera's horizontal heading even when looking down.
const HINT="WASD bay · Chuột phải xoay · Space lên · Shift xuống · Ctrl nhanh · Cuộn đổi tốc độ"
var speed:=14.0

func step(dt:float,yaw:float)->Vector3:
	var input:=Input.get_vector("move_left","move_right","move_forward","move_backward")
	var up:=Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E)
	var down:=Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_Q)
	var axis:=Vector3(input.x,float(up)-float(down),input.y).rotated(Vector3.UP,yaw)
	return axis*dt*travel_speed()

func travel_speed()->float:
	return speed*(2. if Input.is_key_pressed(KEY_CTRL) else 1.)

func scroll(event:InputEvent)->bool:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		speed=clampf(speed*(1.25 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .8),.5,36.)
		return true
	return false

func look(event:InputEvent,yaw:float,pitch:float)->Vector2:
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		yaw-=event.relative.x*.002
		if event.relative.y!=0.:
			pitch=clampf(pitch+event.relative.y*.002,-1.54,PI*.5)
	return Vector2(yaw,pitch)

extends CharacterBody3D

# Local forward is -Z. The signed speed and tyre slip angle define travel
# independently of body heading. A sliding car can countersteer into its arc.
signal engine_changed(rpm: float, gear: int, load_factor: float, slip: float)
signal impact(strength: float)
const NAMES = ["Vela GT","Pico RS","Roca XT"]
const TYPES = ["Sport coupe","Rally hatch","Pickup"]
const TOP_SPEED = [39.,34.,36.]
const POWER = [13.,15.2,10.3]
const BRAKES = [32.,35.,27.]
const TURN = [1.88,2.25,1.63]
const GRIP = [14.,19.,10.]
const SPRING = [15.,17.,10.]
const LENGTH = [4.42,3.64,4.96]
const WIDTH = [2.04,1.86,2.16]
const DIAMETER = [.75,.7,.89]
const TRACK = [.94,.86,1.01]
const AXLE = [1.4,1.15,1.59]

var kind = 0
var shell = Node3D.new()
var wheels = []
var struts = PackedFloat32Array([0,0,0,0])
var rates = PackedFloat32Array([0,0,0,0])
var speed = 0.
var steering = 0.
var slip = 0.
var drifting = false
var gear = 1
var rpm = 900.
var shift_wait = 0.
var reverse_delay = 0.
var recoil = Vector3.ZERO
var braking = false
var brake_bar
var last_impact = 0.
var road_speed = 0.

func park():
	speed = 0.
	steering = 0.
	slip = 0.
	drifting = false
	gear = 1
	rpm = 900.
	shift_wait = 0.
	reverse_delay = 0.
	recoil = Vector3.ZERO
	braking = false
	last_impact = 0.
	road_speed = 0.
	velocity = Vector3.ZERO
	shell.transform = Transform3D.IDENTITY
	brake_bar.visible = false
	for i in 4:
		struts[i] = 0
		rates[i] = 0
		wheels[i].rotation.y = 0
		wheels[i].position.y = DIAMETER[kind]*.5

func drive(dt,steer,throttle,handbrake):
	var prev = speed
	last_impact = move_toward(last_impact,0,2.8*dt)
	steering = move_toward(steering,steer,dt*(9. if steer==0 else 6.2))
	var opposing = speed*throttle<0
	var v = absf(speed)
	var sand = position.x < -14 and (position.z<190 or position.z>302)
	var slide_input = handbrake and absf(steer)>.05 and speed>5
	braking = opposing or handbrake
	if opposing and throttle<0: reverse_delay = .18
	else: reverse_delay = maxf(0.,reverse_delay-dt)
	if handbrake:
		var force = (4.8+v*.073) if slide_input else BRAKES[kind]
		speed = move_toward(speed,0,force*dt)
	elif opposing:
		speed = move_toward(speed,0,BRAKES[kind]*dt)
	elif throttle==0 or (throttle<0 and reverse_delay>0):
		speed = move_toward(speed,0,(2.3+v*.078)*dt)
	else:
		var cap = TOP_SPEED[kind] if throttle>0 else 11.
		if sand: cap *= .75 if kind==2 else .53
		var accel = POWER[kind]*(1.-.32*pow(v/TOP_SPEED[kind],2))
		speed = move_toward(speed,cap*throttle,dt*(accel if v<cap else 11.))
	var grip = GRIP[kind]*(.57 if sand and kind!=2 else 1.)
	var factor = 1.-.41*smoothstep(11.,40.,v)
	var yaw_rate = TURN[kind]*factor*clampf(speed/8.,-1.,1.)
	if slide_input:
		yaw_rate *= 1.38
		grip = 2.35
	var previous_basis = basis
	var yaw_step = -steering*yaw_rate*dt
	if absf(yaw_step)>.00001:
		rotate_y(yaw_step)
		# Do not rotate a long vehicle into a nearby wall.
		var q = PhysicsShapeQueryParameters3D.new()
		q.shape = get_child(0).shape
		q.transform = global_transform*get_child(0).transform
		q.exclude = [get_rid()]
		if not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
			basis = previous_basis
			yaw_step = 0.
	slip = clampf((slip-yaw_step)*exp(-grip*dt),-.91,.91)
	if v<4: slip *= .68
	drifting = v>6 and absf(slip)>.25
	var direction = (-basis.z).rotated(Vector3.UP,slip)
	velocity = direction*speed+recoil
	recoil = recoil.move_toward(Vector3.ZERO,dt*14.)
	var collision = move_and_collide(velocity*dt)
	if collision:
		var n = collision.get_normal().slide(Vector3.UP).normalized()
		var closing = maxf(0.,-velocity.dot(n))
		var tangent = velocity.slide(n)
		var retention = .96-.35*clampf(closing/maxf(1.,velocity.length()),0.,1.)
		speed = signf(speed)*minf(absf(speed),tangent.length()*retention)
		if closing>1.2:
			recoil = n*minf(5.,closing*.22)
			last_impact = minf(1.,closing/30.)
			impact.emit(last_impact)
			slip *= .33
			# Deflect a glancing hit along the wall. Leaving the nose pointed
			# into the rail would apply the same impact every physics tick.
			if tangent.length()>closing*.83 and absf(speed)>2.:
				var heading = tangent.normalized()*signf(speed)
				var old_basis = basis
				rotation.y = atan2(-heading.x,-heading.z)
				var gap = PhysicsShapeQueryParameters3D.new()
				gap.shape = get_child(0).shape
				gap.transform = global_transform*get_child(0).transform
				gap.exclude = [get_rid()]
				if get_world_3d().direct_space_state.intersect_shape(gap,1).is_empty():
					slip = 0.
				else:
					basis = old_basis
		move_and_collide(collision.get_remainder().slide(n)*retention)
	road_speed = absf(speed)
	var acceleration = clampf((speed-prev)/dt,-38,30)
	suspend(dt,acceleration,speed*yaw_step/dt,sand)
	brake_bar.visible = braking
	update_engine(dt,throttle if not braking else 0.)

func update_engine(dt,throttle):
	var ratio = absf(speed)/TOP_SPEED[kind]
	shift_wait = maxf(0.,shift_wait-dt)
	if speed<-.2: gear = -1
	elif gear<1: gear = 1
	elif shift_wait==0:
		if ratio>gear*.216 and gear<5:
			gear += 1
			shift_wait = .17
		elif ratio<(gear-1)*.216-.054 and gear>1:
			gear -= 1
			shift_wait = .17
	var target = 900.+absf(speed)*505 if gear<0 else 900.+ratio*6050./(.216*gear)
	if drifting: target += 770.
	rpm = lerpf(rpm,clampf(target,900.,7300.),1.-exp(-16*dt))
	engine_changed.emit(rpm,gear,absf(throttle),absf(slip))

# Four damped corner springs support the visual chassis independently
# of the swept collision hull. The wheels sample the road at each contact.
func suspend(dt,acceleration,lateral,sand):
	var space = get_world_3d().direct_space_state
	var omega = SPRING[kind]
	var query = PhysicsRayQueryParameters3D.new()
	query.exclude = [get_rid()]
	for i in 4:
		var wheel = wheels[i]
		var local = wheel.position
		var point = to_global(Vector3(local.x,0,local.z))
		query.from = point+Vector3.UP*.36
		query.to = point-Vector3.UP*.44
		var hit = space.intersect_ray(query)
		var ground = hit.position.y-position.y if hit else -.20
		if sand: ground += .035*sin(point.z*1.74+point.x*2.13)
		# Raised expansion strips over the two bridge joints.
		if absf(point.z-190)<.42 or absf(point.z-302)<.42: ground += .065
		var roll = -lateral*.00165*signf(local.x)
		var pitch = -acceleration*.0026*signf(local.z)
		var target = ground+clampf((roll+pitch)*14./omega,-.14,.14)
		rates[i] += ((target-struts[i])*omega*omega-1.46*omega*rates[i])*dt
		struts[i] += rates[i]*dt
		wheel.position.y = DIAMETER[kind]*.5+ground
		wheel.rotation.y = -steering*(.43-.21*smoothstep(5.,38.,absf(speed))) if local.z<0 else 0.
		if not braking or local.z<0:
			wheel.get_child(0).rotate_x(-speed*dt*2./DIAMETER[kind])
	var left = (struts[0]+struts[1])*.5
	var right = (struts[2]+struts[3])*.5
	var front = (struts[0]+struts[2])*.5
	var rear = (struts[1]+struts[3])*.5
	shell.position.y = (front+rear)*.5
	shell.rotation = Vector3((front-rear)/(AXLE[kind]*2),0,(right-left)/(TRACK[kind]*2))

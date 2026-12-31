extends SceneTree
var g
var errors = 0
const DT = 1./60
func _initialize():
	call_deferred("run")

func verify(ok,what):
	if not ok:
		printerr("FAIL ",g.ride.NAMES[g.ride.kind]," ",what," ",g.ride.position," ",g.speed)
		errors += 1

func reset(p):
	g.ride.park()
	g.ride.position = p
	g.ride.rotation = Vector3.ZERO

func run():
	g = load("res://Coast.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	for e in g.traffic+g.dispatch.fleet: e.body.collision_layer = 0
	for car in g.cars.slice(0,3):
		g.hero.position = car.position+car.basis.x*2
		g.interact()
		verify(g.ride==car,"enter")
		reset(Vector3(237,0,140))
		for t in 60: g.drive(DT,0,1,false)
		var launch = g.speed
		verify(launch>9. and car.shell.rotation.x>.006,"launch and pitch")
		for t in 240: g.drive(DT,0,1,false)
		verify(g.speed>33 and car.rpm>3000 and g.sound.motor.pitch_scale>1.,"top speed and engine")
		var maximum = g.speed
		g.interact()
		verify(g.ride==car,"moving exit lock")
		for t in 120: g.drive(DT,0,-1,false)
		verify(g.speed<0 and car.gear==-1,"brake then reverse")
		for t in 60: g.drive(DT,0,0,true)
		verify(is_zero_approx(g.speed),"full stop")
		var angles = []
		for v in [13.,31.]:
			reset(Vector3(120,0,360))
			g.speed = v
			for t in 14: g.drive(DT,1,0,false)
			angles.append(absf(car.rotation.y))
		verify(angles[0]>angles[1],"speed sensitivity")
		reset(Vector3(240,0,160))
		g.speed = 25.
		for t in 19: g.drive(DT,1,0,true)
		verify(car.drifting and car.slip>.3 and absf(car.shell.rotation.z)>.01,"drift and roll")
		for t in 28: g.drive(DT,0,1,false)
		verify(absf(car.slip)<.025,"grip recovery")
		reset(Vector3(0,0,202))
		g.speed = 26.
		var travel = 0.
		for t in 45:
			g.drive(DT,0,1,false)
			travel = maxf(travel,absf(car.struts[0]))
		verify(travel>.005,"joint suspension")
		reset(Vector3(120,0,-162))
		g.speed = maximum
		for t in 36: g.drive(DT,0,0,false)
		verify(car.position.z>-179 and car.last_impact>.15 and absf(g.speed)<2,"head-on collision")
		verify(g.recover() and car.position.y==0 and g.speed==0 and not car.test_move(car.transform,Vector3.ZERO),"reset after impact")
		reset(Vector3(0,0,230))
		car.rotation.y = -.51
		g.speed = 30
		for t in 49: g.drive(DT,0,0,false)
		verify(car.position.x<10.5 and car.position.z<214 and g.speed<25,"glancing rail")
		reset(Vector3(78,-8,223))
		car.rotation.z = PI
		verify(g.recover() and car.basis.y.y>.99 and car.position.y==0,"off-map recovery")
		print(car.NAMES[car.kind]," speed after 1s ",snapped(launch,.1)," m/s, maximum ",maximum)
		g.interact()
		if g.ride: verify(false,"exit")
	print("Handling failures ",errors)
	quit(1 if errors else 0)

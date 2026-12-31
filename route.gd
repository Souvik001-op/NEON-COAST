extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g = load("res://Coast.tscn").instantiate()
	g.last_flight = false  # Original Midnight Relay scenario
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	g.interact()
	var dt = 1./60
	var prev = -1
	for i in 1500:
		await physics_frame
		var p = g.ride.position
		var steer = 0.
		var brake = false
		var gas = 1.
		if p.z < -128 and p.x<0 and g.speed>24: brake = true
		if p.z < -149:
			var angle = atan2(-(120-p.x),170+p.z)
			steer = clampf(wrapf(g.ride.rotation.y-angle,-PI,PI)*6,-1,1)
			if g.speed>24: gas = 0.
			if p.distance_to(g.terminal)<g.speed*g.speed/64+2: brake = true
		g.drive(dt,steer,gas,brake)
		g.ambient(dt)
		g.mission(dt)
		if g.stage!=prev or i%180==0:
			print(i," ",p," stage ",g.stage," speed ",g.speed)
			prev = g.stage
		if g.stage==4 or g.stage<0: break
	quit(0 if g.stage==4 else 1)

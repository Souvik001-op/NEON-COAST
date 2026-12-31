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
	assert(g.ride)
	for i in 60: g.drive(1./60,0,1,false)
	assert(g.ride.position.z<113)
	for i in 40: g.drive(1./60,0,0,true)
	g.interact()
	assert(not g.ride)
	g.interact()
	g.mission(.016)
	assert(g.stage==1)
	g.ride.position = g.pickup
	g.mission(.016)
	assert(g.heat==1)
	for i in 360:
		g.ride.position.z -= .55
		g.mission(1./60)
	assert(g.stage==3)
	g.ride.position = g.terminal
	g.mission(.016)
	assert(g.stage==4)
	# Sustain visual contact on the expressway. The old fixture teleported
	# the player beyond the north wall and assumed patrol teleports, too.
	g.ride.position = Vector3(246,0,257)
	var first = g.dispatch.fleet[0]
	first.body.position = Vector3(246,0,288)
	first.body.rotation = Vector3.ZERO
	await physics_frame
	g.pursue()
	for i in 1800:
		await physics_frame
		g.time += 1./60
		g.speed = 19. if i<550 else (24. if i<1140 else 0.)
		g.ride.velocity = Vector3.FORWARD*g.speed
		g.ride.position += g.ride.velocity/60.
		g.ambient(1./60)
		g.mission(1./60)
		if i in [120,600,1139]:
			var expected = 1+int(i/540.)
			assert(g.heat==expected and g.dispatch.responders.size()==expected)
			print("Expressway alert ",g.heat," with ",g.dispatch.responders.size()," pursuing")
		if g.stage<0: break
	assert(g.stage==-1)
	print("Drive test passed")
	quit()

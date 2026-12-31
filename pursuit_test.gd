extends SceneTree
# Deterministic visibility and cooldown fixtures. test.gd separately drives
# a long chase with live traffic, escalating in real time through each tier.
const DT = 1./60
var g
var dispatch
var failures = 0

func _initialize(): call_deferred("run")

func check(ok,what):
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func position_units():
	var i = 0
	for u in dispatch.fleet:
		u.body.position = Vector3(240+5*i,0,268+7*i)
		u.body.rotation = Vector3.ZERO
		u.speed = 0.
		u.stuck = 0.
		u.backing = 0.
		u.plan_in = 0.
		i += 1
	g.ride.park()
	g.ride.position = Vector3(240,0,235)
	g.stage = 2

func cooldown(level):
	position_units()
	await physics_frame
	g.pursue()
	# Expressway run verifies the 9/18s timing. Accelerate just that clock
	# in these independent loss-of-contact and reacquisition cases.
	for i in level:
		g.hot_time = 9.*i
		g.mission(DT)
	check(g.heat==level and dispatch.responders.size()==level,"unit count "+str(level))
	var snapshot = dispatch.last_seen
	var origin = dispatch.responders[0].body.position
	var duration = [0,4,6,8][level]
	g.ride.position = Vector3(0,0,-130)
	await physics_frame
	for i in 72: g.mission(DT)
	check(dispatch.searching and g.clear_time>1.,"started search")
	check(dispatch.last_seen==snapshot and g.caught==0.,"last sighting is frozen")
	check(dispatch.responders[0].body.position.distance_to(origin)>4.,"moves during search")
	var old_heat = g.hot_time
	g.ride.position = Vector3(240,0,215)
	await physics_frame
	for i in 12: g.mission(DT)
	check(g.clear_time==0 and g.heat==level and not dispatch.searching,"reacquisition resets timer")
	check(g.hot_time>old_heat,"pursuit resumed")
	g.ride.position = Vector3(0,0,-120)
	await physics_frame
	for i in 10:
		g.mission(DT)
		if dispatch.searching: break
	old_heat = g.hot_time
	for i in duration*60-2:
		g.mission(DT)
	check(g.heat==level and g.stage==2 and dispatch.searching,"cooldown does not clear early")
	check(g.hot_time==old_heat,"no escalation while hidden")
	g.mission(DT)
	check(g.stage==3 and g.heat==0 and dispatch.responders.is_empty(),"completed escape")
	check(g.caught==0 and g.clear_time==0 and not dispatch.searching,"escape resets timers")
	print("Alert ",level," search, reacquisition, ",duration,"s escape checked")

func obstruction():
	var unit = dispatch.fleet[0]
	position_units()
	unit.body.position = Vector3(0,0,40)
	g.ride.position = Vector3(52,0,40)
	await physics_frame
	g.pursue()
	g.mission(DT)
	check(dispatch.searching and dispatch.closest==INF,"hotel blocks sight inside range")
	var direct = dispatch.waypoint(unit.body,g.ride.position)
	check(absf(direct.z-40.)>5.,"routes around hotel")
	dispatch.release(false)
	position_units()
	# A vehicle blocks the lane centre. The patrol must pass its footprint.
	g.cars[2].position = Vector3(240,0,247)
	g.cars[2].rotation = Vector3.ZERO
	g.ride.position = Vector3(240,0,214)
	await physics_frame
	g.pursue()
	var initial = unit.detours
	var lateral = 0.
	for i in 310:
		await physics_frame
		g.mission(DT)
		if absf(unit.body.position.z-247.)<3.: lateral = maxf(lateral,absf(unit.body.position.x-240.))
		if unit.body.position.z<237: break
	print("Blocked lane bypass ",lateral," m, end ",unit.body.position)
	check(unit.body.position.z<237 and lateral>2. and unit.detours>initial,"avoid stationary vehicle")
	check(g.heat>0,"still pursuing")
	dispatch.release(false)

func capture():
	position_units()
	g.ride.position = Vector3(240,0,263)
	await physics_frame
	g.pursue()
	for i in 110: g.mission(DT)
	check(g.caught>1.7 and g.stage==2,"pin building")
	g.speed = 18
	g.mission(DT)
	check(g.caught==0.,"moving breaks pin")
	g.speed = 0.
	var positions = dispatch.fleet.map(func(u): return u.body.position)
	check(g.recover(),"recover while chased")
	check(positions==dispatch.fleet.map(func(u): return u.body.position) and g.heat==1,"no patrol teleport on recover")
	for i in 90:
		await physics_frame
		g.mission(DT)
		if g.caught>0: break
	check(is_equal_approx(g.caught,DT),"regain contact after recovery")
	for i in 178:
		await physics_frame
		g.mission(DT)
	check(g.stage==2,"no early capture")
	g.mission(DT)
	check(g.stage==-1 and g.heat==0 and dispatch.responders.is_empty(),"capture after three seconds")

func run():
	g = load("res://Coast.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await physics_frame
	g.interact()
	dispatch = g.dispatch
	for level in [1,2,3]: await cooldown(level)
	await obstruction()
	await capture()
	print("Pursuit failures ",failures)
	quit(1 if failures else 0)

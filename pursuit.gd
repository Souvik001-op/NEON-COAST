extends RefCounted

# Aura Coast Patrol. All cars exist for the entire session. Dispatch
# changes their assignments, never their transform or collision layer.
const SPEED = [0.,19.,24.,30.]
const RANGE = [0.,78.,88.,100.]
const ESCAPE = [0.,4.,6.,8.]
const CAPTURE = 3.
const TIER = 9.
const UP = Vector3.UP
const BLUE = "#328cff"
const RED = "#ff386b"
var g
var fleet = []
var responders = []
var roads = AStar3D.new()
var ids = {}
var last_seen = Vector3.ZERO
var last_velocity = Vector3.ZERO
var searching = false
var sensor = 0.
var seen = false
var closest = INF
var flash = -1
var escapes = 0

class Unit:
	var body
	var circuit = []
	var mark = 0
	var responding = false
	var speed = 0.
	var desired = Vector3.ZERO
	var goal = Vector3.ZERO
	var plan_in = 0.
	var stuck = 0.
	var backing = 0.
	var side = 1.
	var sweep = 0
	var detours = 0
	var bars = []

func register(p):
	var key = p.snapped(Vector3.ONE*.1)
	if not ids.has(key):
		var id = roads.get_available_point_id()
		roads.add_point(id,p)
		ids[key] = id
	return ids[key]

func road(a,b):
	var prev = register(a)
	var steps = ceili(a.distance_to(b)/10.)
	for i in range(1,steps+1):
		var next = register(a.lerp(b,float(i)/steps))
		if prev!=next: roads.connect_points(prev,next)
		prev = next

func network():
	for x in [0,80,160,240]:
		for z in range(-160,160,80): road(Vector3(x,0,z),Vector3(x,0,z+80))
		if x==0 or x==240:
			road(Vector3(x,0,-160),Vector3(x,0,g.NORTH))
			road(Vector3(x,0,160),Vector3(x,0,g.SOUTH))
	for z in range(-160,161,80):
		road(Vector3(0,0,z),Vector3(240,0,z))
	for s in [-1,1]:
		for side in [-1,1]:
			for i in 12: road(g.curve_point(side,s,i*PI/24.),g.curve_point(side,s,(i+1)*PI/24.))
		road(g.curve_point(-1,s,PI/2),g.curve_point(1,s,PI/2))

func populate(game):
	g = game
	network()
	var plans = [
		[Vector3(58,0,78),Vector3(2,0,78),Vector3(2,0,-78),Vector3(158,0,-78),Vector3(158,0,78)],
		[Vector3(157,0,135),Vector3(157,0,157),Vector3(82,0,157),Vector3(82,0,-158),Vector3(157,0,-158)],
		[Vector3(242,0,182),Vector3(242,0,-158),Vector3(78,0,-158),Vector3(78,0,158),Vector3(242,0,158)]]
	for i in plans.size():
		var plan = plans[i]
		var p = plan.pop_front()
		if not g.street.safe_start(p): p = [Vector3(2,0,175),Vector3(110,0,157),Vector3(242,0,231)][i]
		# One existing unit watches the expressway from its eastern shoulder.
		# It is already on the map when the player picks up the mission car.
		if g.last_flight and i==2: p = Vector3(250,0,-14)
		var u = Unit.new()
		u.body = g.coupe(g,"edeaff",true)
		u.bars = [u.body.get_child(-2),u.body.get_child(-1)]
		for lamp in u.bars: lamp.material_override = g.paint("39476b")
		u.body.position = p
		u.body.look_at(plan[0])
		u.circuit = plan
		u.speed = 17. if i==0 else 11.
		u.plan_in = i*.05
		u.side = -1 if i==1 else 1
		u.desired = plan[0]
		fleet.append(u)

func assign_unit():
	var nearest
	var best = INF
	for u in fleet:
		if u.responding: continue
		var d = u.body.position.distance_squared_to(last_seen)
		if d<best:
			best = d
			nearest = u
	if nearest:
		nearest.responding = true
		nearest.sweep = 0
		nearest.plan_in = 0.
		responders.append(nearest)
		flash = -1

func begin():
	if g.heat or g.stage<0: return
	g.heat = 1
	g.caught = 0.
	g.clear_time = 0.
	g.hot_time = 0.
	searching = false
	last_seen = flat(g.focus().position)
	last_velocity = Vector3.ZERO
	sensor = 0.
	assign_unit()

func release(captured):
	for u in responders:
		u.responding = false
		u.plan_in = 0.
		var best = INF
		for j in u.circuit.size():
			var dist = u.body.position.distance_squared_to(u.circuit[j])
			if dist<best:
				u.mark = j
				best = dist
		for lamp in u.bars: lamp.material_override = g.paint("39476b")
	responders.clear()
	g.heat = 0
	g.caught = 0.
	g.hot_time = 0.
	g.clear_time = 0.
	g.speeding = 0.
	seen = false
	searching = false
	if captured:
		g.stage = -1
		g.sound.select(null)
	else:
		escapes += 1
		if g.stage==2: g.stage = 3

func flat(p):
	return Vector3(p.x,0,p.z)

func visible_to(u,target):
	var a = u.body.position+UP*1.7
	var b = target.position+UP*1.45
	if a.distance_squared_to(b)>RANGE[g.heat]*RANGE[g.heat]: return false
	var ray = PhysicsRayQueryParameters3D.create(a,b,1,[u.body.get_rid()])
	var hit = g.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.collider==target

func scan():
	seen = false
	closest = INF
	var target = g.focus()
	for u in responders:
		if visible_to(u,target):
			seen = true
			closest = minf(closest,u.body.position.distance_to(target.position))
	if seen:
		last_seen = flat(target.position)
		last_velocity = flat(target.velocity).limit_length(40)
		for u in responders: u.sweep = 0
	if searching!=(not seen):
		searching = not seen
		for u in responders: u.plan_in = 0.

func monitor(dt):
	sensor -= dt
	# Refresh immediately near a pin and on the last cooldown tick. A
	# cached range sample must never decide a capture or successful escape.
	if sensor<=0 or closest<6. or g.clear_time+dt>=ESCAPE[g.heat]-.00001:
		scan()
		sensor = .0833
	if seen:
		g.clear_time = 0.
		g.hot_time += dt
		if g.heat<3 and g.hot_time>=g.heat*TIER:
			g.heat += 1
			assign_unit()
	else:
		g.clear_time += dt
	# Close contact has to be continuous. A hidden player cannot be caught
	# through a wall, and a brief roadside pass does not count as a pin.
	if seen and closest<5.8 and absf(g.speed)<6.:
		g.caught += dt
	else:
		g.caught = 0.
	if g.caught>=CAPTURE-.00001:
		release(true)
	elif searching and g.clear_time>=ESCAPE[g.heat]-.00001:
		release(false)

func target_for(u):
	var p = u.body.position
	if not u.responding:
		if p.distance_squared_to(u.circuit[u.mark])<8.*8.:
			u.mark = (u.mark+1)%u.circuit.size()
		return u.circuit[u.mark]
	var rank = responders.find(u)
	if not searching:
		# Backup tries to cut across the next street. No prediction is
		# refreshed while contact is broken.
		var lead = [0.,.65,1.1][rank]*clampf(p.distance_to(last_seen)/40.,0.,1.)
		return last_seen+last_velocity*lead
	var center = roads.get_point_position(roads.get_closest_point(last_seen))
	if u.sweep==0 and p.distance_squared_to(last_seen)>9.*9.: return last_seen
	var exits = roads.get_point_connections(roads.get_closest_point(center))
	if exits.is_empty(): return center
	if u.sweep==0 or p.distance_squared_to(u.goal)<7.*7.:
		u.sweep += 1
		var index = exits[(rank+u.sweep-1)%exits.size()]
		var aim = center+center.direction_to(roads.get_point_position(index))*26.
		return roads.get_point_position(roads.get_closest_point(aim))
	return u.goal

func free_path(c,point):
	var delta = point-c.position
	if delta.length_squared()<.01: return true
	var pose = c.transform.looking_at(point)
	# Allow a few metres for the target vehicle itself.
	return not c.test_move(pose,delta.limit_length(maxf(0.,delta.length()-3.6)))

func waypoint(c,goal):
	var p = c.position
	if p.distance_squared_to(goal)<38.*38. and free_path(c,goal): return goal
	var path = roads.get_point_path(roads.get_closest_point(p),roads.get_closest_point(goal))
	if path.size()<2: return goal
	# Only skip road nodes when the full vehicle hull fits. This also
	# keeps shortcuts on the bridge deck and around the island curves.
	for j in range(mini(3,path.size()-1),0,-1):
		if free_path(c,path[j]): return path[j]
	return path[1] if p.distance_squared_to(path[0])<25. else path[0]

func steer(u):
	var c = u.body
	u.goal = target_for(u)
	var dest = waypoint(c,u.goal)
	if dest.distance_squared_to(c.position)<.01:
		u.desired = dest
		return
	var direction = c.position.direction_to(dest)
	var look = clampf(5.+u.speed*.52,5.,19.)
	var end = c.position+direction*look
	var hit = KinematicCollision3D.new()
	var pose = c.transform.looking_at(end)
	if c.test_move(pose,end-c.position,hit) and not (u.responding and hit.get_collider()==g.focus()):
		for s in [u.side,-u.side]:
			var bypass = c.position+direction*maxf(6.,look*.72)+direction.cross(UP)*s*4.8
			if not c.test_move(c.transform.looking_at(bypass),bypass-c.position):
				u.desired = bypass
				u.side = s
				u.detours += 1
				return
	u.desired = dest

func move_unit(u,dt):
	var c = u.body
	u.plan_in -= dt
	if u.plan_in<=0:
		steer(u)
		u.plan_in = .12 if u.responding else .25
	var v = u.desired-c.position
	var turn = wrapf(atan2(-v.x,-v.z)-c.rotation.y,-PI,PI)
	var top = (17. if u==fleet[0] else 11.) if not u.responding else (14. if searching else SPEED[g.heat])
	if absf(turn)>.45: top = minf(top,10.)
	if absf(turn)>1.3: top = minf(top,4.)
	if u.responding and not searching and c.position.distance_squared_to(last_seen)<5.3*5.3:
		top = minf(top,last_velocity.length())
	if v.length_squared()<.64: top = 0.
	if u.backing>0.:
		u.backing -= dt
		top = -5.
		turn = -u.side
	var change = clampf(turn,-dt*2.45,dt*2.45)
	var tr = c.transform.rotated_local(UP,change)
	if not c.test_move(tr,Vector3.ZERO,null,.001,true): c.transform = tr
	u.speed = move_toward(u.speed,top,(10. if top>u.speed else 24.)*dt)
	var hit = c.move_and_collide(-c.basis.z*u.speed*dt)
	if hit and not (u.responding and hit.get_collider()==g.focus()):
		u.speed *= .6
		u.stuck += dt
		if u.stuck>.42:
			u.backing = .72
			u.stuck = 0.
			u.side *= -1.
			u.plan_in = 0.
	else: u.stuck = maxf(0.,u.stuck-dt*.4)

func update(dt):
	if g.heat: monitor(dt)
	if g.stage<0: return
	var phase = int(g.time*7)%2
	if g.heat and phase!=flash:
		flash = phase
		for u in responders:
			for i in 2: u.bars[i].material_override = g.paint(RED if i==phase else BLUE)
	for u in fleet:
		if g.last_flight and g.stage<2 and u==fleet[2] and not u.responding:
			u.speed = 0.
			continue
		move_unit(u,dt)

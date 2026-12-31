extends SceneTree

func _initialize():
	call_deferred("run")

func press(code,down):
	var e = InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run():
	var g = load("res://Coast.tscn").instantiate()
	root.add_child(g)
	for i in 12: await physics_frame
	assert(g.hero.is_on_floor())
	press(KEY_W,true)
	for i in 30: await physics_frame
	var walked = 119-g.hero.position.z
	assert(walked>2 and walked<3)
	press(KEY_SHIFT,true)
	for i in 30: await physics_frame
	assert(119-g.hero.position.z-walked>3.8)
	press(KEY_SPACE,true)
	for i in 14: await physics_frame
	assert(g.hero.position.y>1)
	for i in 40: await physics_frame
	assert(g.hero.is_on_floor())
	print("Walk, sprint, jump and landing passed")
	quit()

extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	var h = load("res://main.tscn").instantiate()
	root.add_child(h)
	h.sound = false
	h.open_room("Canopy","123456",10,true,false)
	var games = [h]
	for i in range(1,10):
		var g = load("res://main.tscn").instantiate()
		root.add_child(g)
		g.sound = false
		g.nick = "Guest" + str(i)
		g.use_qr(h.room_id + h.pin)
		g.query("127.0.0.1")
		await create_timer(.55).timeout
		assert(h.queue.size()==1)
		h.decide(h.queue.keys()[0],true)
		games.append(g)
	await create_timer(.35).timeout
	assert(h.roster.size()==10 and !h.settings_ok("Limits","123456",9))
	h.launch()
	await create_timer(.5).timeout
	var tints = {}
	for g in games:
		assert(g.total==10 and g.running)
		tints[g.hero.obj.material_override.get_shader_parameter("tint")] = true
	assert(tints.size()==10)
	h.clock = h.minutes * 59.0
	await create_timer(.5).timeout
	for g in games:
		assert(abs(g.perimeter.scale.x - 19.0) < .02)
		g.drop_room()
	print("PASS: ten seats, ten distinct colors and shrinking perimeter")
	quit()

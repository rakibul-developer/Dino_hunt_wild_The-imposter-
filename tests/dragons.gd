extends SceneTree

func _initialize():
	call_deferred("test")

func tap(g, key):
	await process_frame
	await process_frame
	assert(g.hud.buttons.has(key), key)
	g.hud.press(1, g.hud.buttons[key].get_center())

func game(label):
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.nick = label
	g.sound = false
	return g

func test():
	var a = game("Oak")
	var b = game("Fern")
	await tap(a,"solo")
	await tap(a,"dragons")
	await tap(a,"type0")
	assert(a.dragon_pick == 0)
	a.choice = 2
	a.launch()
	assert(a.hero.kind == 0)
	for i in 10: assert(a.lineup.count(i) == 1)
	for v in a.creatures: v.p = Vector2(70,80)
	var u = a.hero
	var target = a.creatures[1]
	u.p = Vector2.ZERO
	for i in 3:
		target.p = Vector2(0,-3)
		target.hp = 100
		a.begin_bite(0)
		u.cd = .53
		a.animate(u, .01, 4.)
		a.contact(0)
		assert(u.strike == i and target.hp == [60,64,54][i])
		if i == 2: assert(target.p.y < -4.5)
	for kind in 10:
		u.kind = kind
		u.hp = 70
		u.cool = 0.
		u.cd = -1.
		target.p = Vector2(0,-5)
		target.hp = 100
		u.obj.queue_free()
		u.obj = a.match_model(0,u.skin)
		a.cast_power(0,0.)
		assert(u.cool > 0 and u.active > 0)
		u.active *= .7
		a.animate(u,.01,4.)
		if kind == 1: assert(a.flight(u) > 5 and u.obj.get_child(2).visible)
		if kind == 2: assert(target.slow > 0)
		if kind in [0,2,6,7,8]: assert(target.hp < 100 and u.emitter.visible)
		if kind in [4,8]: assert(u.hp > 70)
		var hp = target.hp
		a.cast_power(0,0.)
		assert(target.hp == hp)
	a.drop_room()
	a.open_room("Dragons","123456")
	b.use_qr(a.room_id+a.pin)
	b.query("127.0.0.1")
	await create_timer(.65).timeout
	var id = a.queue.keys()[0]
	a.decide(id,true)
	await create_timer(.3).timeout
	assert(!b.allow_pick and !b.hud.buttons.has("dragons"))
	b.send(1,["dragon",1])
	await create_timer(.2).timeout
	assert(a.selections.is_empty())
	await tap(a,"settings")
	await tap(a,"permit")
	await tap(a,"apply")
	await create_timer(.3).timeout
	await tap(b,"dragons")
	await tap(b,"type1")
	await create_timer(.3).timeout
	assert(a.selections[id] == 1)
	a.configure(a.room_title,a.pin,10,false,false,false)
	await create_timer(.25).timeout
	assert(a.selections.is_empty() and !b.allow_pick and b.dragon_pick == -1)
	a.configure(a.room_title,a.pin,10,false,false,true)
	await create_timer(.25).timeout
	b.choose_dragon(1)
	a.choose_dragon(0)
	await create_timer(.3).timeout
	a.launch()
	await create_timer(.35).timeout
	assert(b.hero.kind == 1 and a.lineup == b.lineup and a.hero.kind == 0)
	b.power_time = .22
	await create_timer(.85).timeout
	assert(a.flight(a.creatures[1]) > 4 and b.flight(b.hero) > 4)
	a.drop_room()
	b.drop_room()
	print("PASS: attacks, ten powers, permissions, random, host and guest selections, synchronised flight")
	quit()

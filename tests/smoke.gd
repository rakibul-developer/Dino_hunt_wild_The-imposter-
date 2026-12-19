extends SceneTree

var games = []

func _initialize():
	call_deferred("test")

func add_player(i):
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.sound = false
	g.nick = "Player" + str(i)
	games.append(g)
	return g

func test():
	var h = add_player(0)
	h.choice = 2
	h.launch()
	assert(h.running and h.fake == 0 and h.creatures.size() == 60)
	h.drop_room()
	h.open_room()
	assert(h.host and h.qr.size() == 441)
	for i in range(1, 3):
		var g = add_player(i)
		g.use_qr(h.room_id + h.pin)
		g.query("127.0.0.1")
		await create_timer(0.55).timeout
		assert(g.waiting and h.queue.size() == 1)
		h.decide(h.queue.keys()[0], true)
		await create_timer(0.25).timeout
		assert(g.state == "lobby")
		if i == 1:
			assert(h.roster.size() == 2)
			h.hud.press(0, h.hud.buttons["play"].get_center())
			assert(!h.running and h.info == "Need 3 players")
			h.launch()
			assert(!h.running)
	assert(h.roster.size() == 3)
	h.hud.press(0, h.hud.buttons["play"].get_center())
	await create_timer(0.5).timeout
	for player in games:
		assert(player.running and player.total == 3 and player.fake == h.fake)
	var client = games[1] if h.fake != 1 else games[2]
	assert(client.running and client.fake == h.fake)
	for v in h.creatures:
		v.p = Vector2(70, 80)
	h.creatures[client.mine].p = Vector2.ZERO
	h.creatures[client.mine].dir = 0
	h.mimic.p = Vector2(0, -3)
	h.mimic.hp = 1
	client.touch[1] = "bite"
	await create_timer(1.25).timeout
	for g in games:
		assert(g.winner_name == client.nick)
		g.drop_room()
	assert(client.points == 10)
	print("PASS: solo, room admission, match start, final bite and scoring")
	quit()

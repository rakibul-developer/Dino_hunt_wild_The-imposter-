extends SceneTree

var games = []

func _initialize():
	call_deferred("test")

func player(label):
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.sound = false
	g.nick = label
	games.append(g)
	return g

func tap(g, key):
	await process_frame
	await process_frame
	assert(g.hud.buttons.has(key), key)
	g.hud.press(0, g.hud.buttons[key].get_center())

func find_rooms(g):
	g.browse()
	g.query("127.0.0.1")
	await create_timer(.35).timeout

func request(g, h):
	g.use_qr(h.room_id + h.pin)
	g.query("127.0.0.1")
	await create_timer(.65).timeout

func accept(g, h):
	await request(g,h)
	assert(g.waiting and h.queue.size()==1)
	h.decide(h.queue.keys()[0],true)
	await create_timer(.28).timeout
	assert(g.state == "lobby")

func tint(g, i):
	return g.creatures[i].obj.material_override.get_shader_parameter("tint")

func test():
	var a = player("Amber")
	var b = player("Birch")
	var c = player("Cedar")
	var d = player("Dune")
	var e = player("Ember")
	var probe = player("aMbEr")
	await tap(a,"friends")
	await tap(a,"create")
	a.hud.fields[1].text="Green"
	a.hud.fields[2].text="123456"
	a.hud.seats=2
	await tap(a,"apply")
	b.open_room("Blue","234567",3,true,true)
	assert(a.host and b.host and a.channel != b.channel)
	await tap(a,"settings")
	a.hud.fields[1].text="Island"
	a.hud.fields[2].text="012345"
	await tap(a,"apply")
	assert(a.pin=="012345" and a.room_title=="Island")
	await find_rooms(c)
	print("ROOMS ",c.found.size())
	assert(c.found.size()==2)
	await request(probe,a)
	assert(probe.state=="friends" and a.queue.is_empty() and probe.info.contains("Name in use"))
	await tap(c,"near"+c.found.keys().filter(func(k):return k.left(6)==a.room_id)[0])
	c.hud.fields[2].text=a.pin
	await tap(c,"connect")
	await create_timer(.55).timeout
	assert(a.queue.size()==1)
	a.decide(a.queue.keys()[0],true)
	await create_timer(.25).timeout
	assert(c.state=="lobby" and c.capacity==2 and c.roster[1][1]==-1)
	await find_rooms(probe)
	assert(probe.found.size()==1)
	probe.stop_radio()
	d.area=0
	e.area=2
	await accept(d,b)
	await accept(e,b)
	assert(d.roster[e.net.get_unique_id()][1]==-1 and e.roster[d.net.get_unique_id()][1]==-1)
	assert(d.roster[d.net.get_unique_id()][1]==0 and e.roster[e.net.get_unique_id()][1]==2)
	assert(e.reveal and e.distinct and !c.reveal and !c.distinct)
	await tap(a,"play")
	await tap(b,"play")
	await create_timer(.6).timeout
	for g in [a,b,c,d,e]:
		assert(g.running and g.perimeter.visible and g.perimeter.scale.x>127)
	assert(c.total==2 and d.total==3 and e.total==3)
	assert(tint(c,0)==tint(c,1) and tint(c,1)==tint(c,2))
	assert(tint(b,0)!=tint(b,1) and tint(b,1)!=tint(b,2) and tint(b,3)==tint(b,4))
	a.report_bite(0,1)
	b.creatures[1].p=Vector2.ZERO
	b.creatures[1].dir=0
	b.creatures[2].p=Vector2(0,-3)
	b.contact(1)
	await create_timer(.35).timeout
	assert(a.bite_label=="" and c.bite_label=="" and b.bite_label=="")
	assert(d.bite_label=="Dune  >  Ember" and e.bite_label==d.bite_label)
	b.forfeit(1 if b.fake!=1 else 2)
	await create_timer(.35).timeout
	var dead=d if b.fake!=1 else e
	assert(dead.watchers!=dead.mine and dead.hero.alias==dead.creatures[dead.watchers].alias)
	a.clock=a.minutes*60
	await create_timer(.5).timeout
	assert(!a.running and !c.running and b.running and e.running)
	for g in games:g.drop_room()
	print("PASS: simultaneous rooms, host settings, duplicate names, drop privacy, colors, private bites, spectating, independent finishes")
	quit()

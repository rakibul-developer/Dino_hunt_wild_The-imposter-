extends Control
var game
var poster = preload("res://art/island.png")
var title = preload("res://art/a.ttf")
var font = preload("res://art/b.ttf")
const INK = Color("08181cea")
const ORANGE = Color("ff8527")
const CREAM = Color("fff1d2")
var buttons = {}

func text(s, x, y, sz = 26, c = CREAM, face = font, center = false):
	var p = Vector2(x, y)
	if center: p.x -= face.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * 0.5
	draw_string_outline(face, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color("070e1299"))
	draw_string(face, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func button(key, s, x, y, w, active = false):
	var rect = Rect2(x, y, w, 73)
	buttons[key] = rect
	draw_rect(rect, ORANGE if active else INK)
	draw_rect(rect, Color("ffe2aa99"), 2)
	text(s, x + w / 2, y + 47, 30, INK if active else CREAM, font, true)

func ring(p, r, s, active = false):
	draw_circle(p, r, Color("e76718d9") if active else Color("08151cb8"))
	draw_arc(p, r, 0, TAU, 64, CREAM, 2, true)
	text(s, p.x, p.y + 9, 26, CREAM, font, true)
var picking = false
var fields = []
var seats = 10
var colors = false
var names = false

func make_inputs():
	for hint in ["Display name", "Room name", "Six-digit PIN"]:
		var box = LineEdit.new()
		box.placeholder_text = hint
		box.add_theme_font_size_override("font_size", 30)
		box.max_length = 16 if fields.size() < 2 else 6
		box.visible = false
		box.size = Vector2(510, 70)
		box.alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(box)
		fields.append(box)

func form(s):
	for i in fields.size():
		fields[i].visible = (s == "profile" and i == 0) or (s == "join" and i == 2) or (s == "settings" and i > 0)
	if s == "profile": fields[0].text = game.nick
	if s == "join":
		fields[2].clear()
		fields[2].secret = true
		fields[2].virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	if s != "join": fields[2].clear()
	if s == "settings":
		fields[1].text = game.room_title if game.host else game.nick
		fields[2].secret = false
		fields[2].virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
		fields[2].text = game.pin if game.host else game.six()
		seats = game.capacity if game.host else 10
		colors = game.distinct
		names = game.reveal
		picking = game.allow_pick

func _draw():
	if !game: return
	buttons.clear()
	var g = game
	var w = size.x
	var h = size.y
	var x = w / 2
	var y = h / 2
	if g.state != "hunt":
		if g.state not in ["pause", "win", "loss"]:
			var k = max(w / poster.get_width(), h / poster.get_height())
			var dim = poster.get_size() * k
			draw_texture_rect(poster, Rect2((size - dim) * 0.5, dim), false)
		if g.state == "home":
			draw_rect(Rect2(Vector2.ZERO, size), Color("00151e44"))
			var l = w * 0.066
			button("profile", "EDIT NAME", l, 40, 164)
			text(g.nick + "   /   " + g.rank_name(), l + 190, 86, 29)
			if g.info != "": text(g.info, l, 153, 25, ORANGE)
			text("WINS  " + str(g.wins) + "    /    COINS  " + str(g.coins), w - 218, 86, 27, CREAM, font, true)
			text("W I L D    /    THE IMPOSTOR", l, h * 0.35, 29)
			text("DINO", l, h * 0.58, 134, CREAM, title)
			text("HUNT", l + title.get_string_size("DINO", HORIZONTAL_ALIGNMENT_LEFT, -1, 134).x + 18, h * 0.58, 134, ORANGE, title)
			button("friends", "PLAY WITH FRIENDS", l, h * 0.655, 282, true)
			button("solo", "SOLO + BOTS", l + 296, h * 0.655, 207)
			button("shop", "SKINS", l + 517, h * 0.655, 135)
			button("help", "RULES", l, h - 105, 140)
			button("quality", g.PRESETS[g.quality], w - 394, h - 106, 180)
			button("sound", "SFX ON" if g.sound else "SFX OFF", w - 200, h - 106, 135)
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color("061317ed"))
		var headings = {"dragons": "CHOOSE YOUR DRAGON", "settings": "ROOM SETTINGS" if g.host else "CREATE ROOM", "profile": "YOUR PROFILE", "friends": "PRIVATE ROOM", "join": "JOIN ROOM", "joining": "AWAITING HOST" if g.waiting else "CONNECTING...", "browse": "NEARBY ROOMS", "showqr": "PRIVATE INVITE", "requests": "JOIN REQUESTS", "lobby": "BASE CAMP", "pick": "CHOOSE YOUR DROP", "shop": "DINO SKINS", "help": "FIELD GUIDE", "pause": "MATCH LIVE" if g.net else "PAUSED", "win": "WINNER WINNER DINO DINNER!" if g.mine != g.fake else "THE LAST PREDATOR", "loss": "HUNT OVER"}
		text(headings.get(g.state, "DINO HUNT"), x, 99, 53, ORANGE, title, true)
		var back = "home"
		match g.state:
			"settings":
				back = "lobby" if g.host else "friends"
				text("Room name", x - 394, 149, 24)
				text("6-digit PIN", x + 17, 149, 24)
				for i in [1, 2]:
					fields[i].position = Vector2(x - 394 + (i - 1) * 411, 163)
					fields[i].size = Vector2(377, 67)
				text("PLAYER LIMIT   /   Host included", x - 394, 301, 28)
				button("less", "-", x + 92, 250, 85)
				text(str(seats), x + 240, 300, 36, ORANGE, font, true)
				button("plus", "+", x + 310, 250, 85)
				button("colors", "PLAYER COLORS" if colors else "NORMAL", x - 394, 353, 377, colors)
				button("names", "BITE NAMES   ON" if names else "BITE NAMES   OFF", x + 17, 353, 377, names)
				text("Unique player colors, gray wildlife" if colors else "Everyone shares one color", x - 205, 462, 22, CREAM, font, true)
				text("Only the pair sees names for 3s" if names else "Bites keep names private", x + 206, 462, 22, CREAM, font, true)
				button("permit", "DRAGONS   /   CHOOSE" if picking else "DRAGONS   /   RANDOM", x - 394, 515, 377, picking)
				button("apply", "SAVE CHANGES" if g.host else "CREATE ROOM", x + 17, 515, 377, true)
			"profile", "join":
				fields[2].size = Vector2(510, 70)
				for i in 3: fields[i].position = Vector2(x - 255, 154 + max(0, i - 1) * 86)
				var edit = g.state == "profile"
				if edit: text("Saved on this device    /    1 to 16 characters", x, 289, 26, CREAM, font, true)
				button("rename" if edit else "connect", "SAVE NAME" if edit else "CONNECT", x - 145, 333, 290, true)
				if !edit:
					text(g.room_title + "   /   " + g.room_id + "    /    Enter PIN", x, 201, 29, CREAM, font, true)
					back = "browse"
			"friends":
				text("%d–10 players including host    /    Same Wi-Fi or hotspot" % g.MIN_PLAYERS, x, 199, 32, CREAM, font, true)
				button("create", "CREATE ROOM", x - 455, 264, 290, true)
				button("browse", "NEARBY ROOMS", x - 145, 264, 290)
				button("scan", "SCAN QR", x + 165, 264, 290)
				text("Choose a nearby room and enter its PIN, or scan the host’s invite.", x, 412, 27, CREAM, font, true)
				text("Use a trusted private network. The host approves each player.", x, 462, 25, ORANGE, font, true)
			"joining":
				text("ROOM   " + g.room_id, x, 262, 34, ORANGE, font, true)
				text("Ask the host to tap REQUESTS and accept you." if g.waiting else "Connecting on your local network...", x, 345, 27, CREAM, font, true)
			"browse":
				back = "friends"
				if g.wanted != "": text("Looking for your QR invite...", x, 306, 30, CREAM, font, true)
				elif g.found.is_empty():
					text("Searching this Wi-Fi for open rooms...", x, 272, 32, CREAM, font, true)
					text("Check that the host is in the lobby and the room is unlocked.", x, 352, 25, CREAM, font, true)
				else:
					var keys = g.found.keys()
					keys.sort()
					g.page = min(g.page, int((keys.size() - 1) / 4))
					for j in range(4 * g.page, min(4 * g.page + 4, keys.size())):
						var k = keys[j]
						var item = g.found[k]
						var top = 143 + 94 * (j % 4)
						draw_rect(Rect2(x - 428, top, 668, 82), Color("23383d"))
						text(item[4], x - 403, top + 34, 28)
						text("HOST   " + item[5] + "    /    #" + k.left(6), x - 403, top + 65, 22, CREAM)
						text(str(item[1]) + " / " + str(item[3]), x + 144, top + 51, 28, ORANGE, font, true)
						button("near" + k, "JOIN", x + 254, top + 4, 174, true)
					if keys.size() > 4: button("more", "NEXT", x + 152, 550, 168)
				button("browse", "REFRESH", x - 118, 550, 236, true)
			"showqr":
				back = "lobby"
				var origin = Vector2(floor(x) - 168, 183)
				draw_rect(Rect2(origin - Vector2(66, 66), Vector2(468, 468)), Color.WHITE)
				for k in 441:
					if g.qr[k] == 49: draw_rect(Rect2(origin + Vector2(k % 21, int(k / 21)) * 16, Vector2(16, 16)), Color.BLACK)
				if !g.queue.is_empty(): button("requests", "REQUESTS   " + str(g.queue.size()), x + 272, 302, 238, true)
				text("ROOM   " + g.room_id + "     /     Scan in Dino Hunt, then wait for approval.", x, 636, 25, CREAM, font, true)
			"requests":
				back = "lobby"
				if g.queue.is_empty(): text("No pending requests", x, 337, 29, CREAM, font, true)
				else:
					var first = g.queue.keys()[0]
					text(str(g.queue.size()) + " WAITING    /    Next player", x, 197, 26, ORANGE, font, true)
					text(g.queue[first][0][0], x, 290, 43, CREAM, font, true)
					button("yes" + str(first), "ACCEPT", x - 246, 363, 232, true)
					button("no" + str(first), "DECLINE", x + 14, 363, 232)
			"lobby":
				text(g.room_title + "     /     #" + g.room_id + ("     PIN  " + g.pin if g.host else ""), x, 146, 29, CREAM, font, true)
				var rules = ("PLAYER COLORS" if g.distinct else "NORMAL") + ("   •   BITE NAMES ON" if g.reveal else "   •   BITE NAMES OFF")
				text("%d / %d PLAYERS    •    MIN %d    •    %d MIN    •    %s" % [g.roster.size(), g.capacity, g.MIN_PLAYERS, g.minutes, rules], x, 190, 24, ORANGE, font, true)
				var j = 0
				for peer in g.roster:
					var row = g.roster[peer]
					var left = x - 505 + 520 * int(j / 5)
					var top = 215 + 50 * (j % 5)
					draw_rect(Rect2(left, top, 490, 44), Color("304240ae"))
					text(row[0], left + 13, top + 31, 24)
					if peer == 1: text("HOST / ADMIN", left + 313, top + 31, 21, ORANGE)
					elif peer == g.net.get_unique_id(): text("YOU", left + 344, top + 31, 21, CREAM)
					if g.host and peer != 1:
						text("KICK", left + 431, top + 30, 20, ORANGE)
						buttons["kick" + str(peer)] = Rect2(left + 417, top, 71, 44)
					j += 1
				button("pick", "DROP   " + g.ZONES[g.area], x - 554, 490, 247)
				if g.allow_pick: button("dragons", g.DRAGONS[g.dragon_pick] if g.dragon_pick >= 0 else "DRAGON", x - 295, 490, 176, true)
				else: text("RANDOM DRAGON", x - 207, 534, 21, CREAM, font, true)
				if g.host:
					button("showqr", "SHOW QR", x - 337, h - 104, 193)
					button("requests", "REQUESTS   " + str(g.queue.size()), x - 128, h - 104, 246, !g.queue.is_empty())
					button("lock", "UNLOCK" if g.locked else "LOCK", x + 134, h - 104, 200)
					button("settings", "SETTINGS", x - 107, 490, 169)
					button("time", str(g.minutes) + " MIN", x + 74, 490, 135)
					button("play", "START MATCH", x + 221, 490, 272, g.roster.size() >= g.MIN_PLAYERS)
				else: text("Waiting for the host", x + 98, 539, 30, CREAM, font, true)
			"dragons":
				back = "lobby" if g.net else "pick"
				for i in g.DRAGONS.size():
					var left = x - 501 + (i % 2) * 513
					var top = 136 + int(i / 2) * 90
					var rect = Rect2(left, top, 489, 76)
					buttons["type" + str(i)] = rect
					draw_rect(rect, Color("23564e") if g.dragon_pick == i else INK)
					draw_rect(rect, ORANGE if g.dragon_pick == i else Color("67847a"), false, 2)
					text(g.DRAGONS[i], left + 18, top + 49, 31, ORANGE, title)
					text(g.TRAITS[i], left + 156, top + 47, 24)
				button("random_dragon", "RANDOM", x - 130, 610, 260, g.dragon_pick == -1)
			"pick":
				var origin = Vector2(x - 215, y + 19)
				draw_circle(origin, 229, Color("214135"))
				for r in [75, 150, 228]: draw_arc(origin, r, 0, TAU, 90, Color("9fb99c66"), 2)
				for k in range(-4, 5):
					var d = sqrt(229 * 229 - k * k * 2500)
					draw_line(origin + Vector2(k * 50, - d), origin + Vector2(k * 50, d), Color("ffffff19"))
					draw_line(origin + Vector2(- d, k * 50), origin + Vector2(d, k * 50), Color("ffffff19"))
				for c in g.CAVES: draw_circle(origin + c * 1.72, 7, Color("080e0c"))
				for i in 6:
					var pt = origin + g.SPAWNS[i] * 1.72
					ring(pt, 31, str(i + 1), g.area == i)
					buttons["loc" + str(i)] = Rect2(pt - Vector2(37, 37), Vector2(74, 74))
					text(str(i + 1) + "   " + g.ZONES[i], x + 100, 176 + i * 41, 27, ORANGE if g.area == i else CREAM)
					buttons["area" + str(i)] = Rect2(x + 83, 145 + i * 41, 290, 40)
				if !g.net:
					button("role", ["RANDOM ROLE", "HUNTER", "FAKE DINO"][g.choice], x + 89, 416, 239)
					button("time", str(g.minutes) + " MIN", x + 342, 416, 157)
					button("solo_colors", "COLORS" if g.distinct else "NORMAL", x + 89, 602, 155, g.distinct)
					button("dragons", g.DRAGONS[g.dragon_pick] if g.dragon_pick >= 0 else "DRAGON  /  ?", x + 256, 602, 243, true)
				else: back = "lobby"
				button("land", "CONFIRM DROP" if g.net else "START SOLO", x + 89, 509, 410, true)
			"shop":
				text(str(g.coins) + " COINS     /     Cosmetic only", x, 159, 27, CREAM, font, true)
				for i in 6:
					var left = x - 458 + (i % 3) * 310
					var top = 191 + int(i / 3) * 187
					draw_rect(Rect2(left, top, 290, 163), Color("22343a"))
					draw_circle(Vector2(left + 51, top + 45), 27, Color(["d5a878", "789764", "a9a69d", "79b1cb", "e3bc5d", "bd674b"][i]))
					text(g.SKINS[i], left + 98, top + 55, 28)
					button("buy" + str(i), "EQUIPPED" if g.skin_id == i else "EQUIP" if i in g.owned else "BUY   " + str(g.COST[i]), left + 9, top + 81, 272, g.skin_id == i)
			"pause", "help":
				var lines = ["Hunters compete for the final hit. The fake wins by surviving or being last alive.", "Hold BITE for combos. Wild kills earn 1 coin. Rival kills earn 10. Finish to bank coins.", "Red arc means fake nearby. Amber means rival. Footprints show movement. X marks a kill.", "Stand still in caves or tall grass to hide. Fake can tap DECOY for 8s of silent movement.", "Tap zoom to select 1x–8x. The boundary shrinks. Eliminated players can spectate.", "In rooms the match continues while this menu is open. If the host leaves, the room closes."]
				for i in lines.size(): text(lines[i], x, 175 + i * 53, 26, CREAM, font, true)
				if g.state == "pause": button("resume", "RESUME", x - 130, 512, 260, true)
			"win", "loss":
				text(g.winner_name, x, 234, 50, CREAM, title, true)
				text(g.result, x, 306, 30, ORANGE, font, true)
				if g.bite_label != "" and g.bite_until > g.clock:
					text(g.bite_label, x, 352, 24, CREAM, font, true)
				text("HUNTS   %d       /       +%d COINS       /       BALANCE   %d" % [g.kills, g.points, g.coins], x, 407, 31, CREAM, font, true)
		if g.info != "": text(g.info, x, h - 38 if g.state != "lobby" else 121, 21, ORANGE, font, true)
		button(back, "LEAVE" if g.net and back == "home" else "BACK", 64, h - 104, 165)
		return
	if g.downpour:
		draw_rect(Rect2(Vector2.ZERO, size), Color("54739326"))
		for i in 94:
			var pt = Vector2(fposmod(i * 173.0 - g.clock * 214.0, w), fposmod(i * 87.0 + g.clock * 936.0, h))
			draw_line(pt, pt + Vector2(-4, 19), Color("a7c7e358"), 1.4)
	if g.hpflash > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0, 0, g.hpflash * 0.53))
	draw_rect(Rect2(60, 31, 265, 90), INK)
	text(str(Engine.get_frames_per_second()) + " FPS", 74, 151, 21, CREAM)
	text("HP", 74, 65, 21)
	text("RUN", 74, 99, 21)
	for i in 2:
		draw_rect(Rect2(119, 49 + 34 * i, 187, 14), Color("425555"))
		draw_rect(Rect2(119, 49 + 34 * i, 1.87 * clamp(g.hero.hp * 100.0 / (165 if g.hero == g.mimic else 100) if !i else g.stamina, 0, 100), 14), Color("81cf71") if !i else ORANGE)
	draw_rect(Rect2(w / 2 - 160, 22, 320, 67), INK)
	var left = ceili(g.minutes * 60 - g.clock)
	text("%02d:%02d     /     ALIVE %02d" % [int(left / 60), left % 60, g.live_count], w / 2, 67, 31, CREAM, font, true)
	for j in 9:
		var az = roundi(rad_to_deg(g.yaw) / 15) + j - 4
		var deg = posmod(az * 15, 360)
		text({0: "N", 90: "E", 180: "S", 270: "W"}.get(deg, str(deg)), w / 2 + (az * 15 - rad_to_deg(g.yaw)) * 4, 119, 20, CREAM, font, true)
	var spec = g.mine != g.watchers
	var msg = "SPECTATING    /    " + g.hero.alias if spec else g.note if g.until > g.clock else ("FAKE" if g.mine == g.fake else "HUNTER") + "    /    +" + str(g.points) + " COINS"
	if g.hero.hidden: msg += "   •   HIDDEN"
	if spec: draw_rect(Rect2(x - 225, 133, 450, 49), INK)
	text(msg, x, 166, 26, ORANGE if spec else CREAM, font, true)
	if g.bite_until > g.clock and g.bite_label != "":
		draw_rect(Rect2(x - 286, 190, 572, 46), INK)
		text(g.bite_label, x, 222, 26, CREAM, font, true)
	var radar = Vector2(w - 160, 133)
	draw_circle(radar, 94, Color("08181cea"))
	for r in [47, 94]: draw_arc(radar, r, 0, TAU, 70, Color("eeeeee99"), 2)
	var pivot = g.hero.p
	for patch in g.GRASS:
		var dot = (patch - pivot).rotated(- g.yaw) * 1.5
		if dot.length() < 83: draw_circle(radar + dot, 9, Color("528b54"))
	for cave in g.CAVES:
		var dot = (cave - pivot).rotated(- g.yaw) * 1.5
		if dot.length() < 88: draw_rect(Rect2(radar + dot - Vector2(5, 5), Vector2(10, 10)), Color("96ccae"))
	for tr in g.trails:
		var dot = (tr[0] - pivot).rotated(- g.yaw) * 1.5
		if dot.length() < 89: draw_circle(radar + dot, 2, Color("c34c43"))
	for i in g.total:
		if i == g.watchers: continue
		var v = g.creatures[i]
		var d = (v.p - pivot).rotated(- g.yaw)
		if v.ping > g.clock and v.signal.distance_to(pivot) < 100:
			var dot = (v.signal - pivot).rotated(- g.yaw) * 1.5
			text("X", radar.x + dot.limit_length(80).x, radar.y + dot.limit_length(80).y + 7, 24, ORANGE, font, true)
		if v.dead > 0 or v.hidden: continue
		var dist = d.length()
		if dist < 38:
			var angle = snappedf(d.angle(), PI / 4.0)
			draw_arc(radar, 86, angle - 0.38, angle + 0.38, 16, Color("ff4940") if i == g.fake and !spec else ORANGE, 6, true)
		if v.speed > 0.3 and dist < (55 if v.speed > 7 else 22) * (0.55 if g.downpour else 1.0):
			var foot = radar + (d * 1.5).limit_length(78)
			draw_line(foot - Vector2(3, 5), foot - Vector2(3, 0), CREAM, 4)
			draw_line(foot + Vector2(3, 0), foot + Vector2(3, 5), CREAM, 4)
	var radius = g.zone_radius()
	var edge = radius - pivot.length()
	var center = radar - pivot.rotated(-g.yaw) * 1.5
	if edge < 63:
		var previous = center + Vector2.RIGHT * radius * 1.5
		for i in range(1, 145):
			var next = center + Vector2.RIGHT.rotated(TAU * i / 144.0) * radius * 1.5
			if next.distance_to(radar) < 93 and previous.distance_to(radar) < 93:
				draw_line(previous, next, Color("49dfff"), 4, true)
			previous = next
	var closing = g.clock > g.minutes * 25.2 and g.clock < g.minutes * 58.8
	var zone_msg = ("CLOSING " if closing else "ZONE ") + str(max(0, ceili(edge))) + " m"
	draw_rect(Rect2(60, 164, 221, 43), INK)
	text(zone_msg, 73, 194, 24, Color("7feaff"))
	draw_circle(radar, 5, Color("75fff2"))
	if pivot.length() > g.zone_radius() - 10:
		var to_center = (- pivot).rotated(- g.yaw).normalized()
		draw_line(radar, radar + to_center * 35, Color.CYAN, 4)
		text("MOVE IN", w - 160, 260, 23, Color("8bffff"), font, true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.12,0.63,1.0,0.08 + 0.035*sin(g.clock*5.0)))
	ring(Vector2(w - 325, 66), 37, "II")
	var joy = Vector2(185, h - 155)
	ring(joy, 99, "")
	draw_circle(joy + g.stick * 65, 39, Color("ffffffba"))
	ring(Vector2(w - 162, h - 154), 82, "NEXT" if spec else ["BITE", "CLAW", "KICK"][g.hero.combo], true)
	if !spec:
		var v = g.hero
		var label = g.POWERS[v.kind] if v.cool <= 0 else str(ceili(v.cool)) + "s"
		ring(Vector2(w - 339, h - 241), 55, label, v.cool <= 0)
		text(g.DRAGONS[v.kind] + "   /   " + g.POWERS[v.kind], 74, 185, 23, ORANGE)
		if v.slow > 0: text("FROZEN", 74, 216, 22, Color.CYAN)
		elif v.active > 0: text("ACTIVE   %.1fs" % v.active, 74, 216, 22)
	if g.mine == g.fake and !spec: ring(Vector2(w - 336, h - 109), 61, "DECOY" if g.hero.skill <= 0 else str(ceili(g.hero.skill)) + "s")
	ring(Vector2(w - 225, h - 321), 57, "RUN", g.sprint)
	ring(Vector2(w - 99, h - 310), 55, str(g.zoom) + "x", g.menu or g.zoom > 1)
	if g.zoom > 1:
		ring(Vector2(w - 432, h - 334), 51, "RESET")
		for i in 4:
			var line = Vector2.RIGHT.rotated(i * PI * 0.5)
			draw_line(size * 0.5 + line * 12, size * 0.5 + line * 34, Color("ffffffcc"), 2)
		var dist = 999.0
		for v in g.creatures:
			if v.obj == g.hero.obj or !v.obj.visible or g.cam.is_position_behind(v.obj.position): continue
			var loc = g.cam.unproject_position(v.obj.position + Vector3.UP * 1.55 * v.size)
			if loc.distance_to(size * 0.5) < min(155.0, 36.0 + g.sight * 32.0): dist = min(dist, v.p.distance_to(g.hero.p))
		if dist < 999.0: text(str(roundi(dist)) + " m", w * 0.5, h * 0.5 + 73, 24, CREAM, font, true)
	if g.menu:
		for i in 8: button("level" + str(i + 1), str(i + 1) + "x", w * 0.5 - 360 + 90 * i, h - 221, 84, g.zoom == i + 1)
	if g.hero.cd > 0:
		draw_arc(Vector2(w - 162, h - 154), 88, - PI / 2, - PI / 2 + TAU * (1.0 - g.hero.cd / 0.84), 54, ORANGE, 5, true)
	if g.impact > 0:
		for i in 4:
			var dir = Vector2.ONE.rotated(i * PI / 2)
			draw_line(size * 0.5 + dir * 6, size * 0.5 + dir * 17, ORANGE, 4)
		text(g.damage_text, w * 0.5 + 39, h * 0.5 - 55 + g.impact * 135, 34, ORANGE)
	else: draw_arc(size * 0.5, 5, 0, TAU, 24, CREAM, 2)

func move(p):
	game.stick = ((p - Vector2(185, size.y - 155)) / 72).limit_length()

func press(id, p):
	var g = game
	var w = size.x
	var h = size.y
	if g.state != "hunt":
		for key in buttons:
			if !buttons[key].has_point(p): continue
			g.info = ""
			match key:
				"home": g.drop_room()
				"solo": g.change("pick")
				"random_dragon": g.choose_dragon(-1)
				"dragons":
					if !g.net or g.allow_pick: g.change("dragons")
				"solo_colors": g.distinct = !g.distinct
				"land":
					if g.net:
						if g.host:
							g.roster[1] = g.entry()
							g.sync()
						else: g.send(1, ["zone", g.area])
						g.change("lobby")
					else: g.launch()
				"time":
					g.minutes = g.minutes % 30 + 10
					if g.host: g.sync()
				"role": g.choice = (g.choice + 1) % 3
				"rename":
					var n = fields[0].text.strip_edges()
					if g.valid_name(n):
						g.nick = n
						g.save()
						g.change("home")
					else: g.info = "Enter a display name"
				"create": g.change("settings")
				"less": seats = max(max(g.MIN_PLAYERS, g.roster.size()), seats - 1)
				"plus": seats = min(g.MAX_PLAYERS, seats + 1)
				"colors": colors = !colors
				"permit": picking = !picking
				"names": names = !names
				"apply": g.configure(fields[1].text.strip_edges(), fields[2].text.strip_edges(), seats, colors, names, picking)
				"connect": g.join_room(g.address, fields[2].text.strip_edges())
				"browse": g.browse()
				"more": g.page = (g.page + 1) % ceili(g.found.size() / 4.0)
				"scan": g.camera()
				"lock": g.lock_room()
				"friends":
					g.stop_radio()
					g.change("friends")
				"play":
					if g.roster.size() >= g.MIN_PLAYERS: g.launch()
					else: g.info = "Need %d players" % g.MIN_PLAYERS
				"resume": g.change("hunt")
				"quality":
					g.quality = (g.quality + 1) % g.PRESETS.size()
					g.apply_quality()
					g.save()
				"sound":
					g.sound = !g.sound
					g.save()
					g.fx("pulse")
				_:
					if key.begins_with("type"): g.choose_dragon(int(key.right(1)))
					elif key.begins_with("near"):
						var code = key.substr(4)
						if g.found.has(code):
							g.address = g.found[code][0]
							g.room_id = code.left(6)
							g.join_port = g.found[code][6]
							g.room_title = g.found[code][4]
							g.stop_radio()
							g.change("join")
					elif key.begins_with("yes"): g.decide(int(key.substr(3)), true)
					elif key.begins_with("no"): g.decide(int(key.substr(2)), false)
					elif key.begins_with("kick"): g.kick(int(key.substr(4)))
					elif key.begins_with("buy"):
						var i = int(key.right(1))
						if i not in g.owned and g.coins >= g.COST[i]:
							g.coins -= g.COST[i]
							g.owned.append(i)
						if i in g.owned:
							g.skin_id = i
							g.save()
						else: g.info = "Earn more coins in a match"
					elif key.begins_with("loc") or key.begins_with("area"): g.area = int(key.right(1))
					else: g.change(key)
			queue_redraw()
			return
		return
	if g.menu:
		g.menu = false
		for i in 8:
			if Rect2(w * 0.5 - 360 + 90 * i, h - 225, 88, 84).has_point(p):
				if g.zoom == 1 and i > 0: g.aim_pitch = 0.2
				g.zoom = i + 1
				return
		if p.distance_to(Vector2(w - 99, h - 310)) < 65: return
	if p.distance_to(Vector2(w - 325, 66)) < 52: g.change("pause")
	elif g.hero.dead > 0: return
	elif p.distance_to(Vector2(w - 99, h - 310)) < 65: g.menu = true
	elif g.zoom > 1 and p.distance_to(Vector2(w - 432, h - 334)) < 62:
		g.zoom = 1
		g.aim_pitch = 0.17
	elif p.distance_to(Vector2(w - 339, h - 241)) < 60 and g.mine == g.watchers:
		if g.hero.kind == 1 and g.den(g.hero.p): g.alert("Leave the cave to fly")
		elif g.hero.cool <= 0: g.power_time = 0.96
	elif p.distance_to(Vector2(w - 162, h - 154)) < 95:
		if g.mine != g.watchers:
			g.spectate()
			return
		g.touch[id] = "bite"
		g.attack()
	elif p.distance_to(Vector2(w - 336, h - 109)) < 76: g.trick_time = 0.2
	elif p.distance_to(Vector2(w - 225, h - 321)) < 72: g.sprint = !g.sprint
	elif p.x < w * 0.42 and p.y > h * 0.4:
		g.touch[id] = "move"
		move(p)
	else: g.touch[id] = "look"

extends "res://land.gd"
const PORT = 24751
const MIN_PLAYERS = 2
const MAX_PLAYERS = 10
const CHANNELS = 10
const LOBBY_STATES = ["lobby", "pick", "dragons", "showqr", "requests", "settings"]
const DRAGONS = ["EMBER", "SKY", "FROST", "STONE", "BLOOM", "GALE", "STORM", "QUAKE", "FANG", "SOLAR"]
const POWERS = ["FIRE", "FLY", "ICE", "GUARD", "HEAL", "DASH", "BOLT", "STOMP", "DRAIN", "RAGE"]
const TRAITS = ["Fire breath • 12 m", "Fly for 4 seconds", "Slow prey • 10 m", "Half damage for 5s", "Restore 35 HP", "Rush for 4 seconds", "Lightning • 18 m", "Shockwave • 6 m", "Steal HP • 8 m", "Stronger melee for 5s"]
var allow_pick = false
var dragon_pick = -1
var selections = {}
var lineup = []
var room_title = ""
var capacity = MAX_PLAYERS
var distinct = false
var reveal = false
var channel = 0
var join_port = PORT
var pending_names = {}
var bite_label = ""
var bite_until = 0.0
var bite_deadline = 0
const ZONES = ["North ridge", "East trail", "South den", "West grove", "Heartwood", "Twin caves"]
const SPAWNS = [Vector2(0, -95), Vector2(91, 0), Vector2(0, 93), Vector2(-94, 0), Vector2.ZERO, Vector2(55, -47)]
const SKINS = ["Amber", "Moss", "Ash", "Glacier", "Gold", "Ember"]
const COST = [0, 5, 12, 25, 50, 100]
var nick = ""
var uid = ""
var coins = 0
var skin_id = 0
var owned = [0]
var area = 4
var choice = 0
var minutes = 10
var net: ENetMultiplayerPeer
var host = false
var pin = ""
var address = ""
var info = ""
var roster = {}
var slots = []
var mine = 0
var total = 10
var fake = -1
var running = false
var timer = 0.0
var waitlist = {}
var latest = {}
var leave_reason = ""
var inputs = {}
var result = ""
var join_wait = 0.0
var last_bonus = ""
var earned = 0

func rank_name():
	return ["Bronze", "Silver", "Gold", "Platinum", "Diamond", "Apex", "Dino King"][int(earned >= 25) + int(earned >= 70) + int(earned >= 150) + int(earned >= 300) + int(earned >= 600) + int(earned >= 1000)]
var state = "home"
var clock = 0.0
var prefs = ConfigFile.new()
var hud = preload("res://hud.gd").new()

func profile():
	uid = prefs.get_value("p", "uid", str(randi()))
	nick = prefs.get_value("p", "nick", "Rex" + uid.right(4))
	coins = prefs.get_value("p", "coins", 0)
	skin_id = prefs.get_value("p", "skin_id", 0)
	earned = prefs.get_value("p", "earned", 0)
	last_bonus = prefs.get_value("p", "last_bonus", "")
	owned = prefs.get_value("p", "owned", [0])

func store_profile():
	for k in ["nick", "uid", "coins", "skin_id", "owned", "earned", "last_bonus"]: prefs.set_value("p", k, get(k))

func valid_name(n):
	if n is not String or n.length() < 1 or n.length() > 16 or n.strip_edges() != n: return false
	for c in n:
		if c.unicode_at(0) < 32 or c in ["\n", "\r", "\t"]: return false
	return true

func entry():
	return [nick, area, skin_id]

func settings_ok(title, code, limit):
	if !valid_name(title) or !digits(code) or limit < max(MIN_PLAYERS, roster.size()) or limit > MAX_PLAYERS:
		info = "Use 1–16 characters, 6 digits and enough seats for everyone."
		hud.queue_redraw()
		return false
	return true

func choose_dragon(index):
	if running or index < -1 or index >= DRAGONS.size() or (net and !allow_pick): return
	dragon_pick = index
	if host: selections[1] = index
	elif net: send(1, ["dragon", index])
	call("change", "lobby" if net else "pick")

func set_picking(enabled):
	allow_pick = enabled
	if !enabled:
		selections.clear()
		dragon_pick = -1

func configure(title, code, limit, colors, names, pick_enabled = false):
	if net and (!host or running): return
	if !settings_ok(title, code, limit): return
	if !net:
		open_room(title, code, limit, colors, names, pick_enabled)
		return
	if code != pin:
		for id in queue.keys() + waitlist.keys(): reject_peer(id, "PIN changed. Rejoin with the new PIN.")
		pending_names.clear()
		pin = code
		qr = preload("res://invite.gd").make(room_id + pin)
	room_title = title
	capacity = limit
	distinct = colors
	reveal = names
	set_picking(pick_enabled)
	sync()
	call("change", "lobby")

func drop_room(reason = ""):
	set_picking(false)
	room_title = ""
	pending_names.clear()
	channel = 0
	join_port = PORT
	bite_label = ""
	capacity = MAX_PLAYERS
	distinct = false
	reveal = false
	stop_radio()
	queue.clear()
	failures.clear()
	denied.clear()
	waiting = false
	room_id = ""
	pin = ""
	address = ""
	qr.clear()
	running = false
	if net: net.close()
	net = null
	host = false
	waitlist.clear()
	roster = {}
	latest = {}
	inputs = {}
	info = reason
	leave_reason = ""
	call("change", "home" if reason == "" else "friends")

func open_room(title = "", code = "", limit = MAX_PLAYERS, colors = false, names = false, pick_enabled = false):
	if net: return
	room_title = title if title != "" else nick
	pin = code if code != "" else six()
	if !settings_ok(room_title, pin, limit): return
	set_picking(false)
	allow_pick = pick_enabled
	capacity = limit
	distinct = colors
	reveal = names
	# Separate discovery and ENet sockets for each active room.
	for n in CHANNELS:
		channel = n
		if !start_radio(true): continue
		net = ENetMultiplayerPeer.new()
		if net.create_server(PORT + 2 * channel, MAX_PLAYERS - 1) == OK: break
		stop_radio()
		net = null
	if !net:
		drop_room("No free local room channel. Retry.")
		return
	host = true
	room_id = six()
	locked = false
	created = Time.get_ticks_msec()
	qr = preload("res://invite.gd").make(room_id + pin)
	net.peer_connected.connect(challenge)
	net.peer_disconnected.connect(depart)
	roster = {1: entry()}
	info = ""
	call("change", "lobby")

func join_room(ip, code):
	if !local(ip) or !digits(code):
		info = "Enter the six-digit room PIN"
		hud.queue_redraw()
		return
	stop_radio()
	net = ENetMultiplayerPeer.new()
	host = false
	pin = code
	address = ip
	if net.create_client(ip, join_port) != OK:
		drop_room("Cannot connect")
		return
	join_wait = 0.0
	waiting = false
	net.peer_disconnected.connect(func(id):
		if id == 1 and state not in ["win", "loss"]: leave_reason = "Host disconnected")
	call("change", "joining")

func depart(id):
	pending_names.erase(id)
	queue.erase(id)
	denied.erase(id)
	hud.queue_redraw()
	waitlist.erase(id)
	if !roster.has(id): return
	selections.erase(id)
	roster.erase(id)
	if running:
		var j = slots.find(id)
		if j >= 0: call("forfeit", j)
	elif state in LOBBY_STATES: sync()

func send(id, data, fast = false):
	if !net or net.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return
	net.set_target_peer(id)
	net.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED if fast else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	net.put_packet(var_to_bytes(data))

func cast_room(data, fast = false):
	for id in roster:
		if id != 1: send(id, data, fast)

func lobby_for(viewer):
	var rows = {}
	for id in roster:
		rows[id] = [roster[id][0], roster[id][1] if viewer == id else -1, roster[id][2]]
	return rows

func sync():
	for id in roster:
		if id != 1: send(id, ["list", lobby_for(id), minutes, room_title, capacity, distinct, reveal, allow_pick])
	hud.queue_redraw()

func accept_message(id, m):
	if m[0] == "check" and m.size() == 3 and waitlist.has(id) and !pending_names.has(id):
		var a = m[2]
		var record = waitlist[id]
		var ip = record[2]
		if state not in LOBBY_STATES or locked or roster.size() >= capacity:
			reject_peer(id, "Room unavailable")
			return
		if m[1] is not PackedByteArray or !Crypto.new().constant_time_compare(m[1], proof(record[1])):
			var bad = failures.get(ip, [0, 0])
			bad[0] += 1
			if bad[0] >= 4: bad = [0, Time.get_ticks_msec() + 30000]
			failures[ip] = bad
			reject_peer(id, "Wrong PIN. Repeated errors pause joining.")
			return
		if a is not Array or a.size() != 3 or !valid_name(a[0]) or a[1] is not int or a[2] is not int or a[1] not in range(6) or a[2] not in range(6):
			reject_peer(id, "Invalid profile")
			return
		for row in roster.values() + queue.values().map(func(v): return v[0]) + pending_names.values():
			if row[0].to_lower() == a[0].to_lower():
				reject_peer(id, "Name in use. Change your profile.")
				return
		pending_names[id] = a
		send(id, ["available"])
	elif m[0] == "join" and pending_names.has(id) and waitlist.has(id):
		if locked or running or roster.size() >= capacity:
			reject_peer(id, "Room unavailable")
			return
		waitlist.erase(id)
		queue[id] = [pending_names[id], Time.get_ticks_msec() + 45000]
		pending_names.erase(id)
		send(id, ["wait"])
		hud.queue_redraw()
	elif roster.has(id) and running and m[0] == "ctrl" and m.size() == 2:
		var c = m[1]
		if c is PackedFloat32Array and c.size() == 7:
			for n in c:
				if !is_finite(n) or abs(n) > 10000: return
			inputs[id] = c
			latest[id] = clock
	elif roster.has(id) and allow_pick and !running and state in LOBBY_STATES and m[0] == "dragon":
		if m.size() == 2 and m[1] is int and m[1] >= -1 and m[1] < DRAGONS.size():
			selections[id] = m[1]
	elif roster.has(id) and state in LOBBY_STATES and m[0] == "zone" and m.size() == 2 and m[1] is int and m[1] in range(6):
		roster[id][1] = m[1]
		sync()

func read_host(m):
	match m[0]:
		"challenge":
			if state == "joining" and m.size() == 3 and m[1] == room_id and m[2] is PackedByteArray and m[2].size() == 24:
				send(1, ["check", proof(m[2]), entry()])
			else: leave_reason = "Room changed. Try again."
		"available":
			if state == "joining": send(1, ["join"])
		"bite":
			if running and reveal and m.size() == 3 and mine in [m[1], m[2]]:
				show_bite(m[1], m[2])
		"wait":
			waiting = true
			join_wait = 0.0
			hud.queue_redraw()
		"no": leave_reason = str(m[1])
		"list":
			if m.size() != 8 or running: return
			room_title = m[3]
			capacity = m[4]
			distinct = m[5]
			reveal = m[6]
			set_picking(m[7])
			roster = m[1]
			minutes = m[2]
			if state != "pick" and !(state == "dragons" and allow_pick): call("change", "lobby")
		"go":
			if m.size() != 5 or m[4] is not Array or m[4].size() != m[1].size(): return
			for kind in m[4]:
				if kind is not int or kind not in range(DRAGONS.size()): return
			lineup = m[4]
			slots = m[1]
			mine = slots.find(net.get_unique_id())
			total = slots.size()
			if mine >= 0: call("begin", m[2], m[3])
		"frame":
			if running: call("apply_frame", m[1], m[2])
		"end":
			if running:
				call("apply_frame", m[1], m[2])
				call("finish", m[3])

func poll_room(dt):
	poll_invites(dt)
	if !net: return
	if state in ["win", "loss"]:
		if bite_label != "" and Time.get_ticks_msec() >= bite_deadline:
			bite_label = ""
			hud.queue_redraw()
		if net.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: net.poll()
		return
	net.poll()
	if state == "joining":
		join_wait += dt
		if join_wait > (48 if waiting else 9): leave_reason = "Connection timed out. Check Wi-Fi and retry."
	if net.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED and state not in ["win", "loss"]: leave_reason = "Connection closed. Check the room and retry."
	while net.get_available_packet_count() > 0:
		var id = net.get_packet_peer()
		var raw = net.get_packet()
		if raw.size() > (1024 if host else 8192): continue
		var m = bytes_to_var(raw)
		if m is not Array or m.is_empty() or m[0] is not String: continue
		if host: accept_message(id, m)
		elif id == 1: read_host(m)
	for id in waitlist.keys():
		if Time.get_ticks_msec() > waitlist[id][0]:
			waitlist.erase(id)
			pending_names.erase(id)
			net.disconnect_peer(id)
	for id in denied.keys():
		if Time.get_ticks_msec() > denied[id]:
			denied.erase(id)
			net.disconnect_peer(id)
	for id in queue.keys():
		if Time.get_ticks_msec() > queue[id][1]: reject_peer(id, "Approval timed out")
	if host and !running and Time.get_ticks_msec() - created > 900000: leave_reason = "Lobby expired after 15 min"
	if leave_reason != "": drop_room(leave_reason)

func show_bite(a, b):
	if a not in range(total) or b not in range(total) or mine not in [a, b]: return
	bite_label = creatures[a].alias + "  >  " + creatures[b].alias
	bite_until = clock + 3.0
	bite_deadline = Time.get_ticks_msec() + 3000

func report_bite(a, b):
	if !reveal or !net or !host or a >= total or b >= total: return
	for i in [a, b]:
		if i == mine: show_bite(a, b)
		elif roster.has(slots[i]): send(slots[i], ["bite", a, b])

func launch():
	if net:
		if !host or roster.size() < MIN_PLAYERS or roster.size() > capacity: return
		stop_radio()
		for id in queue.keys(): reject_peer(id, "Match started")
		net.refuse_new_connections = true
	else:
		roster = {1: entry()}
		for j in range(2, 11): roster[j] = ["Ranger " + str(j), randi() % 6, randi() % 6]
	slots = roster.keys()
	total = slots.size()
	mine = 0
	var f = randi() % total if net or choice == 0 else (0 if choice == 2 else randi_range(1, total - 1))
	lineup = []
	var pool = range(DRAGONS.size())
	pool.shuffle()
	for id in slots:
		var kind = selections.get(id, -1) if net and allow_pick else (dragon_pick if !net and id == 1 else -1)
		lineup.append(kind)
		pool.erase(kind)
	for i in total:
		if lineup[i] == -1: lineup[i] = pool.pop_back()
	var draws = []
	for id in slots: draws.append(roster[id])
	if net:
		for id in slots:
			if id == 1: continue
			var private_rows = lobby_for(id)
			send(id, ["go", slots, f, slots.map(func(peer): return private_rows[peer]), lineup])
	call("begin", f, draws)
const DISC = 24752
var room_id = ""
var qr = PackedByteArray()
var radio: PacketPeerUDP
var search_delay = 0.0
var search_nonce = ""
var found = {}
var locked = false
var waiting = false
var queue = {}
var denied = {}
var failures = {}
var created = 0
var scanner
var scanning = false
var wanted = ""
var deadline = 0
var page = 0
var requested = false

func local(ip):
	if !ip.is_valid_ip_address() or ":" in ip: return false
	var n = ip.split(".")
	return n[0] == "10" or ip.begins_with("192.168.") or ip.begins_with("169.254.") or (n[0] == "172" and int(n[1]) in range(16, 32)) or (OS.has_feature("editor") and ip == "127.0.0.1")

func digits(v):
	if v.length() != 6: return false
	for c in v:
		if !"0123456789".contains(c): return false
	return true

func six():
	return str(100000 + Crypto.new().generate_random_bytes(4).decode_u32(0) % 900000)

func proof(nonce):
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, pin.to_utf8_buffer(), nonce)

func challenge(id):
	var peer = net.get_peer(id)
	if !peer: return
	var ip = peer.get_remote_address().trim_prefix("::ffff:")
	if !local(ip) or locked or failures.get(ip, [0, 0])[1] > Time.get_ticks_msec():
		reject_peer(id, "Locked or temporarily unavailable")
		return
	var nonce = Crypto.new().generate_random_bytes(24)
	waitlist[id] = [Time.get_ticks_msec() + 6500, nonce, ip]
	send(id, ["challenge", room_id, nonce])

func reject_peer(id, msg):
	pending_names.erase(id)
	queue.erase(id)
	waitlist.erase(id)
	send(id, ["no", msg])
	denied[id] = Time.get_ticks_msec() + 400
	hud.queue_redraw()

func decide(id, allow):
	if !host or !queue.has(id): return
	if !allow or locked or roster.size() >= capacity:
		reject_peer(id, "Host declined request")
	else:
		roster[id] = queue[id][0]
		queue.erase(id)
		sync()
	if queue.is_empty() and state == "requests": call("change", "lobby")

func lock_room():
	locked = !locked
	net.refuse_new_connections = locked
	if locked:
		for id in queue.keys(): reject_peer(id, "Room locked")
	hud.queue_redraw()

func kick(id):
	if id == 1 or !host or running or !roster.has(id): return
	selections.erase(id)
	roster.erase(id)
	reject_peer(id, "Removed by host")
	sync()

func stop_radio():
	if radio: radio.close()
	radio = null
	found.clear()
	wanted = ""
	page = 0

func start_radio(server):
	stop_radio()
	radio = PacketPeerUDP.new()
	if radio.bind(DISC + 2 * channel if server else 0, "0.0.0.0") != OK:
		radio = null
		if !server: info = "Local discovery unavailable. Retry on private Wi-Fi."
		return false
	radio.set_broadcast_enabled(true)
	search_delay = 0.0
	search_nonce = Crypto.new().generate_random_bytes(8).hex_encode()
	return true

func browse():
	call("change", "browse")
	start_radio(false)

func query(ip):
	var request = ("DH9?" + search_nonce).to_ascii_buffer()
	for n in CHANNELS:
		radio.set_dest_address(ip, DISC + 2 * n)
		radio.put_packet(request)

func probe():
	query("255.255.255.255")
	for ip in IP.get_local_addresses():
		if local(ip) and ip != "127.0.0.1": query(ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2) + ".255")

func poll_invites(dt):
	if scanning:
		var code = scanner.result()
		if code != "":
			scanning = false
			if code.length() == 12: use_qr(code)
			elif code != "cancel":
				info = "Camera unavailable. Try Nearby Rooms."
				hud.queue_redraw()
	if !radio: return
	if !host:
		search_delay -= dt
		if search_delay <= 0:
			search_delay = 1.35
			probe()
			for k in found.keys():
				if Time.get_ticks_msec() > found[k][2]: found.erase(k)
			if wanted != "" and Time.get_ticks_msec() > deadline:
				wanted = ""
				info = "Room not found. Check both phones are on the same Wi-Fi."
			hud.queue_redraw()
	for packet in min(32, radio.get_available_packet_count()):
		var raw = radio.get_packet()
		var ip = radio.get_packet_ip().trim_prefix("::ffff:")
		var port = radio.get_packet_port()
		if raw.size() > 320 or !local(ip): continue
		var m = raw.get_string_from_utf8()
		if host:
			if locked or running or roster.size() >= capacity or m.length() != 20 or !m.begins_with("DH9?"): continue
			radio.set_dest_address(ip, port)
			var listing = [room_id, roster.size(), capacity, room_title, nick]
			radio.put_packet(("DH9!" + m.substr(4) + JSON.stringify(listing)).to_utf8_buffer())
		elif port in range(DISC, DISC + 2 * CHANNELS, 2) and m.begins_with("DH9!" + search_nonce):
			var parts = JSON.parse_string(m.substr(20))
			if parts is not Array or parts.size() != 5 or parts[0] is not String or !digits(parts[0]): continue
			if parts[1] is not float or parts[2] is not float or !valid_name(parts[3]) or !valid_name(parts[4]): continue
			var cap = int(parts[2])
			if cap < MIN_PLAYERS or cap > MAX_PLAYERS or int(parts[1]) not in range(1, cap): continue
			var key = parts[0] + "@" + ip + "@" + str(port)
			if found.size() >= 48 and !found.has(key): continue
			found[key] = [ip, int(parts[1]), Time.get_ticks_msec() + 4300, cap, parts[3], parts[4], port - 1]
			hud.queue_redraw()
			if wanted != "" and parts[0] == wanted.left(6):
				room_id = parts[0]
				join_port = port - 1
				join_room(ip, wanted.right(6))
				return

func use_qr(code):
	if code.length() != 12 or !digits(code.left(6)) or !digits(code.right(6)): return
	browse()
	wanted = code
	deadline = Time.get_ticks_msec() + 9000

func camera():
	if !Engine.has_singleton("AndroidRuntime"):
		info = "Scanner needs Android. Use Nearby Rooms."
		hud.queue_redraw()
		return
	if !OS.get_granted_permissions().has("android.permission.CAMERA"):
		requested = true
		if !OS.request_permission("android.permission.CAMERA"): return
	launch_camera()

func permission_reply(permission, granted):
	if permission != "android.permission.CAMERA" or !requested: return
	requested = false
	if state != "friends": return
	if granted: launch_camera()
	else:
		info = "Camera permission denied. Use Nearby Rooms."
		hud.queue_redraw()

func launch_camera():
	requested = false
	scanner = JavaClassWrapper.wrap("dino.InviteScanner")
	if scanner == null:
		info = "Use Nearby Rooms"
		hud.queue_redraw()
		return
	scanner.open(Engine.get_singleton("AndroidRuntime").getActivity())
	scanning = true

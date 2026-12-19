extends "res://room.gd"
var cam = Camera3D.new()
var yaw = 0.0
var pitch = 0.17
var stick = Vector2.ZERO
var touch = {}
var mimic
var stamina = 100.0
var hpflash = 0.0
var note = ""
var until = 0.0
var wins = 0
var zoom = 1
var menu = false
var aim_yaw = 0.0
var aim_pitch = 0.17
var focus_y = 0.0
var blockers = {}
const PRESETS = ["SMOOTH", "BALANCED", "HD"]
var quality = 0
var nearby = AudioStreamPlayer3D.new()
var next_call = 0.0
var clips = {}
var auto_scale = 0.77
var monitor = 0.0
var sound = true
var kills = 0
var sprint = false
var audio = AudioStreamPlayer.new()
var tracks = []
var ambient = AudioStreamPlayer.new()
var impact = 0.0
var damage_text = ""
var step_index = 0

func _ready():
	get_tree().on_request_permissions_result.connect(permission_reply)
	randomize()
	prefs.load("user://hunt.cfg")
	wins = prefs.get_value("game", "wins", 0)
	quality = clampi(int(prefs.get_value("game", "quality", 0)), 0, 2)
	sound = prefs.get_value("game", "sound", true)
	profile()
	var day = Time.get_date_string_from_system()
	if last_bonus != day:
		last_bonus = day
		coins += 5
		info = "Daily reward   +5 coins"
	save()
	seed(59381)
	setup()
	build_perimeter()
	randomize()
	for tree in palms: add_block(Vector2(tree.x, tree.z), 0.81)
	for rock in rocks: add_block(Vector2(rock.x, rock.y), rock.z + 0.46)
	add_child(cam)
	add_child(nearby)
	nearby.max_distance = 38
	nearby.unit_size = 8
	nearby.volume_db = -6
	for name in ["stalk", "bite", "snap", "leaf", "step", "hurt", "pulse", "miss", "roar"]:
		clips[name] = load("res://art/" + name + ".wav")
	add_child(audio)
	cam.fov = 55
	for i in 6:
		var track = AudioStreamPlayer.new()
		add_child(track)
		tracks.append(track)
	add_child(ambient)
	ambient.stream = load("res://art/forest.wav")
	ambient.volume_db = -18
	ambient.finished.connect(func():
		if sound and state == "hunt": ambient.play())
	cam.far = 400
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.game = self
	hud.make_inputs()
	apply_quality()

func add_block(p, r):
	var key = Vector2i((p / 5).floor())
	if !blockers.has(key): blockers[key] = []
	blockers[key].append(Vector3(p.x, p.y, r))

func avoid(v):
	var cell = Vector2i((v.p / 5).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			var items = blockers.get(cell + Vector2i(x, z))
			if items == null: continue
			for r in items:
				var pos = Vector2(r.x, r.y)
				var delta = v.p - pos
				if delta.length_squared() < r.z * r.z:
					v.p = pos + (delta.normalized() if delta.length_squared() > 1e-05 else Vector2.UP) * r.z

func apply_quality():
	sun.shadow_enabled = quality > 0
	sun.directional_shadow_max_distance = 36.0 if quality == 2 else 18.0
	sun.shadow_normal_bias = 1.1
	monitor = 0.0
	auto_scale = [0.74, 0.84, 0.96][quality]
	trail.set_shader_parameter("baked_strength", 1.0 if quality == 0 else 0.38)
	for m in cover: m.set_shader_parameter("gust", 2.2 if downpour else 1.0)
	get_viewport().scaling_3d_scale = auto_scale
	Engine.max_fps = 60 if quality == 2 else 30
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED

func save():
	store_profile()
	prefs.set_value("game", "wins", wins)
	prefs.set_value("game", "quality", quality)
	prefs.set_value("game", "sound", sound)
	prefs.save("user://hunt.cfg")

func fx(id, db = 0.0):
	if not sound: return
	var ch = audio
	for tr in tracks:
		if !tr.playing:
			ch = tr
			break
	ch.stream = clips[id]
	ch.volume_db = db
	ch.pitch_scale = randf_range(0.85, 1.08)
	ch.play()

func change(s):
	state = s
	hud.form(s)
	menu = false
	if s == "hunt" and sound: ambient.play()
	else:
		ambient.stop()
		nearby.stop()
	stick = Vector2.ZERO
	touch.clear()
	sprint = false
	hud.queue_redraw()

func alert(s, t = 1.6):
	note = s
	until = clock + t

func update_view(dt = 0.1):
	var blend = 1.0 - exp(-19.0 * dt)
	yaw = lerp_angle(yaw, aim_yaw, blend)
	pitch = lerp(pitch, aim_pitch, blend)
	sight = lerp(sight, float(zoom), 1.0 - exp(-13.0 * dt))
	var scoped = smoothstep(1.0, 1.95, sight)
	var base = hero.obj.position
	focus_y = lerp(focus_y, base.y, 1.0 - exp(-12.0 * dt))
	base.y = focus_y
	var back = Vector3(- sin(yaw), 0, cos(yaw))
	var right = Vector3(cos(yaw), 0, sin(yaw))
	var d = 7.65 * hero.size
	var high = hero.dead > 0
	if den(hero.p): d = 3.9
	var arm = base + back * d * cos(pitch) + right * 1.52 + Vector3.UP * (2.22 * hero.size + d * sin(pitch))
	var target = base - back * 5.2 + Vector3.UP * (1.86 * hero.size - d * sin(pitch) * 0.54)
	var eye = base + Vector3.UP * 2.15 * hero.size
	if high:
		arm += Vector3.UP * 6.0
		target = base
	var axis = - back * cos(pitch - 0.17) - Vector3.UP * sin(pitch - 0.17)
	# Keep the reticle steady while scoped. Recoil starts on confirmed contact.
	var recoil = clampf(impact / 0.33, 0.0, 1.0)
	var kick = sin((1.0 - recoil) * TAU * 1.5) * recoil * recoil
	arm += right * (0.038 * hero.motion * sin(hero.phase) + kick * 0.054)
	arm += Vector3.UP * (0.031 * hero.motion * cos(hero.phase * 2.0) + kick * 0.10)
	arm += back * kick * 0.18
	cam.position = arm.lerp(eye, scoped)
	cam.position.y = max(cam.position.y, height(cam.position.x, cam.position.z) + 1.55)
	if den(hero.p): cam.position.y = min(cam.position.y, 4.0)
	cam.look_at(cam.position + (target - arm).normalized().slerp(axis, scoped))
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(51.0) * 0.5) / sight))
	hero.obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if scoped > 0.37 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for m in cover: m.set_shader_parameter("clearance", max(1.45, cam.position.distance_to(base) - 0.2))

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed: hud.press(e.index, e.position)
		else:
			if touch.get(e.index) == "move": stick = Vector2.ZERO
			touch.erase(e.index)
	elif e is InputEventScreenDrag:
		if touch.get(e.index) == "move": hud.move(e.position)
		elif touch.get(e.index) == "look":
			aim_yaw -= e.relative.x * 0.005 / sight
			aim_pitch = clamp(aim_pitch + e.relative.y * 0.003 / sight, - 0.06, 0.85)
	elif e is InputEventKey and e.pressed and !e.echo and state == "hunt":
		if e.keycode == KEY_E: power_time = 0.96
		if e.keycode == KEY_SPACE: attack()
		if e.keycode == KEY_ESCAPE: change("pause")

func _notification(what):
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state == "hunt": change("pause")
		elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
			if state == "home": get_tree().quit()
			elif state == "pause": change("hunt")
			elif state == "dragons": change("lobby" if net else "pick")
			elif state in ["pick", "requests", "showqr", "settings"] and net: change("lobby")
			else: drop_room()
var last_power = 0.0
var power_time = 0.0
var press_time = 0.0
var trick_time = 0.0
var points = 0
var watchers = 0
var track = []
var trails = []
var oldstep = 0.0
var personal = 0
var downpour = false
var masked = false
var live_count = 0
var elapsed_send = 0.0
var winner_name = ""

func match_model(idx, skin):
	var model = spawn(skin)
	if distinct:
		var tint = PLAYER_TINTS[idx] if idx < total and (net or idx == 0) else "989898"
		model.material_override.set_shader_parameter("tint", Color(tint))
		model.material_override.set_shader_parameter("player_palette", true)
	return model

func begin(f, draws):
	bite_label = ""
	bite_until = 0.0
	perimeter.visible = true
	perimeter.scale = Vector3(128, 1, 128)
	for v in creatures:
		v.obj.queue_free()
		v.pad.queue_free()
	creatures.clear()
	fake = f
	masked = false
	running = true
	clock = 0.0
	power_time = 0.0
	last_power = 0.0
	press_time = 0.0
	trick_time = 0.0
	impact = 0.0
	points = 0
	personal = 0
	oldstep = 0.0
	kills = 0
	next_call = 1.0
	trails.clear()
	track.clear()
	inputs.clear()
	latest.clear()
	zoom = 1
	sight = 1.0
	yaw = 0.0
	aim_yaw = 0.0
	pitch = 0.17
	aim_pitch = pitch
	hpflash = 0.0
	timer = 0.0
	elapsed_send = 0.0
	result = ""
	for i in total + 50:
		var human = i < total
		var loc = SPAWNS[max(0, draws[i][1])] + Vector2.UP.rotated(i * 2.4) * 5 if human else Vector2.UP.rotated(i * 2.4) * (14 + (i * 43) % 109)
		var skin = draws[i][2] if human else i % 6
		if !distinct: skin = draws[0][2]
		var v = {"kind": lineup[i] if human else -1, "cool": 0.0, "active": 0.0, "slow": 0.0, "combo": 0, "strike": 0, "p": loc, "dest": loc, "pad": shadow_pad(), "dir": 0.0, "obj": match_model(i, skin), "skin": skin, "hp": 165 if i == fake else 100 if human else 48, "cd": -1.0, "phase": 0.0, "motion": 0.0, "size": 1.0 if human else 0.71, "dead": 0.0, "turn": 0.0, "goal": -1, "pending": -2, "flinch": 0.0, "drop": 0.76, "energy": 100.0, "score": 0, "frags": 0, "alias": draws[i][0] if human else "Wild", "ping": -10.0, "signal": Vector2.ZERO, "hidden": false, "rush": false, "skill": 0.0, "hits": 0, "hurt": 0, "step": 0.0, "speed": 0.0}
		# Remote drops stay off the map until the host sends live positions.
		if human and draws[i][1] == -1: v.p = Vector2(500, 500)
		avoid(v)
		v.dest = v.p
		creatures.append(v)
	mimic = creatures[fake]
	mimic_ref = mimic
	hero = creatures[mine]
	watchers = mine
	live_count = total
	focus_y = height(hero.p.x, hero.p.y)
	for v in creatures: animate(v, 0.0, 0.0)
	change("hunt")
	alert("FAKE   /   Survive or eliminate all hunters" if mine == fake else "HUNTER   /   Land the final hit on the fake", 5)
	fx("roar")
	update_view()

func finish(w):
	if !running: return
	if host: cast_room(["end", clock, frame(), w])
	running = false
	points = creatures[mine].score
	kills = creatures[mine].frags
	winner_name = creatures[w].alias if w >= 0 else "No winner"
	result = "FAKE SURVIVED" if w == fake else "FINAL HIT" if w >= 0 else "MATCH CLOSED"
	earned += points
	coins += points
	if mine == w: wins += 1
	save()
	change("win" if mine == w else "loss")
	fx("roar")

func forfeit(j):
	if !running: return
	creatures[j].dead = 1.0
	creatures[j].hp = 0
	if j == fake: finish(-1)
	else: check_alive()

func check_alive():
	live_count = 0
	for j in total:
		if creatures[j].dead <= 0: live_count += 1
	if live_count <= 1 and mimic.dead <= 0: finish(fake)

func attack():
	press_time = 0.17

func controls():
	var move = stick + Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if state != "hunt": return PackedFloat32Array([0, 0, yaw, 0, 0, 0, 0])
	return PackedFloat32Array([move.x, move.y, wrapf(yaw, - PI, PI), float(sprint), float(press_time > 0 or touch.values().has("bite")), float(trick_time > 0), float(power_time > 0)])

func begin_bite(i):
	var u = creatures[i]
	u.strike = u.combo
	u.combo = (u.combo + 1) % 3
	u.cd = 0.84
	u.pending = -1
	u.hidden = false
	u.drop = 0.86
	var near = 4.4
	for v in creatures:
		if v.dead > 0 or flight(v) > 1.0: continue
		var gap = v.p - u.p
		if gap.length() < near and gap.normalized().dot(Vector2.UP.rotated(u.dir)) > 0.68:
			near = gap.length()
			u.dir = Vector2.UP.angle_to(gap)
			u.drop = clamp(2.42 - 1.6 * v.size, 0.34, 1.49)

func contact(i):
	var u = creatures[i]
	u.pending = -2
	var f = Vector2.UP.rotated(u.dir)
	var best = 99.0
	var b = -1
	for j in creatures.size():
		var v = creatures[j]
		if v.dead > 0 or i == j or flight(v) > 1.0: continue
		var d = v.p - u.p
		if d.dot(f) < 0.32 or d.length() > [4.2, 3.9, 3.65][u.strike] or abs(d.cross(f)) > [1.22, 1.95, 1.5][u.strike]: continue
		var cost = abs(3.0 - d.dot(f)) + abs(d.cross(f))
		if cost < best:
			b = j
			best = cost
	if b < 0: return
	if flight(u) > 1.0: return
	if u.strike == 0: report_bite(i, b)
	var amount = (50 if u.skill > 24.0 else 40) if i == fake else 34
	amount += [0, -4, 6][u.strike]
	if u.kind == 9 and u.active > 0: amount += 12
	damage(i, b, amount, f, [0.42, 0.65, 1.65][u.strike])

func cast_power(i, facing):
	var u = creatures[i]
	if u.dead > 0 or u.cool > 0 or u.cd > 0 or u.kind < 0: return
	if u.kind == 1 and den(u.p): return
	u.dir = facing
	u.cool = [13., 18., 12., 17., 20., 12., 15., 14., 16., 18.][u.kind]
	u.active = [0.76, 4., 0.6, 5., 1., 4., 0.46, 0.72, 0.6, 5.][u.kind]
	u.hidden = false
	if u.kind == 4:
		u.hp = min(165 if i == fake else 100, u.hp + 35)
		return
	if u.kind in [1, 3, 5, 9]: return
	var forward = Vector2.UP.rotated(facing)
	var reach = [12., 0., 10., 0., 0., 0., 18., 6., 8., 0.][u.kind]
	var victims = []
	for j in creatures.size():
		var v = creatures[j]
		if i == j or v.dead > 0: continue
		var delta = v.p - u.p
		if delta.length() > reach: continue
		if u.kind == 7:
			if flight(v) > 1.0: continue
		elif delta.normalized().dot(forward) < (0.90 if u.kind == 0 else 0.96): continue
		victims.append(j)
	victims.sort_custom(func(a, b): return u.p.distance_squared_to(creatures[a].p) < u.p.distance_squared_to(creatures[b].p))
	for j in victims:
		var v = creatures[j]
		if u.kind == 2: v.slow = 3.0
		var amount = [32,0,17,0,0,0,43,24,26,0][u.kind]
		if u.kind == 8: u.hp = min(165 if i == fake else 100, u.hp + min(20, v.hp))
		damage(i, j, amount, (v.p - u.p).normalized(), 2.8 if u.kind == 7 else 0.2)
		if !running or u.kind in [6, 8]: break

func damage(i, b, amount, f, push):
	var u = creatures[i]
	var v = creatures[b]
	if v.kind == 3 and v.active > 0: amount = ceili(amount * 0.5)
	v.hp -= amount
	v.hurt += 1
	v.flinch = 1.0
	v.p = (v.p + f * push).limit_length(128)
	u.hits += 1
	if v.hp > 0: return
	v.hp = 0
	v.dead = 15.0
	v.pending = -2
	u.score += 10 if b < total else 1
	u.frags += 1
	u.ping = clock + 4
	u.signal = u.p
	u.hp = min(165 if i == fake else 100, u.hp + 18)
	if b == fake: finish(i)
	elif b < total: check_alive()

func zone_radius():
	return lerp(128.0, 19.0, smoothstep(0.42, 0.98, clock / (minutes * 60.0)))

func simulate(dt):
	clock += dt
	if clock >= minutes * 60:
		finish(fake)
		return
	var radius = zone_radius()
	for i in creatures.size():
		var v = creatures[i]
		if v.dead > 0:
			v.speed = 0.0
			v.dead = max(1.0, v.dead - dt)
			continue
		v.cool = max(0.0, v.cool - dt)
		v.active = max(0.0, v.active - dt)
		v.slow = max(0.0, v.slow - dt)
		v.cd = max(-1.0, v.cd - dt)
		v.flinch = max(0.0, v.flinch - 3.3 * dt)
		if v.pending == -1 and v.cd <= 0.53:
			contact(i)
			if !running: return
		v.turn -= dt
		v.skill = max(0.0, v.skill - dt)
		var speed = 0.0
		var dir = v.dir
		var hit = false
		var hide = false
		if i < total and (i == mine or host):
			var id = slots[i]
			var c = controls() if i == mine else inputs.get(id)
			if i != mine and clock - latest.get(id, -5.0) > 0.45: c = null
			if c != null:
				var move = Vector2(c[0], c[1]).limit_length()
				if c[6] > 0.5:
					cast_power(i, c[2])
					if !running: return
				hide = c[5] > 0.5
				if hide and i == fake and v.skill <= 0:
					v.skill = 32.0
					v.ping = clock + 4
					v.signal = v.p + Vector2.UP.rotated(c[2] + PI / 2) * 24
				hit = c[4] > 0.5
				dir = c[2]
				if move.length() > 0.12:
					dir += Vector2.UP.angle_to(move)
					speed = 10.0 if c[3] > 0.5 and v.energy > 2 else 6.0
				if hit: dir = c[2]
				if speed > 9: v.energy = max(0.0, v.energy - dt * 16.0)
				else: v.energy = min(100.0, v.energy + dt * 9.0)
		elif i < total:
			if v.turn <= 0:
				v.turn = randf_range(0.45, 1.15)
				v.goal = -1
				var limit = 32.0
				for j in creatures.size():
					var target = creatures[j]
					if j == i or target.dead > 0 or target.hidden: continue
					var dist = v.p.distance_to(target.p)
					if dist < limit and (j >= total or j == fake or i == fake or dist < 9):
						limit = dist
						v.goal = j
				if v.goal < 0 and i != fake and clock > 90 and !mimic.hidden: v.goal = fake
				v.dir += randf_range(-1.0, 1.0)
			dir = v.dir
			speed = 3.1
			if v.goal >= 0 and creatures[v.goal].dead <= 0 and !creatures[v.goal].hidden:
				var rel = creatures[v.goal].p - v.p
				dir = Vector2.UP.angle_to(rel)
				hit = rel.length() < 3.68
				speed = 0.0 if hit else 4.7
				if clock > 6 and rel.length() < 7 and v.cool <= 0:
					cast_power(i, dir)
					if !running: return
			if v.p.length() > radius - 2 and !hit: dir = Vector2.UP.angle_to(- v.p)
		else:
			if v.turn <= 0:
				v.turn = randf_range(1.3, 4.0)
				dir += randf_range(-1.6, 1.6)
			speed = 1.6
			if v.p.length() > radius - 1: dir = Vector2.UP.angle_to(- v.p)
		if v.active > 0 and v.kind in [0,2,6,7,8]:
			dir = v.dir
			speed = 0.0
			hit = false
		if v.pending == -2: v.dir = lerp_angle(v.dir, dir, 1.0 - exp(- dt * 17.0))
		v.hidden = ((den(v.p) or thicket(v.p)) and speed < 0.1 or (i == fake and v.skill > 24.0)) and v.cd <= 0 and v.active <= 0
		if v.active > 0 and v.kind in [1,5]: speed *= 1.65
		if v.slow > 0: speed *= 0.42
		if hit and v.cd <= 0 and flight(v) < 0.1: begin_bite(i)
		if v.cd > 0.42: speed *= 0.19
		if v.flinch > 0: speed *= 0.45
		v.speed = speed
		v.p += Vector2.UP.rotated(v.dir) * speed * dt
		if i < total:
			for j in i:
				var other = creatures[j]
				var diff = v.p - other.p
				if other.dead <= 0 and abs(flight(other) - flight(v)) < 1.5 and diff.length() < 1.85:
					var shift = (diff.normalized() if diff.length() > 0.001 else Vector2.RIGHT) * (1.85 - diff.length()) * 0.5
					v.p += shift
					other.p -= shift
		if flight(v) < 1.5: avoid(v)
		elif den(v.p): v.p -= Vector2.UP.rotated(v.dir) * speed * dt
		v.p = v.p.limit_length(radius)

func frame():
	var data = PackedFloat32Array()
	for i in creatures.size():
		var v = creatures[i]
		data.append_array(PackedFloat32Array([v.p.x, v.p.y, v.dir, v.hp, v.cd, v.dead, v.speed, v.flinch]))
		if i < total: data.append_array(PackedFloat32Array([v.energy, v.score, v.frags, v.ping, v.signal.x, v.signal.y, float(v.hidden), v.skill, v.hits, v.hurt, v.drop, v.cool, v.active, v.slow, v.strike + 4 * v.combo]))
	var packet = PackedByteArray()
	packet.resize(data.size() * 2)
	for j in data.size(): packet.encode_half(2 * j, data[j])
	return packet

func apply_frame(now, packet):
	if packet is not PackedByteArray or packet.size() != 2 * (creatures.size() * 8 + total * 15): return
	var data = PackedFloat32Array()
	data.resize(int(packet.size() / 2))
	for j in data.size(): data[j] = packet.decode_half(2 * j)
	if now < clock or data.size() != creatures.size() * 8 + total * 15: return
	clock = now
	var k = 0
	for i in creatures.size():
		var v = creatures[i]
		v.dest = Vector2(data[k], data[k + 1])
		if v.p.length() > 150: v.p = v.dest
		v.dir = data[k + 2]
		v.hp = int(data[k + 3])
		v.cd = data[k + 4]
		v.dead = data[k + 5]
		v.speed = data[k + 6]
		v.flinch = data[k + 7]
		k += 8
		if i < total:
			v.energy = data[k]
			v.score = int(data[k + 1])
			v.frags = int(data[k + 2])
			v.ping = data[k + 3]
			v.signal = Vector2(data[k + 4], data[k + 5])
			v.hidden = data[k + 6] > 0.5
			v.skill = data[k + 7]
			v.hits = int(data[k + 8])
			v.hurt = int(data[k + 9])
			v.drop = data[k + 10]
			v.cool = data[k + 11]
			v.active = data[k + 12]
			v.slow = data[k + 13]
			v.strike = int(data[k + 14]) % 4
			v.combo = int(data[k + 14]) >> 2
			k += 15
	live_count = 0
	for i in total:
		if creatures[i].dead <= 0: live_count += 1

func spectate():
	for j in total:
		watchers = (watchers + 1) % total
		if creatures[watchers].dead <= 0:
			hero = creatures[watchers]
			zoom = 1
			focus_y = height(hero.p.x, hero.p.y)
			return

func _process(dt):
	poll_room(dt)
	if !running or (state == "pause" and !net): return
	monitor += dt
	if monitor > 3.0 and clock > 3.0 and quality < 2:
		monitor = 0.0
		var fps = Engine.get_frames_per_second()
		var res = clamp(auto_scale + (- 0.06 if fps < 26 else 0.03 if fps >= 30 else 0.0), 0.59 if quality == 0 else 0.70, 0.74 if quality == 0 else 0.84)
		if abs(res - auto_scale) > 0.01:
			auto_scale = res
			get_viewport().scaling_3d_scale = res
	var me = creatures[mine]
	var hits = me.hits
	var hurt = me.hurt
	var prior = me.score
	var prev = me.cd
	var client = net and !host
	if client:
		elapsed_send -= dt
		if elapsed_send <= 0:
			send(1, ["ctrl", controls()], true)
			elapsed_send = 0.045
	else:
		simulate(min(dt, 0.12))
		if !running: return
		if host:
			timer -= dt
			if timer <= 0:
				cast_room(["frame", clock, frame()], true)
				timer = 0.065
	press_time -= dt
	trick_time -= dt
	power_time -= dt
	if me.cool > last_power + 1.0:
		power_time = 0.0
		fx(["roar","miss","pulse","snap","pulse","leaf","snap","hurt","stalk","roar"][me.kind], -5)
	last_power = me.cool
	stamina = me.energy
	if stamina < 3: sprint = false
	hpflash -= dt
	impact -= dt
	if me.hits > personal:
		impact = 0.33
		damage_text = "HIT"
		fx("snap")
		Input.vibrate_handheld(35, 0.38)
	if me.hurt > oldstep:
		hpflash = 0.35
		fx("hurt", -5)
	personal = me.hits
	oldstep = me.hurt
	if me.score > points: alert("+" + str(me.score - points) + " COINS", 1.3)
	points = me.score
	if hero.dead > 0: spectate()
	perimeter.scale = Vector3(zone_radius(), 1, zone_radius())
	var rain = fmod(clock, 150.0) > 121.0
	if rain != downpour:
		downpour = rain
		for m in cover: m.set_shader_parameter("gust", 2.2 if rain else 1.0)
		trail.set_shader_parameter("rain", 1.0 if rain else 0.0)
	var night = pow(sin(PI * clock / (minutes * 60.0)), 4)
	sun.light_energy = 0.94 - night * 0.62 - (0.12 if downpour else 0.0)
	climate.fog_light_color = Color("899ba3") if downpour else Color("b8c5b9").lerp(Color("44586c"), night)
	climate.fog_density = 0.021 if downpour else 0.0095
	climate.ambient_light_energy = 0.39 - night * 0.15 if mine != fake else 0.39
	if sound and clock > next_call and !nearby.playing:
		next_call = clock + randf_range(4.0, 8.0)
		for prey in creatures.slice(total):
			if prey.dead <= 0 and prey.p.distance_to(hero.p) < 20:
				nearby.position = prey.obj.position
				nearby.stream = clips.stalk
				nearby.play()
				break
	sun.light_color = Color("fff1d9").lerp(Color("8eb8ff"), night)
	var disguise = mimic.skill > 24.0 and mimic.hidden
	if disguise != masked:
		masked = disguise
		mimic.obj.queue_free()
		mimic.obj = match_model(fake, mimic.skin)
		if mine == fake and masked: fx("pulse")
	for j in creatures.size():
		var v = creatures[j]
		if client: v.p = v.p.lerp(v.dest, 1.0 - exp(-18.0 * dt))
		v.phase += v.speed * dt * 1.63 / v.size
		v.motion = move_toward(v.motion, min(1.0, v.speed * 0.26), dt * 6)
		animate(v, dt, clock)
		if j == fake and masked: v.obj.scale *= 0.71
		if j >= total or v.dead > 0: continue
		if v.cd > 0.64 and v.step < clock:
			if j == mine: fx(["bite", "miss", "step"][v.strike], -5)
			v.step = clock + 0.3
		if v.speed > 0.3 and clock >= v.step:
			v.step = clock + 1.93 / v.speed
			if j == mine: fx("leaf" if abs(v.p.x) > 4 else "step", -12)
			elif sound and !v.hidden and v.p.distance_to(hero.p) < (55 if v.speed > 7 else 22) * (0.55 if downpour else 1.0) and !nearby.playing:
				nearby.position = v.obj.position
				nearby.stream = clips.step
				nearby.play()
		if v.hp < 60 and v.speed > 0.3 and !v.hidden and fmod(clock, 0.6) < dt and trails.size() < 90: trails.append([v.p, clock + 6])
	while trails.size() > 0 and trails[0][1] < clock: trails.pop_front()
	update_view(dt)
	hud.queue_redraw()

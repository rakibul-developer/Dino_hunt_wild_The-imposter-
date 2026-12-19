extends Node3D
const CAVES = [Vector2(55, -55), Vector2(-55, 55), Vector2(-35, -76), Vector2(34, 80)]

func den(p):
	for c in CAVES:
		if abs(p.x - c.x) < 5 and abs(p.y - c.y) < 8: return true
	return false
var climate = Environment.new()
const GRASS = [Vector2(70, 34), Vector2(-56, -36), Vector2(0, 68), Vector2(-91, 10), Vector2(19, -44)]

func thicket(p):
	for c in GRASS:
		if p.distance_squared_to(c) < 49: return true
	return false
var sun = DirectionalLight3D.new()
var cover = []
var trail = ShaderMaterial.new()
var sight = 1.0
var palms = []
var rocks = []
var materials = {}
var prototypes = {}
var hero
var creatures = []

func height(x, z):
	return 0.68 * sin(x * 0.14 + z * 0.04) + 0.52 * cos(z * 0.19) + 0.18 * sin(z * 0.36 + x * 0.21)

func material(col, tex = "", lit = true):
	var key = str(col, tex, lit)
	if materials.has(key): return materials[key]
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(col)
	if tex != "": m.albedo_texture = load("res://art/" + tex + ".png")
	m.roughness = 0.91
	if !lit: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	materials[key] = m
	return m

func node(parent, pos = Vector3.ZERO):
	var n = Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n

func place(parent, mesh, mat, pos, sc = Vector3.ONE, rot = 0.0):
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	parent.add_child(n)
	n.position = pos
	n.rotation.x = rot
	n.scale = sc
	return n
var sphere = SphereMesh.new()
var cone = CylinderMesh.new()

func ball(parent, mat, x, y, z, w, h, d, r = 0.0, spike = false):
	return place(parent, cone if spike else sphere, mat, Vector3(x, y, z), Vector3(w, h, d), r)

func batch(mesh, mat, trans, shade = true):
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = trans.size()
	for i in trans.size(): mm.set_instance_transform(i, trans[i])
	var n = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	if !shade: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func setup():
	sphere.radial_segments = 10
	sphere.rings = 5
	sphere.height = 1
	cone.top_radius = 0.005
	cone.bottom_radius = 0.5
	cone.height = 1
	cone.radial_segments = 6
	var env = climate
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f7dfb3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dfedea")
	env.ambient_light_energy = 0.39
	env.fog_enabled = true
	env.fog_light_color = Color("99b0a7")
	env.fog_density = 0.0095
	env.fog_sky_affect = 0
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)
	sun.rotation_degrees = Vector3(-31, -38, 0)
	sun.light_color = Color("fff1d9")
	sun.light_energy = 0.94
	sun.directional_shadow_max_distance = 36
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	var rim = CylinderMesh.new()
	rim.top_radius = 205
	rim.bottom_radius = 205
	rim.height = 306
	rim.radial_segments = 64
	rim.cap_top = false
	rim.cap_bottom = false
	var sky = material("ffffff", "ridge", false)
	sky.uv1_scale = Vector3(2, 1, 1)
	sky.disable_fog = true
	place(self, rim, sky, Vector3(0, 23, 0))
	var ground = PlaneMesh.new()
	ground.size = Vector2(330, 330)
	ground.subdivide_width = 207
	ground.subdivide_depth = 207
	var data = ground.get_mesh_arrays()
	var points = data[Mesh.ARRAY_VERTEX]
	var normals = data[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var p = points[i]
		points[i].y = height(p.x, p.z)
		normals[i] = Vector3(height(p.x - 0.1, p.z) - height(p.x + 0.1, p.z), 0.2, height(p.x, p.z - 0.1) - height(p.x, p.z + 0.1)).normalized()
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_VERTEX] = points
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	trail.shader = load("res://path.gdshader")
	trail.set_shader_parameter("soil", load("res://art/soil.jpg"))
	trail.set_shader_parameter("grass", load("res://art/moss.png"))
	place(self, mesh, trail, Vector3.ZERO)
	for k in 5:
		var transforms = []
		for i in [260, 950, 2200, 270, 57][k]:
			var a = randf() * TAU
			var r = sqrt(randf()) * 151 if k != 4 else 155
			var x = sin(a) * r
			var z = cos(a) * r
			if den(Vector2(x, z)): continue
			if abs(x + 5 * sin(z * 0.12)) < 3 or (abs(x) < 5 and abs(z) < 24): continue
			var s = randf_range(0.62, 1.34)
			var sc = Vector3.ONE * s
			if k == 3:
				sc = Vector3(3.1, 2.4, 3.8) * s
				rocks.append(Vector3(x, z, s * 1.25))
			if k == 4: sc = Vector3(21, randf_range(6, 23), 19)
			var b = Basis(Vector3.UP, randf() * TAU).scaled(sc)
			transforms.append(Transform3D(b, Vector3(x, height(x, z) - 0.06, z)))
		if k == 0:
			var trunk = CylinderMesh.new()
			trunk.top_radius = 0.14
			trunk.bottom_radius = 0.38
			trunk.height = 7
			trunk.radial_segments = 8
			var trees = []
			for tr in transforms:
				trees.append(tr.translated_local(Vector3.UP * 3.47))
				palms.append(tr.origin)
			batch(trunk, plant(-1), trees)
		if k < 3:
			if k == 0:
				batch(leaves(), plant(0), transforms)
			else:
				batch(crossed(2.85 if k == 1 else 1.33, 1.72 if k == 1 else 0.78), plant(1 if k == 1 else 3), transforms, false)
		else: batch(boulder(), material("bab29c" if k == 3 else "6f8271", "stone"), transforms, k == 3)
	material("ffffff").vertex_color_use_as_albedo = true
	var trees = []
	for i in 440:
		var a = randf() * TAU
		var r = randf_range(19, 150)
		var x = sin(a) * r
		var z = cos(a) * r
		if den(Vector2(x, z)) or abs(x + 5 * sin(z * 0.12)) < 5: continue
		var scale_tree = randf_range(0.57, 1.33)
		palms.append(Vector3(x, 0, z))
		trees.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * scale_tree), Vector3(x, height(x, z) - 0.23, z)))
	batch(crossed(12, 13), plant(2), trees)
	var stems = []
	for patch in GRASS:
		for i in 64:
			var spot = patch + Vector2.UP.rotated(i * 2.4) * sqrt(i)
			stems.append(Transform3D(Basis(Vector3.UP, i * 2.4), Vector3(spot.x, height(spot.x, spot.y), spot.y)))
	batch(crossed(3.2, 2.85), plant(3), stems, false)
	for c in CAVES:
		var stone = material("756f61", "stone")
		for side in [-1, 1]:
			for i in range(-6, 7, 3):
				var pt = c + Vector2(5 * side, i)
				place(self, boulder(), stone, Vector3(pt.x, height(pt.x, pt.y) + 1.2, pt.y), Vector3(4.5, 10, 6))
				rocks.append(Vector3(pt.x, pt.y, 2.1))
		for i in [-5, 0, 5]:
			place(self, boulder(), stone, Vector3(c.x, 6.6, c.y + i), Vector3(16, 4, 10))
	# A low-cost overhead occlusion map from the actual tree and rock locations.
	var canopy = Image.create(512, 512, false, Image.FORMAT_R8)
	canopy.fill(Color.WHITE)
	for tree in palms:
		stamp(canopy, Vector2(tree.x, tree.z) + Vector2(2.5, 3.2), 5.7, 0.53)
		stamp(canopy, Vector2(tree.x, tree.z), 1.7, 0.40)
	for rock in rocks:
		stamp(canopy, Vector2(rock.x, rock.y), rock.z * 2.0, 0.30)
	canopy.generate_mipmaps()
	trail.set_shader_parameter("occlusion", ImageTexture.create_from_image(canopy))
	load_rex(rex, "rex")
	load_rex(distant, "far")

func stamp(img, center, radius, darkest):
	var c = (center / 330.0 + Vector2.ONE * 0.5) * 512.0
	var r = radius * 512.0 / 330.0
	for y in range(maxi(0, floori(c.y - r)), mini(512, ceili(c.y + r))):
		for x in range(maxi(0, floori(c.x - r)), mini(512, ceili(c.x + r))):
			var dist = c.distance_squared_to(Vector2(x, y)) / (r * r)
			if dist >= 1.0: continue
			var value = lerpf(darkest, 1.0, smoothstep(0.0, 1.0, dist))
			if value < img.get_pixel(x, y).r: img.set_pixel(x, y, Color(value, 0, 0))

func boulder():
	var data = sphere.get_mesh_arrays()
	var verts = data[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var p = verts[i]
		var w = 1.0 + 0.139 * sin(p.z * 11 + p.x * 4) + 0.083 * cos(p.x * 17 - p.y * 8)
		verts[i] = Vector3(p.x * w + p.y * 0.23, min(0.39, p.y * w), p.z * w)
	data[Mesh.ARRAY_VERTEX] = verts
	var out = ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return out

func plant(k):
	var m = ShaderMaterial.new()
	m.shader = preload("res://canopy.gdshader")
	m.set_shader_parameter("leaf", load("res://art/stone.png" if k < 0 else "res://art/flora%d.png" % k))
	m.set_shader_parameter("bark", k < 0)
	cover.append(m)
	return m

func crossed(w, h):
	var f = SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle in [0, PI / 2]:
		for i in [0, 2, 1, 1, 2, 3]:
			f.set_uv(Vector2(i % 2, int(i / 2)))
			f.set_normal(Vector3.UP)
			f.add_vertex(Vector3((i % 2 - 0.5) * w, (1 - int(i / 2)) * h, 0).rotated(Vector3.UP, angle))
	return f.commit()

func leaves():
	var f = SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var a = i * 2.4
		var axis = Vector3(sin(a), 0, cos(a))
		var side = axis.cross(Vector3.UP)
		var length = randf_range(2.6, 4.0)
		var up = 0.55 + i * 0.28
		for j in 6:
			for p in [0, 1, 2, 2, 1, 3]:
				var t = float(j + int(p / 2)) / 6
				f.set_uv(Vector2(p % 2, 1 - t))
				f.set_normal(Vector3.UP)
				f.add_vertex(axis * length * t + side * (p % 2 - 0.5) * 2.65 + Vector3.UP * (7 + up * t - 0.67 * length * t * t))
	return f.commit()
var rex = ArrayMesh.new()
var distant = ArrayMesh.new()

func load_rex(model, key):
	var file = FileAccess.open("res://art/" + key + ".bin", FileAccess.READ)
	var n = file.get_32()
	var l = file.get_32()
	var parts = []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = file.get_buffer(n * 12).to_vector3_array()
	parts[Mesh.ARRAY_NORMAL] = file.get_buffer(n * 12).to_vector3_array()
	parts[Mesh.ARRAY_TEX_UV] = file.get_buffer(n * 8).to_vector2_array()
	parts[Mesh.ARRAY_INDEX] = file.get_buffer(l * 4).to_int32_array()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
var pad = PlaneMesh.new()
var shade = ShaderMaterial.new()

func shadow_pad():
	pad.size = Vector2(2.94, 5.86)
	shade.shader = preload("res://contact.gdshader")
	var n = place(self, pad, shade, Vector3.ZERO)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func spawn(k):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://rex.gdshader")
	mat.set_shader_parameter("hide_tex", preload("res://art/skin.jpg"))
	mat.set_shader_parameter("tint", Color(["d5c7b6", "a5ba99", "bfbaae", "94a9ac", "d5c699", "bf9688"][k]))
	mat.set_shader_parameter("morph", float(k % 3) - 1.0)
	var m = place(self, rex, mat, Vector3.ZERO)
	m.extra_cull_margin = 1.5
	return m

func animate(v, dt, t):
	var d = v.obj
	d.visible = v.dead > 13.65 or v.dead <= 0
	var dist = v.p.distance_to(hero.p)
	d.visible = d.visible and dist < min(117.0, 38.0 + 12.0 * (sight - 1.0))
	v.pad.visible = d.visible and dist < 26.0
	if !d.visible: return
	if v.pad.visible:
		var x = v.p.x
		var z = v.p.y
		var up = Vector3(height(x - 0.2, z) - height(x + 0.2, z), 0.4, height(x, z - 0.2) - height(x, z + 0.2)).normalized()
		var back = Vector3(- sin(v.dir), 0, cos(v.dir))
		var side = up.cross(back).normalized()
		v.pad.transform = Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * v.size), Vector3(x, height(x, z) + 0.047, z))
	var wanted = rex if dist < min(30.0, 6.0 + 3.0 * sight) else distant
	if d.mesh != wanted: d.mesh = wanted
	var fall = clamp((15 - v.dead) * 1.9, 0.0, 1.0) if v.dead > 0 else 0.0
	d.position = Vector3(v.p.x, height(v.p.x, v.p.y) + flight(v) - fall * 0.55, v.p.y)
	var slope = Vector2.UP.rotated(v.dir) * 0.9
	var front = v.p + slope
	var rear = v.p - slope
	d.rotation.y = - v.dir
	d.rotation.x = atan((height(front.x, front.y) - height(rear.x, rear.y)) / 1.8) * 0.72
	d.rotation.z = smoothstep(0.0, 1.0, fall) * 1.52 + v.flinch * 0.17
	d.scale = Vector3.ONE * v.size
	var elapsed = 0.84 - v.cd
	var jaw = smoothstep(0.015, 0.19, elapsed) * (1 - smoothstep(0.226, 0.31, elapsed))
	var lunge = smoothstep(0.09, 0.3, elapsed) * (1 - smoothstep(0.39, 0.73, elapsed))
	if d == hero.obj and t < 2.7 and v.cd <= 0: jaw = max(jaw, sin(PI * t / 2.7) * (0.62 + 0.12 * sin(14 * t)))
	var red = 0.0
	var alive = 1.0 - fall
	var brace = smoothstep(0.0, 0.12, elapsed) * (1.0 - smoothstep(0.12, 0.25, elapsed))
	d.rotation.x += (0.046 * brace - 0.055 * lunge + 0.09 * v.flinch) * alive
	d.position += Vector3(slope.x, 0, slope.y) * (0.24 * lunge - 0.12 * brace) * v.size * alive
	if v.kind >= 0:
		combat_pose(v, t, lunge * alive, brace * alive)
		if v.strike != 0 and v.cd > 0:
			jaw *= 0.21
			d.rotation.y += (-0.63 * brace + 0.38 * lunge) * alive
			if v.strike == 2: d.rotation.x += 0.19 * lunge
			d.material_override.set_shader_parameter("kick", lunge if v.strike == 2 else 0.0)
			lunge *= 0.22
		else: d.material_override.set_shader_parameter("kick", 0.0)
		if v.kind in [0, 2, 6, 8] and v.active > 0: jaw = .76
	d.material_override.set_shader_parameter("pose", Vector4(v.phase, v.motion * alive, jaw * alive, lunge * alive))
	d.material_override.set_shader_parameter("reaction", Vector4(t, v.flinch, v.drop, red))
var mimic_ref
var sense_active = false

var perimeter: MeshInstance3D
const PLAYER_TINTS = ["f94a40", "328bff", "66d253", "ffdc36", "b360ff", "28e3d6", "ff83bc", "f98427", "d9f9ff", "78922e"]
func build_perimeter():
	var wall = CylinderMesh.new()
	wall.top_radius = 1.0
	wall.bottom_radius = 1.0
	wall.height = 30.0
	wall.radial_segments = 192
	wall.cap_top = false
	wall.cap_bottom = false
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://boundary.gdshader")
	perimeter = place(self, wall, mat, Vector3(0, 11, 0))
	perimeter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	perimeter.visible = false

func flight(v):
	if v.kind != 1 or v.dead > 0: return 0.0
	return 5.8 * smoothstep(0.0, 0.65, v.active) * smoothstep(0.0, 0.55, 4.0 - v.active)

# Build tapered limb segments and talons once, then pivot them at each joint.
func segment(st, a, b, r, tip, tag):
	var axis = (b - a).normalized()
	var side = axis.cross(Vector3.RIGHT).normalized()
	for k in 7:
		for j in [0, 2, 1, 1, 2, 3]:
			var n = side.rotated(axis, TAU * (k + j % 2) / 7.0)
			st.set_normal(n)
			st.set_uv(Vector2(tag, 0))
			st.add_vertex((a + n * r) if j < 2 else (b + n * tip))

func limb_mesh(hand):
	var key = "hand" if hand else "arm"
	if prototypes.has(key): return prototypes[key]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if hand:
		segment(st, Vector3.ZERO, Vector3(0,0,-0.83), .16, .11, 2)
		for j in [-1,0,1]:
			var knuckle = Vector3(j*.085,0,-.78)
			var joint = Vector3(j*.17,.03,-1.03)
			segment(st, knuckle, joint, .075, .052, 2)
			segment(st, joint, Vector3(j*.19,-.18,-1.20), .057, .005, 7)
	else:
		segment(st, Vector3.ZERO, Vector3(0,0,-.72), .21, .15, 2)
	prototypes[key] = st.commit()
	return prototypes[key]

func wing_mesh():
	if prototypes.has("wing"): return prototypes.wing
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wrist = Vector3(1.86,.52,-.72)
	var edge = [Vector3(0,0,0), Vector3(4.35,.04,-1.14), Vector3(3.21,-.19,-.05), Vector3(3.45,-.12,.92), Vector3(2.35,-.28,.82), Vector3(2.15,-.12,1.83), Vector3(.94,-.21,1.24), Vector3(0,0,1.51)]
	for j in edge.size() - 1:
		for p in [wrist,edge[j],edge[j+1]]:
			st.set_uv(Vector2(0,0))
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
		if j % 2 == 1 or j == 0: segment(st, wrist, edge[j], .08, .017, 9)
	prototypes.wing = st.commit()
	return prototypes.wing

func crest_mesh(kind):
	if prototypes.has(kind): return prototypes[kind]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length = [.68,.93,.72,.48,.61,.90,.81,.56,.67,.82][kind]
	for side in [-1,1]:
		var root = Vector3(.31*side, 2.64, -2.05)
		var joint = root + Vector3(.12*side,length*.46,length*.42)
		var tip = joint + Vector3((kind%3)*.10*side,length*.47,length*.62)
		segment(st, root, joint, .14, .09, 10)
		segment(st, joint, tip, .09, .004, 10)
		if kind in [2,3,6,7]:
			segment(st, root, root + Vector3(.35*side,.18,.55), .105, .004, 10)
	for k in 2 + kind % 4:
		var root = Vector3(0, 2.65 - .1*k, -1.84 + .24*k)
		segment(st, root, root + Vector3(0,length*.68,.31), .135, .006, 10)
	prototypes[kind] = st.commit()
	return prototypes[kind]

func rig(v):
	var d = v.obj
	var skin = ShaderMaterial.new()
	skin.shader = preload("res://rex.gdshader")
	skin.set_shader_parameter("hide_tex", preload("res://art/skin.jpg"))
	skin.set_shader_parameter("tint", d.material_override.get_shader_parameter("tint"))
	skin.set_shader_parameter("player_palette", d.material_override.get_shader_parameter("player_palette"))
	skin.set_shader_parameter("joint", true)
	for side in [-1,1]:
		var arm = place(d, limb_mesh(false), skin, Vector3(side*.47,1.87,-1.03))
		place(arm, limb_mesh(true), skin, Vector3(0,0,-.72))
	if v.kind == 1:
		for side in [-1,1]:
			var wing = place(d, wing_mesh(), skin, Vector3(side*.31,2.38,-.64))
			wing.scale.x = side
	v.crest = place(d, crest_mesh(v.kind), d.material_override, Vector3.ZERO)
	v.crest.extra_cull_margin = 1.6
	var glow = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.vertex_color_use_as_albedo = true
	var cloud = MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_colors = true
	cloud.mesh = sphere
	cloud.instance_count = 36
	var emitter = MultiMeshInstance3D.new()
	emitter.multimesh = cloud
	emitter.material_override = glow
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(emitter)
	emitter.visible = false
	v.emitter = emitter

func combat_pose(v, t, swing, brace):
	var d = v.obj
	if !v.has("emitter") or !is_instance_valid(v.emitter) or v.emitter.get_parent() != d: rig(v)
	var scoped = d == hero.obj and sight > 1.37
	v.crest.visible = !scoped
	for i in 2:
		var side = i * 2 - 1
		var arm = d.get_child(i)
		arm.visible = !scoped
		var slash = swing if v.strike == 1 else 0.0
		arm.rotation = Vector3(-1.6 + .13 * side * sin(v.phase) * v.motion + 1.6 * slash + .33 * brace, side * (-.22 - .95 * brace + .45 * slash), 0)
		arm.get_child(0).rotation.x = 1.26 - 1.58 * slash
		if v.kind == 1:
			var wing = d.get_child(i+2)
			wing.visible = !scoped and v.active > 0 and v.dead <= 0
			wing.rotation.z = side * (.21 + .62 * sin(t*9.0))
	var cloud = v.emitter.multimesh
	v.emitter.visible = v.active > 0 and v.dead <= 0 and v.kind != 1
	if !v.emitter.visible: return
	var shade_fx = Color(["ff5715","c6eeff","6ccaff","619cff","57ff86","e2ff99","cd99ff","ffac62","ce284d","ff4219"][v.kind])
	for j in 36:
		var f = fposmod(t*2.7 + float(j)/36.0, 1.0)
		var a = j * 2.4 + t * 1.7
		var point = Vector3(sin(a)*1.36, .3 + f*2.65, cos(a)*2.5)
		var radius = .14
		var tint = shade_fx
		if v.kind in [0,2,6,8]:
			var width = (0.13 + f*1.35) if v.kind == 0 else .22
			point = Vector3(sin(a)*width, 2.47 - f + cos(a)*width*.61, -2.94 - f * [9.,0.,7.,0.,0.,0.,15.,0.,5.][v.kind])
			radius = .35 + width*.91
			if v.kind == 0: tint = Color("fff077").lerp(shade_fx, f)
		elif v.kind == 7:
			point = Vector3(sin(a),.04,cos(a))*6.0*(1.-v.active/.72)
			radius = .58
		tint.a = .72 * min(1., v.active*5.) * (1.-.6*f)
		cloud.set_instance_color(j, tint)
		cloud.set_instance_transform(j, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*radius),point))

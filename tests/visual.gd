extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.sound = false
	g.launch()
	for i in 3:
		g.quality = i
		g.apply_quality()
		assert(g.sun.shadow_enabled == (i > 0))
		assert(Engine.max_fps == (60 if i == 2 else 30))
		assert(is_equal_approx(g.auto_scale, [0.74, 0.84, 0.96][i]))
	assert(g.trail.get_shader_parameter("occlusion").get_width() == 512)
	var v = g.hero
	v.cd = 0.65
	g.animate(v, 0.016, 4.0)
	assert(v.obj.material_override.get_shader_parameter("pose").z > 0.98)
	v.cd = 0.53
	g.animate(v, 0.016, 4.12)
	var pose = v.obj.material_override.get_shader_parameter("pose")
	assert(pose.z < 0.001 and pose.w > 0.99)
	g.zoom = 8
	g.sight = 8.0
	g.impact = 0.0
	g.update_view(1.0)
	var pos = g.cam.position
	g.impact = 0.25
	g.update_view(1.0)
	assert(pos.is_equal_approx(g.cam.position))
	g.clock = 125
	g._process(0.01)
	assert(g.trail.get_shader_parameter("rain") == 1.0)
	g.clock = 151
	g._process(0.01)
	assert(g.trail.get_shader_parameter("rain") == 0.0)
	print("PASS: presets, canopy, jaw timing, scope and weather")
	quit()

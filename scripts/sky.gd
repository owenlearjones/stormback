extends Node3D
## Day/night cycle, storms, rain and lightning.
const HOURS := 20.0   # real seconds per game hour
# hour, zenith, horizon, light colour, light energy, ambient colour
var keys := [
	[0.0, Color("0b1430"), Color("1d2c4d"), Color("8fa8e0"), .28, Color("46598c")],
	[4.8, Color("16234a"), Color("4b4a72"), Color("8fa8e0"), .28, Color("56659a")],
	[6.3, Color("4a7bb0"), Color("ffb98a"), Color("ffb27a"), .8, Color("9a93a8")],
	[8.5, Color("3f8fd0"), Color("bfe3ea"), Color("fff0cf"), 1.15, Color("9fb4c4")],
	[13.0, Color("2f84d0"), Color("c4e8ee"), Color("fff6e0"), 1.25, Color("a6bccb")],
	[17.0, Color("4a86c0"), Color("f6d9a8"), Color("ffd89a"), 1.1, Color("a8a8ae")],
	[19.2, Color("3e4a86"), Color("ff8f5e"), Color("ff9a5c"), .7, Color("83789a")],
	[20.6, Color("131d42"), Color("3a3a63"), Color("8fa8e0"), .28, Color("4c5a8c")],
	[24.0, Color("0b1430"), Color("1d2c4d"), Color("8fa8e0"), .28, Color("46598c")],
]
var sun := DirectionalLight3D.new()
var env := Environment.new()
var dome := MeshInstance3D.new()
var dm := ShaderMaterial.new()
var rain := MultiMeshInstance3D.new()
var rm := ShaderMaterial.new()
var flash := 0.0
var next_bolt := 6.0
var bolt := MeshInstance3D.new()
var storm_on := false
var gust := 0.0

func build() -> void:
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 55
	sun.shadow_bias = .06
	sun.shadow_normal_bias = 1.6
	add_child(sun)
	var sm := SphereMesh.new()
	sm.radius = 900
	sm.height = 1800
	sm.radial_segments = 32
	sm.rings = 20
	dome.mesh = sm
	dm.shader = preload("res://shaders/sky.gdshader")
	dm.render_priority = -100
	dome.material_override = dm
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = 900
	for i in 900:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(randf() * 32, randf() * 20, randf() * 32)))
	mm.custom_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	rm.shader = preload("res://shaders/rain.gdshader")
	rain.multimesh = mm
	rain.material_override = rm
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(.9, .94, 1)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.disable_fog = true
	bolt.material_override = bm
	bolt.visible = false
	add_child(bolt)
	refresh()

func is_night() -> bool:
	return G.hour > 20.0 or G.hour < 4.5

func _process(d: float) -> void:
	if G.running:
		G.hour += d / HOURS
		if G.hour >= 24.0:
			G.hour -= 24.0
			G.day += 1
	var want := 1.0 if is_night() and not G.won else 0.0
	if want > 0 and not storm_on:
		storm_on = true
		G.main.on_storm_begin()
	elif want == 0 and storm_on:
		storm_on = false
		G.main.on_storm_end()
	var cap := minf(.65 + .12 * G.day, 1.0)
	G.storm = move_toward(G.storm, want * cap, d * .09)
	gust += d
	var ang := .6 + sin(gust * .05) * .9
	G.wind = Vector3(cos(ang), 0, sin(ang)) * G.storm * (1.0 + .45 * sin(gust * 1.3) + .3 * sin(gust * .47))
	flash = move_toward(flash, 0, d * 3.5)
	bolt.visible = flash > .55
	if G.storm > .45 and G.running:
		next_bolt -= d
		if next_bolt < 0:
			next_bolt = randf_range(5, 14)
			strike()
	refresh()

func strike(silent := false) -> void:
	flash = 1.0
	var an := randf() * TAU
	var dist := randf_range(120, 240)
	var p := Vector3(cos(an) * dist, 95, sin(an) * dist)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var side := Vector3(-sin(an), 0, cos(an))
	while p.y > 0:
		var w := .25 + p.y * .012
		im.surface_add_vertex(p - side * w)
		im.surface_add_vertex(p + side * w)
		p += side * randf_range(-8, 8) - Vector3.UP * randf_range(6, 14)
	im.surface_end()
	bolt.mesh = im
	if silent: return
	get_tree().create_timer(dist / 200.0).timeout.connect(func(): G.play("thunder", null, -2, randf_range(.8, 1.1)))

func refresh() -> void:
	var a: Array = keys[0]
	var b: Array = keys[1]
	for i in keys.size() - 1:
		if G.hour >= keys[i][0] and G.hour <= keys[i + 1][0]:
			a = keys[i]
			b = keys[i + 1]
	var k: float = (G.hour - a[0]) / maxf(b[0] - a[0], .001)
	var s: float = G.storm
	var top: Color = a[1].lerp(b[1], k).lerp(Color("1a2433"), s * .7)
	var hor: Color = a[2].lerp(b[2], k).lerp(Color("35424f"), s * .75)
	var lc: Color = a[3].lerp(b[3], k)
	var en: float = lerpf(a[4], b[4], k) * .82 * (1.0 - s * .35) + flash * 1.6
	var amb: Color = a[5].lerp(b[5], k)
	var sa: float = (G.hour - 6.0) / 12.0 * PI
	var sd := Vector3(-cos(sa), sin(sa), .45).normalized()
	var md := Vector3(cos(sa) * .7, -sin(sa) + .25, -.5).normalized()
	var l := sd if G.hour > 5.6 and G.hour < 19.8 else md
	l.y = maxf(l.y, .16)
	sun.look_at_from_position(l * 60.0, Vector3.ZERO, Vector3.UP if absf(l.normalized().y) < .98 else Vector3.RIGHT)
	sun.light_color = lc
	sun.light_energy = en
	env.ambient_light_color = amb
	env.ambient_light_energy = lerpf(.62, .5, clampf(en, 0, 1)) + flash * .8
	env.background_color = hor
	env.fog_light_color = hor
	env.fog_density = lerpf(.0016, .0085, s)
	dm.set_shader_parameter("top", top)
	dm.set_shader_parameter("hor", hor)
	dm.set_shader_parameter("sunc", lc if sd.y > -.1 else Color.BLACK)
	dm.set_shader_parameter("sund", sd)
	dm.set_shader_parameter("moond", md)
	dm.set_shader_parameter("stars", clampf(1.2 - en * 1.8, 0, 1) * (1.0 - s))
	dm.set_shader_parameter("cloud", lerpf(.42, .95, s))
	dm.set_shader_parameter("flash", flash)
	if G.ocean:
		dm.set_shader_parameter("wt", G.ocean.t)
		for q in [["light", clampf(en, 0, 1)], ["sund", l.normalized()], ["sunc", lc], ["sune", en], ["amb", amb], ["ambe", env.ambient_light_energy]]: G.ocean.m.set_shader_parameter(q[0], q[1])
	rain.visible = s > .05
	var cam := get_viewport().get_camera_3d()
	if cam:
		dome.global_position = cam.global_position
		rm.set_shader_parameter("cam", cam.global_position)
	rm.set_shader_parameter("wt", gust)
	rm.set_shader_parameter("amount", s)
	rm.set_shader_parameter("wind", Vector2(G.wind.x, G.wind.z))

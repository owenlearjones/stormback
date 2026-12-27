extends MeshInstance3D
## Tidal sea. height_at() mirrors the wave function in water.gdshader so things float correctly.
var t := 0.0
var level := 0.0
var amp := 0.2
var scroll := Vector2.ZERO
var tilt := Vector2.ZERO
var m := ShaderMaterial.new()

func build() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(760, 760)
	pm.subdivide_width = 110
	pm.subdivide_depth = 110
	mesh = pm
	extra_cull_margin = 20
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.shader = preload("res://shaders/water.gdshader")
	material_override = m
	var im := Image.create(129, 129, false, Image.FORMAT_L8)
	for j in 129:
		for i in 129:
			var v := clampf((G.island.hs[j * 129 + i] + 6.0) / 8.0, 0, 1)
			im.set_pixel(i, j, Color(v, v, v))
	m.set_shader_parameter("hmap", ImageTexture.create_from_image(im))
	_physics_process(0.0)

func tide_level(h: float) -> float:
	return -0.5 - 1.1 * cos((h - 11.0) / 12.0 * TAU)

func height_at(x: float, z: float) -> float:
	var px := x + scroll.x
	var pz := z + scroll.y
	return level + amp * (sin(px * .11 + t * .9) + .7 * sin(pz * .15 - px * .05 + t * 1.15) + .4 * sin((px + pz) * .31 + t * 1.9)) + tilt.x * x + tilt.y * z

func _physics_process(d: float) -> void:
	t += d
	level = tide_level(G.hour)
	amp = lerpf(.13, .42, G.storm)
	tilt = Vector2(G.gravity_dir.x, G.gravity_dir.z) * .1
	if G.won: scroll += Vector2(0, -7.0) * d
	m.set_shader_parameter("wt", t)
	m.set_shader_parameter("level", level)
	m.set_shader_parameter("amp", amp)
	m.set_shader_parameter("scroll", scroll)
	m.set_shader_parameter("tilt", tilt)
	m.set_shader_parameter("storm", G.storm)

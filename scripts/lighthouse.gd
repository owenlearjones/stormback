extends Node3D
## The last lighthouse. Tidelings drain its flame; wood in the firebox restores it.
const Kit = preload("res://scripts/meshkit.gd")
var hp := 100.0
var lamp := Node3D.new()
var spot := SpotLight3D.new()
var glow := OmniLight3D.new()
var bm := ShaderMaterial.new()
var warn_t := 0.0
var box_pos := Vector3.ZERO
var flame: MeshInstance3D
const H := 13.0

func build() -> void:
	position = G.island.site("light")
	seed(9)
	var k := Kit.new()
	var white := Color(.95, .92, .86)
	var red := Color(.8, .27, .24)
	k.cyl(Kit.at(0, .2, 0), 3.6, 3.2, 1.0, 10, Color(.52, .5, .48))
	for i in 5:
		var r0 := 2.3 - i * .2
		k.cyl(Kit.at(0, 1.7 + i * 2.1, 0), r0, r0 - .2, 2.1, 10, white if i % 2 == 0 else red)
	k.cyl(Kit.at(0, 11.3, 0), 1.9, 1.9, .3, 10, Color(.3, .3, .33))
	for i in 10:
		var a := TAU * i / 10
		k.box(Kit.at(cos(a) * 1.8, 11.8, sin(a) * 1.8), Vector3(.07, .8, .07), Color(.3, .3, .33))
	for i in 5:
		var a := TAU * i / 5
		k.box(Kit.at(cos(a) * .95, 12.6, sin(a) * .95), Vector3(.1, 2.2, .1), Color(.3, .3, .33))
	k.cyl(Kit.at(0, 14.2, 0), 1.45, .1, 1.2, 10, red)
	k.box(Kit.at(0, 1.7, 2.15), Vector3(1.1, 2.1, .3), Color(.36, .25, .2))
	for y in [4.6, 7.8]: k.box(Kit.at(0, y, 2.1 - y * .085), Vector3(.5, .8, .3), Color(.25, .35, .45))
	add_child(k.node())
	var fk := Kit.new()   # firebox
	fk.box(Kit.at(0, .45, 0), Vector3(1.7, .9, 1.3), Color(.45, .42, .4))
	fk.box(Kit.at(0, .92, 0), Vector3(1.3, .1, .9), Color(.15, .12, .12))
	var fb := fk.node()
	fb.position = Vector3(-4.2, -.05, 3.2)
	add_child(fb)
	box_pos = position + fb.position + Vector3.UP * .9
	var ek := Kit.new()
	ek.cyl(Kit.at(0, .4, 0), .4, .02, .9, 5, Color(1, .62, .2))
	flame = ek.node(false)
	flame.material_override = StandardMaterial3D.new()
	flame.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override.albedo_color = Color(1, .6, .2)
	flame.position = fb.position + Vector3.UP * .9
	add_child(flame)
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 2.3
	c.height = H
	cs.shape = c
	cs.position.y = H / 2
	body.add_child(cs)
	var cb := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.7, .9, 1.3)
	cb.shape = b
	cb.position = fb.position + Vector3.UP * .45
	body.add_child(cb)
	add_child(body)
	lamp.position.y = 12.6
	add_child(lamp)
	bm.shader = preload("res://shaders/beam.gdshader")
	for s in [0.0, PI]:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = .35      # narrow end sits at the lamp (local +Y)
		cm.bottom_radius = 5.5
		cm.height = 60
		cm.radial_segments = 14
		cm.rings = 6
		cm.cap_top = false
		cm.cap_bottom = false
		m.mesh = cm
		m.material_override = bm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var piv := Node3D.new()
		piv.rotation.y = s
		m.rotation.x = PI / 2 - .06
		m.position = m.basis * Vector3(0, -30, 0)
		piv.add_child(m)
		lamp.add_child(piv)
	spot.spot_range = 75
	spot.spot_angle = 13
	spot.light_color = Color(1, .86, .6)
	spot.rotation.x = -.16
	lamp.add_child(spot)
	glow.light_color = Color(1, .8, .45)
	glow.omni_range = 20
	glow.position.y = 0
	lamp.add_child(glow)

func attack(a: float) -> void:
	if hp <= 0: return
	hp = maxf(hp - a, 0)
	if warn_t <= 0:
		warn_t = 12
		G.say("Tidelings are smothering the lighthouse!", 3)
	if hp <= 0:
		G.say("The light has gone out! Feed the firebox with wood to relight it.", 6)
		G.play("snap", null, 3, .5)

func _physics_process(_d: float) -> void:
	if hp >= 99: return
	for p in get_tree().get_nodes_in_group("prop"):
		if p.is_wood and not p.held and p.lashes.is_empty() and p.global_position.distance_to(box_pos) < 1.7:
			p.remove_from_group("prop")
			p.queue_free()
			hp = minf(hp + 25, 100)
			G.play("chime", box_pos, -4, .8)
			G.say("The flame climbs. Lighthouse at %d%%." % hp, 2.5)
			return

func _process(d: float) -> void:
	warn_t -= d
	var night: float = clampf(1.0 - G.sky.sun.light_energy * 1.1, 0, 1) if G.sky else 0.0
	if G.sky and G.sky.is_night(): night = 1.0
	var p: float = night * smoothstep(0.0, .5, hp / 100.0)
	lamp.rotation.y += d * .7
	bm.set_shader_parameter("power", p)
	spot.light_energy = p * 9.0
	spot.visible = p > .02
	glow.light_energy = p * 2.5
	glow.visible = p > .02
	flame.scale = Vector3.ONE * (.35 + hp * .0075) * (1 + sin(Time.get_ticks_msec() * .013) * .1)
	flame.visible = hp > 0

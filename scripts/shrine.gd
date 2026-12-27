extends Node3D
## A tide shrine: only usable while the sea is low. Weigh the plate down to light it.
const Kit = preload("res://scripts/meshkit.gd")
const NEED := 100.0
var idx := 0
var lit := false
var load_kg := 0.0
var hold := 0.0
var plate: MeshInstance3D
var area := Area3D.new()
var orb: MeshInstance3D
var om := StandardMaterial3D.new()
var light := OmniLight3D.new()
var spin := 0.0

func build(i: int) -> void:
	idx = i
	position = G.island.site("shrine%d" % i)
	seed(30 + i)
	var stone := Color(.62, .66, .62)
	var k := Kit.new()
	k.cyl(Kit.at(0, 0, 0), 3.6, 3.4, .3, 8, stone)
	for j in 6:
		var a := TAU * j / 6
		var h := 3.2 if j % 2 == 0 else randf_range(1.0, 2.2)
		k.box(Kit.at(cos(a) * 3.0, h / 2, sin(a) * 3.0, Vector3(randf_range(-.05, .05), -a, randf_range(-.05, .05))), Vector3(.6, h, .6), stone.darkened(.08), .85)
		k.box(Kit.at(cos(a) * 3.0, .5, sin(a) * 3.0, Vector3(0, -a, 0)), Vector3(.66, .16, .66), Color(.25, .62, .6))
		if j % 2 == 0: k.box(Kit.at(cos(a) * 3.0, h + .1, sin(a) * 3.0, Vector3(0, -a, 0)), Vector3(.85, .25, .85), stone)
	add_child(k.node())
	var pk := Kit.new()
	pk.cyl(Kit.at(0, 0, 0), 1.6, 1.5, .2, 8, Color(.3, .68, .65))
	pk.cyl(Kit.at(0, .06, 0), .9, .85, .14, 8, Color(.85, .78, .5))
	plate = pk.node()
	plate.position.y = .24
	add_child(plate)
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 3.5
	c.height = .3
	cs.shape = c
	body.add_child(cs)
	for j in 6:
		var a := TAU * j / 6
		var ps := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(.6, 2, .6)
		ps.shape = b
		ps.position = Vector3(cos(a) * 3.0, 1, sin(a) * 3.0)
		ps.rotation.y = -a
		body.add_child(ps)
	add_child(body)
	area.collision_layer = 0
	area.collision_mask = G.L_PROP
	area.monitorable = false
	var ac := CollisionShape3D.new()
	var ash := CylinderShape3D.new()
	ash.radius = 1.5
	ash.height = 1.6
	ac.shape = ash
	ac.position.y = .95
	area.add_child(ac)
	add_child(area)
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.albedo_color = Color(.2, .36, .38)
	var ok := Kit.new()
	ok.rock(Transform3D.IDENTITY, Vector3(.42, .6, .42), Color.WHITE, 0, 0)
	orb = ok.node(false)
	orb.material_override = om
	orb.position.y = 3.9
	add_child(orb)
	light.light_color = Color(.4, 1, .9)
	light.omni_range = 14
	light.position.y = 3.9
	light.visible = false
	add_child(light)

func flooded() -> bool:
	return G.ocean.level > position.y + .55

func _physics_process(d: float) -> void:
	spin += d
	orb.rotation.y = spin
	orb.position.y = 3.9 + sin(spin * 1.4) * .15
	if lit: return
	load_kg = 0.0
	for b in area.get_overlapping_bodies():
		if b is RigidBody3D and not b.get("held"): load_kg += b.mass
	var f := clampf(load_kg / NEED, 0, 1)
	plate.position.y = lerpf(plate.position.y, .24 - f * .13, .1)
	if load_kg >= NEED and not flooded():
		hold += d
		om.albedo_color = Color(.2, .36, .38).lerp(Color(.5, 1, .9), clampf(hold / 2.0, 0, 1))
		if hold > 2.0: ignite()
	else: hold = maxf(hold - d, 0)

func show_lit() -> void:
	lit = true
	om.albedo_color = Color(.6, 1, .92)
	light.visible = true
	light.light_energy = 2.5

func ignite() -> void:
	show_lit()
	G.play("chime", null, 2, 1.0 + idx * .12)
	var n := 0
	for s in G.shrines: if s.lit: n += 1
	G.main.save.timer = 0.0
	if n < 3: G.say("Shrine %d of 3 awakened. The giant sleeps a little easier." % n, 5)
	else: G.main.win()

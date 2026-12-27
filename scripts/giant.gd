extends Node3D
## The sleeping giant whose back is the island. Its tremors tilt gravity itself.
const Kit = preload("res://scripts/meshkit.gd")
var timer := 75.0
var phase := 0.0        # seconds into a tremor, 0 = quiet
var dir := Vector3.RIGHT
var strength := 0.0
var lids: Array = []
var eyes: Array = []
var head := Node3D.new()
var tm := 0.0
var open := 0.0
var peek := 0.0         # the intro lets one eye slip open
const WARN := 3.0
const LENGTH := 15.0

func build() -> void:
	position = Vector3(0, -1.5, -112)
	add_child(head)
	seed(12)
	var skin := Color(.38, .5, .42)
	var k := Kit.new()
	k.rock(Kit.at(0, 1, 0), Vector3(9, 7.5, 11), skin, .07, 2)
	k.rock(Kit.at(0, -1, -9), Vector3(6.5, 4.6, 6), skin.lightened(.07), .06, 2)       # snout
	k.rock(Kit.at(0, 7, 2), Vector3(6, 2.4, 7), Color(.36, .55, .28), .16, 1)          # mossy crown
	k.rock(Kit.at(0, -3, 17), Vector3(7.5, 5, 14), skin.darkened(.08), .07, 2)         # neck
	for s in [-1, 1]:
		k.rock(Kit.at(s * 7, 5.2, -4), Vector3(2.4, 1.3, 3), skin.darkened(.12), .1)   # brow
		k.rock(Kit.at(s * 2.2, .8, -14.6), Vector3(.8, .55, .5), skin.darkened(.4), .1, 0)
		k.cyl(Kit.at(s * 6, 9.5, 5, Vector3(.5, 0, -s * .5)), 1.3, .1, 6, 6, Color(.85, .8, .66))
	for i in 4:
		k.cyl(Kit.at(randf_range(-3, 3), 10, randf_range(-1, 6)), 1.2, .05, 3.4, 6, Color(.2, .45, .29))
	head.add_child(k.node())
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = Color(1, .78, .3)
	for s in [-1, 1]:
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.5
		sm.height = 3.0
		sm.radial_segments = 10
		sm.rings = 6
		e.mesh = sm
		e.material_override = em
		e.position = Vector3(s * 7.4, 3, -4.6)
		head.add_child(e)
		eyes.append(e)
		var pk := Kit.new()
		pk.box(Kit.at(s * 1.25, 0, -.6), Vector3(.5, 1.9, .5), Color(.12, .1, .1))
		e.add_child(pk.node(false))
		var lk := Kit.new()
		lk.rock(Transform3D.IDENTITY, Vector3(1.85, 1.75, 1.85), skin.darkened(.05), .04)
		var l := lk.node()
		l.position = e.position
		head.add_child(l)
		lids.append(l)
	var body := StaticBody3D.new()
	body.collision_layer = G.L_WORLD
	for q in [[Vector3(0, 1, 0), 8.5], [Vector3(0, -1, -9), 5.4], [Vector3(0, -3, 14), 6.5]]:
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = q[1]
		cs.shape = sp
		cs.position = q[0]
		body.add_child(cs)
	add_child(body)

func start_tremor() -> void:
	if phase > 0 or G.won: return
	phase = .001
	var an := randf() * TAU
	dir = Vector3(cos(an), 0, sin(an))
	var lit := 0
	for s in G.shrines: if s.lit: lit += 1
	strength = deg_to_rad(minf(6.0 + G.day * .8, 9.0) * (1.0 - lit * .2))
	G.play("rumble", null, 0)
	G.say("The giant stirs beneath you... hold on!", 4)

func _physics_process(d: float) -> void:
	if not G.running: return
	if G.won:
		if G.gravity_dir != Vector3.DOWN: G.set_gravity(G.gravity_dir.lerp(Vector3.DOWN, .05) if G.gravity_dir.y > -.99999 else Vector3.DOWN)
		return
	if phase <= 0:
		timer -= d
		if timer <= 0: start_tremor()
		return
	phase += d
	var tilt := smoothstep(WARN, WARN + 2.5, phase) * (1.0 - smoothstep(LENGTH - 3.0, LENGTH, phase))
	G.set_gravity(Vector3.DOWN + dir * tan(strength * tilt))
	if phase > WARN and int(phase * 4) != int((phase - d) * 4):
		for b in get_tree().get_nodes_in_group("prop"): b.sleeping = false
	var shake := .32 if phase < WARN else .24 * tilt
	G.player.trauma = maxf(G.player.trauma, shake)
	if phase > LENGTH:
		phase = 0
		timer = randf_range(70, 110)
		G.set_gravity(Vector3.DOWN)

func _process(d: float) -> void:
	tm += d
	head.position.y = sin(tm * .55) * .55
	head.rotation.x = sin(tm * .55 - .6) * .02 + (.12 * open if G.won else 0.0)
	open = move_toward(open, 1.0 if G.won or phase > 0 else peek, d * (.35 if G.won else .8))
	for l in lids: l.position.y = 3.0 + open * (1.9 if G.won else 1.15)

func wake() -> void:
	G.won = true
	G.play("rumble", null, 3)
	G.play("chime", null, 2, .5)

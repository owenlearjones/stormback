extends Node
## Shared game state. Everything in the world reads from here.
const GRAV := 12.0
const L_WORLD := 1
const L_PROP := 2
const L_PLAYER := 4
const L_CREATURE := 8

var main
var island
var ocean
var sky
var player
var hud
var sfx
var props
var giant
var lighthouse
var courier
var shrines: Array = []

var hour := 8.0
var day := 1
var storm := 0.0            # 0 calm .. 1 full storm
var wind := Vector3.ZERO
var gravity_dir := Vector3.DOWN
var ropes := 8
var deliveries := 0
var running := false
var won := false
var touch := false          # on-screen controls in use
var testing := false        # automated checks: leave the player's own files alone
var tips_seen: Array = []

func reset() -> void:
	for v in ["island", "ocean", "sky", "player", "hud", "sfx", "props", "giant", "lighthouse", "courier"]: set(v, null)
	shrines = []
	tips_seen = []
	hour = 8.0
	day = 1
	storm = 0.0
	wind = Vector3.ZERO
	ropes = 8
	deliveries = 0
	running = false
	won = false
	set_gravity(Vector3.DOWN)

func say(t: String, secs := 4.0) -> void:
	if hud: hud.say(t, secs)

func play(n: String, pos = null, vol := 0.0, pitch := 1.0) -> void:
	if sfx: sfx.play(n, pos, vol, pitch)

func set_gravity(d: Vector3) -> void:
	gravity_dir = d.normalized()
	PhysicsServer3D.area_set_param(main.get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR, gravity_dir)

func puff(pos: Vector3, col: Color, n := 8, size := .16, speed := 2.5) -> void:
	var p := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2
	m.radial_segments = 5
	m.rings = 2
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.roughness = 1
	m.material = mt
	p.mesh = m
	p.amount = n
	p.lifetime = .6
	p.one_shot = true
	p.explosiveness = 1
	p.direction = Vector3.UP
	p.spread = 75
	p.initial_velocity_min = speed * .5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -7, 0)
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	main.add_child(p)
	p.finished.connect(p.queue_free)
	p.emitting = true

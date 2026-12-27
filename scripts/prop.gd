extends RigidBody3D
## Any loose object: floats, blows about in storms, thuds, and can be lashed.
var kind := ""
var float_factor := 1.7
var half_h := .3
var radius := .5
var held := false
var lashes: Array = []
var condition := 100.0
var prev_v := Vector3.ZERO
var is_wood := false
var view: MeshInstance3D
var tick := 0

func _ready() -> void:
	add_to_group("prop")
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_hit)

func _hit(b: Node) -> void:
	var other := Vector3.ZERO
	if b is RigidBody3D: other = b.linear_velocity
	var sp := (prev_v - other).length()
	if sp > 2.2: G.play("thud", global_position, clampf(sp * 1.5 - 14, -14, 2), clampf(1.5 - mass * .006, .5, 1.4))
	if kind == "parcel" and not held:
		var dv := (prev_v - linear_velocity).length()
		if dv > 4.0:
			condition = maxf(condition - (dv - 4.0) * 7.0, 0)
			G.play("creak", global_position)

func _physics_process(_d: float) -> void:
	var p := global_position
	prev_v = linear_velocity
	if p.y < -25 or absf(p.x) > 300 or absf(p.z) > 300:
		if kind == "parcel": condition = 0
		else: queue_free()
		return
	var sub: float = G.ocean.height_at(p.x, p.z) - (p.y - half_h)
	if sub > 0 and p.y < 3.0:
		if sleeping and float_factor > 1.0: sleeping = false
		if not sleeping:
			var k := clampf(sub / (2.0 * half_h), 0, 1)
			apply_central_force(Vector3.UP * mass * G.GRAV * float_factor * k)
			apply_central_force(-linear_velocity * mass * 1.3 * k)
			apply_torque(-angular_velocity * mass * .35 * k)
			if float_factor > 1.0:
				var up := global_basis.y if global_basis.y.y > 0 else -global_basis.y
				apply_torque(up.cross(Vector3.UP) * mass * 1.6 * k)
				if G.island.height_at(p.x, p.z) < -1.2: # the current carries wreckage ashore
					apply_central_force(-Vector3(p.x, 0, p.z).normalized() * mass * 1.1)
	if G.running and G.storm > .3 and not held and mass < 50.0:
		tick += 1
		if sleeping and tick % 90 == 0 and randf() < .3 * G.storm: sleeping = false
		if not sleeping: apply_central_force(G.wind * minf(mass, 20.0) * (3.2 if kind == "sheet" else 1.9))

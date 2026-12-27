extends Node3D
## A rope binding: a locked Jolt joint that snaps if it is pulled apart.
const Kit = preload("res://scripts/meshkit.gd")
var a: RigidBody3D
var b: RigidBody3D   # null = staked to the ground
var staked := true
var la: Vector3
var lb: Vector3
var joint := Generic6DOFJoint3D.new()
var knot: MeshInstance3D

func setup(body: RigidBody3D, other, point: Vector3) -> void:
	a = body
	if other is RigidBody3D:
		b = other
		staked = false
	global_position = point
	la = a.to_local(point)
	lb = point if staked else b.to_local(point)
	add_child(joint)
	joint.node_a = joint.get_path_to(a)
	if not staked: joint.node_b = joint.get_path_to(b)
	a.lashes.append(self)
	if not staked and "lashes" in b: b.lashes.append(self)
	var k := Kit.new()
	for i in 3: k.cyl(Kit.at(0, (i - 1) * .07, 0, Vector3(.25 * (i - 1), i, 0)), .17, .17, .06, 7, Color(.86, .7, .42))
	k.box(Kit.at(.17, -.08, 0, Vector3(0, 0, .4)), Vector3(.05, .26, .05), Color(.8, .62, .35))
	knot = k.node(false)
	a.add_child(knot)
	knot.position = la

func _physics_process(_d: float) -> void:
	if not is_instance_valid(a) or (not staked and not is_instance_valid(b)):
		cut()
		return
	var pb: Vector3 = lb if staked else b.to_global(lb)
	if a.to_global(la).distance_to(pb) > .55:
		G.play("snap", pb)
		G.say("A lashing snapped!", 2.0)
		cut()

func cut() -> void:
	if is_instance_valid(a):
		a.lashes.erase(self)
		a.sleeping = false
	if not staked and is_instance_valid(b):
		if "lashes" in b: b.lashes.erase(self)
		b.sleeping = false
	if is_instance_valid(knot): knot.queue_free()
	queue_free()

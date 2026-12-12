class_name ParcelShip
extends Node3D
## Player parcel ship: Quaternius model, thruster particles, visible cargo rack, skins.

const BASE_SPEED := 14.0
const BOOST_SPEED := 26.0
const ACCEL := 22.0
const BRAKE_DECEL := 30.0

var velocity: Vector3 = Vector3.ZERO
var heading: float = 0.0
var shake_amount: float = 0.0
var thruster: GPUParticles3D
var model_root: Node3D
var _visual: Node3D
var cargo_root: Node3D
var speed_bonus := 0.0
var bank: float = 0.0

const SKINS := {
	"": {"hull": Color(0.75, 0.82, 0.9), "accent": Color(0.1, 0.7, 0.9)},
	"sunset": {"hull": Color(0.95, 0.75, 0.55), "accent": Color(1.0, 0.55, 0.2)},
	"mint": {"hull": Color(0.75, 0.95, 0.85), "accent": Color(0.2, 0.95, 0.7)},
}

func _ready() -> void:
	model_root = Node3D.new()
	model_root.name = "Model"
	add_child(model_root)
	var packed: PackedScene = load("res://assets/models/quaternius_spaceships/Spaceship.obj") as PackedScene
	if packed != null:
		_visual = packed.instantiate() as Node3D
		_visual.rotation.y = PI
		_visual.scale = Vector3.ONE * 0.9
		model_root.add_child(_visual)
	else:
		_visual = _build_procedural_ship()
		model_root.add_child(_visual)
	cargo_root = Node3D.new()
	cargo_root.position = Vector3(0, 0.8, 0.5)
	model_root.add_child(cargo_root)
	_build_thruster()

func apply_skin(skin_id: String) -> void:
	var skin: Dictionary = SKINS.get(skin_id, SKINS[""])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = skin["hull"]
	mat.metallic = 0.5
	mat.roughness = 0.4
	var accent := StandardMaterial3D.new()
	accent.albedo_color = skin["accent"]
	accent.emission_enabled = true
	accent.emission = skin["accent"]
	accent.emission_energy_multiplier = 1.6
	# Recolor meshes: even indexes hull, odd accents (approximation on merged obj).
	var meshes := []
	_collect_meshes(_visual, meshes)
	for i in meshes.size():
		(meshes[i] as MeshInstance3D).material_override = mat if i % 2 == 0 else accent

func _collect_meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect_meshes(c, out)

func set_cargo(cargo_kinds: Array) -> void:
	for c in cargo_root.get_children():
		c.queue_free()
	var x := -1.4
	for kind in cargo_kinds:
		var info: Dictionary = ContractsData.CARGO_INFO[kind]
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.2, 1.0, 1.2)
		box.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = info["color"]
		mat.emission_enabled = true
		mat.emission = info["color"]
		mat.emission_energy_multiplier = 0.25
		box.material_override = mat
		box.position = Vector3(x, 0, 0)
		x += 1.45
		cargo_root.add_child(box)
		if int(info["slots"]) == 2:
			x += 0.75

func _build_thruster() -> void:
	thruster = GPUParticles3D.new()
	thruster.amount = 40
	thruster.lifetime = 0.35
	thruster.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 12.0
	pm.initial_velocity_min = 6.0
	pm.initial_velocity_max = 10.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.15
	pm.scale_max = 0.35
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.7, 0.3, 0.9))
	grad.set_color(1, Color(1.0, 0.4, 0.1, 0.0))
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	pm.color_ramp = grad_tex
	thruster.process_material = pm
	var mesh := SphereMesh.new()
	mesh.radius = 0.15
	mesh.height = 0.3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	thruster.draw_pass_1 = mesh
	thruster.position = Vector3(0, 0.3, 2.4)
	add_child(thruster)

func _build_procedural_ship() -> Node3D:
	var root := Node3D.new()
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.75, 0.82, 0.9)
	hull_mat.metallic = 0.6
	hull_mat.roughness = 0.35
	var hull := MeshInstance3D.new()
	var hull_mesh := BoxMesh.new()
	hull_mesh.size = Vector3(2.2, 0.7, 5.2)
	hull.mesh = hull_mesh
	hull.material_override = hull_mat
	root.add_child(hull)
	return root

func set_turn(turn: float, delta: float) -> void:
	bank = lerpf(bank, -turn * 0.35, delta * 5.0)

func update_thruster(speed_ratio: float) -> void:
	thruster.emitting = speed_ratio > 0.05
	thruster.amount_ratio = clampf(speed_ratio, 0.2, 1.0)

func _physics_process(delta: float) -> void:
	# Gentle hover bob.
	model_root.position.y = sin(Time.get_ticks_msec() / 400.0) * 0.08
	# Bank + shake feedback.
	var wobble := 0.0
	if shake_amount > 0.01:
		wobble = sin(Time.get_ticks_msec() / 30.0) * 0.03 * shake_amount
		shake_amount = lerpf(shake_amount, 0.0, delta * 3.0)
	model_root.rotation.z = bank + wobble

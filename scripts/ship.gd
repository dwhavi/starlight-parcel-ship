class_name ParcelShip
extends Node3D
## Player parcel ship. Real model: Quaternius Spaceships (Spaceship.obj, CC0/QAL).
## If the OBJ cannot be loaded, a polished procedural low-poly ship is built instead.

const BASE_SPEED := 14.0
const BOOST_SPEED := 26.0
const ACCEL := 22.0
const BRAKE_DECEL := 30.0

var velocity: Vector3 = Vector3.ZERO
var heading: float = 0.0  # yaw, radians; ship faces -Z when heading == 0
var shake_amount: float = 0.0
var thruster: GPUParticles3D
var model_root: Node3D
var _visual: Node3D


func _ready() -> void:
	_build_model()
	_build_thruster()


func _build_model() -> void:
	model_root = Node3D.new()
	model_root.name = "Model"
	add_child(model_root)
	var packed: PackedScene = load("res://assets/models/quaternius_spaceships/Spaceship.obj") as PackedScene
	if packed != null:
		_visual = packed.instantiate() as Node3D
		# Quaternius ship points +Z in the OBJ; rotate so the nose faces -Z (forward).
		_visual.rotation.y = PI
		_visual.scale = Vector3.ONE * 0.9
		model_root.add_child(_visual)
	else:
		_visual = _build_procedural_ship()
		model_root.add_child(_visual)


func _build_procedural_ship() -> Node3D:
	# Stand-in only — used if the Quaternius OBJ is missing. See README.
	var root := Node3D.new()
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.75, 0.82, 0.9)
	hull_mat.metallic = 0.6
	hull_mat.roughness = 0.35
	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = Color(0.1, 0.7, 0.9)
	accent_mat.emission_enabled = true
	accent_mat.emission = Color(0.1, 0.6, 0.9)
	accent_mat.emission_energy_multiplier = 1.5
	var hull := MeshInstance3D.new()
	var hull_mesh := BoxMesh.new()
	hull_mesh.size = Vector3(2.2, 0.7, 5.2)
	hull.mesh = hull_mesh
	hull.material_override = hull_mat
	root.add_child(hull)
	var nose := MeshInstance3D.new()
	var nose_mesh := PrismMesh.new()
	nose_mesh.size = Vector3(1.6, 0.6, 1.8)
	nose.mesh = nose_mesh
	nose.position = Vector3(0, 0, -3.2)
	nose.material_override = hull_mat
	root.add_child(nose)
	for side: float in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var wing_mesh := BoxMesh.new()
		wing_mesh.size = Vector3(2.0, 0.15, 1.6)
		wing.mesh = wing_mesh
		wing.position = Vector3(side * 1.9, 0, 1.2)
		wing.material_override = accent_mat
		root.add_child(wing)
	var cockpit := MeshInstance3D.new()
	var cockpit_mesh := SphereMesh.new()
	cockpit_mesh.radius = 0.55
	cockpit_mesh.height = 0.8
	cockpit.mesh = cockpit_mesh
	cockpit.position = Vector3(0, 0.45, -1.2)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.2, 0.8, 1.0, 0.85)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(0.1, 0.5, 0.8)
	glass_mat.emission_energy_multiplier = 0.8
	cockpit.material_override = glass_mat
	root.add_child(cockpit)
	return root


func _build_thruster() -> void:
	thruster = GPUParticles3D.new()
	thruster.name = "Thruster"
	thruster.amount = 48
	thruster.lifetime = 0.45
	thruster.position = Vector3(0, 0, 2.6)
	thruster.rotation.x = PI / 2.0
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 0, 1)
	mat.spread = 12.0
	mat.initial_velocity_min = 8.0
	mat.initial_velocity_max = 14.0
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.12
	mat.scale_max = 0.3
	mat.color = Color(0.4, 0.8, 1.0)
	thruster.process_material = mat
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	var draw_mat := StandardMaterial3D.new()
	draw_mat.albedo_color = Color(0.5, 0.85, 1.0)
	draw_mat.emission_enabled = true
	draw_mat.emission = Color(0.3, 0.7, 1.0)
	draw_mat.emission_energy_multiplier = 3.0
	draw_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = draw_mat
	thruster.draw_pass_1 = mesh
	thruster.emitting = false
	add_child(thruster)


func update_movement(delta: float, input_dir: Vector2, boosting: bool, braking: bool, slow_factor: float) -> void:
	var max_speed := BOOST_SPEED if boosting else BASE_SPEED
	max_speed *= slow_factor
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var wish := Vector3.ZERO
	# input_dir.y: -1 = forward (W), +1 = back (S); input_dir.x: strafe
	wish += forward * (-input_dir.y)
	wish += right * input_dir.x
	if wish.length() > 0.01:
		wish = wish.normalized()
		velocity = velocity.move_toward(wish * max_speed, ACCEL * delta)
		thruster.emitting = true
		thruster.amount_ratio = 1.0 if boosting else 0.6
	else:
		velocity = velocity.move_toward(Vector3.ZERO, ACCEL * 0.35 * delta)
		thruster.emitting = false
	if braking:
		velocity = velocity.move_toward(Vector3.ZERO, BRAKE_DECEL * delta)
		thruster.emitting = false
	position += velocity * delta
	# Banking / shake visuals on the model only (not the physics root).
	var bank := clampf(-input_dir.x * 0.35, -0.4, 0.4)
	var target_rot := Vector3(0, 0, bank)
	if shake_amount > 0.01:
		target_rot.x = randf_range(-1, 1) * shake_amount * 0.08
		target_rot.z += randf_range(-1, 1) * shake_amount * 0.08
	model_root.rotation = model_root.rotation.lerp(target_rot, clampf(delta * 8.0, 0.0, 1.0))
	rotation.y = heading


func speed() -> float:
	return velocity.length()


func stop_all() -> void:
	velocity = Vector3.ZERO
	thruster.emitting = false

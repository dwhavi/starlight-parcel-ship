class_name SpaceStation
extends Node3D
## A warm lowpoly station: hub + ring dock port + crates, built from modular kit pieces.

var dock_port := Node3D.new()
var _ring: MeshInstance3D

func setup(hub_color: Color, accent: Color) -> void:
	# Central hub: stacked vessels + columns.
	var hub := _piece("res://assets/models/station/Props_Vessel_Tall.obj", Vector3.ZERO, 3.0)
	add_child(hub)
	var hub2 := _piece("res://assets/models/station/Props_Capsule.obj", Vector3(6, 0, 0), 2.4)
	hub2.rotation_degrees.z = 90
	add_child(hub2)
	var hub3 := _piece("res://assets/models/station/Props_Capsule.obj", Vector3(-6, 0, 0), 2.4)
	hub3.rotation_degrees.z = 90
	add_child(hub3)
	var col := _piece("res://assets/models/station/Column_1.obj", Vector3(0, 6, 0), 2.0)
	add_child(col)
	# Crates parked near the dock.
	var c1 := _piece("res://assets/models/station/Props_Crate.obj", Vector3(4, -2, 6), 1.2)
	add_child(c1)
	var c2 := _piece("res://assets/models/station/Props_CrateLong.obj", Vector3(-4, -2, 6), 1.2)
	add_child(c2)
	# Dock ring (glowing guide).
	dock_port.position = Vector3(0, 0, 10)
	add_child(dock_port)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 3.2
	torus.outer_radius = 3.8
	torus.rings = 24
	torus.ring_segments = 12
	_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = accent
	mat.emission_enabled = true
	mat.emission = accent
	mat.emission_energy_multiplier = 1.8
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = mat
	dock_port.add_child(_ring)
	# Warm windows light.
	var light := OmniLight3D.new()
	light.light_color = hub_color
	light.light_energy = 1.2
	light.omni_range = 24.0
	light.position = Vector3(0, 4, 4)
	add_child(light)

func _piece(path: String, pos: Vector3, scale: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.scale = Vector3.ONE * scale
	var packed: PackedScene = load(path) as PackedScene
	if packed != null:
		holder.add_child(packed.instantiate())
	else:
		var fallback := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		fallback.mesh = bm
		holder.add_child(fallback)
	return holder

func dock_world_pos() -> Vector3:
	return dock_port.global_position

func set_ring_color(c: Color) -> void:
	var mat := _ring.material_override as StandardMaterial3D
	mat.albedo_color = c
	mat.emission = c

func _process(delta: float) -> void:
	_ring.rotation.z += delta * 0.4

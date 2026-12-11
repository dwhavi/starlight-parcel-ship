class_name SpaceStation
extends Node3D
## Target station + home pad. Built procedurally in code (low-poly, modular look).
## Stand-in note: the design doc's 1st pick, Quaternius Modular Sci-Fi MegaKit,
## could not be extracted cleanly in this environment (split archive z01-z04).
## Swap-in paths are listed in README.md; the procedural station matches the
## same modular footprint (hub + ring + 3 modules + docking port).

var dock_position: Vector3
var dock_direction: Vector3 = Vector3(0, 0, 1)  # dock faces +Z, toward the home pad
var ring: MeshInstance3D
var beacon_light: OmniLight3D
var _t: float = 0.0


static func make_material(color: Color, emission: Color = Color(0, 0, 0), energy: float = 0.0, metallic: float = 0.5, roughness: float = 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m


func _ready() -> void:
	_build_station()


func _build_station() -> void:
	var hull := make_material(Color(0.62, 0.66, 0.72), Color(0, 0, 0), 0.0, 0.7, 0.4)
	var dark := make_material(Color(0.22, 0.25, 0.3), Color(0, 0, 0), 0.0, 0.6, 0.6)
	var accent := make_material(Color(0.1, 0.75, 0.9), Color(0.1, 0.7, 0.9), 2.0, 0.2, 0.3)
	var window_mat := make_material(Color(1.0, 0.85, 0.4), Color(1.0, 0.75, 0.3), 2.5, 0.1, 0.2)

	# Central hub.
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 4.0
	hub_mesh.bottom_radius = 4.0
	hub_mesh.height = 10.0
	hub.mesh = hub_mesh
	hub.material_override = hull
	add_child(hub)
	# Rotating ring (docking ring) around the hub.
	ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 6.5
	ring_mesh.outer_radius = 8.5
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 12
	ring.mesh = ring_mesh
	ring.rotation.x = PI / 2.0
	ring.material_override = dark
	add_child(ring)
	# Ring lights.
	for i in 8:
		var ang := TAU * float(i) / 8.0
		var lamp := MeshInstance3D.new()
		var lamp_mesh := SphereMesh.new()
		lamp_mesh.radius = 0.35
		lamp_mesh.height = 0.7
		lamp.mesh = lamp_mesh
		lamp.position = Vector3(cos(ang) * 7.5, 0, sin(ang) * 7.5)
		lamp.material_override = accent
		add_child(lamp)
	# 3 interior modules as external modules: cockpit (top), cargo bay (left), engine room (right).
	_add_module(Vector3(0, 7.5, 0), Vector3(5, 4, 5), hull, window_mat, "COCKPIT")
	_add_module(Vector3(-7.5, 0, 0), Vector3(4, 5, 6), dark, accent, "CARGO")
	_add_module(Vector3(7.5, 0, 0), Vector3(4, 5, 6), dark, accent, "ENGINE")
	# Docking port: a glowing frame facing +Z (toward home).
	var dock_frame := MeshInstance3D.new()
	var dock_mesh := TorusMesh.new()
	dock_mesh.inner_radius = 2.2
	dock_mesh.outer_radius = 3.0
	dock_mesh.rings = 16
	dock_mesh.ring_segments = 8
	dock_frame.mesh = dock_mesh
	dock_frame.position = Vector3(0, 0, 6.0)
	dock_frame.material_override = accent
	add_child(dock_frame)
	var dock_pad := MeshInstance3D.new()
	var pad_mesh := CylinderMesh.new()
	pad_mesh.top_radius = 2.0
	pad_mesh.bottom_radius = 2.0
	pad_mesh.height = 0.4
	dock_pad.mesh = pad_mesh
	dock_pad.rotation.x = PI / 2.0
	dock_pad.position = Vector3(0, 0, 5.6)
	dock_pad.material_override = dark
	add_child(dock_pad)
	dock_position = Vector3(0, 0, 6.5)
	# Magnet guide beam: a translucent cylinder from the dock toward home.
	var beam := MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 2.4
	beam_mesh.bottom_radius = 2.4
	beam_mesh.height = 22.0
	beam.mesh = beam_mesh
	beam.rotation.x = PI / 2.0
	beam.position = Vector3(0, 0, 17.0)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(0.2, 0.8, 1.0, 0.14)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.emission_enabled = true
	beam_mat.emission = Color(0.1, 0.6, 1.0)
	beam_mat.emission_energy_multiplier = 0.8
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = beam_mat
	beam.name = "MagnetBeam"
	add_child(beam)
	# Beacon light.
	beacon_light = OmniLight3D.new()
	beacon_light.position = Vector3(0, 3, 7)
	beacon_light.light_color = Color(0.3, 0.8, 1.0)
	beacon_light.light_energy = 2.0
	beacon_light.omni_range = 30.0
	add_child(beacon_light)


func _add_module(pos: Vector3, size: Vector3, mat: Material, glow_mat: Material, _label: String) -> void:
	var mod := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mod.mesh = mesh
	mod.position = pos
	mod.material_override = mat
	add_child(mod)
	# Window strip.
	var win := MeshInstance3D.new()
	var win_mesh := BoxMesh.new()
	win_mesh.size = Vector3(size.x * 0.7, 0.5, 0.2)
	win.mesh = win_mesh
	win.position = pos + Vector3(0, 0.6, size.z * 0.5 + 0.05)
	win.material_override = glow_mat
	add_child(win)


func _process(delta: float) -> void:
	_t += delta
	if ring != null:
		ring.rotation.z = _t * 0.15
	if beacon_light != null:
		beacon_light.light_energy = 1.6 + sin(_t * 2.0) * 0.6

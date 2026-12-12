class_name MainGame
extends Node3D
## Starlight Parcel Ship v2 — M1 vertical slice.
## States: TITLE -> BOARD -> FLY -> RESULTS (+ SHOP). Docking grade + combo + save.

enum State { TITLE, BOARD, FLY, RESULTS, SHOP }

const DOCK_RANGE := 28.0
const DOCK_CAPTURE_DIST := 3.0
const DOCK_CAPTURE_SPEED := 3.0
const MAGNET_SPEED := 6.0

var state: int = State.TITLE
var contract: Dictionary = {}
var time_left: float = 0.0
var elapsed: float = 0.0
var combo: int = 0
var damaged_count: int = 0
var shake_meter: float = 0.0
var slow_mo: bool = false
var emergency_cd: float = 0.0
var dock_contacts: int = 0
var dock_offset: float = 0.0
var hint_text: String = ""

var ship: ParcelShip
var home_station: SpaceStation
var dest_station: SpaceStation
var camera: Camera3D
var audio: GameAudio
var ui: GameUI
var asteroids: Array = []
var camera_yaw: float = 0.0
var camera_pitch: float = -0.35
var cam_dist: float = 16.0

func _ready() -> void:
	randomize()
	Engine.time_scale = 1.0
	audio = GameAudio.new()
	add_child(audio)
	_build_environment()
	ship = ParcelShip.new()
	ship.position = Vector3(0, 1.5, 12)
	add_child(ship)
	ship.apply_skin(SaveGame.data["active_skin"])
	_apply_upgrades()
	home_station = SpaceStation.new()
	home_station.setup(Color(1.0, 0.8, 0.5), Color(0.3, 0.95, 0.8))
	add_child(home_station)
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.current = true
	add_child(camera)
	ui = GameUI.new()
	add_child(ui)
	ui.build(self)
	audio.play_bgm()
	_set_state(State.TITLE)

# ---------------------------------------------------------------- environment

func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.03, 0.07)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.3, 0.35, 0.5)
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	# Starfield.
	var stars := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.35
	star_mesh.height = 0.7
	var star_mat := StandardMaterial3D.new()
	star_mat.emission_enabled = true
	star_mat.emission = Color(1, 1, 1)
	star_mat.emission_energy_multiplier = 2.0
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mesh.material = star_mat
	mm.mesh = star_mesh
	mm.instance_count = 900
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i in 900:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var t := Transform3D(Basis(), dir * rng.randf_range(200.0, 380.0))
		t = t.scaled(Vector3.ONE * rng.randf_range(0.6, 1.8))
		mm.set_instance_transform(i, t)
	stars.multimesh = mm
	add_child(stars)
	# Nebula glow.
	for neb in [[Vector3(-160, 50, -260), Color(0.4, 0.2, 0.6, 0.14)], [Vector3(170, -40, -240), Color(0.15, 0.4, 0.6, 0.12)]]:
		var sphere := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 55.0
		sm.height = 110.0
		sphere.mesh = sm
		sphere.position = neb[0]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = neb[1]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sphere.material_override = mat
		add_child(sphere)
	# Warm planet.
	var planet := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 42.0
	pm.height = 84.0
	planet.mesh = pm
	planet.position = Vector3(200, -60, -300)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.35, 0.55, 0.8)
	pmat.roughness = 0.7
	planet.material_override = pmat
	add_child(planet)

func _build_asteroids(count: int, seed_val: int, area_from: Vector3, area_to: Vector3) -> void:
	for a in asteroids:
		a["node"].queue_free()
	asteroids.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in count:
		var rock := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(1.4, 3.0)
		mesh.height = mesh.radius * 2.0
		mesh.radial_segments = 7
		mesh.rings = 4
		rock.mesh = mesh
		rock.position = Vector3(
			rng.randf_range(minf(area_from.x, area_to.x) + 12, maxf(area_from.x, area_to.x) - 12),
			rng.randf_range(-14, 14),
			rng.randf_range(minf(area_from.z, area_to.z) + 20, maxf(area_from.z, area_to.z) - 20))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.47, 0.44)
		mat.roughness = 0.95
		rock.material_override = mat
		add_child(rock)
		asteroids.append({"node": rock, "radius": mesh.radius})

# ---------------------------------------------------------------- state

func _set_state(s: int) -> void:
	state = s
	ui.show_screen(s)
	if s == State.TITLE:
		Engine.time_scale = 1.0
		ship.velocity = Vector3.ZERO
		ship.position = Vector3(0, 1.5, 12)
		ship.heading = 0.0
		if dest_station:
			dest_station.queue_free()
			dest_station = null
		_build_asteroids(0, 0, Vector3.ZERO, Vector3.ZERO)

func start_contract(c: Dictionary) -> void:
	contract = c
	time_left = float(c["time"])
	elapsed = 0.0
	damaged_count = 0
	shake_meter = 0.0
	dock_contacts = 0
	hint_text = c.get("hint", "")
	ship.set_cargo(c["cargo"])
	ship.velocity = Vector3.ZERO
	ship.position = Vector3(0, 1.5, 12)
	ship.heading = 0.0
	var dest_info: Dictionary = ContractsData.STATIONS[c["to"]]
	if dest_station:
		dest_station.queue_free()
	dest_station = SpaceStation.new()
	dest_station.position = dest_info["pos"]
	dest_station.setup(Color(1.0, 0.75, 0.45), Color(0.35, 0.9, 0.95))
	add_child(dest_station)
	_build_asteroids(10 if c["to"] == "terra" else 16, 777, Vector3.ZERO, dest_info["pos"])
	_set_state(State.FLY)
	audio.play_sfx("load")
	ui.set_hud_hint(hint_text)

func _apply_upgrades() -> void:
	ship.speed_bonus = 4.0 * SaveGame.upgrade_level("engine")

# ---------------------------------------------------------------- flight

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * 0.004
		camera_pitch = clampf(camera_pitch - event.relative.y * 0.003, -1.0, 0.3)
	if event.is_action_pressed("pause_game"):
		get_viewport().set_input_as_handled()
		if state == State.FLY:
			_toggle_pause()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if state == State.FLY:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

var paused := false

func _toggle_pause() -> void:
	paused = not paused
	Engine.time_scale = 0.0 if paused else (0.3 if slow_mo else 1.0)
	ui.set_paused(paused)

func _physics_process(delta: float) -> void:
	if state != State.FLY or paused:
		return
	elapsed += delta
	time_left -= delta
	emergency_cd = maxf(0.0, emergency_cd - delta)
	# Input.
	var input_dir := Vector3.ZERO
	if Input.is_action_pressed("move_forward"):
		input_dir.z -= 1
	if Input.is_action_pressed("move_back"):
		input_dir.z += 1
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1
	input_dir = input_dir.normalized()
	var boost := Input.is_action_pressed("boost")
	var brake := Input.is_action_pressed("brake")
	var max_speed := (ParcelShip.BOOST_SPEED if boost else ParcelShip.BASE_SPEED) + ship.speed_bonus
	# Camera-relative movement.
	var basis_yaw := Basis(Vector3.UP, camera_yaw)
	var accel_vec := basis_yaw * input_dir * ParcelShip.ACCEL
	ship.velocity += accel_vec * delta
	if brake:
		ship.velocity = ship.velocity.move_toward(Vector3.ZERO, ParcelShip.BRAKE_DECEL * delta)
	if ship.velocity.length() > max_speed:
		ship.velocity = ship.velocity.normalized() * max_speed
	ship.position += ship.velocity * delta
	# Heading follows velocity.
	if ship.velocity.length() > 0.5:
		var target_heading := atan2(-ship.velocity.x, -ship.velocity.z)
		ship.heading = lerp_angle(ship.heading, target_heading, delta * 6.0)
	ship.rotation.y = ship.heading
	ship.update_thruster(ship.velocity.length() / max_speed)
	audio.engine_on(ship.velocity.length() > 1.0)
	audio.set_engine_pitch(ship.velocity.length() / max_speed)
	# Camera chase.
	var cam_target := ship.position + basis_yaw * Vector3(0, -camera_pitch * cam_dist, cam_dist)
	camera.position = camera.position.lerp(cam_target, delta * 4.0)
	camera.look_at(ship.position + Vector3(0, 1, 0), Vector3.UP)
	# Shake from high lateral acceleration / collisions.
	var stress := accel_vec.length() / ParcelShip.ACCEL
	if ship.velocity.length() > ParcelShip.BASE_SPEED * 0.9 and boost:
		stress += 0.25
	if stress > 0.85:
		shake_meter += delta * (stress - 0.8) * 2.0
		ship.shake_amount = shake_meter
		if shake_meter > 2.0:
			_damage_cargo()
			shake_meter = 0.0
	else:
		shake_meter = maxf(0.0, shake_meter - delta)
	# Asteroid collisions.
	for a in asteroids:
		var d: float = ship.position.distance_to(a["node"].position)
		if d < a["radius"] + 1.6:
			ship.velocity = (ship.position - a["node"].position).normalized() * 4.0
			ship.shake_amount = 2.5
			shake_meter += 1.2
			dock_contacts += 1 if slow_mo else 0
			audio.play_sfx("impact")
			if shake_meter > 2.0:
				_damage_cargo()
				shake_meter = 0.0
	# Emergency stop (G).
	if Input.is_action_pressed("emergency_stop") and emergency_cd <= 0.0:
		ship.velocity = Vector3.ZERO
		combo = 0
		emergency_cd = 8.0
		ui.flash_message("비상 제동! 콤보 초기화", Color(1.0, 0.6, 0.4))
	# Docking.
	if dest_station:
		var dock_pos: Vector3 = dest_station.dock_world_pos()
		var dist: float = ship.position.distance_to(dock_pos)
		ui.set_dock_distance(dist)
		var dock_range := DOCK_RANGE + 8.0 * SaveGame.upgrade_level("dock")
		if dist < dock_range and not slow_mo:
			slow_mo = true
			Engine.time_scale = 0.3
			audio.play_sfx("magnet")
			dest_station.set_ring_color(Color(0.4, 1.0, 0.9))
		if slow_mo:
			# Magnet guide toward dock center.
			var to_dock := (dock_pos - ship.position)
			ship.velocity += to_dock.normalized() * MAGNET_SPEED * delta
			# Lateral offset from dock axis (Z axis of port).
			dock_offset = Vector2(ship.position.x - dock_pos.x, ship.position.y - dock_pos.y).length()
			if dist < DOCK_CAPTURE_DIST + 1.0 and ship.velocity.length() < DOCK_CAPTURE_SPEED + 1.0:
				_complete_delivery()
			elif dist < 4.0 and ship.velocity.length() >= DOCK_CAPTURE_SPEED + 1.0:
				dock_contacts += 1
				ship.velocity *= -0.3
				audio.play_sfx("impact")
	# Timeout.
	if time_left <= 0.0:
		_fail_delivery()
	ui.update_hud(time_left, combo)

func _damage_cargo() -> void:
	if damaged_count < contract["cargo"].size():
		damaged_count += 1
		combo = 0
		audio.play_sfx("explosion")
		ui.flash_message("화물 손상! 부드럽게 운전하세요", Color(1.0, 0.5, 0.4))
		ui.set_hud_hint("")

func _complete_delivery() -> void:
	Engine.time_scale = 1.0
	slow_mo = false
	audio.engine_on(false)
	audio.play_sfx("unload")
	var speed := ship.velocity.length()
	var g := ContractsData.grade(false, dock_contacts, speed, dock_offset)
	var perfect := g == "S+"
	if perfect:
		audio.play_sfx("perfect")
	if ContractsData.grade_is_good(g):
		combo += 2 if perfect else 1
	else:
		combo = 0
	var fresh_on_time := false
	if ContractsData.CargoKind.FRESH in contract["cargo"]:
		fresh_on_time = time_left > float(contract["time"]) * 0.25
	var result := ContractsData.compute_score(contract, g, combo, damaged_count, fresh_on_time)
	var route_key := ContractsData.contract_route_key(contract)
	var new_best := SaveGame.record_score(route_key, result["total"])
	SaveGame.record_combo(combo)
	SaveGame.add_credits(result["total"])
	if contract.get("id", "") == "t3":
		SaveGame.data["tutorial_done"] = true
		SaveGame.save_game()
	ui.show_results(contract, g, result, combo, new_best)
	_set_state(State.RESULTS)

func _fail_delivery() -> void:
	Engine.time_scale = 1.0
	slow_mo = false
	combo = 0
	audio.engine_on(false)
	ui.show_fail()
	_set_state(State.RESULTS)

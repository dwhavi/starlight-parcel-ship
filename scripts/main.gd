extends Node3D
## Starlight Parcel Ship — 별빛 소포선 v1
## Godot 4.8 / GDScript / 3D. Full loop: load -> fly -> dock (0.3x slow-mo + magnet) -> unload, 5:00 timer.
## See README.md for scope, controls, assets and licenses.

enum State { TITLE, PLAYING, PAUSED, COMPLETE, TIMEOUT }
enum Phase { LOAD, FLY, DOCK, UNLOAD, DONE }

const MISSION_TIME := 300.0
const STATION_POS := Vector3(0, 0, -120)
const HOME_POS := Vector3(0, 0, 0)
const DOCK_RANGE := 28.0
const DOCK_SUCCESS_DIST := 3.0

var state: int = State.TITLE
var phase: int = Phase.LOAD
var time_left: float = MISSION_TIME
var elapsed: float = 0.0
var score: int = 0
var docking_accuracy: float = 0.0
var cargo_intact: float = 100.0
var oxygen: float = 100.0
var light_mission: bool = false
var cargo_needed: int = 2
var cargo_loaded: int = 0
var cargo_slots: Array = []  # Array of Dictionaries: {type, intact}
var shake_meter: float = 0.0
var slow_mo: bool = false
var camera_yaw: float = 0.0
var camera_pitch: float = -0.35
var cam_dist: float = 16.0

var ship: ParcelShip
var station: SpaceStation
var camera: Camera3D
var audio: AudioManager
var asteroids: Array = []
var event_queue: Array = []
var active_event: String = ""
var event_timer: float = 0.0
var comms_blackout: bool = false
var interact_cooldown: float = 0.0

# UI nodes
var ui: CanvasLayer
var title_panel: Control
var hud: Control
var pause_panel: Control
var end_panel: Control
var timer_label: Label
var score_label: Label
var objective_label: Label
var warning_label: Label
var event_label: Label
var oxygen_label: Label
var cargo_grid: GridContainer
var cargo_slot_labels: Array = []
var interior_label: Label
var interior_tabs: Array = []
var end_title_label: Label
var end_detail_label: Label
var dock_label: Label


func _ready() -> void:
	randomize()
	Engine.time_scale = 1.0
	_build_environment()
	_build_station_and_home()
	_build_asteroids()
	_build_ship()
	_build_camera()
	audio = AudioManager.new()
	add_child(audio)
	_build_ui()
	_set_state(State.TITLE)
	_update_cargo_grid()


# ---------------------------------------------------------------- environment

func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.01, 0.028)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.25, 0.3, 0.45)
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.6
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.05, 0.08, 0.16)
	environment.fog_density = 0.002
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	# Starfield: one MultiMesh, 900 stars.
	var stars := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.35
	star_mesh.height = 0.7
	var star_mat := StandardMaterial3D.new()
	star_mat.albedo_color = Color(1, 1, 1)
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
		var t := Transform3D(Basis(), dir * rng.randf_range(180.0, 320.0))
		t = t.scaled(Vector3.ONE * rng.randf_range(0.6, 1.8))
		mm.set_instance_transform(i, t)
	stars.multimesh = mm
	add_child(stars)
	# Nebula: two large translucent spheres, far away.
	var nebulas: Array = [[Vector3(-120, 40, -220), Color(0.35, 0.15, 0.55, 0.16)], [Vector3(140, -30, -200), Color(0.1, 0.35, 0.55, 0.14)]]
	for neb in nebulas:
		var sphere := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 45.0
		sm.height = 90.0
		sphere.mesh = sm
		sphere.position = neb[0]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = neb[1]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sphere.material_override = mat
		add_child(sphere)
	# Planet.
	var planet := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 38.0
	pm.height = 76.0
	planet.mesh = pm
	planet.position = Vector3(180, -55, -260)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.25, 0.45, 0.75)
	pmat.metallic = 0.1
	pmat.roughness = 0.7
	planet.material_override = pmat
	add_child(planet)


func _build_station_and_home() -> void:
	station = SpaceStation.new()
	station.position = STATION_POS
	add_child(station)
	# Home pad: a small lit platform where cargo waits.
	var pad := MeshInstance3D.new()
	var pad_mesh := CylinderMesh.new()
	pad_mesh.top_radius = 6.0
	pad_mesh.bottom_radius = 6.0
	pad_mesh.height = 0.6
	pad.mesh = pad_mesh
	pad.position = HOME_POS + Vector3(0, -1.2, 0)
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.3, 0.35, 0.4)
	pad_mat.metallic = 0.6
	pad_mat.roughness = 0.4
	pad_mat.emission_enabled = true
	pad_mat.emission = Color(0.1, 0.6, 0.9)
	pad_mat.emission_energy_multiplier = 0.4
	pad.material_override = pad_mat
	add_child(pad)
	# Cargo crates waiting on the home pad.
	_spawn_crate(Vector3(-3, -0.2, 2), Color(0.95, 0.6, 0.15), "BOX")
	_spawn_crate(Vector3(3, -0.2, 2), Color(0.3, 0.8, 0.95), "FROZEN")


func _spawn_crate(pos: Vector3, color: Color, _kind: String) -> void:
	var crate := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.6, 1.6, 1.6)
	crate.mesh = mesh
	crate.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.3
	mat.roughness = 0.5
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.25
	crate.material_override = mat
	add_child(crate)


func _build_asteroids() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in 10:
		var rock := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(1.2, 2.6)
		mesh.height = mesh.radius * 2.0
		mesh.radial_segments = 7
		mesh.rings = 4
		rock.mesh = mesh
		rock.position = Vector3(rng.randf_range(-35, 35), rng.randf_range(-12, 12), rng.randf_range(-100, -20))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45, 0.42, 0.4)
		mat.roughness = 0.95
		rock.material_override = mat
		add_child(rock)
		asteroids.append({"node": rock, "radius": mesh.radius})


func _build_ship() -> void:
	ship = ParcelShip.new()
	ship.position = HOME_POS + Vector3(0, 1.5, 8)
	add_child(ship)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.current = true
	add_child(camera)


# ---------------------------------------------------------------- UI

func _panel_style(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = 10
	s.corner_radius_top_right = 10
	s.corner_radius_bottom_left = 10
	s.corner_radius_bottom_right = 10
	s.border_color = Color(0.2, 0.7, 0.9, 0.8)
	s.set_border_width_all(1)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


func _make_label(text: String, size: int, color: Color = Color(0.9, 0.95, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _make_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_stylebox_override("normal", _panel_style(Color(0.08, 0.25, 0.35, 0.95)))
	b.add_theme_stylebox_override("hover", _panel_style(Color(0.12, 0.4, 0.55, 0.95)))
	b.add_theme_stylebox_override("pressed", _panel_style(Color(0.2, 0.55, 0.7, 0.95)))
	b.add_theme_color_override("font_color", Color(0.95, 1.0, 1.0))
	return b


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	# --- HUD ---
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.05, 0.1, 0.75)))
	hud.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 24)
	top.add_child(top_row)
	timer_label = _make_label("⏱ 5:00", 26, Color(0.6, 0.95, 1.0))
	top_row.add_child(timer_label)
	score_label = _make_label("점수 0", 20)
	top_row.add_child(score_label)
	objective_label = _make_label("목표: 화물 적재 (E)", 20, Color(1.0, 0.85, 0.4))
	top_row.add_child(objective_label)
	oxygen_label = _make_label("산소 100%", 18, Color(0.7, 1.0, 0.8))
	top_row.add_child(oxygen_label)
	dock_label = _make_label("", 18, Color(0.5, 0.9, 1.0))
	top_row.add_child(dock_label)
	# Cargo grid (bottom-left).
	var cargo_panel := PanelContainer.new()
	cargo_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	cargo_panel.position = Vector2(16, -170)
	cargo_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.05, 0.1, 0.8)))
	hud.add_child(cargo_panel)
	var cargo_v := VBoxContainer.new()
	cargo_panel.add_child(cargo_v)
	cargo_v.add_child(_make_label("화물 적재 2×3", 16, Color(0.6, 0.95, 1.0)))
	cargo_grid = GridContainer.new()
	cargo_grid.columns = 3
	cargo_v.add_child(cargo_grid)
	for i in 6:
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(52, 36)
		slot.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.1, 0.16, 0.9)))
		var lab := _make_label("·", 16)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(lab)
		cargo_grid.add_child(slot)
		cargo_slot_labels.append(lab)
	# Interior modules (bottom-right): cockpit / cargo bay / engine room.
	var int_panel := PanelContainer.new()
	int_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	int_panel.position = Vector2(-330, -150)
	int_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.05, 0.1, 0.8)))
	hud.add_child(int_panel)
	var int_v := VBoxContainer.new()
	int_panel.add_child(int_v)
	int_v.add_child(_make_label("정거장 내부 모듈", 16, Color(0.6, 0.95, 1.0)))
	interior_label = _make_label("조종실: 정상\n화물칸: 정상\n엔진실: 정상", 16)
	int_v.add_child(interior_label)
	# Warning / event banners (center).
	warning_label = _make_label("", 22, Color(1.0, 0.5, 0.3))
	warning_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	warning_label.position = Vector2(-200, 90)
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(warning_label)
	event_label = _make_label("", 20, Color(1.0, 0.8, 0.3))
	event_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	event_label.position = Vector2(-250, 130)
	event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(event_label)
	# Controls hint (bottom-center).
	var hint := _make_label("WASD 이동 · Shift 가속 · Space 정지 · 마우스 카메라 · E 상호작용 · F 산소 밸브 · G 비상 정지 · P 일시정지", 14, Color(0.7, 0.8, 0.9, 0.9))
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-360, -36)
	hud.add_child(hint)
	# --- Title screen ---
	title_panel = PanelContainer.new()
	title_panel.set_anchors_preset(Control.PRESET_CENTER)
	title_panel.custom_minimum_size = Vector2(560, 0)
	title_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.06, 0.12, 0.96)))
	ui.add_child(title_panel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 10)
	title_panel.add_child(tv)
	tv.add_child(_make_label("★ 별빛 소포선 ★", 38, Color(0.6, 0.95, 1.0)))
	tv.add_child(_make_label("STARLIGHT PARCEL SHIP — 5분 우주 배달", 18, Color(1.0, 0.85, 0.4)))
	tv.add_child(_make_label("정거장 사이를 오가는 소포선 선장이 되어 화물을 싣고 도킹하세요.\n0.3배속 슬로모션으로 천천히, 완벽하게 도킹해 보세요.", 16))
	var btn_std := _make_button("▶ 표준 미션 시작 (화물 2개 · 5분)")
	btn_std.pressed.connect(_on_start.bind(false))
	tv.add_child(btn_std)
	var btn_light := _make_button("▶ 가벼운 미션 시작 (화물 1개 · 약 3분)")
	btn_light.pressed.connect(_on_start.bind(true))
	tv.add_child(btn_light)
	tv.add_child(_make_label("WASD 이동 · Shift 가속 · Space 정지 · 마우스 카메라\nE 적재/하역 · F 산소 밸브 · G 비상 정지 · P 일시정지", 14, Color(0.75, 0.85, 0.95)))
	# --- Pause ---
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.06, 0.12, 0.96)))
	ui.add_child(pause_panel)
	var pv := VBoxContainer.new()
	pause_panel.add_child(pv)
	pv.add_child(_make_label("일시정지", 30))
	var btn_resume := _make_button("계속하기 (P)")
	btn_resume.pressed.connect(_on_resume)
	pv.add_child(btn_resume)
	var btn_restart := _make_button("처음부터 다시")
	btn_restart.pressed.connect(_on_restart)
	pv.add_child(btn_restart)
	# --- End screen ---
	end_panel = PanelContainer.new()
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.custom_minimum_size = Vector2(520, 0)
	end_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.06, 0.12, 0.96)))
	ui.add_child(end_panel)
	var ev := VBoxContainer.new()
	end_panel.add_child(ev)
	end_title_label = _make_label("", 32, Color(0.6, 0.95, 1.0))
	ev.add_child(end_title_label)
	end_detail_label = _make_label("", 18)
	ev.add_child(end_detail_label)
	var btn_again := _make_button("한 번 더 하기 (R)")
	btn_again.pressed.connect(_on_restart)
	ev.add_child(btn_again)
	var btn_title := _make_button("타이틀로 돌아가기")
	btn_title.pressed.connect(func() -> void: _set_state(State.TITLE))
	ev.add_child(btn_title)


func _set_state(new_state: int) -> void:
	state = new_state
	title_panel.visible = state == State.TITLE
	hud.visible = state == State.PLAYING or state == State.PAUSED
	pause_panel.visible = state == State.PAUSED
	end_panel.visible = state == State.COMPLETE or state == State.TIMEOUT
	get_tree().paused = state == State.PAUSED
	if state == State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if state == State.TITLE:
		Engine.time_scale = 1.0
		ship.position = HOME_POS + Vector3(0, 1.5, 8)
		ship.velocity = Vector3.ZERO


func _on_start(light: bool) -> void:
	light_mission = light
	cargo_needed = 1 if light else 2
	_reset_mission()
	_set_state(State.PLAYING)


func _on_resume() -> void:
	if state == State.PAUSED:
		_set_state(State.PLAYING)


func _on_restart() -> void:
	_reset_mission()
	_set_state(State.PLAYING)


func _reset_mission() -> void:
	time_left = MISSION_TIME
	elapsed = 0.0
	score = 0
	docking_accuracy = 0.0
	cargo_intact = 100.0
	oxygen = 100.0
	cargo_loaded = 0
	cargo_slots.clear()
	for i in 6:
		cargo_slots.append({"type": "", "intact": 100.0})
	phase = Phase.LOAD
	shake_meter = 0.0
	slow_mo = false
	Engine.time_scale = 1.0
	active_event = ""
	event_timer = 0.0
	comms_blackout = false
	event_queue = ["oxygen_leak", "cargo_shake", "comms_blackout"]
	event_queue.shuffle()
	ship.position = HOME_POS + Vector3(0, 1.5, 8)
	ship.velocity = Vector3.ZERO
	ship.heading = 0.0
	camera_yaw = 0.0
	_update_cargo_grid()
	_update_objective()


# ---------------------------------------------------------------- gameplay

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		if state == State.PLAYING:
			_set_state(State.PAUSED)
		elif state == State.PAUSED:
			_set_state(State.PLAYING)
		return
	if event is InputEventMouseMotion and state == State.PLAYING:
		var mm := event as InputEventMouseMotion
		camera_yaw -= mm.relative.x * 0.0035
		camera_pitch = clampf(camera_pitch - mm.relative.y * 0.003, -1.1, 0.5)
	if state == State.PLAYING and event.is_action_pressed("interact"):
		_try_interact()
	if state == State.PLAYING and event.is_action_pressed("oxygen_valve"):
		_use_oxygen_valve()
	if state == State.PLAYING and event.is_action_pressed("emergency_stop"):
		_use_emergency_stop()
	if (state == State.COMPLETE or state == State.TIMEOUT) and event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and k.keycode == KEY_R:
			_on_restart()


func _try_interact() -> void:
	if interact_cooldown > 0.0:
		return
	interact_cooldown = 0.4
	if phase == Phase.LOAD:
		if ship.position.distance_to(HOME_POS) < 14.0 and cargo_loaded < cargo_needed:
			var kind := "BOX" if cargo_loaded == 0 else "FROZEN"
			for i in 6:
				if cargo_slots[i]["type"] == "":
					cargo_slots[i] = {"type": kind, "intact": 100.0}
					break
			cargo_loaded += 1
			audio.play_load()
			_update_cargo_grid()
			if cargo_loaded >= cargo_needed:
				phase = Phase.FLY
				_update_objective()
	elif phase == Phase.DOCK or phase == Phase.UNLOAD:
		var dock_world: Vector3 = station.position + station.dock_position
		if ship.position.distance_to(dock_world) < DOCK_SUCCESS_DIST + 1.5 and ship.speed() < 2.0:
			_unload_and_finish()
		else:
			warning_label.text = "도킹이 아직 안 됐어요 — 도킹 포트에 천천히 접근하세요"


func _use_oxygen_valve() -> void:
	if active_event == "oxygen_leak":
		oxygen = minf(100.0, oxygen + 45.0)
		_resolve_event("산소 밸브를 열었어요 — 산소가 회복되고 있어요")
		audio.play_load()
	else:
		oxygen = minf(100.0, oxygen + 5.0)


func _use_emergency_stop() -> void:
	ship.stop_all()
	shake_meter = 0.0
	score = maxi(0, score - 20)
	audio.play_emergency()
	warning_label.text = "비상 정지! 속도 0 — 점수 -20"
	if active_event == "cargo_shake":
		_resolve_event("비상 정지로 화물 흔들림을 멈췄어요")


func _unload_and_finish() -> void:
	phase = Phase.DONE
	audio.play_unload()
	_finish_mission(true)


func _finish_mission(success: bool) -> void:
	Engine.time_scale = 1.0
	var time_bonus := int(time_left) * 10
	var intact_bonus := int(cargo_intact)
	var dock_bonus := int(docking_accuracy * 100.0)
	score = time_bonus + intact_bonus + dock_bonus
	if success:
		_set_state(State.COMPLETE)
		end_title_label.text = "★ 배달 완료! ★"
		end_detail_label.text = "남은 시간 보너스: %d\n화물 온전도: %.0f%% (+%d)\n도킹 정확도: %.0f%% (+%d)\n\n총점: %d" % [time_bonus, cargo_intact, intact_bonus, docking_accuracy * 100.0, dock_bonus, score]
	else:
		_set_state(State.TIMEOUT)
		end_title_label.text = "시간 초과"
		end_detail_label.text = "5분이 지났어요. 점수만 기록됩니다.\n화물 온전도: %.0f%%\n도킹 정확도: %.0f%%\n\n총점: %d" % [cargo_intact, docking_accuracy * 100.0, score]


func _trigger_event(kind: String) -> void:
	active_event = kind
	event_timer = 12.0
	audio.play_alert()
	match kind:
		"oxygen_leak":
			event_label.text = "⚠ 선원 사건: 산소 누출! F 키로 산소 밸브를 여세요"
			interior_label.text = "조종실: 정상\n화물칸: 정상\n엔진실: ⚠ 산소 누출"
		"cargo_shake":
			event_label.text = "⚠ 선원 사건: 화물 흔들림! 속도를 줄이거나 G 비상 정지"
			interior_label.text = "조종실: 정상\n화물칸: ⚠ 흔들림\n엔진실: 정상"
		"comms_blackout":
			event_label.text = "⚠ 선원 사건: 통신 두절! 12초간 경고가 안 보여요"
			comms_blackout = true
			interior_label.text = "조종실: ⚠ 통신 두절\n화물칸: 정상\n엔진실: 정상"


func _resolve_event(msg: String) -> void:
	active_event = ""
	event_timer = 0.0
	comms_blackout = false
	event_label.text = msg
	interior_label.text = "조종실: 정상\n화물칸: 정상\n엔진실: 정상"


func _update_objective() -> void:
	match phase:
		Phase.LOAD:
			objective_label.text = "목표: 화물 적재 (E) — %d/%d" % [cargo_loaded, cargo_needed]
		Phase.FLY:
			objective_label.text = "목표: 정거장으로 비행 — 도킹 포트(파란 빛)를 향해"
		Phase.DOCK:
			objective_label.text = "목표: 0.3배속 도킹 — 천천히, 정확하게"
		Phase.UNLOAD:
			objective_label.text = "목표: 도킹 완료! E 키로 하역"
		Phase.DONE:
			objective_label.text = "배달 완료!"


func _update_cargo_grid() -> void:
	for i in 6:
		var lab: Label = cargo_slot_labels[i]
		if i < cargo_slots.size() and cargo_slots[i]["type"] != "":
			var t: String = cargo_slots[i]["type"]
			lab.text = "📦" if t == "BOX" else "❄"
			lab.add_theme_color_override("font_color", Color(1.0, 0.7, 0.2) if t == "BOX" else Color(0.4, 0.9, 1.0))
		else:
			lab.text = "·"
			lab.add_theme_color_override("font_color", Color(0.5, 0.6, 0.7))


# ---------------------------------------------------------------- per-frame

func _process(delta: float) -> void:
	# Title-screen camera: slow orbit around the ship.
	if state == State.TITLE:
		var a := Time.get_ticks_msec() / 1000.0 * 0.15
		camera.position = ship.position + Vector3(sin(a) * 18.0, 6.0, cos(a) * 18.0)
		camera.look_at(ship.position, Vector3.UP)
		return
	if state != State.PLAYING:
		return
	# Timer runs on real time, not slow-mo time: _process delta is scaled by
	# Engine.time_scale, so divide it back out for the mission clock.
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	elapsed += real_delta
	time_left -= real_delta
	interact_cooldown = maxf(0.0, interact_cooldown - delta)
	if time_left <= 0.0:
		time_left = 0.0
		_finish_mission(false)
		return
	# Scheduled crew events.
	if event_queue.size() > 0 and elapsed > 45.0 * (3 - event_queue.size() + 1) * 0.6:
		_trigger_event(event_queue.pop_front())
	if active_event != "":
		event_timer -= delta
		if active_event == "oxygen_leak":
			oxygen = maxf(0.0, oxygen - delta * 3.0)
			if oxygen <= 0.0:
				cargo_intact = maxf(0.0, cargo_intact - delta * 2.0)
		if active_event == "cargo_shake":
			shake_meter = minf(100.0, shake_meter + delta * 12.0)
		if event_timer <= 0.0:
			_resolve_event("사건이 지나갔어요")
	# Movement.
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	ship.heading = camera_yaw
	# Slow-mo + magnet near the dock.
	var dock_world: Vector3 = station.position + station.dock_position
	var dist_to_dock := ship.position.distance_to(dock_world)
	var in_dock_range := dist_to_dock < DOCK_RANGE and phase != Phase.LOAD
	slow_mo = in_dock_range
	var slow_factor := 0.3 if slow_mo else 1.0
	if slow_mo:
		Engine.time_scale = 0.3
		# Magnet guide: gently pull toward the dock axis.
		var to_dock := dock_world - ship.position
		var pull := to_dock.normalized() * 2.2 * delta
		ship.position += pull
		dock_label.text = "🧲 자석 가이드 · 0.3배속 · 거리 %.1fm" % dist_to_dock
		if phase == Phase.FLY:
			phase = Phase.DOCK
			_update_objective()
	else:
		Engine.time_scale = 1.0
		dock_label.text = ""
	ship.update_movement(delta, input_dir, Input.is_action_pressed("boost"), Input.is_action_pressed("brake"), slow_factor)
	# Cargo shake: fast / hard turns shake cargo; severe shaking damages it.
	var spd := ship.speed()
	if spd > 18.0:
		shake_meter = minf(100.0, shake_meter + delta * 10.0)
	elif spd < 8.0:
		shake_meter = maxf(0.0, shake_meter - delta * 15.0)
	ship.shake_amount = shake_meter / 100.0
	if shake_meter > 70.0 and cargo_loaded > 0:
		cargo_intact = maxf(0.0, cargo_intact - delta * 4.0)
		if not comms_blackout:
			warning_label.text = "⚠ 화물이 심하게 흔들려요! 파손 위험 — 속도를 줄이세요"
		if randf() < delta * 0.5:
			audio.play_damage()
	elif shake_meter > 35.0:
		if not comms_blackout:
			warning_label.text = "화물이 흔들리고 있어요"
	else:
		if not comms_blackout and active_event == "":
			warning_label.text = ""
	# Docking success check.
	if phase == Phase.DOCK and dist_to_dock < DOCK_SUCCESS_DIST and spd < 2.5:
		var lateral := Vector2(ship.position.x - dock_world.x, ship.position.y - dock_world.y).length()
		docking_accuracy = clampf(1.0 - lateral / 3.0, 0.0, 1.0)
		phase = Phase.UNLOAD
		audio.play_dock()
		_update_objective()
	# Asteroid collisions.
	for a in asteroids:
		var node: MeshInstance3D = a["node"]
		var r: float = a["radius"]
		if ship.position.distance_to(node.position) < r + 2.0:
			ship.velocity = -ship.velocity * 0.4
			ship.position += (ship.position - node.position).normalized() * 1.5
			cargo_intact = maxf(0.0, cargo_intact - 5.0)
			shake_meter = minf(100.0, shake_meter + 25.0)
			audio.play_damage()
			warning_label.text = "소행성 충돌! 화물 -5%"
	# Out-of-bounds safety: keep the ship in the play volume.
	if ship.position.length() > 220.0:
		ship.position = ship.position.normalized() * 220.0
		ship.velocity *= 0.5
	# Camera follow (third person, orbit).
	var cam_offset := Vector3(sin(camera_yaw), 0, cos(camera_yaw)) * cam_dist
	cam_offset.y = -sin(camera_pitch) * cam_dist * 0.8 + 4.0
	camera.position = ship.position + cam_offset
	camera.look_at(ship.position + Vector3(0, 1.0, 0), Vector3.UP)
	audio.set_engine_level(clampf(spd / 26.0, 0.0, 1.0))
	# HUD.
	var mins := int(time_left) / 60
	var secs := int(time_left) % 60
	timer_label.text = "⏱ %d:%02d" % [mins, secs]
	if time_left < 60.0:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.3))
	else:
		timer_label.add_theme_color_override("font_color", Color(0.6, 0.95, 1.0))
	score_label.text = "점수 %d · 화물 %.0f%%" % [score, cargo_intact]
	oxygen_label.text = "산소 %.0f%%" % oxygen
	if comms_blackout:
		warning_label.text = ""
	_update_objective()

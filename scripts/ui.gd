class_name GameUI
extends CanvasLayer
## GameUI — title / board / HUD / results / shop screens, Galmuri theme.

var game: MainGame
var font: Font
var font_bold: Font

const NAVY := Color(0.04, 0.06, 0.12, 0.92)
const NAVY_LIGHT := Color(0.09, 0.13, 0.22, 0.95)
const MINT := Color(0.35, 0.95, 0.8)
const CREAM := Color(1.0, 0.92, 0.75)
const ORANGE := Color(1.0, 0.7, 0.35)
const TEXT := Color(0.92, 0.95, 1.0)

var screens := {}
var hud_timer: Label
var hud_score: Label
var hud_combo: Label
var hud_objective: Label
var hud_dock: Label
var hud_hint: Label
var hud_flash: Label
var cargo_grid: GridContainer
var pause_panel: Control
var results_panel: Control
var board_panel: Control
var shop_panel: Control
var title_panel: Control
var records_panel: Control

func build(g: MainGame) -> void:
	game = g
	font = load("res://assets/fonts/Galmuri11.ttf")
	font_bold = load("res://assets/fonts/Galmuri11-Bold.ttf")
	_build_title()
	_build_board()
	_build_hud()
	_build_results()
	_build_shop()
	_build_records()
	_build_pause()

# ---------------------------------------------------------------- helpers

func _stylebox(bg: Color, border := MINT, radius := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _label(text: String, size: int, color := TEXT, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_bold if bold else font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _button(text: String, size := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font_bold)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_stylebox_override("normal", _stylebox(NAVY_LIGHT))
	b.add_theme_stylebox_override("hover", _stylebox(Color(0.14, 0.3, 0.32)))
	b.add_theme_stylebox_override("pressed", _stylebox(Color(0.2, 0.45, 0.45)))
	b.custom_minimum_size = Vector2(220, 48)
	b.pressed.connect(func(): game.audio.play_sfx("click"))
	return b

func _panel(anchor := Control.PRESET_CENTER) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(anchor)
	p.add_theme_stylebox_override("panel", _stylebox(NAVY))
	return p

func _fullscreen() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	return c

# ---------------------------------------------------------------- screens

func _build_title() -> void:
	title_panel = _fullscreen()
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position -= Vector2(160, 140)
	v.add_theme_constant_override("separation", 14)
	title_panel.add_child(v)
	var logo := _label("STAR POST", 56, CREAM, true)
	v.add_child(logo)
	var sub := _label("별빛 소포선 — 우주 배달 아케이드", 20, MINT)
	v.add_child(sub)
	v.add_child(_label(" ", 8))
	var b_start := _button("배달 시작")
	b_start.pressed.connect(func(): game._set_state(MainGame.State.BOARD))
	v.add_child(b_start)
	var b_shop := _button("상점")
	b_shop.pressed.connect(func(): game._set_state(MainGame.State.SHOP))
	v.add_child(b_shop)
	var b_rec := _button("기록")
	b_rec.pressed.connect(_show_records)
	v.add_child(b_rec)
	screens["title"] = title_panel

func _build_board() -> void:
	board_panel = _fullscreen()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	board_panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)
	screens["board"] = board_panel

func _refresh_board() -> void:
	var v: VBoxContainer = (board_panel.get_child(0) as ScrollContainer).get_child(0)
	for c in v.get_children():
		c.queue_free()
	var head := _label("배송 의뢰 게시판", 32, CREAM, true)
	v.add_child(head)
	var credits := _label("보유 크레딧: %d" % int(SaveGame.data["credits"]), 18, MINT)
	v.add_child(credits)
	for c in ContractsData.CONTRACTS:
		if not SaveGame.data["tutorial_done"] and c["id"] in ["c3", "c4", "c5", "c6"]:
			continue
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _stylebox(NAVY_LIGHT))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var cargo_icons := ""
		for kind in c["cargo"]:
			cargo_icons += "[" + ContractsData.CARGO_INFO[kind]["icon"] + "] "
		info.add_child(_label("%s  %s" % [c["title"], "★".repeat(c["stars"])], 20, TEXT, true))
		info.add_child(_label("%s → %s   %s" % [
			ContractsData.STATIONS["home"]["name"], ContractsData.STATIONS[c["to"]]["name"], cargo_icons], 16, MINT))
		var best := int((SaveGame.data["best_scores"] as Dictionary).get(ContractsData.contract_route_key(c), 0))
		info.add_child(_label("보상 %d cr  ·  제한 %d초  ·  최고 %d" % [c["reward"], c["time"], best], 14, CREAM))
		var b := _button("수락", 18)
		b.custom_minimum_size = Vector2(120, 56)
		var cc: Dictionary = c
		b.pressed.connect(func(): game.audio.play_sfx("confirm"); game.start_contract(cc))
		row.add_child(b)
		v.add_child(card)
	var back := _button("돌아가기", 16)
	back.pressed.connect(func(): game._set_state(MainGame.State.TITLE))
	v.add_child(back)

func _build_hud() -> void:
	var hud := _fullscreen()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_stylebox_override("panel", _stylebox(Color(0.03, 0.05, 0.1, 0.8)))
	hud.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	top.add_child(row)
	hud_timer = _label("TIME 5:00", 24, MINT, true)
	row.add_child(hud_timer)
	hud_score = _label("", 18, CREAM)
	row.add_child(hud_score)
	hud_objective = _label("", 18, ORANGE)
	row.add_child(hud_objective)
	hud_combo = _label("", 18, Color(1.0, 0.85, 0.4), true)
	row.add_child(hud_combo)
	hud_dock = _label("", 16, MINT)
	row.add_child(hud_dock)
	hud_precision = _label("", 16, Color(1.0, 0.85, 0.4), true)
	row.add_child(hud_precision)
	# Cargo grid.
	var cargo_panel := PanelContainer.new()
	cargo_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	cargo_panel.position = Vector2(16, -120)
	cargo_panel.add_theme_stylebox_override("panel", _stylebox(Color(0.03, 0.05, 0.1, 0.8)))
	hud.add_child(cargo_panel)
	cargo_grid = GridContainer.new()
	cargo_grid.columns = 3
	cargo_panel.add_child(cargo_grid)
	# Hint + flash.
	hud_hint = _label("", 16, CREAM)
	hud_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hud_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_hint.position = Vector2(0, -48)
	hud.add_child(hud_hint)
	hud_flash = _label("", 24, ORANGE, true)
	hud_flash.set_anchors_preset(Control.PRESET_CENTER)
	hud_flash.position -= Vector2(180, 120)
	hud.add_child(hud_flash)
	screens["hud"] = hud

func set_hud_hint(t: String) -> void:
	hud_hint.text = t

func flash_message(t: String, color: Color) -> void:
	hud_flash.text = t
	hud_flash.add_theme_color_override("font_color", color)
	var tween := create_tween()
	hud_flash.modulate.a = 1.0
	tween.tween_interval(1.6)
	tween.tween_property(hud_flash, "modulate:a", 0.0, 0.6)

var hud_precision: Label

func set_precision(on: bool) -> void:
	if hud_precision:
		hud_precision.text = "정밀 모드" if on else ""

func set_dock_distance(d: float) -> void:
	hud_dock.text = "도킹 %dm" % int(d) if d < 60 else ""

func update_hud(time_left: float, combo: int) -> void:
	var t := maxi(int(time_left), 0)
	hud_timer.text = "TIME %d:%02d" % [t / 60, t % 60]
	hud_timer.add_theme_color_override("font_color",
		Color(1.0, 0.5, 0.4) if t < 30 else MINT)
	hud_score.text = "크레딧 %d" % int(SaveGame.data["credits"])
	hud_combo.text = "COMBO x%d" % combo if combo > 1 else ""
	if game.contract:
		hud_objective.text = "목표: %s 도킹" % ContractsData.STATIONS[game.contract["to"]]["name"]

func _build_results() -> void:
	results_panel = _fullscreen()
	screens["results"] = results_panel

func show_results(c: Dictionary, g: String, result: Dictionary, combo: int, new_best: bool) -> void:
	_clear(results_panel)
	var p := _panel()
	results_panel.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var grade_color := Color(1.0, 0.85, 0.3) if g in ["S+", "S"] else (MINT if g == "A" else TEXT)
	var title := "퍼펙트 도킹!" if g == "S+" else "배달 완료"
	v.add_child(_label(title, 22, CREAM, true))
	v.add_child(_label(g, 64, grade_color, true))
	var rows := [
		["기본 보상", "+%d" % c["reward"]],
		["등급 배율", "x%.1f" % result["mult"]],
		["콤보 배율", "x%.1f" % result["combo_mult"]],
	]
	if result["bonus"] > 0:
		rows.append(["보너스", "+%d" % result["bonus"]])
	if result["penalty"] > 0:
		rows.append(["손상 감점", "-%d" % result["penalty"]])
	for r in rows:
		v.add_child(_label("%s  %s" % [r[0], r[1]], 18, TEXT))
	v.add_child(_label("합계 %d cr%s" % [result["total"], "  신기록!" if new_best else ""], 24, ORANGE, true))
	v.add_child(_label("현재 콤보 x%d" % combo, 16, MINT))
	var b_next := _button("다음 의뢰")
	b_next.pressed.connect(func(): game._set_state(MainGame.State.BOARD))
	v.add_child(b_next)
	var b_retry := _button("재도전", 16)
	b_retry.pressed.connect(func(): game.start_contract(c))
	v.add_child(b_retry)

func show_fail() -> void:
	_clear(results_panel)
	var p := _panel()
	results_panel.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(_label("시간 초과", 36, Color(1.0, 0.5, 0.4), true))
	v.add_child(_label("배달에 실패했습니다. 다시 도전해 보세요!", 18, TEXT))
	var b := _button("게시판으로")
	b.pressed.connect(func(): game._set_state(MainGame.State.BOARD))
	v.add_child(b)

func _build_shop() -> void:
	shop_panel = _fullscreen()
	screens["shop"] = shop_panel

func _refresh_shop() -> void:
	_clear(shop_panel)
	var p := _panel(Control.PRESET_CENTER)
	shop_panel.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(_label("상점", 32, CREAM, true))
	v.add_child(_label("보유 크레딧: %d" % int(SaveGame.data["credits"]), 18, MINT))
	var items := [
		{"key": "engine", "name": "엔진 업그레이드", "costs": [800, 1800], "desc": "최고 속도 +4/단계"},
		{"key": "rack", "name": "적재랙 확장", "costs": [700], "desc": "화물 슬롯 +2"},
		{"key": "dock", "name": "도킹 보조", "costs": [900, 1600], "desc": "자석 범위 +8m/단계"},
	]
	for item in items:
		var lvl: int = SaveGame.upgrade_level(item["key"])
		var maxed: bool = lvl >= (item["costs"] as Array).size()
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		var txt := "%s Lv.%d — %s" % [item["name"], lvl, item["desc"]]
		row.add_child(_label(txt, 16, TEXT))
		var b := _button("MAX" if maxed else "%d cr" % item["costs"][lvl], 16)
		b.custom_minimum_size = Vector2(130, 40)
		b.disabled = maxed
		var k: String = item["key"]
		var cost: int = 0 if maxed else int(item["costs"][lvl])
		b.pressed.connect(func():
			if SaveGame.buy_upgrade(k, cost):
				game.audio.play_sfx("confirm")
				game._apply_upgrades()
				_refresh_shop()
			else:
				flash_message("크레딧이 부족합니다", Color(1.0, 0.5, 0.4)))
		row.add_child(b)
	for skin_id in ["sunset", "mint"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		var owned: bool = SaveGame.own_skin(skin_id)
		row.add_child(_label("기체 스킨: %s" % ("선셋 오렌지" if skin_id == "sunset" else "민트 스페셜"), 16, TEXT))
		var b := _button("적용" if owned else "600 cr", 16)
		b.custom_minimum_size = Vector2(130, 40)
		var sid: String = skin_id
		b.pressed.connect(func():
			if owned or SaveGame.buy_skin(sid, 600):
				SaveGame.data["active_skin"] = sid
				SaveGame.save_game()
				game.ship.apply_skin(sid)
				game.audio.play_sfx("confirm")
				_refresh_shop()
			else:
				flash_message("크레딧이 부족합니다", Color(1.0, 0.5, 0.4)))
		row.add_child(b)
	var back := _button("돌아가기", 16)
	back.pressed.connect(func(): game._set_state(MainGame.State.TITLE))
	v.add_child(back)

func _build_records() -> void:
	records_panel = _fullscreen()
	screens["records"] = records_panel

func _show_records() -> void:
	_clear(records_panel)
	var p := _panel()
	records_panel.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(_label("최고 기록", 32, CREAM, true))
	v.add_child(_label("최고 콤보: x%d" % int(SaveGame.data["best_combo"]), 18, MINT))
	var best: Dictionary = SaveGame.data["best_scores"]
	if best.is_empty():
		v.add_child(_label("아직 기록이 없습니다", 16, TEXT))
	else:
		for key in best.keys():
			var dest: String = key.split(">")[1]
			v.add_child(_label("%s 행: %d cr" % [ContractsData.STATIONS[dest]["name"], int(best[key])], 16, TEXT))
	var back := _button("돌아가기", 16)
	back.pressed.connect(func():
		records_panel.hide()
		title_panel.show())
	v.add_child(back)
	for s in screens.values():
		s.hide()
	records_panel.show()

func _build_pause() -> void:
	pause_panel = _fullscreen()
	pause_panel.hide()
	var p := _panel()
	pause_panel.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(_label("일시정지", 32, CREAM, true))
	var b := _button("계속하기")
	b.pressed.connect(func(): game._toggle_pause())
	v.add_child(b)
	var b2 := _button("그만두기", 16)
	b2.pressed.connect(func():
		game.paused = false
		Engine.time_scale = 1.0
		pause_panel.hide()
		game._set_state(MainGame.State.TITLE))
	v.add_child(b2)

func set_paused(on: bool) -> void:
	pause_panel.visible = on

func _clear(c: Control) -> void:
	for ch in c.get_children():
		ch.queue_free()

func show_screen(s: int) -> void:
	for scr in screens.values():
		scr.hide()
	match s:
		MainGame.State.TITLE:
			title_panel.show()
		MainGame.State.BOARD:
			_refresh_board()
			board_panel.show()
		MainGame.State.FLY:
			screens["hud"].show()
		MainGame.State.RESULTS:
			results_panel.show()
		MainGame.State.SHOP:
			_refresh_shop()
			shop_panel.show()

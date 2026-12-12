extends Node
## SaveGame — persistent save via localStorage (web) with user:// fallback.
## Schema: {credits, best_scores, best_combo, upgrades, skins, active_skin, tutorial_done}

const SAVE_PATH := "user://starlight_save.json"
const LS_KEY := "starlight_parcel_ship_save"

var data: Dictionary = {
	"credits": 0,
	"best_scores": {},      # route_key -> best score
	"best_combo": 0,
	"upgrades": {"engine": 0, "rack": 0, "dock": 0},
	"skins": [],
	"active_skin": "",
	"tutorial_done": false,
}

func _ready() -> void:
	load_game()

func load_game() -> void:
	var raw := ""
	if OS.has_feature("web"):
		raw = JavaScriptBridge.eval(
			"localStorage.getItem('%s') || ''" % LS_KEY, true) as String
	else:
		if FileAccess.file_exists(SAVE_PATH):
			raw = FileAccess.get_file_as_string(SAVE_PATH)
	if raw.is_empty():
		return
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		for k in parsed.keys():
			data[k] = parsed[k]

func save_game() -> void:
	var raw := JSON.stringify(data)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(
			"localStorage.setItem('%s', %s)" % [LS_KEY, JSON.stringify(raw)], true)
	else:
		var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if f:
			f.store_string(raw)
			f.close()

func add_credits(amount: int) -> void:
	data["credits"] = int(data["credits"]) + amount
	save_game()

func spend_credits(amount: int) -> bool:
	if int(data["credits"]) < amount:
		return false
	data["credits"] = int(data["credits"]) - amount
	save_game()
	return true

func record_score(route_key: String, score: int) -> bool:
	var best: Dictionary = data["best_scores"]
	if score > int(best.get(route_key, 0)):
		best[route_key] = score
		save_game()
		return true
	return false

func record_combo(combo: int) -> void:
	if combo > int(data["best_combo"]):
		data["best_combo"] = combo
		save_game()

func upgrade_level(key: String) -> int:
	return int((data["upgrades"] as Dictionary).get(key, 0))

func buy_upgrade(key: String, cost: int) -> bool:
	if not spend_credits(cost):
		return false
	data["upgrades"][key] = upgrade_level(key) + 1
	save_game()
	return true

func own_skin(skin_id: String) -> bool:
	return skin_id in (data["skins"] as Array)

func buy_skin(skin_id: String, cost: int) -> bool:
	if own_skin(skin_id) or not spend_credits(cost):
		return false
	(data["skins"] as Array).append(skin_id)
	save_game()
	return true

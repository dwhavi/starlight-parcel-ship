class_name ContractsData
extends Node
## Contracts — zone-1 contract data, cargo types, scoring.
## Pure data/logic; no scene access. Main drives it.

enum CargoKind { BOX, FRESH, FRAGILE, BIG, VALUABLE }

const CARGO_INFO := {
	CargoKind.BOX: {"name": "일반 상자", "slots": 1, "icon": "일반", "color": Color(0.95, 0.75, 0.35)},
	CargoKind.FRESH: {"name": "신선 화물", "slots": 1, "icon": "신선", "color": Color(0.4, 0.85, 0.95)},
	CargoKind.FRAGILE: {"name": "파손 주의", "slots": 1, "icon": "파손", "color": Color(0.9, 0.4, 0.5)},
	CargoKind.BIG: {"name": "대형 화물", "slots": 2, "icon": "대형", "color": Color(0.7, 0.55, 0.35)},
	CargoKind.VALUABLE: {"name": "귀중품", "slots": 1, "icon": "귀중", "color": Color(0.75, 0.6, 1.0)},
}

const STATIONS := {
	"home": {"name": "스타 포스트 본부", "pos": Vector3(0, 0, 0)},
	"terra": {"name": "테라노바 정거장", "pos": Vector3(0, 0, -140)},
	"luna": {"name": "루나링 정거장", "pos": Vector3(90, 12, -230)},
}

# id, from, to, cargo kinds, base reward, time limit (s), stars, hint (tutorial)
const CONTRACTS := [
	{"id": "t1", "to": "terra", "cargo": [CargoKind.BOX], "reward": 100, "time": 300, "stars": 1,
		"title": "처음 가는 배달", "hint": "W 전진 추력, A/D 회전, Shift 부스트, Space 제동. 목표 정거장까지 가 보세요."},
	{"id": "t2", "to": "terra", "cargo": [CargoKind.BOX], "reward": 120, "time": 300, "stars": 1,
		"title": "도킹 연습", "hint": "도킹 포트 28m 안에서 0.3배속이 켜집니다. 천천히 중심에 맞춰 보세요."},
	{"id": "t3", "to": "terra", "cargo": [CargoKind.FRAGILE], "reward": 160, "time": 300, "stars": 2,
		"title": "유리 조각상", "hint": "파손 주의 화물은 급격한 조작에 약합니다. 부드럽게 운전하세요."},
	{"id": "c1", "to": "terra", "cargo": [CargoKind.BOX, CargoKind.BOX], "reward": 180, "time": 280, "stars": 2,
		"title": "이중 배달", "hint": ""},
	{"id": "c2", "to": "terra", "cargo": [CargoKind.FRESH], "reward": 200, "time": 200, "stars": 2,
		"title": "아이스크림 대란", "hint": ""},
	{"id": "c3", "to": "luna", "cargo": [CargoKind.BOX], "reward": 240, "time": 320, "stars": 2,
		"title": "루나링 첫 배달", "hint": ""},
	{"id": "c4", "to": "terra", "cargo": [CargoKind.BIG], "reward": 280, "time": 300, "stars": 3,
		"title": "대형 발전기", "hint": ""},
	{"id": "c5", "to": "luna", "cargo": [CargoKind.FRESH, CargoKind.FRAGILE], "reward": 340, "time": 300, "stars": 3,
		"title": "연구소 급식", "hint": ""},
	{"id": "c6", "to": "luna", "cargo": [CargoKind.VALUABLE], "reward": 420, "time": 320, "stars": 4,
		"title": "박물관 유물", "hint": ""},
	{"id": "c7", "to": "luna", "cargo": [CargoKind.BIG, CargoKind.FRAGILE], "reward": 480, "time": 340, "stars": 5,
		"title": "정밀 망원경", "hint": ""},
]

const GRADE_MULT := {"S": 2.0, "A": 1.5, "B": 1.2, "C": 1.0}
const PERFECT_BONUS := 200
const COMBO_STEP := 0.1
const COMBO_CAP := 2.0

static func contract_route_key(c: Dictionary) -> String:
	return "home>%s" % c["to"]

static func combo_multiplier(combo: int) -> float:
	return minf(1.0 + COMBO_STEP * combo, COMBO_CAP)

static func grade(perfect: bool, contacts: int, speed: float, offset: float) -> String:
	if contacts == 0 and speed < 2.2 and offset < 0.6:
		return "S+"
	if contacts == 0 and speed < 2.2 and offset < 1.2:
		return "S"
	if contacts <= 1 and speed < 3.5 and offset < 2.5:
		return "A"
	if offset < 4.0:
		return "B"
	return "C"

static func grade_is_good(g: String) -> bool:
	return g in ["S+", "S", "A"]

static func compute_score(c: Dictionary, g: String, combo: int, damaged: int, fresh_on_time: bool) -> Dictionary:
	var base: int = c["reward"]
	var mult: float = GRADE_MULT.get("S" if g == "S+" else g, 1.0)
	var combo_mult := combo_multiplier(combo)
	var bonus := 0
	if g == "S+":
		bonus += PERFECT_BONUS
	if fresh_on_time:
		bonus += int(base * 0.5)
	var penalty := int(base * 0.2) * damaged
	var total := int(base * mult * combo_mult) + bonus - penalty
	return {"total": maxi(total, 0), "mult": mult, "combo_mult": combo_mult,
		"bonus": bonus, "penalty": penalty}

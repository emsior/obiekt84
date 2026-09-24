## Stan domenowy symulacji — jedyne źródło prawdy.
##
## Scene Tree nie przechowuje żadnej z tych wartości. Warstwa prezentacji czyta
## wyłącznie snapshot i nigdy nie zapisuje niczego z powrotem.
##
## Strażnicy i intruzi są listami w kolejności ID (`guard_01`, `guard_02`…,
## `intruder_01`…). Ta kolejność jest kolejnością przetwarzania w każdej fazie
## ticka i kolejnością bloków w reprezentacji kanonicznej (E4a).
class_name SimulationState
extends RefCounted

const OUTCOME_NONE := "NONE"
const OUTCOME_INTRUDER_DETECTED := "INTRUDER_DETECTED"
const OUTCOME_INTRUDER_SUCCESS := "INTRUDER_SUCCESS"
const OUTCOME_TICK_LIMIT := "TICK_LIMIT"

var tick: int
var outcome: String

var grid: Grid
var guards: Array[GuardFsm] = []
var intruders: Array[IntruderScript] = []

var camera_id: String
var camera_position: Vector2i
var camera_facing: Vector2i
var camera_range: int

var max_ticks: int


func _init(scenario: ScenarioL0) -> void:
	grid = Grid.new(scenario.grid_width, scenario.grid_height)
	var intruder_count := scenario.intruder_count()
	for i in range(scenario.guard_count()):
		var record := scenario.guard_record(i)
		var waypoints: Array[Vector2i] = []
		waypoints.assign(record["waypoints"])
		guards.append(GuardFsm.new(
			ScenarioL0.guard_id(i),
			record["start"],
			record["facing"],
			waypoints,
			record["view_range"],
			intruder_count))
	for i in range(intruder_count):
		intruders.append(IntruderScript.new(ScenarioL0.intruder_id(i), scenario.intruder_route_at(i)))
	camera_id = ScenarioL0.CAMERA_ID
	camera_position = scenario.camera_position
	camera_facing = scenario.camera_facing
	camera_range = scenario.camera_range
	max_ticks = scenario.max_ticks
	reset()


func reset() -> void:
	tick = 0
	outcome = OUTCOME_NONE
	for guard: GuardFsm in guards:
		guard.reset()
	for intruder: IntruderScript in intruders:
		intruder.reset()


func is_finished() -> bool:
	return outcome != OUTCOME_NONE


## Pełny snapshot dla warstwy prezentacji i testów.
## Zwracany słownik jest kopią — widok nie może przez niego zmienić stanu.
##
## Klucze `guard_*` i `intruder_*` opisują aktora nr 1 — tak jak przed E4a, więc
## prezentacja działa bez zmian. Wszyscy aktorzy są w listach `guards` i `intruders`.
func to_snapshot() -> Dictionary:
	var guard := guards[0]
	var intruder := intruders[0]
	var guard_list: Array[Dictionary] = []
	for each: GuardFsm in guards:
		guard_list.append(_guard_snapshot(each))
	var intruder_list: Array[Dictionary] = []
	for each: IntruderScript in intruders:
		intruder_list.append(_intruder_snapshot(each))
	return {
		"tick": tick,
		"max_ticks": max_ticks,
		"outcome": outcome,
		"grid_size": grid.size(),
		"guard_id": guard.id,
		"guard_state": guard.state,
		"guard_position": guard.position,
		"guard_facing": guard.facing,
		"guard_view_range": guard.view_range,
		"guard_waypoint_index": guard.waypoint_index,
		"guard_visible_streak": guard.visible_streak,
		"guard_resume_point": guard.resume_point,
		"guard_waypoints": guard.get_waypoints(),
		"intruder_id": intruder.id,
		"intruder_state": intruder.state,
		"intruder_position": intruder.position,
		"intruder_route_index": intruder.route_index,
		"intruder_route": intruder.get_route(),
		# Tylko w snapshocie dla prezentacji, nie w `to_canonical()`: namierzenie
		# wynika jednoznacznie z wpisu MARKED w logu, a nowe pole kanoniczne
		# zmieniłoby [FINAL_STATE] wszystkich zatwierdzonych golden logów.
		"intruder_marked": intruder.marked,
		"camera_id": camera_id,
		"camera_position": camera_position,
		"camera_facing": camera_facing,
		"camera_range": camera_range,
		"guards": guard_list,
		"intruders": intruder_list,
	}


func _guard_snapshot(guard: GuardFsm) -> Dictionary:
	return {
		"id": guard.id,
		"state": guard.state,
		"position": guard.position,
		"facing": guard.facing,
		"view_range": guard.view_range,
		"waypoint_index": guard.waypoint_index,
		"visible_streaks": guard.visible_streaks.duplicate(),
		"resume_point": guard.resume_point,
		"waypoints": guard.get_waypoints(),
	}


func _intruder_snapshot(intruder: IntruderScript) -> Dictionary:
	return {
		"id": intruder.id,
		"state": intruder.state,
		"position": intruder.position,
		"route_index": intruder.route_index,
		"route": intruder.get_route(),
		"marked": intruder.marked,
	}


## Kanoniczna reprezentacja stanu: jawnie zdefiniowana, stała kolejność pól.
## Nie opieramy porównań na domyślnej serializacji Dictionary.
##
## Po nagłówku idzie blok każdego strażnika, potem blok każdego intruza (po ID),
## na końcu kamera. `guard_visible_streak` to liczniki per intruz rozdzielone
## przecinkiem. Dla scenariusza 1+1 wynik jest bajt w bajt taki jak przed E4a.
func to_canonical() -> String:
	var lines := PackedStringArray([
		"tick=%d" % tick,
		"outcome=%s" % outcome,
		"grid_size=%s" % _cell(grid.size()),
	])
	for guard: GuardFsm in guards:
		var streaks := PackedStringArray()
		for streak: int in guard.visible_streaks:
			streaks.append(str(streak))
		lines.append_array(PackedStringArray([
			"guard_id=%s" % guard.id,
			"guard_state=%s" % guard.state,
			"guard_position=%s" % _cell(guard.position),
			"guard_facing=%s" % _cell(guard.facing),
			"guard_waypoint_index=%d" % guard.waypoint_index,
			"guard_visible_streak=%s" % ",".join(streaks),
			"guard_resume_point=%s" % _cell(guard.resume_point),
		]))
	for intruder: IntruderScript in intruders:
		lines.append_array(PackedStringArray([
			"intruder_id=%s" % intruder.id,
			"intruder_state=%s" % intruder.state,
			"intruder_position=%s" % _cell(intruder.position),
			"intruder_route_index=%d" % intruder.route_index,
		]))
	lines.append_array(PackedStringArray([
		"camera_id=%s" % camera_id,
		"camera_position=%s" % _cell(camera_position),
		"camera_facing=%s" % _cell(camera_facing),
		"camera_range=%d" % camera_range,
	]))
	return "\n".join(lines)


## Nazwy pól snapshotu w kanonicznej kolejności dla scenariusza 1+1 — używane
## przez testy do wskazania pierwszego różniącego się pola. Przy większej
## liczbie aktorów bloki `guard_*` i `intruder_*` powtarzają się po ID.
static func canonical_field_names() -> PackedStringArray:
	return PackedStringArray([
		"tick", "outcome", "grid_size",
		"guard_id", "guard_state", "guard_position", "guard_facing",
		"guard_waypoint_index", "guard_visible_streak", "guard_resume_point",
		"intruder_id", "intruder_state", "intruder_position", "intruder_route_index",
		"camera_id", "camera_position", "camera_facing", "camera_range",
	])


static func _cell(value: Vector2i) -> String:
	return "%d,%d" % [value.x, value.y]

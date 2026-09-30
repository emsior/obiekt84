## Poziom 3 „Finał” (I3) sprawdzony na prawdziwym rdzeniu.
##
## Źródłem jest plik `levels/final.json`; rozwiązania to jawne zmiany scenariusza
## wczytanego z pliku — te same, które gracz zrobi w edytorze (przesunięcie węzła,
## start podąża za węzłem 0, przestawienie kamery). Liczby policzyła najpierw
## niezależna replika reguł (`docs/DECISIONS.md`, I3); ten plik pilnuje ich na silniku.
##
## Lekcja poziomu: dwóch strażników, trzech intruzów. Strażnik po alarmie jest
## zajęty, więc jeden strażnik musi zatrzymać dwóch intruzów w tym samym ticku —
## jedyny wyjątek od reguły „zajęty po alarmie” (E4a, D4 b). Kamera pomaga:
## namierzonego intruza wystarczy zobaczyć przez jeden tick.
##
## Czysty test rdzenia: zero node'ów, zero sceny, zero inputu, zero czasu.
extends GdUnitTestSuite

const FINAL_LEVEL := "res://levels/final.json"
const DEFAULT_FIXTURE := "res://tests/fixtures/final_default_golden_log.txt"
const SOLUTION_FIXTURE := "res://tests/fixtures/final_solution_golden_log.txt"
const HARD_TICK_LIMIT := 500
const RUN_COUNT := 50
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## R1: węzeł 1 strażnika 1 o dwie komórki w lewo — podwójne zatrzymanie bez kamery.
const R1_CELL := Vector2i(8, 9)
## „Prawie dobre”: ten sam węzeł na (9,8) — strażnik 1 łapie tylko intruza 1.
const NEAR_MISS_CELL := Vector2i(9, 8)
## Kamera nad południowym dojściem do skrzyżowania.
const MARKING_CAMERA_POSITION := Vector2i(12, 12)
const MARKING_CAMERA_FACING := Vector2i.RIGHT

## Przestrzeń planów policzona na replice i sprawdzana tu dokładnie.
const EXPECTED_CAMERA_CONFIGS := 1280
const EXPECTED_SINGLE_MOVES := 3184
const EXPECTED_SINGLE_MOVE_WINS := 67
## Wygrane wg (strażnik, węzeł): S1 W1..W4, S2 W1..W4.
const EXPECTED_WINS_PER_WAYPOINT: Array[int] = [5, 16, 23, 23, 0, 0, 0, 0]


var _base: ScenarioL0


func before() -> void:
	var result := LevelData.parse(FileAccess.get_file_as_string(FINAL_LEVEL))
	_base = result["scenario"]


func _level() -> ScenarioL0:
	assert_object(_base).append_failure_message("plik finalu nie przeszedl parsera").is_not_null()
	return _base.duplicate_data()


## Przesuwa węzeł [param waypoint] strażnika [param guard] (0 = guard_01);
## start podąża za węzłem 0, jak w edytorze planu.
func _move(scenario: ScenarioL0, guard: int, waypoint: int, cell: Vector2i) -> ScenarioL0:
	if guard == 0:
		scenario.guard_waypoints[waypoint] = cell
		scenario.guard_start = scenario.guard_waypoints[0]
	else:
		var record: Dictionary = scenario.extra_guards[guard - 1]
		var waypoints: Array[Vector2i] = record["waypoints"]
		waypoints[waypoint] = cell
		record["start"] = waypoints[0]
	return scenario


func _with_marking_camera(scenario: ScenarioL0) -> ScenarioL0:
	scenario.camera_position = MARKING_CAMERA_POSITION
	scenario.camera_facing = MARKING_CAMERA_FACING
	return scenario


func _near_miss() -> ScenarioL0:
	return _move(_level(), 0, 0, NEAR_MISS_CELL)


func _run(scenario: ScenarioL0) -> Simulation:
	var problems := scenario.validate()
	assert_array(problems).append_failure_message("plan ma problemy: %s" % str(problems)).is_empty()
	var simulation := Simulation.new()
	simulation.initialize(scenario)
	var steps := 0
	while not simulation.is_finished() and steps < HARD_TICK_LIMIT:
		simulation.step()
		steps += 1
	return simulation


## Wynik bez asercji — do przeglądów wyczerpujących.
func _outcome(scenario: ScenarioL0) -> String:
	var simulation := Simulation.new()
	simulation.initialize(scenario)
	var steps := 0
	while not simulation.is_finished() and steps < HARD_TICK_LIMIT:
		simulation.step()
		steps += 1
	return simulation.get_outcome()


func _intruder_states(simulation: Simulation) -> Array[String]:
	var states: Array[String] = []
	for intruder: Dictionary in simulation.get_state_snapshot()["intruders"]:
		states.append(String(intruder["state"]))
	return states


func _lines_at(simulation: Simulation, tick: int) -> Array:
	var lines: Array = []
	for line: String in simulation.get_canonical_log().split("\n"):
		if line.begins_with("%d|" % tick):
			lines.append(line)
	return lines


func _golden_text(simulation: Simulation) -> String:
	return "[EVENT_LOG]\n" + simulation.get_canonical_log() \
		+ "\n[FINAL_STATE]\n" + simulation.get_canonical_snapshot() + "\n"


func _read(path: String) -> String:
	var text := FileAccess.get_file_as_string(path)
	assert_int(FileAccess.get_open_error()).append_failure_message("brak %s" % path).is_equal(OK)
	return text.replace("\r\n", "\n")


# === plan domyślny =============================================================

## Strażnik 1 łapie intruza 2 za wcześnie (tick 18) i jest zajęty, gdy intruz 1
## dochodzi do skrzyżowania; strażnik 2 łapie intruza 3 w 21; intruz 1 u celu w 25.
func test_default_plan_loses_because_guard_one_stops_the_pair_too_early() -> void:
	var simulation := _run(_level())
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_SUCCESS)
	assert_int(simulation.get_tick()).is_equal(25)
	assert_array(_intruder_states(simulation)).is_equal([
		IntruderScript.STATE_SUCCESS, IntruderScript.STATE_DETECTED, IntruderScript.STATE_DETECTED])
	assert_array(_lines_at(simulation, 18)).is_equal([
		"18|guard_01|ALARM|intruder_visible_consecutive_ticks",
		"18|intruder_02|DETECTED|guard_alarm",
	])
	assert_str(_golden_text(simulation)).is_equal(_read(DEFAULT_FIXTURE))


# === rozwiązania i „prawie dobre” ==============================================

## R1: strażnik 1 zatrzymuje intruza 1 i intruza 2 w tym samym ticku, strażnik 2
## intruza 3 — wszyscy trzej w ticku 21, bez kamery.
func test_r1_one_guard_stops_two_intruders_in_one_tick() -> void:
	var simulation := _run(_move(_level(), 0, 0, R1_CELL))
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_DETECTED)
	assert_int(simulation.get_tick()).is_equal(21)
	assert_array(_lines_at(simulation, 21)).is_equal([
		"21|guard_01|ALARM|intruder_visible_consecutive_ticks",
		"21|guard_02|ALARM|intruder_visible_consecutive_ticks",
		"21|intruder_01|DETECTED|guard_alarm",
		"21|intruder_02|DETECTED|guard_alarm",
		"21|intruder_03|DETECTED|guard_alarm",
		"21|simulation|FINISHED|intruder_detected",
	])


## „Prawie dobre”: strażnik 1 łapie w ticku 20 tylko intruza 1; intruz 2 dochodzi
## do celu w 26 — ostatnim ticku swojej trasy.
func test_near_miss_stops_one_of_the_pair_and_loses_late() -> void:
	var simulation := _run(_near_miss())
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_SUCCESS)
	assert_int(simulation.get_tick()).is_equal(26)
	assert_array(_intruder_states(simulation)).is_equal([
		IntruderScript.STATE_DETECTED, IntruderScript.STATE_SUCCESS, IntruderScript.STATE_DETECTED])
	assert_array(_lines_at(simulation, 20)).is_equal([
		"20|guard_02|WAYPOINT_REACHED|waypoint_1",
		"20|guard_01|ALARM|intruder_visible_consecutive_ticks",
		"20|guard_02|SUSPICION|intruder_visible",
		"20|intruder_01|DETECTED|guard_alarm",
	])


## R2: ten sam patrol z kamerą nad południowym dojściem. Intruz 2 jest namierzony,
## więc w ticku 20 strażnik 1 zatrzymuje go razem z intruzem 1.
func test_r2_camera_turns_the_near_miss_into_a_double_stop() -> void:
	var simulation := _run(_with_marking_camera(_near_miss()))
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_DETECTED)
	assert_int(simulation.get_tick()).is_equal(21)
	assert_array(_lines_at(simulation, 16)).is_equal(["16|camera_01|MARKED|intruder_in_camera_fov:intruder_02"])
	assert_array(_lines_at(simulation, 20)).is_equal([
		"20|guard_02|WAYPOINT_REACHED|waypoint_1",
		"20|guard_01|ALARM|intruder_visible_consecutive_ticks",
		"20|guard_02|SUSPICION|intruder_visible",
		"20|intruder_01|DETECTED|guard_alarm",
		"20|intruder_02|DETECTED|guard_alarm",
	])
	assert_str(_golden_text(simulation)).is_equal(_read(SOLUTION_FIXTURE))


## Ta sama kamera bez zmiany patroli nie wystarcza: strażnik 1 łapie intruza 2
## jeszcze wcześniej, a intruz 1 ucieka.
func test_marking_camera_alone_does_not_fix_the_default_plan() -> void:
	var simulation := _run(_with_marking_camera(_level()))
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_SUCCESS)
	assert_int(simulation.get_tick()).is_equal(25)


# === przestrzeń planów (wyczerpująco) ==========================================

func test_camera_alone_never_wins_with_default_patrols() -> void:
	var configs := 0
	var wins: Array[String] = []
	for x in range(_base.grid_width):
		for y in range(_base.grid_height):
			for facing: Vector2i in DIRECTIONS:
				var scenario := _level()
				scenario.camera_position = Vector2i(x, y)
				scenario.camera_facing = facing
				if not scenario.is_valid():
					continue
				configs += 1
				if _outcome(scenario) == SimulationState.OUTCOME_INTRUDER_DETECTED:
					wins.append("%s %s" % [str(scenario.camera_position), str(facing)])
	assert_int(configs) \
		.append_failure_message("zmienila sie przestrzen ustawien kamery") \
		.is_equal(EXPECTED_CAMERA_CONFIGS)
	assert_array(wins) \
		.append_failure_message("sama kamera wygrywa bez zmiany patroli") \
		.is_empty()


## Każde przesunięcie jednego węzła jednego strażnika na dowolną komórkę
## (plany odrzucane przez `validate()` pomijamy): 67 z 3184 wygrywa.
func test_single_waypoint_moves_win_ratio() -> void:
	var plans := 0
	var wins := 0
	var wins_per_waypoint: Array[int] = []
	for guard in range(2):
		var patrol: Array = _level().guard_record(guard)["waypoints"]
		for waypoint in range(4):
			var waypoint_wins := 0
			for x in range(_base.grid_width):
				for y in range(_base.grid_height):
					var cell := Vector2i(x, y)
					if cell == patrol[waypoint]:
						continue
					var scenario := _move(_level(), guard, waypoint, cell)
					if not scenario.is_valid():
						continue
					plans += 1
					if _outcome(scenario) == SimulationState.OUTCOME_INTRUDER_DETECTED:
						waypoint_wins += 1
			wins += waypoint_wins
			wins_per_waypoint.append(waypoint_wins)
	assert_int(plans).is_equal(EXPECTED_SINGLE_MOVES)
	assert_int(wins).is_equal(EXPECTED_SINGLE_MOVE_WINS)
	assert_array(wins_per_waypoint).is_equal(EXPECTED_WINS_PER_WAYPOINT)


# === determinizm i fixture'y ===================================================

func test_fifty_independent_runs_of_the_level_are_identical() -> void:
	var reference := _run(_level())
	for run_index in range(1, RUN_COUNT):
		var current := _run(_level())
		assert_str(current.get_canonical_log()) \
			.append_failure_message("przebieg %d: inny log" % run_index) \
			.is_equal(reference.get_canonical_log())
		assert_str(current.get_canonical_snapshot()) \
			.append_failure_message("przebieg %d: inny snapshot" % run_index) \
			.is_equal(reference.get_canonical_snapshot())


func test_level_fixtures_are_well_formed() -> void:
	for path: String in [DEFAULT_FIXTURE, SOLUTION_FIXTURE]:
		var text := FileAccess.get_file_as_string(path)
		assert_bool(text.ends_with("\n") and not text.ends_with("\n\n")) \
			.append_failure_message("%s: dokladnie jeden koncowy znak nowej linii" % path) \
			.is_true()
		assert_str(text).contains("[EVENT_LOG]").contains("[FINAL_STATE]")
		assert_str(text).contains("guard_id=guard_02").contains("intruder_id=intruder_03")
		assert_str(text).contains("|simulation|FINISHED|")

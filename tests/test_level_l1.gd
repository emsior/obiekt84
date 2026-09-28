## Poziom L1 „Synchronizacja” (E4b) sprawdzony na prawdziwym rdzeniu.
##
## Źródłem jest plik `levels/l1_synchronizacja.json`; rozwiązania to jawne zmiany
## scenariusza wczytanego z pliku — te same, które gracz zrobi w edytorze
## (przesunięcie węzła, start podąża za węzłem 0, przestawienie kamery).
## Liczby policzyła najpierw niezależna replika reguł (`docs/DECISIONS.md`, E4b);
## ten plik pilnuje ich na silniku.
##
## Lekcja poziomu: obaj strażnicy zatrzymują tego samego intruza w tym samym
## ticku, a strażnik po alarmie jest zajęty — drugi intruz przechodzi.
##
## Czysty test rdzenia: zero node'ów, zero sceny, zero inputu, zero czasu.
extends GdUnitTestSuite

const SYNC_LEVEL := "res://levels/l1_synchronizacja.json"
const DEFAULT_FIXTURE := "res://tests/fixtures/l1_sync_default_golden_log.txt"
const SOLUTION_FIXTURE := "res://tests/fixtures/l1_sync_solution_golden_log.txt"
const HARD_TICK_LIMIT := 500
const RUN_COUNT := 50
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

## Kamera patrząca na wspólny początek drogi obu intruzów.
const MARKING_CAMERA_POSITION := Vector2i(3, 10)
const MARKING_CAMERA_FACING := Vector2i.DOWN

## Przestrzeń planów policzona na replice i sprawdzana tu dokładnie.
const EXPECTED_CAMERA_CONFIGS := 1396
const EXPECTED_SINGLE_MOVES := 3184
const EXPECTED_SINGLE_MOVE_WINS := 914
## Wygrane wg (strażnik, węzeł): S1 W1..W4, S2 W1..W4.
const EXPECTED_WINS_PER_WAYPOINT: Array[int] = [119, 188, 151, 44, 184, 111, 93, 24]


var _base: ScenarioL0


func before() -> void:
	var result := LevelData.parse(FileAccess.get_file_as_string(SYNC_LEVEL))
	_base = result["scenario"]


func _level() -> ScenarioL0:
	assert_object(_base).append_failure_message("plik L1 nie przeszedl parsera").is_not_null()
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


## Plan „prawie dobry”: węzeł 2 strażnika 2 o komórkę za daleko względem R1.
func _near_miss() -> ScenarioL0:
	return _move(_level(), 1, 1, Vector2i(17, 7))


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

## Obaj strażnicy zatrzymują intruder_01 w 12 ticku i obaj są zajęci —
## intruder_02 dochodzi do celu w 42.
func test_default_plan_loses_because_both_guards_stop_the_first_intruder() -> void:
	var simulation := _run(_level())
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_SUCCESS)
	assert_int(simulation.get_tick()).is_equal(42)
	assert_array(_intruder_states(simulation)).is_equal(
		[IntruderScript.STATE_DETECTED, IntruderScript.STATE_SUCCESS])
	assert_array(_lines_at(simulation, 12)).is_equal([
		"12|guard_01|ALARM|intruder_visible_consecutive_ticks",
		"12|guard_02|ALARM|intruder_visible_consecutive_ticks",
		"12|intruder_01|DETECTED|guard_alarm",
	])
	assert_str(_golden_text(simulation)).is_equal(_read(DEFAULT_FIXTURE))


# === rozwiązania i „prawie dobre” ==============================================

## Trzy różne rozwiązania: dwa przestawiają patrol w czasie o jedną komórkę,
## trzecie łączy „prawie dobry” patrol z kamerą.
func test_reference_solutions_win() -> void:
	var r1 := _move(_level(), 1, 1, Vector2i(17, 8))
	var r2 := _move(_level(), 0, 2, Vector2i(16, 10))
	var r3 := _with_marking_camera(_near_miss())
	var cases: Array = [["R1: S2 W2 (17,8)", r1, 40], ["R2: S1 W3 (16,10)", r2, 27], ["R3: S2 W2 (17,7) + kamera", r3, 36]]
	for case: Array in cases:
		var simulation := _run(case[1])
		assert_str(simulation.get_outcome()) \
			.append_failure_message("%s nie wygrywa" % case[0]) \
			.is_equal(SimulationState.OUTCOME_INTRUDER_DETECTED)
		assert_int(simulation.get_tick()) \
			.append_failure_message("%s: inny tick wygranej" % case[0]) \
			.is_equal(case[2])
		assert_array(_intruder_states(simulation)).is_equal(
			[IntruderScript.STATE_DETECTED, IntruderScript.STATE_DETECTED])


## Strażnik 2 widzi intruder_02 w 36 ticku, gubi go w 37, a intruz dochodzi
## do celu w 42 — o jedną komórkę od R1.
func test_near_miss_loses_on_the_last_tick_after_a_late_sighting() -> void:
	var simulation := _run(_near_miss())
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_SUCCESS)
	assert_int(simulation.get_tick()).is_equal(42)
	assert_array(_intruder_states(simulation)).is_equal(
		[IntruderScript.STATE_DETECTED, IntruderScript.STATE_SUCCESS])
	assert_array(_lines_at(simulation, 36)).is_equal(["36|guard_02|SUSPICION|intruder_visible"])
	assert_array(_lines_at(simulation, 37)).is_equal(["37|guard_02|RETURN|target_lost"])


## Ten sam patrol z kamerą namierzającą: jeden tick widoczności w 36 wystarcza.
func test_camera_turns_the_near_miss_into_a_win_on_the_same_tick() -> void:
	var simulation := _run(_with_marking_camera(_near_miss()))
	assert_array(_lines_at(simulation, 36)).is_equal([
		"36|guard_02|SUSPICION|intruder_visible",
		"36|guard_02|ALARM|intruder_marked_by_camera",
		"36|intruder_02|DETECTED|guard_alarm",
		"36|simulation|FINISHED|intruder_detected",
	])
	assert_str(_golden_text(simulation)).is_equal(_read(SOLUTION_FIXTURE))


## Kamera namierzająca bez zmiany patroli nie naprawia synchronizacji:
## obaj strażnicy dalej łapią tego samego intruza.
func test_marking_camera_alone_does_not_fix_synchronization() -> void:
	var simulation := _run(_with_marking_camera(_level()))
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_SUCCESS)
	assert_int(simulation.get_tick()).is_equal(42)
	assert_array(_lines_at(simulation, 11)).contains([
		"11|guard_01|ALARM|intruder_marked_by_camera",
		"11|guard_02|ALARM|intruder_marked_by_camera",
	])


# === przestrzeń planów (wyczerpująco) ==========================================

## Patrole domyślne × każde dozwolone ustawienie kamery: sama kamera nie wygrywa.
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
## (plany odrzucane przez `validate()` pomijamy): 914 z 3184 wygrywa.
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
		assert_str(text).contains("guard_id=guard_02").contains("intruder_id=intruder_02")
		assert_str(text).contains("|simulation|FINISHED|")

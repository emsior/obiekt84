## Rdzeń dla wielu aktorów (E4a): N strażników × N intruzów.
##
## Dane scenariuszy są zapisane jawnie w tym pliku — rdzeń nie dostał nowej
## fabryki. Reguły (`docs/DECISIONS.md`, 2026-09-24, E4a):
##   * kolejność w każdej fazie ticka = kolejność ID;
##   * strażnik ma jeden stan ciała i licznik widoczności per intruz;
##     `ALARM` jest terminalny — strażnik zatrzymał intruza i jest zajęty;
##   * przegrana, gdy którykolwiek intruz dotrze do celu; wygrana, gdy wszyscy
##     są wykryci; wykrycie wyprzedza sukces tego samego intruza w tym ticku;
##   * `MARKED` przy kilku intruzach ma w powodzie ID namierzonego.
##
## Czysty test rdzenia: zero node'ów, zero sceny, zero inputu, zero czasu.
extends GdUnitTestSuite

const ALL_DETECTED_FIXTURE := "res://tests/fixtures/multi_2x2_all_detected_golden_log.txt"
const ONE_ESCAPES_FIXTURE := "res://tests/fixtures/multi_2x2_one_escapes_golden_log.txt"
const HARD_TICK_LIMIT := 500
const RUN_COUNT := 50


# === scenariusze ===============================================================

func _route(corners: Array[Vector2i]) -> Array[Vector2i]:
	return ScenarioL0._build_route(corners)


## Druga trasa 2×2: górnym korytarzem na wschód, potem w dół.
func _top_route() -> Array[Vector2i]:
	return _route([Vector2i(1, 1), Vector2i(18, 1), Vector2i(18, 9)] as Array[Vector2i])


## Trasa, która czeka w prawym dolnym rogu (tam i z powrotem), a po 40 tickach
## idzie w górę prawą krawędzią — wchodzi w pole widzenia strażnika po jego alarmie.
func _late_route() -> Array[Vector2i]:
	var corners: Array[Vector2i] = [Vector2i(19, 19)]
	for i in range(20):
		corners.append(Vector2i(19, 18))
		corners.append(Vector2i(19, 19))
	corners.append(Vector2i(19, 5))
	return _route(corners)


func _two_by_two(second_guard: Dictionary) -> ScenarioL0:
	var scenario := ScenarioL0.create()
	scenario.extra_guards = [second_guard] as Array[Dictionary]
	scenario.extra_intruder_routes = [_top_route()]
	scenario.camera_facing = Vector2i.UP
	return scenario


## Wygrana: guard_02 zatrzymuje namierzonego intruder_02 w 18 ticku, guard_01
## zatrzymuje intruder_01 w 38.
func _all_detected_scenario() -> ScenarioL0:
	return _two_by_two(ScenarioL0.make_guard(Vector2i(1, 0), Vector2i.RIGHT, 6,
		[Vector2i(1, 0), Vector2i(18, 0), Vector2i(18, 4), Vector2i(1, 4)] as Array[Vector2i]))


## Przegrana: guard_02 łapie intruder_01, a namierzony intruder_02 dochodzi do
## celu w tym samym, 25 ticku.
func _one_escapes_scenario() -> ScenarioL0:
	return _two_by_two(ScenarioL0.make_guard(Vector2i(0, 3), Vector2i.RIGHT, 6,
		[Vector2i(0, 3), Vector2i(2, 3), Vector2i(2, 10), Vector2i(0, 10)] as Array[Vector2i]))


## Jeden strażnik (incydent L0) i drugi intruz, który przechodzi przed nim już
## po jego alarmie.
func _busy_guard_scenario() -> ScenarioL0:
	var scenario := ScenarioL0.create()
	scenario.extra_intruder_routes = [_late_route()]
	return scenario


## Dwóch strażników; guard_02 po 38 ticku ma w polu widzenia wykrytego,
## stojącego intruder_01.
func _detected_in_view_scenario() -> ScenarioL0:
	var scenario := ScenarioL0.create()
	scenario.extra_guards = [ScenarioL0.make_guard(Vector2i(14, 1), Vector2i.RIGHT, 6,
		[Vector2i(14, 1), Vector2i(15, 1), Vector2i(15, 16), Vector2i(14, 16)] as Array[Vector2i])]
	scenario.extra_intruder_routes = [_late_route()]
	return scenario


func _new_simulation(scenario: ScenarioL0) -> Simulation:
	var problems := scenario.validate()
	assert_array(problems).append_failure_message("scenariusz testowy ma problemy: %s" % str(problems)).is_empty()
	var simulation := Simulation.new()
	simulation.initialize(scenario)
	return simulation


func _run(scenario: ScenarioL0) -> Simulation:
	var simulation := _new_simulation(scenario)
	var steps := 0
	while not simulation.is_finished() and steps < HARD_TICK_LIMIT:
		simulation.step()
		steps += 1
	return simulation


func _golden_text(simulation: Simulation) -> String:
	return "[EVENT_LOG]\n" + simulation.get_canonical_log() \
		+ "\n[FINAL_STATE]\n" + simulation.get_canonical_snapshot() + "\n"


func _read(path: String) -> String:
	var text := FileAccess.get_file_as_string(path)
	assert_int(FileAccess.get_open_error()).append_failure_message("brak %s" % path).is_equal(OK)
	return text.replace("\r\n", "\n")


func _lines_at(simulation: Simulation, tick: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for line: String in simulation.get_canonical_log().split("\n"):
		if line.begins_with("%d|" % tick):
			lines.append(line)
	return lines


# === golden logi 2×2 ===========================================================

func test_all_detected_scenario_matches_golden_log() -> void:
	var simulation := _run(_all_detected_scenario())
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_DETECTED)
	assert_int(simulation.get_tick()).is_equal(38)
	assert_str(_golden_text(simulation)).is_equal(_read(ALL_DETECTED_FIXTURE))


func test_one_escapes_scenario_matches_golden_log() -> void:
	var simulation := _run(_one_escapes_scenario())
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_SUCCESS)
	assert_int(simulation.get_tick()).is_equal(25)
	assert_str(_golden_text(simulation)).is_equal(_read(ONE_ESCAPES_FIXTURE))


func test_multi_actor_fixtures_are_well_formed() -> void:
	for path: String in [ALL_DETECTED_FIXTURE, ONE_ESCAPES_FIXTURE]:
		var text := FileAccess.get_file_as_string(path)
		assert_bool(text.ends_with("\n") and not text.ends_with("\n\n")) \
			.append_failure_message("%s: dokladnie jeden koncowy znak nowej linii" % path) \
			.is_true()
		assert_str(text).contains("[EVENT_LOG]").contains("[FINAL_STATE]")
		assert_str(text).contains("guard_id=guard_02").contains("intruder_id=intruder_02")
		assert_str(text).contains("|camera_01|MARKED|intruder_in_camera_fov:intruder_02")


## 50 niezależnych przebiegów 2×2 daje identyczny log i snapshot.
func test_fifty_independent_two_by_two_runs_are_identical() -> void:
	var reference := _run(_all_detected_scenario())
	var reference_log := reference.get_canonical_log()
	var reference_snapshot := reference.get_canonical_snapshot()
	for run_index in range(1, RUN_COUNT):
		var current := _run(_all_detected_scenario())
		assert_str(current.get_canonical_log()) \
			.append_failure_message("przebieg %d: inny log" % run_index) \
			.is_equal(reference_log)
		assert_str(current.get_canonical_snapshot()) \
			.append_failure_message("przebieg %d: inny snapshot" % run_index) \
			.is_equal(reference_snapshot)


# === kolejność i reguła wyniku =================================================

## Zdarzenia z jednego ticka są uporządkowane po ID aktorów.
func test_events_in_one_tick_follow_actor_id_order() -> void:
	var simulation := _run(_all_detected_scenario())
	assert_array(Array(_lines_at(simulation, 1))).is_equal([
		"1|guard_01|WAYPOINT_REACHED|waypoint_0",
		"1|guard_02|WAYPOINT_REACHED|waypoint_0",
		"1|camera_01|MARKED|intruder_in_camera_fov:intruder_02",
	])


## Wykrycie jednego intruza nie kończy nocy, dopóki drugi jest w ruchu.
func test_night_continues_until_every_intruder_is_resolved() -> void:
	var simulation := _new_simulation(_all_detected_scenario())
	for i in range(18):
		simulation.step()
	var snapshot := simulation.get_state_snapshot()
	var intruders: Array = snapshot["intruders"]
	assert_str(String(intruders[1]["state"])).is_equal(IntruderScript.STATE_DETECTED)
	assert_str(String(intruders[0]["state"])).is_equal(IntruderScript.STATE_MOVE)
	assert_bool(simulation.is_finished()) \
		.append_failure_message("noc skonczyla sie mimo intruza w ruchu") \
		.is_false()


## Wykrycie intruder_01 i sukces intruder_02 w tym samym ticku to przegrana.
func test_detection_and_escape_in_same_tick_is_a_loss() -> void:
	var simulation := _run(_one_escapes_scenario())
	assert_array(Array(_lines_at(simulation, 25))).is_equal([
		"25|guard_02|ALARM|intruder_visible_consecutive_ticks",
		"25|intruder_01|DETECTED|guard_alarm",
		"25|intruder_02|SUCCESS|route_completed",
		"25|simulation|FINISHED|intruder_success",
	])
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_SUCCESS)


## Dwóch strażników alarmuje w tym samym ticku na tego samego intruza: obaj są
## zajęci, wpis DETECTED jest jeden, kolejność guard_01 → guard_02 → intruz.
func test_two_guards_alarm_on_one_intruder_in_same_tick() -> void:
	var scenario := ScenarioL0.create()
	scenario.extra_guards = [scenario.guard_record(0)] as Array[Dictionary]
	var simulation := _run(scenario)
	assert_array(Array(_lines_at(simulation, 38))).is_equal([
		"38|guard_01|ALARM|intruder_visible_consecutive_ticks",
		"38|guard_02|ALARM|intruder_visible_consecutive_ticks",
		"38|intruder_01|DETECTED|guard_alarm",
		"38|simulation|FINISHED|intruder_detected",
	])


## Jeden strażnik wykrywa w jednym ticku wszystkich intruzów, którzy osiągnęli
## próg — to jedyny wyjątek od reguły „zajęty po alarmie”.
func test_one_guard_detects_two_intruders_in_same_tick() -> void:
	var scenario := ScenarioL0.create()
	scenario.extra_intruder_routes = [scenario.intruder_route.duplicate()]
	var simulation := _run(scenario)
	assert_array(Array(_lines_at(simulation, 38))).is_equal([
		"38|guard_01|ALARM|intruder_visible_consecutive_ticks",
		"38|intruder_01|DETECTED|guard_alarm",
		"38|intruder_02|DETECTED|guard_alarm",
		"38|simulation|FINISHED|intruder_detected",
	])


## Strażnik w ALARM jest zajęty: widzi drugiego intruza, ale go nie wykrywa.
func test_guard_in_alarm_does_not_detect_another_intruder() -> void:
	var simulation := _new_simulation(_busy_guard_scenario())
	var seen_while_busy := 0
	var steps := 0
	while not simulation.is_finished() and steps < HARD_TICK_LIMIT:
		simulation.step()
		steps += 1
		var snapshot := simulation.get_state_snapshot()
		var guard: Dictionary = (snapshot["guards"] as Array)[0]
		var second: Dictionary = (snapshot["intruders"] as Array)[1]
		if String(guard["state"]) == GuardFsm.STATE_ALARM \
				and String(second["state"]) == IntruderScript.STATE_MOVE \
				and FovCalculator.is_target_visible(guard["position"], guard["facing"], int(guard["view_range"]), second["position"]):
			seen_while_busy += 1
	assert_int(seen_while_busy) \
		.append_failure_message("scenariusz nie stawia intruza przed zajetym straznikiem") \
		.is_greater(0)
	assert_str(simulation.get_canonical_log()).not_contains("|intruder_02|DETECTED|")
	assert_str(simulation.get_outcome()).is_equal(SimulationState.OUTCOME_INTRUDER_SUCCESS)
	assert_int(simulation.get_tick()).is_equal(54)


## Wykryty, stojący intruz nie jest już celem — inny strażnik, który go widzi,
## nie przechodzi w SUSPICION.
func test_detected_intruder_in_view_does_not_trigger_suspicion() -> void:
	var simulation := _new_simulation(_detected_in_view_scenario())
	var seen_after_detection := 0
	var steps := 0
	while not simulation.is_finished() and steps < HARD_TICK_LIMIT:
		simulation.step()
		steps += 1
		var snapshot := simulation.get_state_snapshot()
		var watcher: Dictionary = (snapshot["guards"] as Array)[1]
		var first: Dictionary = (snapshot["intruders"] as Array)[0]
		if String(first["state"]) == IntruderScript.STATE_DETECTED \
				and FovCalculator.is_target_visible(watcher["position"], watcher["facing"], int(watcher["view_range"]), first["position"]):
			seen_after_detection += 1
	assert_str(simulation.get_canonical_log()).contains("38|intruder_01|DETECTED|guard_alarm")
	assert_int(seen_after_detection) \
		.append_failure_message("scenariusz nie stawia wykrytego intruza przed guard_02") \
		.is_greater(0)
	assert_str(simulation.get_canonical_log()).not_contains("|guard_02|SUSPICION|")


# === namierzenie i zapis kanoniczny ============================================

## Na każdym ticku: flaga namierzenia intruza ⇔ dokładnie jeden wpis MARKED z jego ID.
func test_marked_flag_matches_one_marked_entry_per_intruder() -> void:
	var simulation := _new_simulation(_all_detected_scenario())
	var steps := 0
	while not simulation.is_finished() and steps < HARD_TICK_LIMIT:
		simulation.step()
		steps += 1
		var log := simulation.get_canonical_log()
		for intruder: Dictionary in simulation.get_state_snapshot()["intruders"]:
			var entries := log.count("|camera_01|MARKED|intruder_in_camera_fov:%s" % String(intruder["id"]))
			assert_int(entries).is_less_equal(1)
			assert_bool(bool(intruder["marked"])) \
				.append_failure_message("tick %d, %s: flaga namierzenia rozni sie od logu" % [
					simulation.get_tick(), String(intruder["id"])]) \
				.is_equal(entries == 1)
	assert_str(simulation.get_canonical_snapshot()).not_contains("marked")


## Liczniki widoczności istnieją od początku — po jednym na intruza.
func test_initial_canonical_snapshot_lists_streaks_per_intruder() -> void:
	var simulation := _new_simulation(_all_detected_scenario())
	var canonical := simulation.get_canonical_snapshot()
	assert_int(canonical.count("guard_visible_streak=0,0")).is_equal(2)
	var lines := canonical.split("\n")
	assert_int(lines.find("guard_id=guard_01")).is_less(lines.find("guard_id=guard_02"))
	assert_int(lines.find("guard_id=guard_02")).is_less(lines.find("intruder_id=intruder_01"))
	assert_int(lines.find("intruder_id=intruder_01")).is_less(lines.find("intruder_id=intruder_02"))

	simulation.reset()
	assert_int(simulation.get_canonical_snapshot().count("guard_visible_streak=0,0")).is_equal(2)


func test_snapshot_lists_every_actor_and_keeps_first_actor_keys() -> void:
	var snapshot := _new_simulation(_all_detected_scenario()).get_state_snapshot()
	var guards: Array = snapshot["guards"]
	var intruders: Array = snapshot["intruders"]
	assert_int(guards.size()).is_equal(2)
	assert_int(intruders.size()).is_equal(2)
	assert_str(String(guards[1]["id"])).is_equal("guard_02")
	assert_str(String(intruders[1]["id"])).is_equal("intruder_02")
	assert_str(String(snapshot["guard_id"])).is_equal("guard_01")
	assert_str(String(snapshot["intruder_id"])).is_equal("intruder_01")


# === FSM strażnika dla wielu intruzów ==========================================

func _guard_for_two() -> GuardFsm:
	return GuardFsm.new("guard_01", Vector2i(10, 4), Vector2i.RIGHT,
		[Vector2i(10, 4), Vector2i(16, 4)] as Array[Vector2i], 6, 2)


## Dwóch intruzów na zmianę w polu widzenia: żaden nie ma dwóch kolejnych
## ticków, więc nie ma alarmu.
func test_alternating_intruders_do_not_raise_alarm() -> void:
	var guard := _guard_for_two()
	var none: Array[bool] = [false, false]
	for pattern: Array in [[true, false], [false, true], [true, false], [false, true]]:
		var sees: Array[bool] = []
		sees.assign(pattern)
		var result := guard.update_state_multi(sees, none)
		assert_array(result["detected"]).is_empty()
	assert_str(guard.state).is_equal(GuardFsm.STATE_SUSPICION)
	assert_array(guard.visible_streaks).is_equal([0, 1])


func test_one_guard_detects_both_marked_intruders_in_one_tick() -> void:
	var guard := _guard_for_two()
	var result := guard.update_state_multi([true, true] as Array[bool], [true, true] as Array[bool])
	assert_array(result["detected"]).is_equal([0, 1])
	assert_str(guard.state).is_equal(GuardFsm.STATE_ALARM)


## ALARM zamraża liczniki: brak przejść i brak kolejnych wykryć.
func test_alarm_freezes_streaks_and_blocks_further_detection() -> void:
	var guard := _guard_for_two()
	guard.update_state_multi([true, false] as Array[bool], [true, false] as Array[bool])
	assert_str(guard.state).is_equal(GuardFsm.STATE_ALARM)
	var frozen := guard.visible_streaks.duplicate()
	var result := guard.update_state_multi([false, true] as Array[bool], [false, true] as Array[bool])
	assert_array(result["transitions"]).is_empty()
	assert_array(result["detected"]).is_empty()
	assert_array(guard.visible_streaks).is_equal(frozen)


# === dane dodatkowych aktorów ==================================================

func _problems(scenario: ScenarioL0) -> String:
	return "; ".join(scenario.validate())


func test_extra_guard_record_shape_is_validated() -> void:
	var missing := ScenarioL0.create()
	var record := ScenarioL0.make_guard(Vector2i(1, 0), Vector2i.RIGHT, 6, [Vector2i(1, 0)] as Array[Vector2i])
	record.erase("view_range")
	missing.extra_guards = [record] as Array[Dictionary]
	assert_str(_problems(missing)).contains("extra_guards[0]: brak pola 'view_range'")

	var extra_key := ScenarioL0.create()
	var with_extra := ScenarioL0.make_guard(Vector2i(1, 0), Vector2i.RIGHT, 6, [Vector2i(1, 0)] as Array[Vector2i])
	with_extra["speed"] = 2
	extra_key.extra_guards = [with_extra] as Array[Dictionary]
	assert_str(_problems(extra_key)).contains("extra_guards[0]: 1 nadmiarowe pole")

	var bad_type := ScenarioL0.create()
	var typed_wrong := ScenarioL0.make_guard(Vector2i(1, 0), Vector2i.RIGHT, 6, [Vector2i(1, 0)] as Array[Vector2i])
	typed_wrong["view_range"] = "6"
	bad_type.extra_guards = [typed_wrong] as Array[Dictionary]
	assert_str(_problems(bad_type)).contains("extra_guards[0]: zły typ pola")


func test_extra_actors_follow_the_same_rules() -> void:
	var scenario := ScenarioL0.create()
	scenario.extra_guards = [ScenarioL0.make_guard(Vector2i(2, 2), Vector2i(1, 1), -1,
		[Vector2i(1, 0), Vector2i(20, 0)] as Array[Vector2i])] as Array[Dictionary]
	var gap: Array[Vector2i] = [Vector2i(5, 5), Vector2i(5, 7)]
	scenario.extra_intruder_routes = [gap]
	var problems := _problems(scenario)
	assert_str(problems).contains("extra_guards[0].facing=(1,1) nie jest kierunkiem kardynalnym")
	assert_str(problems).contains("extra_guards[0].view_range=-1 jest ujemny")
	assert_str(problems).contains("extra_guards[0].waypoints[1]=(20,0) poza siatką")
	assert_str(problems).contains("extra_guards[0].start=(2,2) różni się od extra_guards[0].waypoints[0]=(1,0)")
	assert_str(problems).contains("extra_intruder_routes[0][1]: krok (0,2) to nie jedna komórka w osi")


func test_camera_may_not_stand_on_extra_actors() -> void:
	var on_route := ScenarioL0.create()
	on_route.extra_intruder_routes = [_top_route()]
	on_route.camera_position = Vector2i(4, 1)
	assert_str(_problems(on_route)).contains("stoi na trasie intruza (extra_intruder_routes[0][3])")

	var on_waypoint := _all_detected_scenario()
	on_waypoint.camera_position = Vector2i(18, 4)
	assert_str(_problems(on_waypoint)).contains("stoi na extra_guards[0].waypoints[2]")


## Kopia scenariusza 2×2 ma każde pole równe oryginałowi i własne, głęboko
## skopiowane listy dodatkowych aktorów.
func test_duplicate_data_copies_extra_actors_deeply() -> void:
	var original := _all_detected_scenario()
	var copy := original.duplicate_data()
	for property: Dictionary in original.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var name := String(property["name"])
			assert_bool(copy.get(name) == original.get(name)) \
				.append_failure_message("duplicate_data() nie skopiowalo pola '%s'" % name) \
				.is_true()

	(copy.extra_guards[0]["waypoints"] as Array).append(Vector2i(0, 0))
	(copy.extra_intruder_routes[0] as Array).append(Vector2i(0, 0))
	assert_int((original.extra_guards[0]["waypoints"] as Array).size()).is_equal(4)
	assert_int((original.extra_intruder_routes[0] as Array).size()).is_equal(_top_route().size())

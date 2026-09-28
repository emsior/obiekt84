## Testy poziomu jako danych: parser `LevelData`, pliki `levels/*.json`
## i ładowanie planu domyślnego przez edytor.
##
## Rdzeń (`LevelData.parse`) dostaje tekst — plik czyta test albo prezentacja.
## Zero sceny, zero Timerów, zero inputu, zero czasu rzeczywistego.
extends GdUnitTestSuite

const PUZZLE_LEVEL := "res://levels/puzzle_01.json"
const INCIDENT_LEVEL := "res://levels/l0_incident.json"
const SYNC_LEVEL := "res://levels/l1_synchronizacja.json"
const INCIDENT_FIXTURE := "res://tests/fixtures/l0_incident_golden_log.txt"
const PUZZLE_FIXTURE := "res://tests/fixtures/l0_puzzle_default_golden_log.txt"
const HARD_TICK_LIMIT := 500


func _read(path: String) -> String:
	var text := FileAccess.get_file_as_string(path)
	assert_int(FileAccess.get_open_error()) \
		.append_failure_message("nie mozna odczytac %s" % path) \
		.is_equal(OK)
	return text


## Parsuje plik i wymaga pustej listy problemów.
func _parse_file(path: String) -> ScenarioL0:
	var result := LevelData.parse(_read(path))
	assert_array(result["problems"]) \
		.append_failure_message("%s ma problemy: %s" % [path, str(result["problems"])]) \
		.is_empty()
	return result["scenario"] as ScenarioL0


## Świeży słownik poziomu w formacie v1 do psucia w testach błędów.
## Od E4b `puzzle_01.json` jest w v2 — v1 zostaje w `l0_incident.json`.
func _v1_dict() -> Dictionary:
	return JSON.parse_string(_read(INCIDENT_LEVEL)) as Dictionary


## Świeży słownik poziomu L1 (v2, dwóch strażników, dwóch intruzów) do psucia.
func _v2_dict() -> Dictionary:
	return JSON.parse_string(_read(SYNC_LEVEL)) as Dictionary


## Parsuje zmodyfikowany słownik i wymaga odrzucenia z komunikatem o polu.
func _assert_rejected(data: Variant, expected_fragment: String) -> Array:
	return _assert_text_rejected(JSON.stringify(data), expected_fragment)


func _assert_text_rejected(text: String, expected_fragment: String) -> Array:
	var result := LevelData.parse(text)
	var problems: Array = result["problems"]
	assert_object(result["scenario"]) \
		.append_failure_message("odrzucony poziom nie moze dac scenariusza") \
		.is_null()
	assert_str("; ".join(PackedStringArray(problems))) \
		.append_failure_message("brak komunikatu z '%s'" % expected_fragment) \
		.contains(expected_fragment)
	return problems


func _script_property_names(scenario: ScenarioL0) -> PackedStringArray:
	var names := PackedStringArray()
	for property: Dictionary in scenario.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(String(property["name"]))
	return names


## Każde pole skryptu scenariusza z pliku jest równe polu z fabryki — refleksją,
## więc nowe pole w `ScenarioL0` bez odpowiednika w formacie zapali test.
func _assert_equivalent(from_file: ScenarioL0, from_code: ScenarioL0, label: String) -> void:
	var names := _script_property_names(from_code)
	assert_int(names.size()).is_greater(0)
	for name: String in names:
		assert_bool(from_file.get(name) == from_code.get(name)) \
			.append_failure_message("%s: pole '%s' rozni sie: plik %s, kod %s" % [
				label, name, str(from_file.get(name)), str(from_code.get(name))]) \
			.is_true()


## Kanoniczny zapis przebiegu w formacie fixture'u.
func _golden_text(scenario: ScenarioL0) -> String:
	var simulation := Simulation.new()
	simulation.initialize(scenario)
	var steps := 0
	while not simulation.is_finished() and steps < HARD_TICK_LIMIT:
		simulation.step()
		steps += 1
	return "[EVENT_LOG]\n" + simulation.get_canonical_log() \
		+ "\n[FINAL_STATE]\n" + simulation.get_canonical_snapshot() + "\n"


# === pliki poziomów ============================================================

func test_puzzle_level_file_equals_create_puzzle() -> void:
	_assert_equivalent(_parse_file(PUZZLE_LEVEL), ScenarioL0.create_puzzle(), "puzzle_01.json")


func test_incident_level_file_equals_create() -> void:
	_assert_equivalent(_parse_file(INCIDENT_LEVEL), ScenarioL0.create(), "l0_incident.json")


## Przebieg z pliku daje bajt w bajt zatwierdzony golden log (po normalizacji
## końców wierszy, jak w `tests/test_l0_golden_log.gd`).
func test_incident_level_file_reproduces_golden_log() -> void:
	var expected := _read(INCIDENT_FIXTURE).replace("\r\n", "\n")
	assert_str(_golden_text(_parse_file(INCIDENT_LEVEL))).is_equal(expected)


func test_puzzle_level_file_reproduces_golden_log() -> void:
	var expected := _read(PUZZLE_FIXTURE).replace("\r\n", "\n")
	assert_str(_golden_text(_parse_file(PUZZLE_LEVEL))).is_equal(expected)


## Edytor ładuje plan domyślny tą samą funkcją — i bez awaryjnego powrotu do kodu.
func test_plan_editor_loads_default_level_without_fallback() -> void:
	var result := PlanEditor.load_level_file(PlanEditor.DEFAULT_LEVEL_PATH)
	assert_array(result["problems"]) \
		.append_failure_message("edytor wczytalby plan awaryjny z kodu") \
		.is_empty()
	_assert_equivalent(result["scenario"] as ScenarioL0, ScenarioL0.create_puzzle(), "edytor")


## Każdy poziom z listy gry wczytuje się bez problemów i ma tytuł (E4c).
func test_every_game_level_parses_with_title() -> void:
	assert_str(PlanEditor.DEFAULT_LEVEL_PATH).is_equal(PlanEditor.LEVEL_PATHS[0])
	for path: String in PlanEditor.LEVEL_PATHS:
		var result := PlanEditor.load_level_file(path)
		assert_array(result["problems"]) \
			.append_failure_message("%s ma problemy: %s" % [path, str(result["problems"])]) \
			.is_empty()
		assert_str(String(result["title"])) \
			.append_failure_message("%s nie ma tytulu" % path) \
			.is_not_empty()


## Plik, którego nie da się otworzyć, daje ten sam kształt wyniku co parser.
func test_unreadable_level_file_result_has_parser_keys() -> void:
	var result := PlanEditor.load_level_file("res://levels/nie_ma_takiego.json")
	var keys: Array = result.keys()
	keys.sort()
	assert_array(keys).is_equal(["briefing", "problems", "scenario", "title"])
	assert_str(String(result["title"])).is_empty()


func test_missing_level_file_is_reported() -> void:
	var result := PlanEditor.load_level_file("res://levels/nie_ma_takiego.json")
	assert_object(result["scenario"]).is_null()
	assert_str("; ".join(PackedStringArray(result["problems"]))).contains("nie_ma_takiego.json")


# === odrzucenia: struktura i wartości ==========================================

func test_non_integer_coordinate_is_rejected() -> void:
	var data := _v1_dict()
	data["guard"]["waypoints"][2][0] = 1.5
	_assert_rejected(data, "guard.waypoints[2][0]: 1.5 nie jest liczbą całkowitą")


## Liczba całkowita zapisana jako float (np. 6.0) to wciąż ta sama liczba.
func test_integral_float_is_accepted() -> void:
	var text := _read(PUZZLE_LEVEL).replace("\"view_range\": 6", "\"view_range\": 6.0")
	assert_str(text).contains("6.0")
	var result := LevelData.parse(text)
	assert_array(result["problems"]).is_empty()
	assert_int((result["scenario"] as ScenarioL0).guard_view_range).is_equal(6)


func test_out_of_range_number_is_rejected() -> void:
	var data := _v1_dict()
	data["max_ticks"] = 5000000
	var problems := _assert_rejected(data, "poza zakresem ±1000000")
	assert_str(str(problems[0])).starts_with("max_ticks: ")


func test_missing_field_is_rejected() -> void:
	var data := _v1_dict()
	(data["camera"] as Dictionary).erase("range")
	_assert_rejected(data, "camera: brak pola 'range'")


func test_unknown_field_is_rejected() -> void:
	var data := _v1_dict()
	data["guard"]["speed"] = 2
	_assert_rejected(data, "guard: nieznane pole 'speed'")


## Nieznane klucze są zgłaszane po posortowaniu, nie w kolejności `Dictionary`.
func test_unknown_fields_are_reported_in_sorted_order() -> void:
	var data := _v1_dict()
	data["zeta"] = 1
	data["alpha"] = 1
	var problems := _assert_rejected(data, "nieznane pole")
	var joined := "; ".join(PackedStringArray(problems))
	assert_int(joined.find("'alpha'")).is_less(joined.find("'zeta'"))


func test_unsupported_format_version_is_rejected() -> void:
	var data := _v1_dict()
	data["format_version"] = 3
	_assert_rejected(data, "format_version: 3 nieobsługiwany")


## Kierunek niekardynalny przechodzi strukturę, zatrzymuje go `ScenarioL0.validate()`.
func test_non_cardinal_facing_is_rejected_by_validation() -> void:
	var data := _v1_dict()
	data["guard"]["facing"] = [1, 1]
	_assert_rejected(data, "guard_facing")


func test_empty_text_is_rejected() -> void:
	_assert_text_rejected("", "pusty")
	_assert_text_rejected("   \n", "pusty")


func test_invalid_json_is_rejected() -> void:
	_assert_text_rejected("{ \"grid\": [20, 20", "niepoprawny JSON")


func test_root_must_be_an_object() -> void:
	_assert_text_rejected("[1, 2]", "korzeń: oczekiwano obiektu")


func test_wrong_waypoint_count_is_rejected() -> void:
	var data := _v1_dict()
	(data["guard"]["waypoints"] as Array).pop_back()
	_assert_rejected(data, "guard.waypoints: oczekiwano dokładnie 4 komórek, jest 3")


## Zły typ nigdy nie kończy się błędem skryptu ani cichą konwersją.
func test_wrong_value_types_are_rejected() -> void:
	var as_string := _v1_dict()
	as_string["max_ticks"] = "400"
	_assert_rejected(as_string, "max_ticks: oczekiwano liczby całkowitej")

	var as_bool := _v1_dict()
	as_bool["camera"]["range"] = true
	_assert_rejected(as_bool, "camera.range: oczekiwano liczby całkowitej")

	var as_null := _v1_dict()
	as_null["guard"]["start"] = null
	_assert_rejected(as_null, "guard.start: oczekiwano [x, y]")

	var object_as_list := _v1_dict()
	object_as_list["camera"] = [3, 3]
	_assert_rejected(object_as_list, "camera: oczekiwano obiektu")


func test_wrong_coordinate_count_is_rejected() -> void:
	var one := _v1_dict()
	one["camera"]["position"] = [10]
	_assert_rejected(one, "camera.position: oczekiwano dwóch współrzędnych [x, y], jest 1")

	var three := _v1_dict()
	three["camera"]["position"] = [1, 2, 3]
	_assert_rejected(three, "camera.position: oczekiwano dwóch współrzędnych [x, y], jest 3")


## Skośna para narożników rozwinęłaby się po cichu w zakręt — parser ją odrzuca.
func test_route_corners_off_axis_are_rejected() -> void:
	var data := _v1_dict()
	data["intruder"]["route_corners"] = [[18, 18], [1, 12]]
	_assert_rejected(data, "intruder.route_corners[1]: (18,18) → (1,12) nie leżą w jednej osi")


## Powtórzony narożnik rozwinąłby się w nic — format nie ma postoju (E4b, D4).
func test_repeated_route_corner_is_rejected() -> void:
	var v1 := _v1_dict()
	v1["intruder"]["route_corners"] = [[18, 18], [1, 18], [1, 18], [1, 12], [18, 12]]
	_assert_rejected(v1, "intruder.route_corners[2]: (1,18) powtórzony — odcinek zerowy")

	var v2 := _v2_dict()
	v2["intruders"][1]["route_corners"] = [[9, 19], [9, 19], [0, 19], [0, 14], [10, 14], [10, 5], [19, 5]]
	_assert_rejected(v2, "intruders[1].route_corners[1]: (9,19) powtórzony — odcinek zerowy")


# === wersja formatu =============================================================

## Bez poprawnej wersji nie wiadomo, które pola sprawdzać: dokładnie jeden problem.
func test_format_version_problem_is_the_only_problem() -> void:
	var missing := _v1_dict()
	missing.erase("format_version")
	var cases: Array = [
		[missing, "korzeń: brak pola 'format_version'"],
		[_with(_v1_dict(), "format_version", "1"), "format_version: oczekiwano liczby całkowitej, jest String"],
		[_with(_v1_dict(), "format_version", 1.5), "format_version: 1.5 nie jest liczbą całkowitą"],
		[_with(_v2_dict(), "format_version", 3), "format_version: 3 nieobsługiwany (obsługiwane: 1, 2)"],
	]
	for case: Array in cases:
		var problems := _assert_rejected(case[0], case[1])
		assert_int(problems.size()) \
			.append_failure_message("oczekiwano jednego problemu: %s" % str(problems)) \
			.is_equal(1)


## Każda ścieżka `parse` zwraca te same cztery klucze — prezentacja nie zgaduje kształtu.
func test_every_parse_path_returns_the_same_keys() -> void:
	var broken_v2 := _v2_dict()
	broken_v2["guards"] = []
	var texts: Array[String] = [
		"",
		"{ \"grid\": [20, 20",
		"[1, 2]",
		"{}",
		JSON.stringify(_with(_v1_dict(), "format_version", 3)),
		JSON.stringify(broken_v2),
		_read(INCIDENT_LEVEL),
		_read(SYNC_LEVEL),
	]
	for text: String in texts:
		var keys: Array = LevelData.parse(text).keys()
		keys.sort()
		assert_array(keys) \
			.append_failure_message("inny kształt wyniku dla: %s" % text.left(40)) \
			.is_equal(["briefing", "problems", "scenario", "title"])


func _with(data: Dictionary, key: String, value: Variant) -> Dictionary:
	data[key] = value
	return data


# === format v2 ===================================================================

## Element 0 listy to aktor nr 1, kolejne — `extra_guards` / `extra_intruder_routes`.
func test_sync_level_maps_actor_lists_onto_scenario() -> void:
	var scenario := _parse_file(SYNC_LEVEL)
	assert_int(scenario.guard_count()).is_equal(2)
	assert_int(scenario.intruder_count()).is_equal(2)
	assert_vector(scenario.guard_start).is_equal(Vector2i(12, 8))
	assert_vector(scenario.guard_facing).is_equal(Vector2i.RIGHT)
	assert_int(scenario.guard_view_range).is_equal(4)
	assert_array(scenario.guard_waypoints).is_equal(
		[Vector2i(12, 8), Vector2i(16, 8), Vector2i(16, 11), Vector2i(12, 11)])
	assert_array(scenario.extra_guards).is_equal([ScenarioL0.make_guard(
		Vector2i(13, 9), Vector2i.RIGHT, 4,
		[Vector2i(13, 9), Vector2i(17, 9), Vector2i(17, 12), Vector2i(13, 12)] as Array[Vector2i])])
	assert_array(scenario.intruder_route).is_equal(ScenarioL0._build_route(
		[Vector2i(0, 14), Vector2i(10, 14), Vector2i(10, 5), Vector2i(19, 5)] as Array[Vector2i]))
	assert_array(scenario.extra_intruder_routes).is_equal([ScenarioL0._build_route([
		Vector2i(9, 19), Vector2i(0, 19), Vector2i(0, 14),
		Vector2i(10, 14), Vector2i(10, 5), Vector2i(19, 5)] as Array[Vector2i])])
	assert_int(scenario.intruder_route.size()).is_equal(29)
	assert_int((scenario.extra_intruder_routes[0] as Array).size()).is_equal(43)
	assert_vector(scenario.camera_position).is_equal(Vector2i(3, 3))
	assert_vector(scenario.camera_facing).is_equal(Vector2i.DOWN)
	assert_int(scenario.camera_range).is_equal(5)
	assert_int(scenario.max_ticks).is_equal(400)


## Tytuł i opis są daną prezentacji: v2 je zwraca, v1 ich nie ma.
func test_title_and_briefing_come_from_v2_only() -> void:
	var sync := LevelData.parse(_read(SYNC_LEVEL))
	assert_str(sync["title"]).is_equal("Synchronizacja")
	assert_str(sync["briefing"]).starts_with("Dwaj intruzi idą tą samą drogą")
	var puzzle := LevelData.parse(_read(PUZZLE_LEVEL))
	assert_str(puzzle["title"]).is_equal("Kamera i patrol")
	assert_str(puzzle["briefing"]).is_not_empty()
	var incident := LevelData.parse(_read(INCIDENT_LEVEL))
	assert_str(incident["title"]).is_empty()
	assert_str(incident["briefing"]).is_empty()


func test_v2_actor_lists_are_validated() -> void:
	var empty := _v2_dict()
	empty["guards"] = []
	_assert_rejected(empty, "guards: lista jest pusta")

	var not_a_list := _v2_dict()
	not_a_list["intruders"] = {"route_corners": [[0, 0], [1, 0]]}
	_assert_rejected(not_a_list, "intruders: oczekiwano listy obiektów, jest Dictionary")

	var not_an_object := _v2_dict()
	not_an_object["guards"][1] = [13, 9]
	_assert_rejected(not_an_object, "guards[1]: oczekiwano obiektu, jest Array")

	var unknown := _v2_dict()
	unknown["guards"][1]["speed"] = 2
	_assert_rejected(unknown, "guards[1]: nieznane pole 'speed'")

	var short_patrol := _v2_dict()
	(short_patrol["guards"][1]["waypoints"] as Array).pop_back()
	_assert_rejected(short_patrol, "guards[1].waypoints: oczekiwano dokładnie 4 komórek, jest 3")

	var off_axis := _v2_dict()
	off_axis["intruders"][1]["route_corners"] = [[9, 19], [0, 14]]
	_assert_rejected(off_axis, "intruders[1].route_corners[1]: (9,19) → (0,14) nie leżą w jednej osi")


func test_v2_title_and_briefing_are_required_text() -> void:
	var missing := _v2_dict()
	missing.erase("title")
	_assert_rejected(missing, "korzeń: brak pola 'title'")
	_assert_rejected(_with(_v2_dict(), "title", "   "), "title: tekst jest pusty")
	_assert_rejected(_with(_v2_dict(), "briefing", 5), "briefing: oczekiwano tekstu, jest float")


## Plik v2 z kluczami v1 nie przechodzi po cichu — oba zestawy kluczy są zamknięte.
func test_v1_keys_in_v2_file_are_rejected() -> void:
	var data := _v2_dict()
	data["guard"] = data["guards"][0]
	data.erase("guards")
	var problems := _assert_rejected(data, "korzeń: brak pola 'guards'")
	assert_str("; ".join(PackedStringArray(problems))).contains("korzeń: nieznane pole 'guard'")


## Dodatkowy strażnik przechodzi przez `ScenarioL0.validate()` — komunikat
## nazywa go `extra_guards[k-1]`, czyli `guards[k]` z pliku.
func test_extra_guard_from_file_is_validated_by_scenario() -> void:
	var data := _v2_dict()
	data["guards"][1]["start"] = [14, 9]
	_assert_rejected(data, "extra_guards[0].start=(14,9) różni się od extra_guards[0].waypoints[0]=(13,9)")

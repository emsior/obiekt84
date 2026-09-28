## Poziom jako dane: parser pliku `levels/*.json` do [ScenarioL0].
##
## Klasa rdzenia: RefCounted, bez I/O — tekst pliku czyta warstwa prezentacji.
## Parser niczego nie poprawia po cichu. Brak pola, nieznane pole, zły typ,
## liczba niecałkowita, odcinek trasy spoza jednej osi albo powtórzony narożnik
## to problem z pełną ścieżką pola, a wynikowy scenariusz istnieje wyłącznie przy
## pustej liście problemów. Na końcu dane przechodzą przez [method ScenarioL0.validate].
##
## Dwie wersje formatu. v1 opisuje jednego strażnika (`guard`) i jednego intruza
## (`intruder`). v2 ma listy `guards` i `intruders` oraz tytuł i opis poziomu:
## element 0 listy trafia do pól aktora nr 1, kolejne do `extra_guards` /
## `extra_intruder_routes`. Tytuł i opis to dane prezentacji — zwraca je wynik
## [method parse], nie scenariusz.
##
## `JSON` zwraca każdą liczbę jako float. Konwertujemy ją jawnie na int i
## odrzucamy wartości niecałkowite — float nigdy nie trafia do scenariusza.
## Kolejność komunikatów jest stała: pola sprawdzamy w jawnej kolejności,
## a nieznane klucze po posortowaniu, nie w kolejności `Dictionary`.
class_name LevelData
extends RefCounted

## Obsługiwane wersje formatu, rosnąco.
const FORMAT_VERSIONS: Array[int] = [1, 2]
## Edytor planu ma stałą liczbę węzłów patrolu.
const WAYPOINT_COUNT := 4
## Granica bezpieczna dla dokładnej reprezentacji liczb całkowitych we float.
const INT_LIMIT := 1000000

const ROOT_PATH := "korzeń"
const ROOT_KEYS_V1: Array[String] = ["format_version", "grid", "guard", "intruder", "camera", "max_ticks"]
const ROOT_KEYS_V2: Array[String] = [
	"format_version", "title", "briefing", "grid", "guards", "intruders", "camera", "max_ticks"]
const GUARD_KEYS: Array[String] = ["start", "facing", "view_range", "waypoints"]
const INTRUDER_KEYS: Array[String] = ["route_corners"]
const CAMERA_KEYS: Array[String] = ["position", "facing", "range"]


## Zwraca `{"scenario": ScenarioL0 | null, "problems": Array[String],
## "title": String, "briefing": String}` — te same cztery klucze na każdej ścieżce.
## `scenario` jest różny od null wtedy i tylko wtedy, gdy `problems` jest pusta.
## `title` i `briefing` są niepuste tylko dla poprawnego pliku v2.
static func parse(text: String) -> Dictionary:
	var problems: Array[String] = []
	if text.strip_edges().is_empty():
		problems.append("plik poziomu jest pusty")
		return _result(null, problems)

	var json := JSON.new()
	if json.parse(text) != OK:
		problems.append("niepoprawny JSON, linia %d: %s" % [json.get_error_line(), json.get_error_message()])
		return _result(null, problems)
	if not (json.data is Dictionary):
		problems.append("%s: oczekiwano obiektu JSON" % ROOT_PATH)
		return _result(null, problems)

	var root: Dictionary = json.data
	match _read_version(root, problems):
		1:
			return _parse_v1(root, problems)
		2:
			return _parse_v2(root, problems)
	return _result(null, problems)


## Wersja decyduje o zestawie kluczy, więc jest czytana pierwsza. Brak, zły typ
## albo wartość spoza [constant FORMAT_VERSIONS] to jeden problem i koniec
## parsowania (wynik 0) — bez wersji nie wiadomo, które pola sprawdzać.
static func _read_version(root: Dictionary, problems: Array[String]) -> int:
	if not root.has("format_version"):
		problems.append("%s: brak pola 'format_version'" % ROOT_PATH)
		return 0
	var version: Variant = _read_int(root["format_version"], "format_version", problems)
	if version == null:
		return 0
	if not FORMAT_VERSIONS.has(int(version)):
		var supported := PackedStringArray()
		for known: int in FORMAT_VERSIONS:
			supported.append(str(known))
		problems.append("format_version: %d nieobsługiwany (obsługiwane: %s)" % [
			int(version), ", ".join(supported)])
		return 0
	return int(version)


static func _parse_v1(root: Dictionary, problems: Array[String]) -> Dictionary:
	_check_keys(root, ROOT_PATH, ROOT_KEYS_V1, problems)
	var grid: Variant = _read_cell_field(root, "grid", "grid", problems)

	var guard: Variant = null
	var guard_object: Variant = _read_object_field(root, "guard", "guard", GUARD_KEYS, problems)
	if guard_object != null:
		guard = _read_guard(guard_object, "guard", problems)

	var corners: Variant = null
	var intruder_object: Variant = _read_object_field(root, "intruder", "intruder", INTRUDER_KEYS, problems)
	if intruder_object != null:
		corners = _read_intruder(intruder_object, "intruder", problems)

	var camera: Variant = null
	var camera_object: Variant = _read_object_field(root, "camera", "camera", CAMERA_KEYS, problems)
	if camera_object != null:
		camera = _read_camera(camera_object, "camera", problems)

	var max_ticks: Variant = _read_int_field(root, "max_ticks", "max_ticks", problems)

	if not problems.is_empty():
		return _result(null, problems)
	var scenario := _build(grid, [guard], [corners], camera, max_ticks)
	problems.append_array(scenario.validate())
	return _result(scenario if problems.is_empty() else null, problems)


static func _parse_v2(root: Dictionary, problems: Array[String]) -> Dictionary:
	_check_keys(root, ROOT_PATH, ROOT_KEYS_V2, problems)
	var title: Variant = _read_text_field(root, "title", "title", problems)
	var briefing: Variant = _read_text_field(root, "briefing", "briefing", problems)
	var grid: Variant = _read_cell_field(root, "grid", "grid", problems)

	var guards: Array = []
	var guard_items: Variant = _read_list_field(root, "guards", "guards", problems)
	if guard_items != null:
		for i in (guard_items as Array).size():
			var path := "guards[%d]" % i
			var guard_object: Variant = _as_object(guard_items[i], path, GUARD_KEYS, problems)
			if guard_object != null:
				guards.append(_read_guard(guard_object, path, problems))

	var routes: Array = []
	var intruder_items: Variant = _read_list_field(root, "intruders", "intruders", problems)
	if intruder_items != null:
		for i in (intruder_items as Array).size():
			var path := "intruders[%d]" % i
			var intruder_object: Variant = _as_object(intruder_items[i], path, INTRUDER_KEYS, problems)
			if intruder_object != null:
				routes.append(_read_intruder(intruder_object, path, problems))

	var camera: Variant = null
	var camera_object: Variant = _read_object_field(root, "camera", "camera", CAMERA_KEYS, problems)
	if camera_object != null:
		camera = _read_camera(camera_object, "camera", problems)

	var max_ticks: Variant = _read_int_field(root, "max_ticks", "max_ticks", problems)

	if not problems.is_empty():
		return _result(null, problems)
	var scenario := _build(grid, guards, routes, camera, max_ticks)
	problems.append_array(scenario.validate())
	if not problems.is_empty():
		return _result(null, problems)
	return _result(scenario, problems, title, briefing)


static func _result(
		scenario: ScenarioL0,
		problems: Array[String],
		title: String = "",
		briefing: String = "") -> Dictionary:
	return {"scenario": scenario, "problems": problems, "title": title, "briefing": briefing}


## Scenariusz z przeczytanych pól. Element 0 każdej listy to aktor nr 1,
## kolejne — aktorzy 2..N. Wywoływane tylko przy pustej liście problemów.
static func _build(
		grid: Vector2i,
		guards: Array,
		route_corners: Array,
		camera: Dictionary,
		max_ticks: int) -> ScenarioL0:
	var scenario := ScenarioL0.new()
	scenario.grid_width = grid.x
	scenario.grid_height = grid.y
	var first: Dictionary = guards[0]
	scenario.guard_start = first["start"]
	scenario.guard_facing = first["facing"]
	scenario.guard_view_range = first["view_range"]
	scenario.guard_waypoints = first["waypoints"]
	for i in range(1, guards.size()):
		scenario.extra_guards.append(guards[i])
	scenario.intruder_route = ScenarioL0._build_route(route_corners[0])
	for i in range(1, route_corners.size()):
		scenario.extra_intruder_routes.append(ScenarioL0._build_route(route_corners[i]))
	scenario.camera_position = camera["position"]
	scenario.camera_facing = camera["facing"]
	scenario.camera_range = camera["range"]
	scenario.max_ticks = max_ticks
	return scenario


## Rekord strażnika w kształcie [method ScenarioL0.make_guard] albo null.
static func _read_guard(guard: Dictionary, path: String, problems: Array[String]) -> Variant:
	var start: Variant = _read_cell_field(guard, "start", path + ".start", problems)
	var facing: Variant = _read_cell_field(guard, "facing", path + ".facing", problems)
	var view_range: Variant = _read_int_field(guard, "view_range", path + ".view_range", problems)
	var waypoints: Variant = _read_cells_field(guard, "waypoints", path + ".waypoints", WAYPOINT_COUNT, problems)
	if start == null or facing == null or view_range == null or waypoints == null:
		return null
	return ScenarioL0.make_guard(start, facing, view_range, waypoints)


## Narożniki trasy intruza albo null.
static func _read_intruder(intruder: Dictionary, path: String, problems: Array[String]) -> Variant:
	var corners: Variant = _read_cells_field(intruder, "route_corners", path + ".route_corners", -1, problems)
	if corners != null:
		_check_corner_segments(corners, path + ".route_corners", problems)
	return corners


## `{position, facing, range}` kamery albo null.
static func _read_camera(camera: Dictionary, path: String, problems: Array[String]) -> Variant:
	var position: Variant = _read_cell_field(camera, "position", path + ".position", problems)
	var facing: Variant = _read_cell_field(camera, "facing", path + ".facing", problems)
	var camera_range: Variant = _read_int_field(camera, "range", path + ".range", problems)
	if position == null or facing == null or camera_range == null:
		return null
	return {"position": position, "facing": facing, "range": camera_range}


## Brakujące pola w jawnej kolejności, nieznane — posortowane.
static func _check_keys(
		object: Dictionary,
		path: String,
		keys: Array[String],
		problems: Array[String]) -> void:
	for key: String in keys:
		if not object.has(key):
			problems.append("%s: brak pola '%s'" % [path, key])
	var unknown: Array[String] = []
	for key: Variant in object.keys():
		if not keys.has(str(key)):
			unknown.append(str(key))
	unknown.sort()
	for key: String in unknown:
		problems.append("%s: nieznane pole '%s'" % [path, key])


## Obiekt zagnieżdżony albo null. Brak pola zgłasza już [method _check_keys].
static func _read_object_field(
		parent: Dictionary,
		key: String,
		path: String,
		keys: Array[String],
		problems: Array[String]) -> Variant:
	if not parent.has(key):
		return null
	return _as_object(parent[key], path, keys, problems)


## Wartość jako obiekt z zamkniętym zestawem kluczy albo null.
static func _as_object(value: Variant, path: String, keys: Array[String], problems: Array[String]) -> Variant:
	if not (value is Dictionary):
		problems.append("%s: oczekiwano obiektu, jest %s" % [path, type_string(typeof(value))])
		return null
	_check_keys(value, path, keys, problems)
	return value


## Niepusta lista `[…]` albo null. Elementy sprawdza wywołujący.
static func _read_list_field(parent: Dictionary, key: String, path: String, problems: Array[String]) -> Variant:
	if not parent.has(key):
		return null
	var value: Variant = parent[key]
	if not (value is Array):
		problems.append("%s: oczekiwano listy obiektów, jest %s" % [path, type_string(typeof(value))])
		return null
	if (value as Array).is_empty():
		problems.append("%s: lista jest pusta" % path)
		return null
	return value


## Niepusty tekst. Tekst trafia dalej bez zmian — parser niczego nie przycina.
static func _read_text_field(parent: Dictionary, key: String, path: String, problems: Array[String]) -> Variant:
	if not parent.has(key):
		return null
	var value: Variant = parent[key]
	if not (value is String):
		problems.append("%s: oczekiwano tekstu, jest %s" % [path, type_string(typeof(value))])
		return null
	if (value as String).strip_edges().is_empty():
		problems.append("%s: tekst jest pusty" % path)
		return null
	return value


static func _read_int_field(parent: Dictionary, key: String, path: String, problems: Array[String]) -> Variant:
	if not parent.has(key):
		return null
	return _read_int(parent[key], path, problems)


static func _read_cell_field(parent: Dictionary, key: String, path: String, problems: Array[String]) -> Variant:
	if not parent.has(key):
		return null
	return _read_cell(parent[key], path, problems)


## Lista komórek `[[x, y], ...]`. [param exact_count] < 0 oznacza „co najmniej jedna”.
static func _read_cells_field(
		parent: Dictionary,
		key: String,
		path: String,
		exact_count: int,
		problems: Array[String]) -> Variant:
	if not parent.has(key):
		return null
	var value: Variant = parent[key]
	if not (value is Array):
		problems.append("%s: oczekiwano listy komórek, jest %s" % [path, type_string(typeof(value))])
		return null
	var items: Array = value
	if exact_count >= 0 and items.size() != exact_count:
		problems.append("%s: oczekiwano dokładnie %d komórek, jest %d" % [path, exact_count, items.size()])
		return null
	if items.is_empty():
		problems.append("%s: lista komórek jest pusta" % path)
		return null
	var cells: Array[Vector2i] = []
	var ok := true
	for i in items.size():
		var cell: Variant = _read_cell(items[i], "%s[%d]" % [path, i], problems)
		if cell == null:
			ok = false
		else:
			cells.append(cell)
	return cells if ok else null


## Komórka `[x, y]` — dokładnie dwie liczby całkowite.
static func _read_cell(value: Variant, path: String, problems: Array[String]) -> Variant:
	if not (value is Array):
		problems.append("%s: oczekiwano [x, y], jest %s" % [path, type_string(typeof(value))])
		return null
	var pair: Array = value
	if pair.size() != 2:
		problems.append("%s: oczekiwano dwóch współrzędnych [x, y], jest %d" % [path, pair.size()])
		return null
	var x: Variant = _read_int(pair[0], "%s[0]" % path, problems)
	var y: Variant = _read_int(pair[1], "%s[1]" % path, problems)
	if x == null or y == null:
		return null
	return Vector2i(x, y)


## Liczba całkowita z wartości JSON. Float jest przyjmowany wyłącznie wtedy,
## gdy jest dokładnie całkowity i mieści się w zakresie — bez zaokrąglania.
static func _read_int(value: Variant, path: String, problems: Array[String]) -> Variant:
	var kind := typeof(value)
	if kind != TYPE_FLOAT and kind != TYPE_INT:
		problems.append("%s: oczekiwano liczby całkowitej, jest %s" % [path, type_string(kind)])
		return null
	var number := float(value)
	if absf(number) > INT_LIMIT:
		problems.append("%s: %s poza zakresem ±%d" % [path, str(value), INT_LIMIT])
		return null
	if number != floorf(number):
		problems.append("%s: %s nie jest liczbą całkowitą" % [path, str(value)])
		return null
	return int(number)


## Kolejne narożniki trasy muszą leżeć w jednej osi i się różnić. Skośna para
## rozwinęłaby się po cichu w zakręt, którego autor poziomu nie zapisał,
## a powtórzony narożnik — w nic. Format nie ma postoju: tempo intruza wynika
## z długości trasy (`docs/DECISIONS.md`, E4b).
static func _check_corner_segments(corners: Array[Vector2i], path: String, problems: Array[String]) -> void:
	for i in range(1, corners.size()):
		var from := corners[i - 1]
		var to := corners[i]
		if from == to:
			problems.append("%s[%d]: (%d,%d) powtórzony — odcinek zerowy" % [path, i, to.x, to.y])
		elif from.x != to.x and from.y != to.y:
			problems.append("%s[%d]: (%d,%d) → (%d,%d) nie leżą w jednej osi" % [
				path, i, from.x, from.y, to.x, to.y])

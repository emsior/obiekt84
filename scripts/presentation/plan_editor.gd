## Edytor fazy planowania (L1-A, rozszerzony w E4c): wybór poziomu,
## przeciąganie węzłów patrolu każdego strażnika i kamery, obrót kamery kliknięciem.
##
## Edytor jest właścicielem **roboczej kopii danych scenariusza (draftu)**
## i bieżącego poziomu. Nie zna `Simulation`, nie czyta snapshotu i nigdy nie
## dotyka stanu domenowego — koordynator przekazuje rdzeniowi kopię draftu przez
## `initialize()`, a edytor ogłasza tylko zmianę albo odrzucenie sygnałem.
##
## Każda zmiana powstaje na kopii draftu i przechodzi przez
## `ScenarioL0.validate()`. Dopiero poprawna kopia zastępuje draft, więc draft
## jest zawsze poprawny. Upuszczenie poza siatką odrzuca ta sama walidacja
## („poza siatką”) — nie ma drugiej, własnej definicji granicy planszy.
##
## Wejście nie przychodzi tu z `InputEvent`: koordynator zamienia mysz na komórki
## i woła `begin_drag` / `drag_to` / `end_drag`. Dzięki temu testy wołają te same
## metody bezpośrednio. Rysowanie wyłącznie przez `_draw()`, bez node'ów fizycznych.
class_name PlanEditor
extends Node2D

## Draft zmienił się po zaakceptowanej edycji albo po przywróceniu planu.
signal draft_changed
## Edycja została odrzucona. [param message] to pierwszy komunikat walidacji.
signal edit_rejected(message: String)
## Zmienił się bieżący poziom (tytuł, opis i plan domyślny).
signal level_changed

## Cel przeciągania: indeks waypointu (0..3) strażnika `_drag_guard`, kamera albo nic.
const TARGET_NONE := -2
const TARGET_CAMERA := -1

const COLOR_PATROL_PATH := Color(0.80, 0.70, 0.30, 0.55)
const COLOR_LABEL := Color(0.95, 0.88, 0.45, 1.0)
## Ścieżki i etykiety kolejnych strażników. Pierwszy kolor to kolor L1-A, więc
## poziom z jednym strażnikiem wygląda jak dawniej. Żaden nie jest niebieski
## (trasa), turkusowy (kamera), zielony (intruz) ani czerwony (alarm).
const PATROL_PATH_COLORS: Array[Color] = [
	COLOR_PATROL_PATH,
	Color(0.70, 0.52, 0.95, 0.60),
	Color(0.95, 0.62, 0.80, 0.60),
]
const LABEL_COLORS: Array[Color] = [
	COLOR_LABEL,
	Color(0.82, 0.68, 1.0, 1.0),
	Color(1.0, 0.74, 0.88, 1.0),
]
const COLOR_GHOST := Color(1.0, 1.0, 1.0, 0.85)
const COLOR_GHOST_FILL := Color(1.0, 1.0, 1.0, 0.12)
const LABEL_FONT_SIZE := 13
const COLOR_LABEL_OUTLINE := Color(0.05, 0.06, 0.08, 0.95)

## Poziomy gry w kolejności wyboru — dane, nie kod (`docs/DECISIONS.md`, E7, E4c).
const LEVEL_PATHS: Array[String] = [
	"res://levels/puzzle_01.json",
	"res://levels/l1_synchronizacja.json",
	"res://levels/final.json",
]
## Poziom startowy. Równość z `LEVEL_PATHS[0]` pilnuje test.
const DEFAULT_LEVEL_PATH := "res://levels/puzzle_01.json"

var _draft: ScenarioL0
var _level_index := 0
var _level_title := ""
var _level_briefing := ""
var _level_titles: Array[String] = []
var _drag_target := TARGET_NONE
var _drag_guard := 0
var _drag_origin := Vector2i.ZERO
var _drag_cell := Vector2i.ZERO


func _init() -> void:
	_draft = load_default_level()
	var start := load_level_file(DEFAULT_LEVEL_PATH)
	_level_title = String(start["title"])
	_level_briefing = String(start["briefing"])
	_level_titles = read_level_titles()


## Kopia draftu. Nikt poza edytorem nie może zmienić draftu z pominięciem walidacji.
func draft() -> ScenarioL0:
	return _draft.duplicate_data()


## Podmienia draft na kopię poprawnych danych i przerywa trwające przeciąganie.
func set_draft(scenario: ScenarioL0) -> void:
	var problems := scenario.validate()
	assert(problems.is_empty(), "niepoprawny draft: %s" % "; ".join(problems))
	_draft = scenario.duplicate_data()
	cancel_drag()
	draft_changed.emit()


## Klawisz R w fazie planowania: plan domyślny bieżącego poziomu. Poziom
## startowy zachowuje awaryjny powrót do danych z kodu; inny poziom z błędnym
## plikiem jest odrzucany jak w [method select_level], a draft zostaje.
func reset_to_default() -> void:
	if _level_index == 0:
		set_draft(load_default_level())
		return
	select_level(_level_index)


# === poziomy ===================================================================

func level_count() -> int:
	return LEVEL_PATHS.size()


func level_index() -> int:
	return _level_index


func level_title() -> String:
	return _level_title


func level_briefing() -> String:
	return _level_briefing


## Tytuły wszystkich poziomów w kolejności `LEVEL_PATHS`, przeczytane raz przy
## tworzeniu edytora. Pusty tytuł oznacza plik, którego nie da się wczytać.
func level_titles() -> Array[String]:
	return _level_titles.duplicate()


## Przełącza na poziom [param index]: jego plan domyślny zastępuje draft.
## Plik z problemem nie zmienia ani poziomu, ani draftu — gracz widzi pierwszy
## komunikat, a w konsoli jest pełna lista.
func select_level(index: int) -> bool:
	if index < 0 or index >= LEVEL_PATHS.size():
		edit_rejected.emit("poziom %d nie istnieje" % (index + 1))
		return false
	var result := load_level_file(LEVEL_PATHS[index])
	var problems: Array = result["problems"]
	if not problems.is_empty():
		push_error("Poziom %s odrzucony: %s" % [LEVEL_PATHS[index], "; ".join(PackedStringArray(problems))])
		edit_rejected.emit(String(problems[0]))
		return false
	_level_index = index
	_level_title = String(result["title"])
	_level_briefing = String(result["briefing"])
	set_draft(result["scenario"])
	level_changed.emit()
	return true


## Tytuły plików `LEVEL_PATHS`. Plik z problemem daje pusty tytuł.
static func read_level_titles() -> Array[String]:
	var titles: Array[String] = []
	for path: String in LEVEL_PATHS:
		titles.append(String(load_level_file(path)["title"]))
	return titles


## Czyta plik poziomu i przekazuje tekst parserowi rdzenia. Zwraca to samo co
## `LevelData.parse` — te same cztery klucze także wtedy, gdy pliku nie da się
## otworzyć.
static func load_level_file(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var open_error := FileAccess.get_open_error()
	if open_error != OK:
		var problems: Array[String] = ["%s: nie można odczytać pliku (%s)" % [
			path, error_string(open_error)]]
		return {"scenario": null, "problems": problems, "title": "", "briefing": ""}
	return LevelData.parse(text)


## Plan domyślny z pliku poziomu startowego. Przy jakimkolwiek problemie — głośny
## błąd i te same dane z kodu (`ScenarioL0.create_puzzle()`), żeby gra wystartowała.
## Równoważność pliku i kodu pilnuje `tests/test_level_data.gd`.
static func load_default_level() -> ScenarioL0:
	var result := load_level_file(DEFAULT_LEVEL_PATH)
	var problems := PackedStringArray(result["problems"])
	if problems.is_empty():
		return result["scenario"]
	push_error("Poziom %s odrzucony, używam ScenarioL0.create_puzzle(): %s" % [
		DEFAULT_LEVEL_PATH, "; ".join(problems)])
	return ScenarioL0.create_puzzle()


# === przeciąganie ==============================================================

func is_dragging() -> bool:
	return _drag_target != TARGET_NONE


## Zaczyna przeciąganie elementu stojącego na [param cell]. Zwraca `false`,
## gdy w komórce nie ma ani kamery, ani waypointu. Walidacja gwarantuje, że
## kamera nie dzieli komórki z żadnym waypointem. Dwóch strażników może mieć węzeł
## w tej samej komórce — wtedy łapie się strażnik o niższym ID, a w jego patrolu
## pierwszy pasujący węzeł.
func begin_drag(cell: Vector2i) -> bool:
	if cell == _draft.camera_position:
		_drag_target = TARGET_CAMERA
	else:
		var found := false
		for guard in _draft.guard_count():
			var index := _waypoints_of(_draft, guard).find(cell)
			if index >= 0:
				_drag_guard = guard
				_drag_target = index
				found = true
				break
		if not found:
			return false
	_drag_origin = cell
	_drag_cell = cell
	queue_redraw()
	return true


## Komórka pod kursorem w trakcie przeciągania. Nie zmienia draftu — tylko
## przesuwa ducha elementu na planszy.
func drag_to(cell: Vector2i) -> void:
	if not is_dragging():
		return
	_drag_cell = cell
	queue_redraw()


## Upuszczenie. Kamera upuszczona tam, skąd ją podniesiono, to kliknięcie
## i obraca ją o 90°. Zwraca `true`, gdy draft się zmienił.
func end_drag() -> bool:
	if not is_dragging():
		return false
	var target := _drag_target
	var guard := _drag_guard
	var origin := _drag_origin
	var cell := _drag_cell
	cancel_drag()

	if target == TARGET_CAMERA and cell == origin:
		return rotate_camera()
	if cell == origin:
		return false

	var candidate := _draft.duplicate_data()
	if target == TARGET_CAMERA:
		candidate.camera_position = cell
	else:
		_waypoints_of(candidate, guard)[target] = cell
	return _commit(candidate)


func cancel_drag() -> void:
	_drag_target = TARGET_NONE
	queue_redraw()


## Obrót kamery o 90° zgodnie z ruchem wskazówek zegara na ekranie (oś Y w dół):
## góra → prawo → dół → lewo. Kierunki pozostają kardynalne.
func rotate_camera() -> bool:
	var candidate := _draft.duplicate_data()
	candidate.camera_facing = rotated_clockwise(candidate.camera_facing)
	return _commit(candidate)


static func rotated_clockwise(facing: Vector2i) -> Vector2i:
	return Vector2i(-facing.y, facing.x)


## Komórka siatki pod punktem ekranu. Poza planszą daje komórkę spoza siatki —
## odrzuci ją walidacja przy upuszczeniu.
func cell_at_global_point(global_point: Vector2) -> Vector2i:
	var local := to_local(global_point)
	return Vector2i(
		floori(local.x / float(LevelView.CELL_SIZE)),
		floori(local.y / float(LevelView.CELL_SIZE)))


## Węzły patrolu strażnika [param guard] (0 = guard_01) — ta sama tablica, którą
## trzyma scenariusz, więc zmiana elementu zmienia scenariusz.
static func _waypoints_of(scenario: ScenarioL0, guard: int) -> Array[Vector2i]:
	if guard == 0:
		return scenario.guard_waypoints
	var record: Dictionary = scenario.extra_guards[guard - 1]
	return record["waypoints"]


## Każdy strażnik zawsze startuje na swoim pierwszym waypoincie. Kopia z problemem
## nie zastępuje draftu — gracz widzi pierwszy komunikat, draft zostaje bez zmian.
func _commit(candidate: ScenarioL0) -> bool:
	candidate.guard_start = candidate.guard_waypoints[0]
	for record: Dictionary in candidate.extra_guards:
		var waypoints: Array = record["waypoints"]
		if not waypoints.is_empty():
			record["start"] = waypoints[0]
	var problems := candidate.validate()
	if not problems.is_empty():
		queue_redraw()
		edit_rejected.emit(problems[0])
		return false
	_draft = candidate
	queue_redraw()
	draft_changed.emit()
	return true


# === rysowanie ===============================================================

func _draw() -> void:
	for guard in _draft.guard_count():
		_draw_patrol_path(guard)
	for guard in _draft.guard_count():
		_draw_waypoint_labels(guard)
	if is_dragging():
		_draw_ghost()


## Ścieżka patrolu tą samą regułą, którą chodzi strażnik: najpierw oś X, potem
## oś Y. To ilustracja istniejącej reguły ruchu, nie pathfinding.
func _draw_patrol_path(guard: int) -> void:
	var waypoints := _waypoints_of(_draft, guard)
	var color := PATROL_PATH_COLORS[guard % PATROL_PATH_COLORS.size()]
	for i in waypoints.size():
		var from: Vector2i = waypoints[i]
		var to: Vector2i = waypoints[(i + 1) % waypoints.size()]
		var corner := Vector2i(to.x, from.y)
		draw_dashed_line(_cell_center(from), _cell_center(corner), color, 2.0, 6.0)
		draw_dashed_line(_cell_center(corner), _cell_center(to), color, 2.0, 6.0)


## Numery węzłów w lewym górnym rogu komórki, żeby nie zasłaniały strażnika.
## Przy jednym strażniku `1`–`4` jak w L1-A; przy kilku `k.i` (strażnik k, węzeł i) —
## `S1·W1` z planu nie mieści się w komórce 28 px.
func _draw_waypoint_labels(guard: int) -> void:
	var waypoints := _waypoints_of(_draft, guard)
	var many := _draft.guard_count() > 1
	var color := LABEL_COLORS[guard % LABEL_COLORS.size()]
	for i in waypoints.size():
		var origin := label_origin(waypoints[i], i, many)
		var text := "%d.%d" % [guard + 1, i + 1] if many else "%d" % (i + 1)
		# Ciemny obrys odcina cyfrę od stożka i od strażnika stojącego na węźle 1.
		draw_string_outline(Hud.MONOSPACE_FONT, origin, text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE, 4, COLOR_LABEL_OUTLINE)
		draw_string(Hud.MONOSPACE_FONT, origin, text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE, color)


## Linia bazowa etykiety węzła [param index] stojącego na [param cell] (piksele planszy).
## W planie strażnik zawsze stoi na swoim węźle 1, więc przy kilku strażnikach
## etykieta `k.1` idzie nad komórkę, poza koło aktora. W zerowym wierszu zostaje
## w komórce, żeby nie wyjść nad planszę (pod pasek poziomów).
static func label_origin(cell: Vector2i, index: int, many: bool) -> Vector2:
	var top_left := Vector2(cell * LevelView.CELL_SIZE)
	if many and index == 0 and cell.y > 0:
		return top_left + Vector2(1.0, -2.0)
	return top_left + Vector2(1.0, float(LABEL_FONT_SIZE) - 2.0)


func _draw_ghost() -> void:
	var top_left := Vector2(_drag_cell * LevelView.CELL_SIZE)
	var size := Vector2.ONE * float(LevelView.CELL_SIZE)
	draw_rect(Rect2(top_left, size), COLOR_GHOST_FILL, true)
	draw_rect(Rect2(top_left, size), COLOR_GHOST, false, 2.0)


func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell * LevelView.CELL_SIZE) + Vector2.ONE * (float(LevelView.CELL_SIZE) * 0.5)

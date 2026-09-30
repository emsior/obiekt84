## HUD: faza planowania i nocy, tempo podglądu, stan symulacji, komunikat
## końcowy, panel zdarzeń i legenda sterowania.
##
## HUD jest pasywny. Nie zna FSM, ticków ani danych scenariusza — wyświetla to,
## co dostanie w `render()`, i zgłasza intencję użytkownika sygnałem.
## Nigdy nie dotyka `Simulation`, `ScenarioL0`, `SimulationState` ani `Timer`
## i nigdy nie mutuje event logu (dostaje jego kopię).
class_name Hud
extends Control

signal start_requested
signal pause_toggle_requested
signal restart_requested
## Prośba o zmianę tempa podglądu. Zmiany dokonuje koordynator.
signal speed_requested(speed_index: int)
## Prośba o cofnięcie lub wykonanie jednego ticka.
signal step_back_requested
signal step_forward_requested
## Prośby o przejście między fazami i o plan domyślny. Decyzję podejmuje koordynator.
signal run_requested
signal plan_requested
signal default_plan_requested
## Prośba o poziom [param index] z paska nad planszą (E4c).
signal level_requested(index: int)

## Nazwy faz przekazywane w `ui_state["phase"]`.
const PHASE_PLAN := "PLAN"
const PHASE_RUN := "NOC"

## Ile ostatnich zdarzeń pokazuje panel. Wartość wynika z dostępnej wysokości:
## nagłówek i 10 wpisów (11 wierszy po ok. 19,8 px) mieszczą się w 234 px słupka
## HUD przy 1280 × 800. Incydenty L0 miały najwyżej 10 zdarzeń, więc dawny
## limit 11 wpisów z pustym wierszem nigdy się nie zapełnił — plan domyślny L1-A
## ma ich 13 i wypychał panel poza ekran.
const LOG_LINES := 10

## Panel zdarzeń ma własny, mniejszy rozmiar czcionki. Najdłuższy wiersz to
## 70 znaków — powód `intruder_visible_consecutive_ticks` pochodzi z rdzenia
## i nie wolno go skracać, więc to rozmiar musi ustąpić, nie treść.
const LOG_FONT_SIZE := 13

## Komunikat końcowy to najważniejszy tekst na ekranie, a podtytuł renderował
## się od niego większą i jaśniejszą czcionką. Rozmiary przywracają hierarchię:
## nagłówek wyżej, podpis wyraźnie niżej.
const OUTCOME_FONT_SIZE := 22
const SCENARIO_FONT_SIZE := 13
const COLOR_SUBTITLE := Color(0.55, 0.59, 0.66, 1.0)

const STATUS_RUNNING := "RUNNING"
const STATUS_PAUSED := "PAUSED"
const STATUS_FINISHED := "FINISHED"

const MARKER_ACTIVE := "● "
const MARKER_INACTIVE := "○ "
## Znacznik wpisu, który jest jednocześnie wyróżniony na planszy.
## Wariant bez wyróżnienia ma tę samą szerokość, żeby kolumny się nie rozjeżdżały.
const MARKER_EVENT := "►"
const MARKER_EVENT_NONE := " "

## Wynik oceniany z perspektywy obrońcy: wykrycie intruza to sukces gracza.
const COLOR_DEFENDED := Color(0.45, 0.88, 0.50, 1.0)
const COLOR_BREACHED := Color(0.95, 0.35, 0.30, 1.0)
const COLOR_TICK_LIMIT := Color(0.98, 0.72, 0.25, 1.0)
const COLOR_NEUTRAL := Color(0.82, 0.84, 0.88, 1.0)
## Komunikat odrzuconej edycji planu.
const COLOR_REJECTED := Color(0.95, 0.35, 0.30, 1.0)

## Stopka z wersją gry i marką. Wersja pochodzi z `application/config/version`
## w project.godot, więc gra i tag wydania mają jedno źródło.
const FOOTER_BRAND := "Proch PC"
const FOOTER_FONT_SIZE := 13

const SUBTITLE_PLAN := "Faza planowania — ustaw patrol i kamerę, potem uruchom noc"
const SUBTITLE_RUN := "Noc — deterministyczny przebieg twojego planu"

## Nazwy kierunków kamery w panelu statusu.
const FACING_NAMES := {
	Vector2i.UP: "góra",
	Vector2i.RIGHT: "prawo",
	Vector2i.DOWN: "dół",
	Vector2i.LEFT: "lewo",
}

## Wiersze mieszczą się w 640 px przy czcionce 16 px o stałej szerokości
## (ok. 9,7 px na znak), czyli maksymalnie 65 znaków. Dłuższy wiersz rozepchnąłby
## etykietę poza prawą krawędź viewportu.
const LINE_WIDTH := 65
const LEGEND_PLAN := """Sterowanie — plan
  przeciągnij węzeł — patrol · przeciągnij kamerę — pozycja
  klik w kamerę — obrót · Spacja — uruchom noc
  przyciski nad planszą — wybór poziomu
  R — plan domyślny      [ ]  tempo      F  stożki"""

const LEGEND_RUN := """Sterowanie — noc
  [ ]  tempo       Spacja  start / pauza      P  wróć do planu
  , .  krok wstecz / naprzód      N  tick      R  restart nocy
  Home End  początek / koniec     klik w oś czasu  przewiń
  F  stożki      L  panel zdarzeń      Esc  pauza"""

@onready var _level_bar: HBoxContainer = $LevelBar
@onready var _scenario_label: Label = $ScenarioLabel
@onready var _run_button: Button = $RunButton
@onready var _plan_button: Button = $PlanButton
@onready var _default_plan_button: Button = $DefaultPlanButton
@onready var _slow_button: Button = $SlowButton
@onready var _normal_button: Button = $NormalButton
@onready var _fast_button: Button = $FastButton
@onready var _start_button: Button = $StartButton
@onready var _pause_button: Button = $PauseButton
@onready var _restart_button: Button = $RestartButton
@onready var _step_back_button: Button = $StepBackButton
@onready var _step_forward_button: Button = $StepForwardButton
@onready var _status_label: Label = $StatusLabel
@onready var _outcome_label: Label = $OutcomeLabel
@onready var _legend_label: Label = $LegendLabel
@onready var _log_label: Label = $LogLabel
@onready var _footer_label: Label = $FooterLabel

var _speed_buttons: Array[Button] = []

var _speed_titles: Array[String] = ["Wolno 0,5×", "Normalnie 1×", "Szybko 2×"]

## Przyciski poziomów tworzone z listy tytułów przy pierwszym `render()`.
var _level_buttons: Array[Button] = []
var _level_button_titles: Array[String] = []


func _ready() -> void:
	# Pełnoekranowy korzeń HUD nie może łapać myszy — inaczej kliknięcia
	# i przeciągnięcia na planszy nie dotarłyby do koordynatora.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Przycisk z fokusem przechwyciłby Spację, która musi zawsze trafić do
	# koordynatora (uruchom noc / pauza). Przyciski obsługujemy myszą.
	for child in get_children():
		if child is Button:
			(child as Button).focus_mode = Control.FOCUS_NONE

	_start_button.pressed.connect(func() -> void: start_requested.emit())
	_pause_button.pressed.connect(func() -> void: pause_toggle_requested.emit())
	_restart_button.pressed.connect(func() -> void: restart_requested.emit())
	_step_back_button.pressed.connect(func() -> void: step_back_requested.emit())
	_step_forward_button.pressed.connect(func() -> void: step_forward_requested.emit())
	_run_button.pressed.connect(func() -> void: run_requested.emit())
	_plan_button.pressed.connect(func() -> void: plan_requested.emit())
	_default_plan_button.pressed.connect(func() -> void: default_plan_requested.emit())

	_speed_buttons = [_slow_button, _normal_button, _fast_button]
	for index in _speed_buttons.size():
		var speed := index
		_speed_buttons[index].pressed.connect(
			func() -> void: speed_requested.emit(speed))

	_scenario_label.text = SUBTITLE_PLAN
	_scenario_label.clip_text = true
	_legend_label.text = LEGEND_PLAN
	_apply_monospace_font()

	_footer_label.text = footer_text()
	_footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_label.focus_mode = Control.FOCUS_NONE
	_footer_label.add_theme_font_size_override("font_size", FOOTER_FONT_SIZE)
	_footer_label.add_theme_color_override("font_color", COLOR_SUBTITLE)


## Tekst stopki: „v<wersja z project.godot> · Proch PC”.
static func footer_text() -> String:
	var version := String(ProjectSettings.get_setting("application/config/version", ""))
	return "v%s · %s" % [version, FOOTER_BRAND]


## [param ui_state] zawiera flagi prezentacji: phase, plan_message, running,
## finished, overlay_visible, log_visible, speed_index, speed_multiplier,
## speed_label, notable_events, level_titles, level_index, level_title,
## level_briefing.
func render(snapshot: Dictionary, events: Array[Dictionary], ui_state: Dictionary) -> void:
	var planning := String(ui_state["phase"]) == PHASE_PLAN
	var running := bool(ui_state["running"])
	var finished := bool(ui_state["finished"])
	var log_visible := bool(ui_state["log_visible"])

	_render_marked_buttons(_speed_buttons, _speed_titles, int(ui_state["speed_index"]))
	_render_level_bar(ui_state["level_titles"] as Array[String], int(ui_state["level_index"]), planning)

	_run_button.disabled = not planning
	_plan_button.disabled = planning
	_default_plan_button.disabled = not planning

	_start_button.disabled = planning or running or finished
	_pause_button.disabled = planning or finished
	_pause_button.text = "Pauza" if running else "Wznów"
	_restart_button.disabled = planning
	_step_back_button.disabled = planning or int(snapshot["tick"]) <= 0
	_step_forward_button.disabled = planning or finished

	_legend_label.text = LEGEND_PLAN if planning else LEGEND_RUN
	_render_subtitle(planning, String(ui_state["plan_message"]))

	if planning:
		_status_label.text = _plan_status_text(snapshot, ui_state)
		_outcome_label.text = "PLAN OBRONY"
		_set_outcome_color(COLOR_NEUTRAL)
	else:
		_status_label.text = _run_status_text(snapshot, ui_state, running, finished)
		_render_outcome(String(snapshot["outcome"]), int(snapshot["tick"]), snapshot["intruders"] as Array)
	_render_log(events, log_visible, ui_state["notable_events"] as Array[Dictionary])


## Pasek poziomów nad planszą: przycisk na poziom, aktywny oznaczony jak tempo.
## Wybór działa tylko w planowaniu — w nocy przyciski są nieaktywne.
func _render_level_bar(titles: Array[String], active: int, planning: bool) -> void:
	if titles != _level_button_titles:
		_build_level_buttons(titles)
	var labels: Array[String] = []
	for index in titles.size():
		var title := titles[index] if not titles[index].is_empty() else "poziom %d" % (index + 1)
		labels.append("%d · %s" % [index + 1, title])
	_render_marked_buttons(_level_buttons, labels, active)
	for button: Button in _level_buttons:
		button.disabled = not planning


func _build_level_buttons(titles: Array[String]) -> void:
	for button: Button in _level_buttons:
		_level_bar.remove_child(button)
		button.queue_free()
	_level_buttons.clear()
	for index in titles.size():
		var button := Button.new()
		button.name = "LevelButton%d" % (index + 1)
		button.focus_mode = Control.FOCUS_NONE
		button.clip_text = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var level := index
		button.pressed.connect(func() -> void: level_requested.emit(level))
		_level_bar.add_child(button)
		_level_buttons.append(button)
	_level_button_titles = titles.duplicate()


## Panel statusu w fazie planowania: poziom, jego opis i to, co gracz właśnie
## ustawia. Wiersz na każdego strażnika; budżet wysokości panelu to 11 wierszy.
func _plan_status_text(snapshot: Dictionary, ui_state: Dictionary) -> String:
	var titles: Array = ui_state["level_titles"]
	var index := int(ui_state["level_index"])
	var title := String(ui_state["level_title"])
	var lines := PackedStringArray([
		"FAZA: PLAN · poziom %d/%d · %s" % [
			index + 1, titles.size(), title if not title.is_empty() else "bez tytułu"],
	])
	lines.append_array(_wrapped(String(ui_state["level_briefing"]), LINE_WIDTH))

	var guards: Array = snapshot["guards"]
	for g in guards.size():
		var guard: Dictionary = guards[g]
		var patrol := PackedStringArray()
		var waypoints: Array = guard["waypoints"]
		for i in waypoints.size():
			patrol.append("W%d %s" % [i + 1, _cell_text(waypoints[i])])
		lines.append("strażnik %d: %s zasięg=%d" % [g + 1, " ".join(patrol), int(guard["view_range"])])

	lines.append("kamera:     %s  patrzy: %-5s  zasięg=%d" % [
		_cell_text(snapshot["camera_position"]),
		_facing_text(snapshot["camera_facing"]),
		int(snapshot["camera_range"]),
	])
	lines.append(_intruders_summary(snapshot["intruders"] as Array))
	lines.append("zasada:     kamera namierza — strażnik zatrzymuje")
	lines.append("limit:      %d ticków (10 Hz)   tempo: %s [%s]" % [
		int(snapshot["max_ticks"]),
		_speed_text(float(ui_state["speed_multiplier"])),
		String(ui_state["speed_label"]),
	])
	lines.append(_toggles_text(ui_state))
	return "\n".join(lines)


## Jeden wiersz o intruzach: długości tras i cele (wspólny cel raz).
func _intruders_summary(intruders: Array) -> String:
	var lengths := PackedStringArray()
	var goals := PackedStringArray()
	for intruder: Dictionary in intruders:
		var route: Array = intruder["route"]
		lengths.append(str(route.size()))
		var goal := _cell_text(route[route.size() - 1])
		if not goals.has(goal):
			goals.append(goal)
	if intruders.size() == 1:
		return "intruz:     trasa %s komórek   cel %s" % [lengths[0], goals[0]]
	return "intruzi:    %d · trasy %s komórek · cel %s" % [
		intruders.size(), ", ".join(lengths), ", ".join(goals)]


func _run_status_text(
		snapshot: Dictionary,
		ui_state: Dictionary,
		running: bool,
		finished: bool) -> String:
	var status := STATUS_FINISHED if finished else (STATUS_RUNNING if running else STATUS_PAUSED)
	var lines := PackedStringArray([
		"FAZA: NOC — przebieg twojego planu",
		"status: %s   tick: %d / %d   tempo: %s [%s]" % [
			status,
			int(snapshot["tick"]),
			int(snapshot["max_ticks"]),
			_speed_text(float(ui_state["speed_multiplier"])),
			String(ui_state["speed_label"]),
		],
		"",
	])
	var guards: Array = snapshot["guards"]
	for g in guards.size():
		var guard: Dictionary = guards[g]
		var streaks := PackedStringArray()
		for streak: int in guard["visible_streaks"]:
			streaks.append(str(streak))
		lines.append("strażnik %d: %-9s %s  wp=%d  widzi=%s  zasięg=%d" % [
			g + 1,
			String(guard["state"]),
			_cell_text(guard["position"]),
			int(guard["waypoint_index"]),
			",".join(streaks),
			int(guard["view_range"]),
		])
	var intruders: Array = snapshot["intruders"]
	for i in intruders.size():
		var intruder: Dictionary = intruders[i]
		lines.append("intruz %d:   %-9s %s  krok=%d/%d%s" % [
			i + 1,
			String(intruder["state"]),
			_cell_text(intruder["position"]),
			int(intruder["route_index"]),
			(intruder["route"] as Array).size() - 1,
			"  NAMIERZONY" if bool(intruder["marked"]) else "",
		])
	lines.append("kamera:      %-9s %s  zasięg=%d" % [
		"STATIC",
		_cell_text(snapshot["camera_position"]),
		int(snapshot["camera_range"]),
	])
	lines.append("")
	lines.append(_toggles_text(ui_state))
	return "\n".join(lines)


## Łamie tekst na wiersze najwyżej [param width] znaków po granicach słów.
## Pusty tekst daje zero wierszy.
static func _wrapped(text: String, width: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var current := ""
	for word: String in text.split(" ", false):
		if current.is_empty():
			current = word
		elif current.length() + 1 + word.length() <= width:
			current += " " + word
		else:
			lines.append(current)
			current = word
	if not current.is_empty():
		lines.append(current)
	return lines


func _toggles_text(ui_state: Dictionary) -> String:
	return "stożki: %s     panel zdarzeń: %s" % [
		"widoczne" if bool(ui_state["overlay_visible"]) else "ukryte",
		"widoczny" if bool(ui_state["log_visible"]) else "ukryty",
	]


## Podtytuł mówi, w jakiej fazie jest gracz. W planowaniu przez 2 s zamienia się
## w czerwony komunikat odrzuconej edycji — pierwszy problem z `validate()`.
func _render_subtitle(planning: bool, plan_message: String) -> void:
	if planning and not plan_message.is_empty():
		_scenario_label.text = "Odrzucone: " + plan_message
		_scenario_label.add_theme_color_override("font_color", COLOR_REJECTED)
		return
	_scenario_label.text = SUBTITLE_PLAN if planning else SUBTITLE_RUN
	_scenario_label.add_theme_color_override("font_color", COLOR_SUBTITLE)


## Panel statusu, legenda i event log wyrównują kolumny spacjami, więc wymagają
## czcionki o stałej szerokości. Czcionka jest dołączona do repozytorium
## (`assets/fonts`, licencja w `LICENSE_DejaVu.txt`), bo `SystemFont` nie działa
## w eksporcie Web ani w kontenerze CI — tam cofał się do czcionki proporcjonalnej
## i kolumny się rozjeżdżały. Decyzja: `docs/DECISIONS.md`, 2026-09-23.
const MONOSPACE_FONT: Font = preload("res://assets/fonts/DejaVuSansMono.ttf")


func _apply_monospace_font() -> void:
	for label: Label in [_status_label, _legend_label, _log_label]:
		label.add_theme_font_override("font", MONOSPACE_FONT)
	_log_label.add_theme_font_size_override("font_size", LOG_FONT_SIZE)

	_outcome_label.add_theme_font_size_override("font_size", OUTCOME_FONT_SIZE)
	_scenario_label.add_theme_font_size_override("font_size", SCENARIO_FONT_SIZE)
	_scenario_label.add_theme_color_override("font_color", COLOR_SUBTITLE)


## Aktywna pozycja w grupie jest oznaczona wypełnionym znacznikiem.
func _render_marked_buttons(buttons: Array[Button], titles: Array[String], active: int) -> void:
	for index in buttons.size():
		var marker := MARKER_ACTIVE if index == active else MARKER_INACTIVE
		buttons[index].text = marker + titles[index]


## Komunikat końcowy z perspektywy obrońcy: zielony, gdy obiekt obroniony
## (wszyscy intruzi wykryci), czerwony, gdy intruz dotarł do celu, pomarańczowy
## przy wyczerpaniu limitu ticków. Po restarcie wraca do stanu neutralnego, bo
## snapshot ma wtedy outcome NONE. Przy kilku intruzach porażka mówi, który
## uciekł (najniższy numer, jeśli kilku w tym samym ticku) — przy jednym tekst
## jest taki jak w L1-A.
func _render_outcome(outcome: String, tick: int, intruders: Array) -> void:
	match outcome:
		SimulationState.OUTCOME_INTRUDER_DETECTED:
			_outcome_label.text = "OBIEKT ZABEZPIECZONY  —  tick %d" % tick
			_set_outcome_color(COLOR_DEFENDED)
		SimulationState.OUTCOME_INTRUDER_SUCCESS:
			if intruders.size() > 1:
				_outcome_label.text = "DANE WYKRADZIONE  —  intruz %d  ·  tick %d  ·  plan [P]" % [
					_escaped_intruder(intruders), tick]
			else:
				_outcome_label.text = "DANE WYKRADZIONE  —  tick %d  ·  wróć do planu [P]" % tick
			_set_outcome_color(COLOR_BREACHED)
		SimulationState.OUTCOME_TICK_LIMIT:
			_outcome_label.text = "LIMIT TICKÓW WYCZERPANY  —  tick %d" % tick
			_set_outcome_color(COLOR_TICK_LIMIT)
		_:
			_outcome_label.text = "noc w toku"
			_set_outcome_color(COLOR_NEUTRAL)


## Numer (od 1) pierwszego intruza u celu albo 0, gdy żaden nie dotarł.
static func _escaped_intruder(intruders: Array) -> int:
	for i in intruders.size():
		if String((intruders[i] as Dictionary)["state"]) == IntruderScript.STATE_SUCCESS:
			return i + 1
	return 0


func _set_outcome_color(color: Color) -> void:
	_outcome_label.add_theme_color_override("font_color", color)


## Wpisy z bieżącego ticka, które dostały wyróżnienie na planszy, są oznaczone
## strzałką — dzięki temu widać, że biały obrys na mapie i ten wiersz to to samo.
func _render_log(
		events: Array[Dictionary],
		log_visible: bool,
		notable: Array[Dictionary]) -> void:
	_log_label.visible = log_visible
	if not log_visible:
		return

	var lines := PackedStringArray(["event log  (tick | podmiot | zdarzenie | powód)"])
	if events.is_empty():
		lines.append("  — brak zdarzeń —")
	for entry: Dictionary in events:
		var marker := MARKER_EVENT if notable.has(entry) else MARKER_EVENT_NONE
		lines.append("%s %3d %-11s %-16s %s" % [
			marker,
			int(entry["tick"]),
			String(entry["subject"]),
			String(entry["event"]),
			String(entry["reason"]),
		])
	_log_label.text = "\n".join(lines)


## "0,5×" zamiast "0.5x" — spójnie z językiem interfejsu.
func _speed_text(multiplier: float) -> String:
	if is_equal_approx(multiplier, 0.5):
		return "0,5×"
	if is_equal_approx(multiplier, 2.0):
		return "2×"
	return "1×"


func _facing_text(facing: Vector2i) -> String:
	return String(FACING_NAMES.get(facing, "?"))


func _cell_text(cell: Vector2i) -> String:
	return "(%2d,%2d)" % [cell.x, cell.y]

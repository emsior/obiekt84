## Rdzeń symulacji incydentu L0.
##
## Klasa domenowa: bez node'ów, bez SceneTree, bez get_tree(), bez get_node(),
## bez NodePath, bez inputu, bez Timerów, bez fizyki Godota, bez await,
## bez sygnałów sterujących kolejnością logiki, bez delty i bez losowości.
##
## Stała kolejność faz jednego ticka — nigdy nie zależy od Scene Tree:
##   1. zwiększenie numeru ticka,
##   2. ruch intruzów,
##   3. ruch strażników,
##   4. FOV kamery (namierzanie, per intruz),
##   5. FOV strażników (per para strażnik × intruz),
##   6. aktualizacja FSM (najpierw strażnicy, potem intruzi),
##   7. rozstrzygnięcie wyniku terminalnego,
##   8. dopisanie zdarzeń do logu w stabilnej kolejności,
##   9. udostępnienie nowego snapshotu warstwie prezentacji.
##
## Kamera nie wykrywa intruza — namierza go. Wykrywa wyłącznie strażnik: po
## namierzeniu wystarcza mu jeden tick widoczności zamiast dwóch
## (`docs/DECISIONS.md`, 2026-09-24, L1-C).
##
## Aktorów może być wielu (E4a). W każdej fazie przetwarzamy ich w kolejności ID
## (`guard_01`, `guard_02`…, `intruder_01`…), nigdy w kolejności `Dictionary`.
class_name Simulation
extends RefCounted

## Stała częstotliwość logiczna. Timer prezentacji nie jest zegarem domenowym.
const TICKS_PER_SECOND := 10
const SECONDS_PER_TICK := 1.0 / float(TICKS_PER_SECOND)

const SUBJECT_SIMULATION := "simulation"

const REASON_GUARD_ALARM := "guard_alarm"
## Powód wpisu MARKED. Przy kilku intruzach dochodzi `:<id_intruza>`.
const REASON_MARKED := "intruder_in_camera_fov"

var _scenario: ScenarioL0 = null
var _state: SimulationState = null
var _event_log: EventLog = null
var _pending_events: Array[Dictionary] = []


## Przygotowuje rdzeń na podstawie jawnych danych scenariusza.
## Przechowywana jest niezależna kopia — późniejsza zmiana przekazanego
## obiektu nie może wpłynąć na przebieg.
##
## Niepoprawne dane scenariusza zatrzymują się tutaj z jawnym komunikatem.
## Rdzeń nie naprawia takich danych po cichu — przebieg na trasie z dziurą
## albo z waypointem poza siatką byłby deterministyczny, lecz bezwartościowy.
func initialize(scenario: ScenarioL0) -> void:
	var problems := scenario.validate()
	assert(problems.is_empty(), "niepoprawne dane scenariusza: %s" % "; ".join(problems))
	_scenario = scenario.duplicate_data()
	_state = SimulationState.new(_scenario)
	_event_log = EventLog.new()
	_pending_events.clear()


## Przywraca dokładny stan początkowy i kasuje log poprzedniego przebiegu.
func reset() -> void:
	assert(_state != null, "reset() przed initialize()")
	_state.reset()
	_event_log.clear()
	_pending_events.clear()


## Przetwarza dokładnie jeden pełny tick.
## Po osiągnięciu stanu terminalnego jest bezpiecznym no-op: nie zwiększa ticka,
## nie zmienia stanu i nie dopisuje zdarzeń.
func step() -> void:
	assert(_state != null, "step() przed initialize()")
	if is_finished():
		return

	_pending_events.clear()

	# Faza 1 — numer ticka rośnie dokładnie raz, na początku kroku.
	_state.tick += 1

	# Faza 2 — ruch intruzów, po ID. Wykryty albo u celu stoi (advance() to no-op).
	for intruder: IntruderScript in _state.intruders:
		intruder.advance()

	# Faza 3 — ruch strażników, po ID.
	for guard: GuardFsm in _state.guards:
		var reached_waypoint := guard.move_step()
		if reached_waypoint >= 0:
			_queue(guard.id, "WAYPOINT_REACHED", "waypoint_%d" % reached_waypoint)

	# Faza 4 — FOV kamery, osobno dla każdego intruza. Pierwsza obserwacja
	# namierza intruza; kamera sama nie kończy nocy. Namierzenie jest jednorazowe.
	# Przy kilku intruzach powód wpisu wskazuje, którego namierzono.
	var single_intruder := _state.intruders.size() == 1
	for intruder: IntruderScript in _state.intruders:
		if intruder.state != IntruderScript.STATE_MOVE or intruder.marked:
			continue
		var camera_sees := FovCalculator.is_target_visible(
			_state.camera_position,
			_state.camera_facing,
			_state.camera_range,
			intruder.position)
		if camera_sees:
			intruder.marked = true
			var reason := REASON_MARKED if single_intruder else "%s:%s" % [REASON_MARKED, intruder.id]
			_queue(_state.camera_id, "MARKED", reason)

	# Faza 5 — FOV strażników: każda para strażnik × intruz. Liczą się wyłącznie
	# intruzi w ruchu — wykryty stojący intruz nie jest już celem.
	var marked: Array[bool] = []
	for intruder: IntruderScript in _state.intruders:
		marked.append(intruder.marked)
	var sightings: Array = []
	for guard: GuardFsm in _state.guards:
		var sees: Array[bool] = []
		for intruder: IntruderScript in _state.intruders:
			sees.append(intruder.state == IntruderScript.STATE_MOVE and FovCalculator.is_target_visible(
				guard.position, guard.facing, guard.view_range, intruder.position))
		sightings.append(sees)

	# Faza 6 — FSM w stabilnej kolejności: strażnicy po ID, potem intruzi po ID.
	# Intruza wykrywa każdy strażnik, który w tym ticku podniósł na niego alarm;
	# kilku strażników może zająć się tym samym intruzem — wpis DETECTED jest jeden.
	var detected: Array[bool] = []
	for intruder: IntruderScript in _state.intruders:
		detected.append(false)
	for g in _state.guards.size():
		var guard := _state.guards[g]
		var sees: Array[bool] = sightings[g]
		var result := guard.update_state_multi(sees, marked)
		for transition: Dictionary in result["transitions"]:
			_queue(guard.id, String(transition["to"]), String(transition["reason"]))
		for index: int in result["detected"]:
			detected[index] = true

	# Wykrycie wyprzedza sukces tego samego intruza w tym samym ticku.
	for i in _state.intruders.size():
		var intruder := _state.intruders[i]
		if intruder.state != IntruderScript.STATE_MOVE:
			continue
		if detected[i]:
			intruder.state = IntruderScript.STATE_DETECTED
			_queue(intruder.id, IntruderScript.STATE_DETECTED, REASON_GUARD_ALARM)
		elif intruder.has_reached_route_end():
			intruder.state = IntruderScript.STATE_SUCCESS
			_queue(intruder.id, IntruderScript.STATE_SUCCESS, "route_completed")

	# Faza 7 — rozstrzygnięcie wyniku terminalnego.
	_resolve_outcome()

	# Faza 8 — dopisanie zdarzeń w stabilnej kolejności.
	_flush_events()

	# Faza 9 — nowy snapshot jest dostępny przez get_state_snapshot().


func is_finished() -> bool:
	return _state != null and _state.is_finished()


func get_tick() -> int:
	return _state.tick


func get_outcome() -> String:
	return _state.outcome


## Kopia pełnego stanu dla warstwy prezentacji i testów.
func get_state_snapshot() -> Dictionary:
	return _state.to_snapshot()


## Kanoniczna, jawnie uporządkowana reprezentacja stanu.
func get_canonical_snapshot() -> String:
	return _state.to_canonical()


## Kopia wpisów logu.
func get_event_log() -> Array[Dictionary]:
	return _event_log.get_entries()


## Kanoniczna serializacja logu: "tick|subject|event|reason" w wierszach.
func get_canonical_log() -> String:
	return _event_log.to_canonical()


func get_last_events(count: int) -> Array[Dictionary]:
	return _event_log.get_last_entries(count)


## Wynik nocy: przegrana, gdy którykolwiek intruz dotarł do celu; wygrana, gdy
## wszyscy są wykryci; w przeciwnym razie limit ticków. Dla jednego intruza to
## dokładnie reguła sprzed E4a (`docs/DECISIONS.md`, 2026-09-24, E4a).
func _resolve_outcome() -> void:
	var any_success := false
	var all_detected := true
	for intruder: IntruderScript in _state.intruders:
		if intruder.state == IntruderScript.STATE_SUCCESS:
			any_success = true
		if intruder.state != IntruderScript.STATE_DETECTED:
			all_detected = false

	if any_success:
		_state.outcome = SimulationState.OUTCOME_INTRUDER_SUCCESS
	elif all_detected:
		_state.outcome = SimulationState.OUTCOME_INTRUDER_DETECTED
	elif _state.tick >= _state.max_ticks:
		_state.outcome = SimulationState.OUTCOME_TICK_LIMIT

	if _state.is_finished():
		_queue(SUBJECT_SIMULATION, "FINISHED", _state.outcome.to_lower())


func _queue(subject: String, event: String, reason: String) -> void:
	_pending_events.append({
		"subject": subject,
		"event": event,
		"reason": reason,
	})


func _flush_events() -> void:
	for pending: Dictionary in _pending_events:
		_event_log.append(
			_state.tick,
			String(pending["subject"]),
			String(pending["event"]),
			String(pending["reason"]))
	_pending_events.clear()

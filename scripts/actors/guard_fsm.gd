## Domenowa maszyna stanów strażnika wraz z jego deterministycznym ruchem.
##
## Liczniki kolejnych ticków widoczności — po jednym na intruza, w kolejności ID —
## należą do tego stanu domenowego, nie do żadnego node'a. Strażnik ma jeden stan
## ciała (PATROL / SUSPICION / RETURN / ALARM) niezależnie od liczby intruzów.
## Ruch między waypointami: najpierw oś X, potem oś Y, najwyżej jedna komórka
## na tick, bez omijania przeszkód.
##
## `ALARM` jest terminalny: strażnik zatrzymał intruza (albo kilku wykrytych
## w tym samym ticku) i jest zajęty — liczniki są zamrożone, nie ma przejść
## ani kolejnych wykryć (`docs/DECISIONS.md`, 2026-09-24, E4a).
class_name GuardFsm
extends RefCounted

const STATE_PATROL := "PATROL"
const STATE_SUSPICION := "SUSPICION"
const STATE_ALARM := "ALARM"
const STATE_RETURN := "RETURN"

const ALL_STATES: Array[String] = [STATE_PATROL, STATE_SUSPICION, STATE_ALARM, STATE_RETURN]

## Jedyne dozwolone przejścia FSM strażnika. Test opiera się na tej tabeli.
const ALLOWED_TRANSITIONS: Dictionary = {
	STATE_PATROL: [STATE_SUSPICION],
	STATE_SUSPICION: [STATE_ALARM, STATE_RETURN],
	STATE_RETURN: [STATE_PATROL, STATE_SUSPICION],
	STATE_ALARM: [],
}

## Liczba kolejnych ticków widoczności, po której strażnik wszczyna alarm.
const ALARM_STREAK := 2

var id: String
var state: String
var position: Vector2i
var facing: Vector2i
var waypoint_index: int
## Liczniki kolejnych ticków widoczności, po jednym na intruza (kolejność ID).
var visible_streaks: Array[int] = []
var resume_point: Vector2i
var view_range: int

## Najdłuższa bieżąca seria widoczności. Dla jednego intruza to jego licznik —
## dokładnie dawne pole `visible_streak`.
var visible_streak: int:
	get:
		var longest := 0
		for streak: int in visible_streaks:
			longest = maxi(longest, streak)
		return longest

var _start_position: Vector2i
var _start_facing: Vector2i
var _waypoints: Array[Vector2i] = []
var _intruder_count: int


func _init(
		p_id: String,
		p_start: Vector2i,
		p_facing: Vector2i,
		p_waypoints: Array[Vector2i],
		p_view_range: int,
		p_intruder_count := 1) -> void:
	id = p_id
	_start_position = p_start
	_start_facing = p_facing
	_waypoints = p_waypoints.duplicate()
	view_range = p_view_range
	_intruder_count = p_intruder_count
	reset()


func reset() -> void:
	state = STATE_PATROL
	position = _start_position
	facing = _start_facing
	waypoint_index = 0
	visible_streaks.clear()
	for i in range(_intruder_count):
		visible_streaks.append(0)
	resume_point = _start_position


func get_waypoints() -> Array[Vector2i]:
	return _waypoints.duplicate()


func current_waypoint() -> Vector2i:
	return _waypoints[waypoint_index]


func is_terminal() -> bool:
	return state == STATE_ALARM


static func is_transition_allowed(from_state: String, to_state: String) -> bool:
	if not ALLOWED_TRANSITIONS.has(from_state):
		return false
	var targets: Array = ALLOWED_TRANSITIONS[from_state]
	return targets.has(to_state)


## Faza ruchu strażnika. Zwraca indeks osiągniętego waypointu albo -1.
## PATROL idzie po waypointach, RETURN wraca do punktu wznowienia,
## SUSPICION i ALARM stoją w miejscu.
func move_step() -> int:
	match state:
		STATE_PATROL:
			var reached := -1
			if position == _waypoints[waypoint_index]:
				reached = waypoint_index
				waypoint_index = (waypoint_index + 1) % _waypoints.size()
			_step_towards(_waypoints[waypoint_index])
			return reached
		STATE_RETURN:
			_step_towards(resume_point)
			return -1
		_:
			return -1


## Faza aktualizacji FSM dla jednego intruza — nakładka na [method update_state_multi].
## Zwraca listę przejść; każde to {"from": String, "to": String, "reason": String}.
func update_state(sees_intruder: bool, intruder_marked := false) -> Array[Dictionary]:
	var result := update_state_multi([sees_intruder] as Array[bool], [intruder_marked] as Array[bool])
	return result["transitions"]


## Faza aktualizacji FSM. [param sees] i [param marked] mają po jednym elemencie
## na intruza, w kolejności ID; intruz już wykryty albo u celu ma `sees = false`.
## Zwraca `{"transitions": Array[Dictionary], "detected": Array[int]}` —
## przejścia w stabilnej kolejności i indeksy intruzów wykrytych w tym ticku.
##
## Namierzony intruz (kamera) wystarcza do alarmu po jednym ticku widoczności —
## pierwsza obserwacja daje w tym samym ticku `SUSPICION`, a zaraz po nim `ALARM`.
## Strażnik zawsze przechodzi przez `SUSPICION`, więc tabela przejść się nie zmienia.
func update_state_multi(sees: Array[bool], marked: Array[bool]) -> Dictionary:
	assert(sees.size() == _intruder_count and marked.size() == _intruder_count,
		"update_state_multi: oczekiwano %d intruzów" % _intruder_count)
	var transitions: Array[Dictionary] = []
	var detected: Array[int] = []
	var sees_any := sees.has(true)

	match state:
		STATE_PATROL:
			if sees_any:
				_start_streaks(sees)
				resume_point = position
				transitions.append(_transition(STATE_SUSPICION, "intruder_visible"))
				_escalate_if_confirmed(transitions, detected, marked)
		STATE_SUSPICION:
			if sees_any:
				for i in visible_streaks.size():
					visible_streaks[i] = visible_streaks[i] + 1 if sees[i] else 0
				_escalate_if_confirmed(transitions, detected, marked)
			else:
				_start_streaks(sees)
				transitions.append(_transition(STATE_RETURN, "target_lost"))
		STATE_RETURN:
			if sees_any:
				_start_streaks(sees)
				resume_point = position
				transitions.append(_transition(STATE_SUSPICION, "intruder_reacquired"))
				_escalate_if_confirmed(transitions, detected, marked)
			elif position == resume_point:
				transitions.append(_transition(STATE_PATROL, "resume_point_reached"))
		STATE_ALARM:
			pass

	return {"transitions": transitions, "detected": detected}


## Nowa seria obserwacji: 1 dla każdego widocznego intruza, 0 dla pozostałych.
func _start_streaks(sees: Array[bool]) -> void:
	for i in visible_streaks.size():
		visible_streaks[i] = 1 if sees[i] else 0


## `SUSPICION → ALARM`, gdy któryś widoczny intruz osiągnął próg: dwa kolejne
## ticki widoczności albo jeden, gdy jest namierzony. Wykryci są wszyscy, którzy
## osiągnęli próg w tym ticku (po ID). Powód mówi, co przeważyło dla pierwszego.
func _escalate_if_confirmed(
		transitions: Array[Dictionary],
		detected: Array[int],
		marked: Array[bool]) -> void:
	for i in visible_streaks.size():
		var threshold := 1 if marked[i] else ALARM_STREAK
		if visible_streaks[i] > 0 and visible_streaks[i] >= threshold:
			detected.append(i)
	if detected.is_empty():
		return
	var reason := "intruder_visible_consecutive_ticks" if visible_streaks[detected[0]] >= ALARM_STREAK \
		else "intruder_marked_by_camera"
	transitions.append(_transition(STATE_ALARM, reason))


## Ruch o najwyżej jedną komórkę: najpierw oś X, potem oś Y.
## Kierunek patrzenia zawsze pozostaje kardynalny.
func _step_towards(target: Vector2i) -> void:
	if position.x != target.x:
		var dx := signi(target.x - position.x)
		facing = Vector2i(dx, 0)
		position.x += dx
	elif position.y != target.y:
		var dy := signi(target.y - position.y)
		facing = Vector2i(0, dy)
		position.y += dy


func _transition(to_state: String, reason: String) -> Dictionary:
	var from_state := state
	state = to_state
	return {"from": from_state, "to": to_state, "reason": reason}

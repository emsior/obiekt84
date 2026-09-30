"""Niezależna replika reguł rdzenia OBIEKT '84: N strażników, N intruzów, jedna kamera.

Nie dzieli kodu z GDScript. Czyta te same pliki poziomów (`levels/*.json`, format 1 i 2)
i odtwarza kanoniczny event log (`tick|subject|event|reason`) oraz końcowy snapshot
w formacie silnika.

Fazy ticka (jak w `docs/ARCHITECTURE.md`):
1. tick + 1;
2. intruzi w stanie MOVE robią krok trasy, po ID;
3. strażnicy ruszają się po ID (WAYPOINT_REACHED przy wejściu na węzeł);
4. kamera namierza intruzów w polu widzenia (MARKED raz na intruza);
5. FOV każdej pary strażnik–intruz (tylko intruzi MOVE);
6. FSM strażników po ID, potem stany intruzów po ID;
7. wynik.

Strażnik ma jeden stan ciała i licznik widoczności dla każdego intruza. ALARM jest
terminalny (strażnik zajęty), a jego liczniki zamarzają. Jeden strażnik może w jednym
ticku zatrzymać kilku intruzów. Namierzonego przez kamerę wystarczy zobaczyć raz.
Wynik: którykolwiek SUCCESS -> INTRUDER_SUCCESS; wszyscy DETECTED -> INTRUDER_DETECTED;
tick >= max_ticks -> TICK_LIMIT.
"""
import json


def build_route(corners):
    """Trasa komórka po komórce: najpierw oś X, potem Y, między kolejnymi narożnikami."""
    route = [tuple(corners[0])]
    for target in corners[1:]:
        x, y = route[-1]
        while x != target[0]:
            x += 1 if target[0] > x else -1
            route.append((x, y))
        while y != target[1]:
            y += 1 if target[1] > y else -1
            route.append((x, y))
    return route


def visible(origin, facing, view_range, target):
    """FOV całkowitoliczbowy: dist² ≤ range², dot > 0, cross² ≤ dot²."""
    dx, dy = target[0] - origin[0], target[1] - origin[1]
    if dx == 0 and dy == 0:
        return False
    if dx * dx + dy * dy > view_range * view_range:
        return False
    dot = dx * facing[0] + dy * facing[1]
    if dot <= 0:
        return False
    cross = dx * facing[1] - dy * facing[0]
    return cross * cross <= dot * dot


def _sign(v):
    return (v > 0) - (v < 0)


class Guard:
    def __init__(self, guard_id, start, facing, waypoints, view_range, intruder_count):
        self.id = guard_id
        self.state = 'PATROL'
        self.pos = tuple(start)
        self.facing = tuple(facing)
        self.waypoints = [tuple(w) for w in waypoints]
        self.waypoint_index = 0
        self.streaks = [0] * intruder_count
        self.resume = self.pos
        self.view_range = view_range

    def _step_to(self, target):
        if self.pos[0] != target[0]:
            d = _sign(target[0] - self.pos[0])
            self.facing = (d, 0)
            self.pos = (self.pos[0] + d, self.pos[1])
        elif self.pos[1] != target[1]:
            d = _sign(target[1] - self.pos[1])
            self.facing = (0, d)
            self.pos = (self.pos[0], self.pos[1] + d)

    def move(self):
        """Zwraca indeks osiągniętego węzła albo -1."""
        if self.state == 'PATROL':
            reached = -1
            if self.pos == self.waypoints[self.waypoint_index]:
                reached = self.waypoint_index
                self.waypoint_index = (self.waypoint_index + 1) % len(self.waypoints)
            self._step_to(self.waypoints[self.waypoint_index])
            return reached
        if self.state == 'RETURN':
            self._step_to(self.resume)
        return -1

    def update(self, sees, marked):
        """Zwraca (przejścia [(stan, powód)], indeksy zatrzymanych intruzów)."""
        transitions, detected = [], []
        any_seen = any(sees)

        def escalate():
            for i, streak in enumerate(self.streaks):
                threshold = 1 if marked[i] else 2
                if streak > 0 and streak >= threshold:
                    detected.append(i)
            if detected:
                first = detected[0]
                if self.streaks[first] >= 2:
                    reason = 'intruder_visible_consecutive_ticks'
                else:
                    reason = 'intruder_marked_by_camera'
                self.state = 'ALARM'
                transitions.append(('ALARM', reason))

        if self.state == 'PATROL':
            if any_seen:
                self.streaks = [1 if s else 0 for s in sees]
                self.resume = self.pos
                self.state = 'SUSPICION'
                transitions.append(('SUSPICION', 'intruder_visible'))
                escalate()
        elif self.state == 'SUSPICION':
            if any_seen:
                self.streaks = [self.streaks[i] + 1 if sees[i] else 0 for i in range(len(sees))]
                escalate()
            else:
                self.streaks = [0] * len(sees)
                self.state = 'RETURN'
                transitions.append(('RETURN', 'target_lost'))
        elif self.state == 'RETURN':
            if any_seen:
                self.streaks = [1 if s else 0 for s in sees]
                self.resume = self.pos
                self.state = 'SUSPICION'
                transitions.append(('SUSPICION', 'intruder_reacquired'))
                escalate()
            elif self.pos == self.resume:
                self.state = 'PATROL'
                transitions.append(('PATROL', 'resume_point_reached'))
        return transitions, detected


class Intruder:
    def __init__(self, intruder_id, route):
        self.id = intruder_id
        self.route = list(route)
        self.state = 'MOVE'
        self.route_index = 0
        self.pos = self.route[0]
        self.marked = False

    def advance(self):
        if self.state != 'MOVE' or self.at_end():
            return
        self.route_index += 1
        self.pos = self.route[self.route_index]

    def at_end(self):
        return self.route_index >= len(self.route) - 1


def load_level(path):
    """Czyta poziom w formacie 1 (`guard`/`intruder`) albo 2 (`guards`/`intruders`)."""
    with open(path, encoding='utf-8') as f:
        data = json.load(f)
    guards = data['guards'] if 'guards' in data else [data['guard']]
    intruders = data['intruders'] if 'intruders' in data else [data['intruder']]
    camera = data['camera']
    return {
        'guards': [(tuple(g['start']), tuple(g['facing']), g['view_range'],
                    [tuple(w) for w in g['waypoints']]) for g in guards],
        'routes': [build_route(i['route_corners']) for i in intruders],
        'camera': (tuple(camera['position']), tuple(camera['facing']), camera['range']),
        'grid': tuple(data['grid']),
        'max_ticks': data['max_ticks'],
    }


def run(guards_spec, routes, camera, grid=(20, 20), max_ticks=400, hard_limit=500):
    """guards_spec: [(start, facing, view_range, waypoints)], routes: [komórki trasy],
    camera: (pozycja, kierunek, zasięg). Zwraca (wynik, tick, log, snapshot)."""
    n = len(routes)
    guards = [Guard('guard_%02d' % (i + 1), g[0], g[1], g[3], g[2], n)
              for i, g in enumerate(guards_spec)]
    intruders = [Intruder('intruder_%02d' % (i + 1), r) for i, r in enumerate(routes)]
    cam_pos, cam_facing, cam_range = camera
    log = []
    tick = 0
    outcome = 'NONE'
    while outcome == 'NONE' and tick < hard_limit:
        tick += 1
        events = []
        for intruder in intruders:
            intruder.advance()
        for guard in guards:
            reached = guard.move()
            if reached >= 0:
                events.append((guard.id, 'WAYPOINT_REACHED', 'waypoint_%d' % reached))
        for intruder in intruders:
            if (intruder.state == 'MOVE' and not intruder.marked
                    and visible(cam_pos, cam_facing, cam_range, intruder.pos)):
                intruder.marked = True
                reason = 'intruder_in_camera_fov'
                if n > 1:
                    reason += ':' + intruder.id
                events.append(('camera_01', 'MARKED', reason))
        marked = [i.marked for i in intruders]
        sights = [[i.state == 'MOVE' and visible(g.pos, g.facing, g.view_range, i.pos)
                   for i in intruders] for g in guards]
        claimed = [False] * n
        for gi, guard in enumerate(guards):
            transitions, detected = guard.update(sights[gi], marked)
            for state, reason in transitions:
                events.append((guard.id, state, reason))
            for i in detected:
                claimed[i] = True
        for i, intruder in enumerate(intruders):
            if intruder.state != 'MOVE':
                continue
            if claimed[i]:
                intruder.state = 'DETECTED'
                events.append((intruder.id, 'DETECTED', 'guard_alarm'))
            elif intruder.at_end():
                intruder.state = 'SUCCESS'
                events.append((intruder.id, 'SUCCESS', 'route_completed'))
        if any(i.state == 'SUCCESS' for i in intruders):
            outcome = 'INTRUDER_SUCCESS'
        elif all(i.state == 'DETECTED' for i in intruders):
            outcome = 'INTRUDER_DETECTED'
        elif tick >= max_ticks:
            outcome = 'TICK_LIMIT'
        if outcome != 'NONE':
            events.append(('simulation', 'FINISHED', outcome.lower()))
        log += ['%d|%s|%s|%s' % ((tick,) + e) for e in events]

    def cell(v):
        return '%d,%d' % v

    snapshot = ['tick=%d' % tick, 'outcome=%s' % outcome, 'grid_size=%s' % cell(grid)]
    for g in guards:
        snapshot += [
            'guard_id=%s' % g.id,
            'guard_state=%s' % g.state,
            'guard_position=%s' % cell(g.pos),
            'guard_facing=%s' % cell(g.facing),
            'guard_waypoint_index=%d' % g.waypoint_index,
            'guard_visible_streak=%s' % ','.join(str(s) for s in g.streaks),
            'guard_resume_point=%s' % cell(g.resume),
        ]
    for i in intruders:
        snapshot += [
            'intruder_id=%s' % i.id,
            'intruder_state=%s' % i.state,
            'intruder_position=%s' % cell(i.pos),
            'intruder_route_index=%d' % i.route_index,
        ]
    snapshot += [
        'camera_id=camera_01',
        'camera_position=%s' % cell(cam_pos),
        'camera_facing=%s' % cell(cam_facing),
        'camera_range=%d' % cam_range,
    ]
    return outcome, tick, '\n'.join(log), '\n'.join(snapshot)

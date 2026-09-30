"""Replika kontra wszystkie golden logi z `tests/fixtures/`: pełny tekst, bajt w bajt.

Uruchomienie z katalogu repo: `python tools/replica/check_golden.py`.
Kod wyjścia 0 oznacza, że wszystkie golden logi są zgodne i każdy ma swój przypadek.

Każdy przypadek to plik poziomu z `levels/` plus zmiany, które robi test GdUnit4
generujący dany golden log (przesunięty węzeł, kamera, zasięg, limit ticków, dodatkowi aktorzy).
"""
import sys
from pathlib import Path

sys.dont_write_bytecode = True  # bez __pycache__ w drzewie repo

from simn import build_route, load_level, run  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
LEVELS = ROOT / 'levels'
FIXTURES = ROOT / 'tests' / 'fixtures'
SUFFIX = '_golden_log.txt'


def level(name):
    return load_level(LEVELS / name)


def move_waypoint(scn, guard, index, cell):
    start, facing, view_range, waypoints = scn['guards'][guard]
    waypoints = list(waypoints)
    waypoints[index] = cell
    if index == 0:
        start = cell
    scn['guards'][guard] = (start, facing, view_range, waypoints)
    return scn


def set_view_range(scn, guard, view_range):
    start, facing, _, waypoints = scn['guards'][guard]
    scn['guards'][guard] = (start, facing, view_range, waypoints)
    return scn


def set_camera(scn, position, facing):
    scn['camera'] = (position, facing, scn['camera'][2])
    return scn


def add_actors(scn, waypoints, route_corners):
    scn['guards'].append((waypoints[0], (1, 0), 6, waypoints))
    scn['routes'].append(build_route(route_corners))
    return scn


def set_max_ticks(scn, max_ticks):
    scn['max_ticks'] = max_ticks
    return scn


TOP_ROUTE = [(1, 1), (18, 1), (18, 9)]

CASES = {
    # tests/test_l0_golden_log.gd (l0_incident także tests/test_level_data.gd)
    'l0_incident': lambda: level('l0_incident.json'),
    'l0_success': lambda: set_view_range(level('l0_incident.json'), 0, 4),
    'l0_tick_limit': lambda: set_max_ticks(level('l0_incident.json'), 20),
    # tests/test_l0_golden_log.gd, tests/test_main_scene.gd
    'l0_puzzle_default': lambda: level('puzzle_01.json'),
    'l0_puzzle_solution': lambda: set_camera(
        move_waypoint(level('puzzle_01.json'), 0, 2, (16, 8)), (12, 9), (0, 1)),
    # tests/test_multi_actor.gd
    'multi_2x2_all_detected': lambda: add_actors(
        set_camera(level('l0_incident.json'), (3, 3), (0, -1)),
        [(1, 0), (18, 0), (18, 4), (1, 4)], TOP_ROUTE),
    'multi_2x2_one_escapes': lambda: add_actors(
        set_camera(level('l0_incident.json'), (3, 3), (0, -1)),
        [(0, 3), (2, 3), (2, 10), (0, 10)], TOP_ROUTE),
    # tests/test_level_l1.gd
    'l1_sync_default': lambda: level('l1_synchronizacja.json'),
    'l1_sync_solution': lambda: set_camera(
        move_waypoint(level('l1_synchronizacja.json'), 1, 1, (17, 7)), (3, 10), (0, 1)),
    # tests/test_level_final.gd
    'final_default': lambda: level('final.json'),
    'final_solution': lambda: set_camera(
        move_waypoint(level('final.json'), 0, 0, (9, 8)), (12, 12), (1, 0)),
}


def main():
    sys.stdout.reconfigure(encoding='utf-8')
    fixtures = sorted(p.name[:-len(SUFFIX)] for p in FIXTURES.glob('*' + SUFFIX))
    ok = True
    for name in fixtures:
        if name not in CASES:
            print('%-24s BRAK PRZYPADKU W REPLICE' % name)
            ok = False
            continue
        scn = CASES[name]()
        outcome, tick, log, snapshot = run(
            scn['guards'], scn['routes'], scn['camera'], scn['grid'], scn['max_ticks'])
        mine = '[EVENT_LOG]\n' + log + '\n[FINAL_STATE]\n' + snapshot + '\n'
        want = (FIXTURES / (name + SUFFIX)).read_bytes().decode('utf-8').replace('\r\n', '\n')
        same = mine == want
        ok = ok and same
        print('%-24s %-18s t%-4d %s' % (name, outcome, tick, 'zgodny' if same else 'RÓŻNICA'))
    for name in sorted(set(CASES) - set(fixtures)):
        print('%-24s BRAK GOLDEN LOGU' % name)
        ok = False
    print('%d/%d zgodnych' % (sum(1 for n in fixtures if n in CASES), len(fixtures)) if ok else 'NIEZGODNOŚĆ')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())

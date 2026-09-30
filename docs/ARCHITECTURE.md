# Architektura L0

Dokument opisuje wyłącznie to, co istnieje w L0. Nie opisuje hipotetycznej przyszłej gry.

## Granica core / presentation

```text
scripts/core/  +  scripts/actors/      scripts/presentation/  +  scripts/ui/
──────────────────────────────────     ────────────────────────────────────
klasy RefCounted                       node'y Godota
zero node'ów                           Node2D, Control, Button, Label, Timer
zero SceneTree                         Timer wywołuje step()
zero delty i czasu rzeczywistego       czyta snapshot i kopię logu, rysuje
zero inputu                            czyta klawiaturę i mysz
        ── snapshot, kopia event logu ──▶
        ◀── initialize() / step() ──
```

Przepływ jest jednokierunkowy. Rdzeń nie wie, że istnieje scena. Prezentacja nie może zapisać niczego do rdzenia: snapshot i event log są kopiami, a jedyne wejścia zapisujące to `initialize()` i `step()`.

`Simulation.reset()` istnieje w API rdzenia i jest pokryty testami core, ale **prezentacja go nie używa** — uruchomienie nocy, restart i przewijanie budują świeżą `Simulation` przez `initialize()`. Powód w sekcji o przewijaniu niżej.

## Źródło prawdy

Źródłem prawdy jest `SimulationState`. Scene Tree **nie** przechowuje pozycji logicznych, stanów FSM, numeru ticka, faktu wykrycia, waypointów, trasy intruza, wyniku incydentu ani event logu.

Transformacja node'a jest wynikiem prezentacji. Nie wraca do rdzenia, nie wpływa na FOV, ruch, event log ani wynik i nie jest częścią snapshotu domenowego.

## Stały tick 10 Hz

`Simulation.TICKS_PER_SECOND = 10`, `SECONDS_PER_TICK = 0.1`.

To częstotliwość **logiczna**, nie klatkowa. Rdzeń nigdy nie widzi `delta`. `Timer` w `main.tscn` jest wyłącznie tempem wizualnym: każdy `timeout` wywołuje dokładnie jeden jawny `step()`. Jitter Timera nie może zmienić wyniku, bo wynik nie zależy od tego, *kiedy* `step()` został wywołany — tylko od tego, **ile razy**.

Testy rdzenia wołają `step()` w pętli `for`, bez Timera i bez czekania.

## Przepływ jednego ticka

Kolejność faz jest stała i nigdy nie zależy od Scene Tree. Aktorów może być wielu (E4a); w każdej fazie przetwarzamy ich w kolejności ID (`guard_01`, `guard_02`…, `intruder_01`…):

1. **Zwiększenie numeru ticka** — dokładnie raz, na początku kroku.
2. **Ruch intruzów** — każdy intruz w ruchu najwyżej do następnej komórki swojej trasy; wykryty albo u celu stoi.
3. **Ruch strażników** — zależny od stanu FSM: `PATROL` idzie po waypointach, `RETURN` wraca do punktu wznowienia, `SUSPICION` i `ALARM` stoją.
4. **FOV kamery** — per intruz: pierwsza obserwacja **namierza** intruza (jeden wpis `MARKED`; przy kilku intruzach z `:<id_intruza>`); kamera nie wykrywa.
5. **FOV strażników** — każda para strażnik × intruz, tylko intruzi w ruchu.
6. **Aktualizacja FSM** — najpierw strażnicy, potem intruzi. Strażnik ma jeden stan ciała i licznik widoczności per intruz; przy namierzonym intruzie wystarcza jeden tick widoczności do alarmu. Intruz jest wykryty, gdy którykolwiek strażnik zgłosił go w tym ticku; strażnik w `ALARM` jest zajęty i nie wykrywa już nikogo.
7. **Rozstrzygnięcie wyniku terminalnego** — przegrana, gdy którykolwiek intruz dotarł do celu; wygrana, gdy wszyscy są wykryci; inaczej limit ticków.
8. **Dopisanie zdarzeń do logu** — z bufora zebranego w fazach 2–7, w kolejności powstania.
9. **Udostępnienie snapshotu** warstwie prezentacji.

**Wykrycie:** wykrywa wyłącznie strażnik (powód `guard_alarm`). Kamera namierza — obniża próg alarmu strażnika z dwóch kolejnych ticków widoczności do jednego. Namierzenie jest jednorazowe, trwa do końca przebiegu i żyje w stanie intruza (`IntruderScript.marked`), w snapshocie jako `intruder_marked`, ale nie w reprezentacji kanonicznej (`docs/DECISIONS.md`, 2026-09-24, L1-C).

**Priorytet zakończenia:** wykrycie wyprzedza sukces tego samego intruza. Jeżeli w tym samym ticku intruz dotrze na koniec trasy i zostanie wykryty, jest wykryty. Przy kilku intruzach ucieczka któregokolwiek to przegrana, nawet jeśli innego wykryto w tym samym ticku (`docs/DECISIONS.md`, 2026-09-24, E4a).

Po osiągnięciu stanu terminalnego `step()` jest bezpiecznym no-op: nie zwiększa ticka, nie zmienia stanu i nie dopisuje zdarzeń.

## Model danych

Wszystkie pozycje to `Vector2i`. Kierunek patrzenia to jeden z czterech kierunków kardynalnych. Ruch zmienia pozycję najwyżej o jedną komórkę na tick.

Identyfikatory są stabilne i wynikają z indeksu: `guard_01`, `guard_02`…, `intruder_01`, `intruder_02`…, `camera_01`. Strażnik nr 1 i intruz nr 1 to pola `guard_*` i `intruder_route` w `ScenarioL0`; kolejni — `extra_guards` i `extra_intruder_routes`. Snapshot kanoniczny ma blok każdego strażnika i każdego intruza w kolejności ID; dla scenariusza 1+1 jest taki sam jak przed E4a.

Siatka 20 × 20 to para liczb w `Grid`, nie 400 node'ów.

## Ruch bez pathfindingu

- **Intruz** ma kompletną, jawną listę komórek. Osiągnięcie końca trasy bez wykrycia daje `SUCCESS`.
- **Strażnik** ma cztery waypointy. Reguła ruchu: **najpierw oś X, potem oś Y**, jedna komórka na tick, bez omijania przeszkód. Scenariusz jest ręcznie dobrany tak, żeby ta reguła wystarczała.

Żadnego AStar, NavMesh ani `NavigationAgent2D`.

## Walidacja danych scenariusza

Rdzeń przyjmuje scenariusz jako jawne dane i **nigdy ich nie naprawia**. Bez pathfindingu i bez
korekty błędne dane dałyby przebieg nadal deterministyczny, lecz pozbawiony sensu: strażnik szedłby
do waypointu poza siatką, intruz przeskakiwałby komórki.

`ScenarioL0.validate()` zwraca listę problemów — pusta lista oznacza dane poprawne.

| Reguła | Dlaczego |
|---|---|
| dodatnie wymiary siatki | bez nich kontrola granic nie ma o co pytać |
| pozycje startowe, waypointy i cała trasa wewnątrz siatki | `Grid.is_inside` jest jedyną definicją granicy |
| kierunki patrzenia kardynalne | FOV zakłada dokładnie jedną oś |
| kolejne komórki trasy różnią się o jedną komórkę w osi | kontrakt „najwyżej jeden krok na tick" |
| nieujemne zasięgi widzenia, dodatni `max_ticks` | inaczej przebieg nie miałby końca albo FOV sensu |
| `guard_start` równy `guard_waypoints[0]` | edytor przesuwa waypointy; rozjechany start dałby patrol inny niż ten na planszy |
| kamera nie stoi na trasie intruza ani na waypoincie | kamera jest obiektem na planszy, nie może zajmować komórki drogi ani węzła patrolu |

Walidacja zbiera **wszystkie** problemy naraz. `Simulation.initialize()` zatrzymuje się na
niepoprawnych danych, zamiast uruchamiać bezwartościowy przebieg. Pokrycie: `tests/test_scenario.gd`.

## Poziom jako dane

```text
levels/puzzle_01.json ──FileAccess──▶ PlanEditor.load_level_file ──tekst──▶ LevelData.parse ──▶ ScenarioL0 (draft)
   (prezentacja czyta plik)                                          (rdzeń, bez I/O)            │
                                                                                                 ▼
                                                                          Simulation.initialize(draft.duplicate_data())
```

`LevelData.parse(text)` zwraca `{scenario, problems, title, briefing}` — te same cztery klucze na każdej ścieżce.
Najpierw czyta `format_version` (1 albo 2; inna wartość to jeden problem i koniec), potem sprawdza strukturę pliku
(zamknięty zestaw kluczy, typy, liczby całkowite, dokładnie 4 węzły, narożniki trasy w jednej osi i różne od
poprzedniego), rozwija trasy `ScenarioL0._build_route()` i na końcu woła `ScenarioL0.validate()`. Format 2 ma listy
`guards` i `intruders`: element 0 to pola aktora nr 1, kolejne trafiają do `extra_guards` / `extra_intruder_routes`.
`title` i `briefing` to dane prezentacji — są w wyniku parsera, nie w `ScenarioL0` ani w snapshocie.
Scenariusz istnieje tylko przy pustej liście problemów. Rdzeń nie wie, skąd przyszedł tekst: nie ma w nim
`FileAccess`. Przy problemach edytor zgłasza `push_error` i bierze te same dane z `ScenarioL0.create_puzzle()`.
Równoważność pliku i kodu pilnuje `tests/test_level_data.gd`, projekt poziomu L1 — `tests/test_level_l1.gd`
(`docs/DECISIONS.md`, 2026-09-24, E7 i 2026-09-28, E4b).

## Matematyczne FOV

```gdscript
to_target = target - observer
to_target == Vector2i.ZERO            -> niewidoczny (ta sama komórka)
dist² > range²                        -> niewidoczny
dot = to_target · facing;  dot <= 0   -> niewidoczny (cel za obserwatorem)
cross = to_target × facing
cross² <= dot²                        -> widoczny (stożek 90°, 45° na stronę)
```

Wszystko na liczbach całkowitych. Granica zasięgu i granica kąta są **widoczne**. Brak okluzji ścian — w L0 nie ma ścian.

Widok rysuje stożki tą samą funkcją, ale wyłącznie w celach ilustracyjnych; niczego nie liczy na potrzeby logiki.

## Event log

Wpis: `{tick, subject, event, reason}`. Bez timestampów czasu rzeczywistego, bez losowych identyfikatorów, bez zależności od kolejności node'ów.

Kolejność wpisów wynika z kolejności faz ticka. Zdarzenia danego ticka są zbierane do bufora i dopisywane w fazie 8.

Serializacja kanoniczna: jeden wiersz na zdarzenie, stała kolejność pól:

```text
tick|subject|event|reason
```

Nie opieramy dowodu determinizmu na domyślnej serializacji `Dictionary`. Snapshot ma własną kanoniczną reprezentację — jawnie uporządkowaną listę pól `klucz=wartość`.

## Reset

`reset()` ustawia tick na `0`, przywraca stan początkowy strażnika i intruza, zeruje wynik i **kasuje log poprzedniego przebiegu**. `initialize()` nie generuje żadnych zdarzeń, więc stan po resecie jest nieodróżnialny od stanu po inicjalizacji.

Rdzeń trzyma własną kopię scenariusza, więc reset zawsze odtwarza te same dane wejściowe niezależnie od tego, co stało się z obiektem przekazanym do `initialize()`.

`reset()` jest używany przez testy rdzenia. **Warstwa prezentacji go nie woła** — uruchomienie nocy, restart i przewijanie budują świeżą `Simulation` przez `initialize()`, bo każda noc może wnieść inny plan gracza, a `reset()` z definicji wraca do danych, z którymi instancja została zainicjalizowana.

## Warstwa prezentacji

Sześć skryptów, jasno rozdzielonych odpowiedzialnościami:

| Plik | Odpowiedzialność |
|---|---|
| `scripts/presentation/simulation_runner.gd` | koordynator: właściciel fazy PLAN/RUN, tempa, wejścia i cyklu życia `Simulation` |
| `scripts/presentation/plan_editor.gd` | edytor planu: właściciel roboczej kopii `ScenarioL0` (draftu) i bieżącego poziomu z listy `LEVEL_PATHS` (plan domyślny, tytuł, opis), przeciąganie węzłów każdego strażnika i kamery, obrót kamery; rysuje ścieżki patroli |
| `scripts/presentation/level_view.gd` | rysuje planszę, wszystkich aktorów z list snapshotu, trasy, cele i stożki; dla aktorów 2..N trzyma pulę dodatkowych `ActorView` |
| `scripts/presentation/actor_view.gd` | placeholder jednego aktora: kółko, kierunek, opcjonalny numer |
| `scripts/presentation/timeline_view.gd` | rysuje oś czasu przebiegu; odwzorowuje piksel na tick; horyzont obejmuje od razu najdłuższą trasę intruza (noc nie trwa dłużej, bo intruz robi krok co tick bez postoju) |
| `scripts/ui/hud.gd` | pasywny HUD: wyświetla to, co dostanie, i emituje intencje sygnałami (w tym wybór poziomu z paska `LevelBar`) |

Tylko koordynator dotyka `Simulation`. Edytor planu nie zna `Simulation` ani snapshotu — zmienia draft i ogłasza zmianę albo odrzucenie sygnałem. Widoki i HUD dostają gotowe dane i nie decydują o niczym: `level_view` dostaje listę komórek do wyróżnienia, `timeline_view` listę ticków ze zdarzeniami, HUD słownik `ui_state`. HUD nie zna FSM ani reguł — nie interpretuje zdarzeń, tylko oznacza wiersze wskazane przez koordynatora.

**Wejście** (klawiatura i mysz) obsługuje wyłącznie `simulation_runner.gd` w `_unhandled_input`. W fazie PLAN zamienia piksele na komórki i woła `begin_drag` / `drag_to` / `end_drag` edytora; edytor nie widzi `InputEvent`. Rdzeń nigdy nie widzi inputu. Korzeń HUD i pełnoekranowe tło `Background` mają `mouse_filter = IGNORE`, żeby nie przechwytywały kliknięć nad planszą i osią czasu. Pilnuje tego `test_board_mouse_input_reaches_runner_through_viewport`, który wysyła zdarzenia przez `Viewport.push_input`, czyli najpierw przez GUI, a dopiero potem do `_unhandled_input`.

**Fazy PLAN i RUN** (L1-A, `docs/DECISIONS.md` 2026-09-24). W PLAN edytor zmienia draft; każda zmiana powstaje na kopii i przechodzi przez `ScenarioL0.validate()`, więc draft jest zawsze poprawny. Podgląd planu to osobna, nigdy nie krokowana `Simulation` zainicjalizowana kopią draftu — widok czyta z niej snapshot tak samo jak w nocy. Uruchomienie nocy kopiuje draft i przekazuje go przez `initialize()`; przewijanie i restart odtwarzają noc z tej kopii, więc edycja draftu nie może zmienić trwającej nocy. Rdzeń nie ma API edycji ani pojęcia fazy. Warianty incydentu L0 żyją wyłącznie w testach golden log.

**Tempo podglądu** zmienia wyłącznie `wait_time` Timera. Liczba i kolejność wywołań `step()` są bez zmian, więc przebieg przy 0,5× i 2× daje identyczny kanoniczny log.

## Przewijanie przebiegu

`seek_to_tick(n)` nie cofa stanu i nie trzyma historii snapshotów. Buduje **świeżą** `Simulation` na tych samych danych i wykonuje dokładnie `n` kroków.

Działa to **wyłącznie dzięki determinizmowi rdzenia**: ten sam scenariusz zawsze daje ten sam przebieg, więc odtworzony tick jest identyczny z oryginalnym. To jedyne miejsce w UI, które korzysta z kontraktu determinizmu wprost — i jednocześnie jego praktyczny test: gdyby rdzeń przestał być deterministyczny, przewijanie zaczęłoby pokazywać inny przebieg niż ten, który tester przed chwilą oglądał.

Przewijanie zatrzymuje automatyczny przebieg, zachowuje plan nocy i tempo, a cofnięcie się przed tick terminalny zdejmuje stan końcowy.

## Jak działa test deterministyczny

`tests/test_simulation.gd::test_fifty_independent_runs_are_identical`:

1. Przebieg 0 tworzy **referencyjny** kanoniczny log i kanoniczny snapshot końcowy.
2. Przebiegi 1–49 wykonują się w pętli `for`. Każdy tworzy **świeżą instancję** `Simulation` i **świeże dane scenariusza** z `ScenarioL0.create()`.
3. Każdy przebieg kręci `step()` do stanu terminalnego, nie dłużej niż twardy limit 500 kroków.
4. Wynik jest porównywany z referencją **natychmiast**, a referencje do badanego przebiegu wygasają po powrocie z funkcji pomocniczej. W pamięci nigdy nie ma 50 symulacji ani 50 pełnych kopii logu.
5. Przy niezgodności komunikat asercji podaje numer przebiegu, pierwszy różniący się wiersz oraz wartość oczekiwaną i rzeczywistą.

Bez fuzzingu — dane wejściowe są w każdym przebiegu identyczne. Bez Timerów, sceny, inputu i czasu rzeczywistego.

Reset jest sprawdzany **osobnym** testem na tej samej instancji, a 20 cykli Start/Pauza/Restart — osobnym testem integracyjnym sceny.

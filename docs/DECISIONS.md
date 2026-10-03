# Dziennik decyzji

Format wpisu: data, decyzja, uzasadnienie, konsekwencje.

---

## 2026-09-21 — Godot 4.x jako silnik

**Decyzja:** projekt stoi na Godot 4.7.2.stable.official, z `config/features = PackedStringArray("4.7", "Forward Plus")`.

**Uzasadnienie:** projekt szablonowy zastany w repozytorium był już w tej wersji, a lokalnie dostępna binarka to dokładnie 4.7.2.

**Konsekwencje:** otwarcie projektu wymaga Godota 4.7.x. Zejście na starszą gałąź wymagałoby zmiany `config/features`.

---

## 2026-09-21 — GDScript zamiast C#

**Decyzja:** cała logika w GDScript.

**Uzasadnienie:** L0 nie ma wymagań wydajnościowych, a GDScript eliminuje zależność od .NET SDK w CI i skraca pętlę zwrotną.

**Konsekwencje:** brak wariantu mono. Gdyby pojawił się C#, `runtest.cmd` uruchamia dodatkowo `dotnet build`.

---

## 2026-09-21 — GdUnit4 jako jedyny framework testów

**Decyzja:** GdUnit4, bez własnego runnera, bez GUT, bez `assert()` uruchamianego ze sceny.

**Uzasadnienie:** wymóg projektu. GdUnit4 daje raportowanie exit code, parametryzację testów i automatyczne wykrywanie orphan nodes — wszystkie trzy są potrzebne do kontraktu L0.

**Konsekwencje:** plugin jest twardą zależnością projektu i musi być obecny, żeby testy w ogóle się uruchomiły.

---

## 2026-09-21 — Przypięta wersja GdUnit4: v6.2.1, mimo braku deklaracji zgodności z 4.7.2

**Decyzja:** vendorowana wersja **6.2.1**, tag **`v6.2.1`**, źródło <https://github.com/godot-gdunit-labs/gdUnit4>, archiwum źródłowe przypiętego tagu (SHA-256 `ffb48847c46f386bf0c7a716fd68c6dace7d67730775cf7f748adce8ef3ed794`). Skopiowana wyłącznie zawartość `addons/gdUnit4/` do `addons/gdUnit4/`, bez zagnieżdżenia.

**Uzasadnienie:** v6.2.1 to najnowsze stabilne wydanie. Tabela zgodności tej wersji wymienia Godota do **4.7.1 włącznie** — **4.7.2 nie jest wymienione**, także w gałęzi `master`. Jednocześnie jedyna twarda bramka wersji w `addons/gdUnit4/plugin.gd` to **minimum** `Engine.get_version_info().hex < 0x40500`, czyli Godot ≥ 4.5; górnego ograniczenia nie ma, więc 4.7.2 ją przechodzi. Różnica to jeden patch ponad zadeklarowane maksimum. Dodatkowo v6.2.1 zawiera poprawkę `GD-1291` eliminującą fałszywie dodatnie wykrycia orphan nodes, istotną dla testu integracyjnego. Decyzję podjął właściciel projektu, świadomy braku deklaracji.

**Konsekwencje:** ryzyko rozjazdu z nieudokumentowaną zmianą w 4.7.2 jest akceptowane i natychmiast wykrywalne — pełny przebieg testów jest zielony (58/58, exit 0). **Wersji nie zmieniamy bez nowego wpisu w tym pliku.** Gdy pojawi się wydanie GdUnit4 deklarujące 4.7.2, warto je podbić i odnotować tutaj.

---

## 2026-09-21 — Testy headless jako podstawowy tryb walidacji

**Decyzja:** kanoniczna komenda to bezpośrednie wywołanie `res://addons/gdUnit4/bin/GdUnitCmdTool.gd` z `--headless` i `--ignoreHeadlessMode`.

**Uzasadnienie:** dostarczony `runtest.cmd` uruchamia właściwy przebieg **w trybie okienkowym** i w tym środowisku zawiesza się wywołany przez Git Bash (działa z CMD i PowerShell, exit 0). Wywołanie bezpośrednie jest w pełni headless i działa z każdej powłoki. GdUnit4 domyślnie odmawia pracy headless, stąd `--ignoreHeadlessMode`; nasze testy nie używają `InputEvent`, więc ostrzeżenie ich nie dotyczy.

**Konsekwencje:** CI używa komendy bezpośredniej. `runtest.cmd` zostaje jako wariant lokalny, opisany w README wraz z jego ograniczeniem.

---

## 2026-09-21 — Rdzeń oddzielony od Scene Tree

**Decyzja:** logika domenowa to klasy `RefCounted` w `scripts/core/` i `scripts/actors/`. Scene Tree nie jest źródłem prawdy.

**Uzasadnienie:** jedyny sposób, żeby pełny przebieg incydentu dało się wykonać w pętli `for` 50 razy w jednym procesie testowym, bez renderowania i bez czekania na czas rzeczywisty.

**Konsekwencje:** prezentacja komunikuje się z rdzeniem wyłącznie przez `step()`, `reset()` i snapshot. Rdzeń nie tworzy node'ów, więc orphan nodes są wyłącznie problemem testu integracyjnego.

---

## 2026-09-21 — `Vector2i` jako logiczna pozycja

**Decyzja:** wszystkie pozycje i kierunki to `Vector2i`; kierunki wyłącznie kardynalne.

**Uzasadnienie:** liczby całkowite eliminują błąd zaokrąglenia jako źródło niedeterminizmu. Porównania pozycji są dokładne.

**Konsekwencje:** ruch to najwyżej jedna komórka na tick. Przeliczenie na piksele należy wyłącznie do warstwy widoku.

---

## 2026-09-21 — Brak fizyki Godota w logice

**Decyzja:** FOV i wykrycie liczymy całkowitoliczbowym testem stożka. Zero `Area2D`, `CollisionShape2D`, `RayCast2D`, zapytań do serwera fizyki i `atan2()`. Warstwa prezentacji też nie zawiera node'ów fizycznych.

**Uzasadnienie:** silnik fizyki jest zależny od kroku czasowego i kolejności wewnętrznej, czyli jest źródłem niedeterminizmu.

**Konsekwencje:** granica zasięgu i granica kąta są jawnie zdefiniowane jako **widoczne** i przetestowane. Brak zakazu jest pilnowany testem `test_presentation_contains_no_physics_nodes`.

---

## 2026-09-21 — Stały tick 10 Hz

**Decyzja:** `TICKS_PER_SECOND = 10`. Timer prezentacji nie jest zegarem domenowym; jeden `timeout` to dokładnie jeden `step()`.

**Uzasadnienie:** oddziela tempo wyświetlania od kroku logiki. Wynik zależy od liczby wywołań `step()`, nie od tego, kiedy nastąpiły.

**Konsekwencje:** jitter Timera i spadki FPS nie wpływają na wynik. Test integracyjny wyzwala ticki jawną emisją sygnału Timera, bez czekania na czas rzeczywisty.

---

## 2026-09-21 — Kolejność faz ticka i priorytety

**Decyzja:** dziewięć faz w stałej kolejności (opis w `ARCHITECTURE.md`). Przy równoczesnym wykryciu priorytet ma kamera, potem strażnik. Wykrycie wyprzedza sukces intruza w tym samym ticku.

**Uzasadnienie:** bez jawnego rozstrzygnięcia remisów wynik zależałby od kolejności wywołań, czyli od przypadku.

**Konsekwencje:** zmiana kolejności faz zmienia event log, więc łamie test 50/50. Wymaga osobnej decyzji tutaj.

---

## 2026-09-21 — Brak interaktywnego edytora planowania w tej iteracji

**Decyzja:** konfiguracja incydentu żyje w `scripts/core/scenario_l0.gd` jako jawne dane. UI ogranicza się do Start, Pauza/Wznów, Restart.

**Uzasadnienie:** celem L0 jest udowodnienie, że pętla symulacji jest deterministyczna i czytelna. Edytor kamer i waypointów to praca, która nie zmniejsza tego ryzyka.

**Konsekwencje:** zmiana konfiguracji incydentu wymaga edycji kodu. To świadome ograniczenie, nie brak — opisane w README.

---

## 2026-09-21 — `SUSPICION` nie porusza strażnikiem; `RETURN` domknięty o re-akwizycję

**Decyzja:** w stanie `SUSPICION` strażnik stoi w miejscu. Punktem wznowienia jest pozycja w chwili przerwania patrolu. Dodano przejście `RETURN → SUSPICION` przy ponownym dostrzeżeniu celu.

**Uzasadnienie:** kontrakt L0 nie wymaga, żeby strażnik szedł w stronę celu — dodanie „badania terenu" byłoby funkcją spoza zakresu. Przejście `RETURN → SUSPICION` tylko domyka maszynę stanów; bez niego strażnik byłby ślepy podczas powrotu.

**Konsekwencje:** ponieważ strażnik nie schodzi ze ścieżki, `RETURN` trwa w praktyce jeden tick. Przejazd powrotny jest pokryty osobnym testem FSM z przesuniętym punktem wznowienia. Tabela dozwolonych przejść (`GuardFsm.ALLOWED_TRANSITIONS`) jest jedynym źródłem prawdy dla testu „brak niedozwolonych przejść".

---

## 2026-09-21 — Zmiana nazwy katalogu i projektu

**Decyzja:** katalog projektu to `E:\OBJEKT\obiekt84`, `config/name = "OBIEKT '84"`.

**Uzasadnienie:** poprzednia nazwa katalogu `object-'84` zawierała apostrof, który psuje skrypty powłoki, pliki `.cmd` i ścieżki w CI. Nazwa projektu została ujednolicona z nazwą roboczą.

**Konsekwencje:** `config/features`, renderer (`d3d12`) i silnik fizyki 3D (Jolt) pozostały nietknięte, mimo że L0 ich nie używa.

---

## 2026-09-21 — Regresja golden log dla incydentu L0

**Decyzja:** zatwierdzony przebieg incydentu L0 jest zapisany jako artefakt repozytorium `tests/fixtures/l0_incident_golden_log.txt` i porównywany przez `tests/test_l0_golden_log.gd`. Format: plik tekstowy z dwiema sekcjami — `[EVENT_LOG]` z kanonicznym logiem (`tick|subject|event|reason`) i `[FINAL_STATE]` z kanonicznym snapshotem (`klucz=wartość`). Fixture **nigdy** nie jest nadpisywany przez test; aktualizuje się wyłącznie świadomie, razem ze zmianą zasad L0 i wpisem w tym pliku.

**Uzasadnienie:** test 50/50 dowodzi, że przebiegi są **wzajemnie** identyczne, ale przeszedłby także wtedy, gdyby zmiana reguł przesunęła wszystkie 50 przebiegów tak samo. Golden log domyka tę lukę — wiąże wynik z zatwierdzonym zachowaniem. Format tekstowy wybrano zamiast JSON, bo rdzeń **już** produkuje obie kanoniczne reprezentacje (`get_canonical_log()`, `get_canonical_snapshot()`); JSON wymagałby drugiego serializatora i wprowadzał ryzyko zależności od kolejności kluczy `Dictionary`. Publiczne API rdzenia nie zostało zmienione.

**Konsekwencje:** każda zmiana reguł FOV, FSM, kolejności faz ticka albo danych scenariusza zapali ten test na czerwono z dokładnym wskazaniem pierwszego różniącego się zdarzenia. **Czerwonego testu nie wolno „naprawiać" regeneracją fixture'u** — najpierw trzeba ustalić, czy zmiana zachowania była zamierzona. Skuteczność mechanizmu zweryfikowano eksperymentalnie: tymczasowa zmiana `guard_view_range` z 6 na 7 wywołała failure ze wskazaniem indeksu 6 i wartości `37|guard_01|SUSPICION|…` kontra `36|guard_01|SUSPICION|…`; zmianę cofnięto.

---

## 2026-09-21 — Wariant sukcesu jako lokalna modyfikacja danych, bez helpera w rdzeniu

**Decyzja:** druga ścieżka terminalna (`INTRUDER_SUCCESS`) jest pokryta fixturem `tests/fixtures/l0_success_golden_log.txt`. Wariant powstaje przez pobranie świeżych danych z `ScenarioL0.create()` i ustawienie w teście jednego pola: `guard_view_range = 4`. **Nie dodano helpera `create_success_variant()` w `ScenarioL0`** ani żadnej innej zmiany w rdzeniu.

**Uzasadnienie:** `ScenarioL0.create()` za każdym razem buduje nowy obiekt z nowymi tablicami, a `Simulation.initialize()` i tak wykonuje `duplicate_data()`. Modyfikacja zwróconego obiektu jest więc całkowicie izolowana — nie ma współdzielonego stanu, który mogłaby zepsuć. Helper w rdzeniu rozszerzałby publiczne API o dane istotne wyłącznie dla testu. Wartość 4 wybrano po pomiarze wszystkich kandydatów: daje 11 zdarzeń i jako jedyna pokrywa przy okazji pełny cykl `SUSPICION → RETURN → PATROL` (strażnik dostrzega intruza na jeden tick, gubi cel, wraca do patrolu, intruz kończy trasę w 40 ticku). Warianty 1–3 dają 8–9 zdarzeń i strażnik nic nie widzi.

**Konsekwencje:** sukces wynika z normalnej pracy silnika na innych danych wejściowych — nie ma wstrzykiwania zdarzeń, wymuszania outcome ani omijania `step()`. Osobny test pilnuje, że wariant nie przecieka do danych domyślnych. Gdyby w przyszłości pojawił się trzeci wariant, warto rozważyć wspólny helper testowy — ale dopiero wtedy, nie „na zapas".

---

## 2026-09-21 — Trzeci golden fixture: terminalna ścieżka TICK_LIMIT

**Decyzja:** ostatni terminalny wynik silnika (`OUTCOME_TICK_LIMIT`) jest pokryty fixturem `tests/fixtures/l0_tick_limit_golden_log.txt`. Wariant powstaje przez pobranie świeżych danych z `ScenarioL0.create()` i ustawienie w teście jednego pola: `max_ticks = 20`. Podobnie jak wariant sukcesu, **żyje wyłącznie w testach** — w `scripts/core/` nie ma ani helpera, ani zmiany API.

**Uzasadnienie wyboru limitu 20:** wykrycie następuje w 38 ticku, a sukces w 40, więc każdy limit ≤ 37 daje `TICK_LIMIT`. Wartość 20 jest kompromisem między minimalizmem a wartością diagnostyczną: log zawiera trzy minięte waypointy (ticki 1, 7, 15) plus wpis terminalny, a limit wypada **w trakcie** czwartego boku patrolu, a nie na waypoincie — dzięki temu widać wyraźnie, że przebieg został ucięty limitem, a nie zbiegiem okoliczności. Limit 1 dałby dwa zdarzenia i zerową wartość diagnostyczną, limit 37 rozciągałby log bez powodu.

**Zabezpieczenie przed wcześniejszym wykryciem lub sukcesem:** nie było potrzebne żadne dodatkowe wyłączanie detekcji. Wystarczyło, że limit wypada przed 38 tickiem. Test jawnie to weryfikuje: sprawdza, że intruz kończy w stanie `MOVE`, a log nie zawiera zdarzeń `DETECTED` ani `SUCCESS`. Reguły FOV, FSM i detekcji pozostały nietknięte.

**Kolejność warunków, potwierdzona empirycznie:** w fazie 7 `_resolve_outcome()` sprawdza kolejno `DETECTED` → `SUCCESS` → `tick >= max_ticks`, więc **tick limit ma najniższy priorytet**. Uruchomienie z `max_ticks = 38` kończy się `INTRUDER_DETECTED`, nie `TICK_LIMIT` — mimo że w tym samym ticku limit też jest osiągnięty.

**Konsekwencje:** wszystkie trzy terminalne wyniki silnika mają teraz golden regression. Zmiana kolejności faz, warunków terminalnych albo reguł patrolu zapali odpowiedni fixture ze wskazaniem pierwszej różnicy. Zmiana któregokolwiek fixture'u wymaga świadomej decyzji i wpisu w tym pliku.

---

## 2026-09-21 — Kontrakt priorytetu wyników terminalnych

**Decyzja:** gdy w tym samym ticku prawdziwe są jednocześnie wykrycie intruza i warunek `tick >= max_ticks`, wynikiem jest **`INTRUDER_DETECTED`, nie `TICK_LIMIT`**. Reguła jest pilnowana testem `tests/test_simulation.gd::test_detection_has_priority_over_tick_limit_on_same_tick`.

**Uzasadnienie:** priorytet wynika wyłącznie z kolejności gałęzi `if/elif` w `Simulation._resolve_outcome()` (`DETECTED` → `SUCCESS` → `tick >= max_ticks`). Do tej pory była to własność udokumentowana i zmierzona, ale **niepilnowana żadnym testem**. Sprawdzono to eksperymentalnie: po tymczasowym odwróceniu dwóch gałęzi **wszystkie 16 testów golden log przeszło bez zmian**, bo w żadnym z trzech zatwierdzonych przebiegów remis nie występuje. Nowy test tworzy remis jawnie, ustawiając `max_ticks = 38` na świeżych danych — dokładnie w ticku, w którym zapada wykrycie.

**Konsekwencje:** odwrócenie kolejności warunków terminalnych natychmiast zapala ten jeden test, ze wskazaniem błędnego outcome i błędnego powodu wpisu `FINISHED`. Test nie jest czwartym golden fixturem — sprawdza semantyczny kontrakt, a nie pełny przebieg. Zmiana kolejności warunków wymaga świadomej decyzji i wpisu w tym pliku.

---

## 2026-09-21 — Vertical slice L0: dostęp prezentacji do danych i rozmiar okna

**Decyzja 1 — `max_ticks` w snapshocie.** HUD pokazuje `tick / max_ticks`, a limit nie był dostępny poza rdzeniem. Dodano jedno read-only pole do `SimulationState.to_snapshot()`. **Nie ruszono `to_canonical()` ani `canonical_field_names()`**, więc wszystkie trzy golden fixture'y pozostają ważne bez zmian. To jedyna zmiana w `scripts/core/` w tej turze i jest zgodna z zasadą „najpierw dane już dostępne, potem minimalny accessor".

**Decyzja 2 — restart tworzy nową instancję `Simulation`.** Wcześniej Restart wołał `reset()` na tej samej instancji. Vertical slice wymaga świeżego scenariusza i świeżej symulacji, więc `_on_restart_requested()` buduje oba od nowa. To realna zmiana kontraktu sceny: testy integracyjne odczytują teraz `_simulation` ponownie po restarcie, zamiast trzymać starą referencję. `reset()` w rdzeniu pozostaje nietknięty i nadal jest pokryty testami core.

**Decyzja 3 — viewport 1280 × 800.** Domyślne 1152 × 648 nie mieści planszy 560 px razem z HUD, legendą sterowania i panelem dwunastu zdarzeń. Zmieniono wyłącznie `window/size/viewport_*` w `[display]`; renderer, `config/features` i ustawienia fizyki pozostały nietknięte.

**Konsekwencje:** granica core/presentation nie przesunęła się — rdzeń nadal nie zna sceny, nie czyta inputu i nie widzi delty. Wejście z klawiatury obsługuje wyłącznie `simulation_runner.gd` przez `_unhandled_input`. Widok nie ma własnej implementacji FOV: stożki rysuje tą samą funkcją `FovCalculator`, której używa rdzeń, wyłącznie w celach ilustracyjnych.

---

## 2026-09-21 — Warianty incydentu jako dane wejściowe w warstwie prezentacji

**Decyzja:** trzy warianty L0 (wykrycie, sukces intruza, limit ticków) są wybieralne z UI. Ich konfiguracja — `guard_view_range = 4` i `max_ticks = 20` na świeżych danych z `ScenarioL0.create()` — żyje w `scripts/presentation/simulation_runner.gd`. **Nie dodano `ScenarioL0.create_success_variant()` ani żadnego innego publicznego API w rdzeniu.**

**Uzasadnienie:** wariant to zestaw danych wejściowych, nie mechanika. Rdzeń nie potrzebuje wiedzieć, że ktoś chce obejrzeć inne zakończenie — `Simulation` przyjmuje dowolny `ScenarioL0` i pracuje tymi samymi regułami. Konfiguracja dwóch pól powtarza się między testami a koordynatorem, ale to powtórzenie **danych**, nie logiki gry; wyciąganie jej do rdzenia rozszerzyłoby publiczne API o coś potrzebne wyłącznie prezentacji i testom.

**Konsekwencje:** wszystkie trzy zakończenia da się zobaczyć bez edytowania kodu, a rdzeń pozostaje nietknięty — ta tura nie zmieniła ani jednej linii w `scripts/core/` i `scripts/actors/`. Gdyby warianty kiedyś stały się częścią rozgrywki (wybór misji), trzeba będzie je przenieść do danych domenowych i odnotować to tutaj.

---

## 2026-09-22 — Przewijanie przebiegu przez odtworzenie, nie przez historię stanów

**Decyzja:** cofanie i przewijanie w UI (`,`, `Home`, `End`, klik w oś czasu) realizuje `seek_to_tick(n)`, które buduje **świeżą** `Simulation` na tych samych danych i wykonuje dokładnie `n` kroków. Nie ma historii snapshotów, stosu undo ani zapisywania stanów pośrednich.

**Uzasadnienie:** historia stanów kosztowałaby pamięć, wymagała serializacji całego `SimulationState` i wprowadziła drugie źródło prawdy o przeszłości przebiegu — czyli dokładnie to, czego architektura L0 unika. Odtworzenie jest darmowe, bo przebieg ma kilkadziesiąt ticków, a rdzeń nie ma żadnego wejścia poza danymi scenariusza. Przy 38 tickach przewinięcie to 38 wywołań `step()`.

**Konsekwencje — i to jest istotne:** determinizm przestał być wyłącznie właściwością testów, a stał się **warunkiem poprawności funkcji, której używa człowiek**. Gdyby rdzeń przestał być deterministyczny, przewijanie zaczęłoby pokazywać inny przebieg niż ten, który tester przed chwilą oglądał — i byłoby to widoczne gołym okiem, bez patrzenia w testy. Testy 50/50 i golden logi pozostają pierwszą linią obrony, ale przewijanie jest teraz drugą, działającą w czasie rzeczywistym.

Praktyczna konsekwencja dla przyszłych zmian: **każde wprowadzenie stanu, który nie wynika z danych scenariusza i liczby wywołań `step()`, złamie przewijanie.** Dotyczy to w szczególności jakiejkolwiek losowości, zależności od czasu systemowego i trzymania stanu w node'ach. Zakazy z `CLAUDE.md` mają więc od teraz widoczny objaw naruszenia, nie tylko czerwony test.

---

## 2026-09-23 — Czcionki DejaVu dołączone do repozytorium zamiast `SystemFont`

**Decyzja:** w `assets/fonts/` leżą dwie niezmodyfikowane czcionki DejaVu (licencja Bitstream Vera, `assets/fonts/LICENSE_DejaVu.txt`): `DejaVuSansMono.ttf` dla panelu statusu, legendy i event logu (`hud.gd`, `MONOSPACE_FONT`) oraz `DejaVuSans.ttf` jako domyślna czcionka projektu (`gui/theme/custom_font`). Decyzję zatwierdził właściciel („ok czcionka”), bo zasady repo zabraniają dodawania assetów bez decyzji.

**Uzasadnienie:** `SystemFont` działał tylko na desktopie z zainstalowaną czcionką monospace. W eksporcie Web (GitHub Pages) i w kontenerze CI Godot cofał się do czcionki proporcjonalnej. Skutki: 6 testów układu HUD czerwonych wyłącznie w CI, nachodzące na siebie wiersze legendy i logu w przeglądarce oraz puste kwadraty zamiast znaczników `●`, `○`, `►`. Domyślna czcionka Godota nie ma tych znaków, a w przeglądarce nie ma systemowego fallbacku. Obie czcionki DejaVu je mają.

**Konsekwencje:** wygląd jest identyczny na Windows, w CI i w przeglądarce. Build Web rośnie o ok. 1,1 MB (przy 39 MB wasm). Krok instalujący fontconfig w CI został usunięty, bo testy nie zależą już od systemu.

---

## 2026-09-24 — Interaktywna faza planowania (L1-A)

**Decyzja:** zdejmujemy decyzję z 2026-09-21 „Brak interaktywnego edytora planowania w tej iteracji”. Gra ma dwie fazy: **PLAN** — gracz przeciąga cztery waypointy patrolu i kamerę, klik w kamerę obraca ją o 90° zgodnie z ruchem wskazówek zegara — oraz **RUN** — deterministyczny przebieg nocy z tym planem. Z wyniku terminalnego i w każdej chwili RUN gracz wraca do PLAN z zachowanym planem.

Zasady granicy:

- Edytor (`scripts/presentation/plan_editor.gd`) edytuje **wyłącznie roboczą kopię `ScenarioL0` (draft)**, która żyje w warstwie prezentacji. Draft to dane wejściowe, nie stan domenowy — `SimulationState` nadal jest jedynym źródłem prawdy przebiegu.
- Rdzeń dostaje draft wyłącznie przez `initialize(draft.duplicate_data())`. Nie wie o UI, nie ma API edycji i nie zna pojęcia fazy.
- Prezentacja **nigdy nie pisze do stanu `Simulation`**. Podgląd w fazie PLAN to osobna, nigdy nie krokowana instancja `Simulation` zainicjalizowana draftem — widok czyta z niej snapshot, tak samo jak w RUN.
- Każda zmiana draftu jest walidowana przez `ScenarioL0.validate()` na kopii. Odrzucona zmiana nie dotyka draftu, a gracz widzi pierwszy komunikat walidacji. Po każdej zmianie `guard_start = guard_waypoints[0]`.

Zmiany w rdzeniu, wyłącznie addytywne:

- `ScenarioL0.create_puzzle()` — dane zagadki. Te same wymiary, trasa intruza, kamera i zasięgi co `create()`; inny jest tylko patrol: `(10,4) (16,4) (16,8) (10,8)`. Dolny bok jest za wysoko — strażnik dostrzega intruza w 32 ticku, gubi go w 33, wraca do patrolu, a intruz kończy trasę w 40 (`INTRUDER_SUCCESS`). Przegrana wynika z ustawienia patrolu, nie z osłabienia strażnika (`guard_view_range` pozostaje 6). **`create()` zostało bez zmian**, więc trzy istniejące golden fixture'y są nietknięte.
- `validate()` zyskał dwie reguły: `guard_start` musi być równy `guard_waypoints[0]` (inaczej edytor mógłby rozjechać start i patrol) oraz kamera nie może stać na komórce trasy intruza ani na waypoincie.

**Uzasadnienie:** L0 udowodnił, że pętla symulacji jest deterministyczna i czytelna. Bez możliwości zmiany planu build jest odtwarzaczem incydentu, a nie grą — test komercyjno-projektowy wymaga, żeby gracz mógł przegrać, poprawić plan i wygrać. Edytor zmienia tylko dane wejściowe, więc wszystkie gwarancje determinizmu, golden logi i przewijanie pozostają w mocy bez zmian w regułach.

**Konsekwencje:**

- Trzy warianty incydentu (wykrycie, sukces, limit ticków) znikają z UI razem z klawiszami `1`/`2`/`3`. Żyją dalej wyłącznie w testach golden log. Zastępuje to decyzję z 2026-09-21 „Warianty incydentu jako dane wejściowe w warstwie prezentacji”.
- Dwa nowe, świadomie dodane fixture'y: `tests/fixtures/l0_puzzle_default_golden_log.txt` (plan domyślny → `INTRUDER_SUCCESS`, tick 40) i `tests/fixtures/l0_puzzle_solution_golden_log.txt` (jawnie zapisany plan referencyjny: patrol zagadki + kamera `(17,9)` skierowana w dół → `INTRUDER_DETECTED` przez kamerę, tick 36). Drugi jest pierwszym golden logiem dla powodu `camera_detection`. Oba wygenerował prawdziwy silnik i oba zgadzają się z niezależną repliką reguł policzoną przed implementacją.
- Poza zakresem pozostają: ściany, LOS, pathfinding, zmienna liczba waypointów, edycja trasy intruza i zasięgów, limit czasu na planowanie, strefy behawioralne i zapis planu.
- Dwie poprawki sceny, bez których edytora nie da się obsłużyć myszą: korzeń HUD ma `mouse_filter = IGNORE` (pełnoekranowy `Control` zjadał kliknięcia przed `_unhandled_input`), a przyciski HUD mają `focus_mode = NONE` (po kliknięciu przycisku Spacja trafiała do przycisku z fokusem zamiast do koordynatora). **Uzupełnienie L1-B:** tych dwóch poprawek nie wystarczyło. Pełnoekranowe tło `Background` (`ColorRect` 1280 × 800, domyślnie `mouse_filter = STOP`) też zjadało kliknięcia na planszy i osi czasu. Ujawnił to dopiero test buildu Web prawdziwą myszą, bo testy wołały `_unhandled_input` wprost. Poprawka: `mouse_filter = IGNORE` na `Background`. Pilnuje jej `test_main_scene.gd::test_board_mouse_input_reaches_runner_through_viewport`, który wysyła zdarzenia przez `Viewport.push_input`.

---

## 2026-09-24 — Kamera namierza, strażnik zatrzymuje (L1-C)

**Decyzja:** kamera przestaje wykrywać intruza. Gdy pierwszy raz go zobaczy, intruz staje się **namierzony** (`IntruderScript.marked`, jeden wpis `camera_01|MARKED|intruder_in_camera_fov`). Wykrywa wyłącznie strażnik: przy namierzonym intruzie do alarmu wystarcza mu **jeden** tick widoczności zamiast dwóch — pierwsza obserwacja daje w tym samym ticku `SUSPICION`, a zaraz po nim `ALARM` z powodem `intruder_marked_by_camera`. Patrol zagadki (`ScenarioL0.create_puzzle()`) to teraz `(10,4) (16,4) (16,7) (10,7)`. Wariant W3b wybrał użytkownik po studium L1-C; plan zatwierdził C z warunkami.

**Uzasadnienie — studium L1-C.** Przy regule L1-A kamera i strażnik były niezależnymi detektorami: każda wygrana była albo wygraną samej kamery, albo samego patrolu. Liczby dla patrolu L1-A:

| Pomiar | Wynik | Źródło |
|---|---|---|
| sama kamera, patrol domyślny | 613 / 1420 ustawień (43,2%) | studium: replika + silnik w kopii repo |
| pojedyncze przesunięcie węzła, kamera domyślna | 585 / 1592 (36,7%) | studium: replika + silnik |
| pary węzeł × kamera wymagające obu | 0 / 2 261 344 | studium: replika, dekompozycja zweryfikowana silnikiem na próbce |

Dane bez zmiany reguły tego nie naprawią: krótszy zasięg kamery nadal daje wygrane samej kamery (zasięg 1: 81 / 1420, silnik), a stałe punkty montażu albo zostawiają wygrane kamery (4 punkty przy korytarzu: 8 / 16, silnik), albo odbierają kamerze jakąkolwiek rolę (4 punkty bez widoku trasy: 0 / 16, silnik). Po zmianie reguły i patrolu:

| Pomiar | Wynik | Źródło |
|---|---|---|
| sama kamera, patrol domyślny | **0 / 1420** | test `tests/test_puzzle_design.gd::test_camera_alone_never_wins_with_default_patrol` (silnik, wyczerpująco) |
| pojedyncze przesunięcie węzła, kamera domyślna | 537 / 1592 (33,7%) | studium: replika + silnik |
| pary węzeł × kamera, wygrane | 875 427 / 2 261 344 (38,7%) | studium: replika |
| w tym wymagające obu | 112 507 (12,9% wygranych) | studium: replika, próbka 500 par potwierdzona silnikiem |

Łącznie w studium silnik policzył 19 412 przypadków i zgodził się z repliką w każdym. Plan referencyjny — węzeł 3 na `(16,8)`, kamera `(12,9)` w dół — wygrywa w 32 ticku, a każda jego połowa osobno przegrywa (`test_reference_solution_requires_both_patrol_and_camera`).

**Konsekwencje:**

- Zastępuje regułę z 2026-09-21 („przy równoczesnym wykryciu priorytet ma kamera”): powód wykrycia jest jeden — `guard_alarm`. Stała `Simulation.REASON_CAMERA` zniknęła. Kolejność faz ticka się nie zmienia; zmienia się znaczenie fazy 4.
- Tabela `GuardFsm.ALLOWED_TRANSITIONS` i `ALARM_STREAK = 2` bez zmian — przy namierzeniu strażnik nadal przechodzi przez `SUSPICION`.
- `intruder_marked` jest w `to_snapshot()` (HUD pokazuje `NAMIERZONY`), ale **nie** w `to_canonical()` — nowe pole kanoniczne zmieniłoby `[FINAL_STATE]` wszystkich zatwierdzonych golden logów. Namierzenie wynika jednoznacznie z wpisu `MARKED` w logu; pilnuje tego `test_simulation.gd::test_intruder_marked_matches_single_marked_log_entry`.
- **Trzy golden logi L0 bez zmian** (diff pusty): w przebiegach `ScenarioL0.create()` kamera `(3,3)` patrzy w dół z zasięgiem 5 i nie sięga trasy intruza (najmniejsze y = 12), więc nikt nie jest namierzany.
- **Oba golden logi zagadki świadomie wymienione** (ta sama nazwa plików, nowa treść, wygenerowane silnikiem skryptem spoza repo i porównane ze studium): `l0_puzzle_default_golden_log.txt` — strażnik w ogóle nie widzi intruza, `INTRUDER_SUCCESS` w 40 ticku; `l0_puzzle_solution_golden_log.txt` — `MARKED` w 31, `SUSPICION` + `ALARM` w 32, `INTRUDER_DETECTED` przez `guard_alarm` w 32. Zastępuje to dane zagadki i rozwiązanie z wpisu L1-A powyżej.
- W istniejących testach zmieniły się wyłącznie dane zagadki (węzeł, ticki, powód, nazwa testu rozwiązania); na HEAD `16b6f88` z nową regułą czerwieniało 21 testów, plus 2 testy planu domyślnego zależne od fixture'u. Żaden test ścieżki bez namierzenia nie został osłabiony.

---

## 2026-09-24 — Poziom jako dane (E7, L1-D)

**Decyzja:** poziom to plik `levels/*.json` (`format_version: 1`), a nie kod. Pola odpowiadają `ScenarioL0`: `grid`, `guard` (`start`, `facing`, `view_range`, dokładnie 4 `waypoints`), `intruder.route_corners` (rozwijane istniejącym `ScenarioL0._build_route()`), `camera` (`position`, `facing`, `range`), `max_ticks`; współrzędne jako `[x, y]`. Parser `scripts/core/level_data.gd` (`LevelData.parse(text)`) jest w rdzeniu i nie robi I/O — plik czyta prezentacja (`PlanEditor.load_level_file`). Edytor planu bierze plan domyślny z `res://levels/puzzle_01.json`; przy jakimkolwiek problemie zgłasza `push_error` i wraca do `ScenarioL0.create_puzzle()`.

**Uzasadnienie:** plan nadrzędny (`PLAN_OBIEKT84_od-konca_v0.md`) wymaga szybkiej iteracji poziomów pod playtesty; E7 („format danych poziomu + loader”) jest w tygodniu 1 i blokuje E4 (kolejne poziomy) oraz E2 (ślepe playtesty). Dopóki zagadka była kodem, każdy wariant wymagał zmiany rdzenia.

**Napięcie z `CLAUDE.md` i jego rozstrzygnięcie.** `CLAUDE.md` mówi: „Priorytetem jest działający i deterministyczny L0, nie architektura pod przyszłe poziomy.” L1-D to wprost przygotowanie pod kolejne poziomy. Rozstrzygnięcie: to zdanie ustalało priorytet iteracji L0, a L0 jest domknięty (wszystkie kryteria w `docs/MVP_L0.md`). L1-D nie dodaje niczego z listy „poza zakresem” — brak zapisu gry, kampanii, generowania proceduralnego, zmiennej liczby węzłów, ścian. Plan etapu zatwierdził użytkownik (2026-09-24, 16:18 UTC, okno sesji B), a C zatwierdził plan implementacji z warunkami. `CLAUDE.md` pozostaje bez zmian — jego zmiana należy wyłącznie do użytkownika.

**Zasady parsera:**

- Żadnej cichej korekty. Brak pola, nieznane pole, zły typ, zła liczba współrzędnych, liczba niecałkowita, wartość poza ±1 000 000, `format_version` ≠ 1 i para kolejnych `route_corners` spoza jednej osi (rozwinięcie po cichu dopowiedziałoby zakręt) to problemy z pełną ścieżką pola. Na końcu `ScenarioL0.validate()`.
- `JSON` zwraca każdą liczbę jako float — także w buildzie Web (sonda S1 sesji B). Parser konwertuje ją jawnie na int; float nigdy nie trafia do scenariusza.
- Kolejność komunikatów jest deterministyczna: pola w jawnej kolejności, nieznane klucze po posortowaniu.
- Scenariusz istnieje wyłącznie przy pustej liście problemów.
- **Wyjątek: zduplikowany klucz** w obiekcie JSON nie jest wykrywany — parser JSON Godota 4.7.2 bierze ostatnią wartość (np. `"max_ticks": 400, "max_ticks": 7` daje 7 bez problemu; potwierdziła to recenzja sesji B). Wykrycie wymagałoby własnego tokenizera, co jest poza zakresem E7.

**Konsekwencje:**

- `levels/puzzle_01.json` ≡ `ScenarioL0.create_puzzle()`, `levels/l0_incident.json` ≡ `ScenarioL0.create()`. **Obie fabryki zostają** jako drugie źródło tych samych danych, bo korzystają z nich golden testy. Rozjazd kodu i pliku łapie `tests/test_level_data.gd` (równoważność pole po polu refleksją oraz przebieg z pliku bajt w bajt równy `l0_incident_golden_log.txt` i `l0_puzzle_default_golden_log.txt`). Usunięcie fabryk to osobna decyzja po E4.
- Reguły gry, rdzeń symulacji i wszystkie 5 golden logów bez zmian.
- Eksport bez zmian: sonda S1 potwierdziła, że `levels/*.json` trafia do `index.pck` przy obecnym presecie (`export_filter="all_resources"`), Godot 4.7.2 nie tworzy dla `.json` pliku `.import`, a build Web czyta go przez `FileAccess`.
- Poza zakresem: hot reload, wybór poziomu w HUD, wielu strażników i intruzów, zapis planu gracza.

---

## 2026-09-24 — Rdzeń dla wielu aktorów (E4a)

**Decyzja:** rdzeń obsługuje N strażników × N intruzów przy jednej kamerze. To pierwszy z trzech kroków E4 planu nadrzędnego (L1: 2 strażników, 2 intruzów, 1 kamera, „uczy synchronizacji”): **E4a rdzeń (ten wpis)**, E4b format poziomu v2 i poziom L1, E4c UI. UI, format JSON i poziomy bez zmian. Plan zatwierdził C z warunkami W1–W8; poniższe D1–D8 uwzględniają jego poprawki.

- **D1 — dane.** Pola `guard_*` i `intruder_route` to nadal aktor nr 1. Dodatkowi aktorzy: `extra_guards: Array[Dictionary]` (rekordy z `ScenarioL0.make_guard()`, kształt `start/facing/view_range/waypoints`) i `extra_intruder_routes` (listy `Array[Vector2i]`). `validate()` sprawdza kształt rekordu (brak pola, nadmiarowe pole, zły typ) i te same reguły co dla aktora nr 1, z pełną ścieżką pola (`extra_guards[0].waypoints[1]`); kamera nie może stać na żadnej trasie ani węźle. Rekordy czytamy po kluczu — rdzeń nie iteruje po kluczach ani wartościach słowników. Koszt: asymetria „pierwszy + reszta” w danych (runtime jest symetryczny); E4b może ją zdjąć przy formacie v2.
- **D2 — identyfikatory** z indeksu: `guard_01..`, `intruder_01..`. Kolejność ID jest kolejnością przetwarzania w każdej fazie.
- **D3 — fazy ticka** bez zmian kolejności; w każdej fazie pętla po ID. **Zmienione znaczenie faz:** 5 — FOV liczone dla każdej pary strażnik × intruz i **tylko dla intruzów w ruchu** (wykryty, stojący intruz nie jest celem); 6 — intruz jest wykryty, gdy którykolwiek strażnik w tym ticku zgłosił go jako wykrytego (zamiast „strażnik jest w `ALARM`”); 7 — reguła wyniku D5. Przy jednym intruzie wszystkie trzy zmiany są niewidoczne, bo intruz inny niż `MOVE` kończy noc w tym samym ticku.
- **D4 — strażnik:** jeden stan ciała, licznik widoczności **per intruz**, jedna implementacja (`GuardFsm.update_state_multi`; stare `update_state()` tylko ją woła). `ALARM` pozostaje terminalny: strażnik zatrzymał intruza i jest **zajęty** — liczniki są zamrożone, brak przejść i kolejnych wykryć. Przypadki brzegowe: (a) kilku strażników może w tym samym ticku zająć się jednym intruzem — wszyscy przechodzą w `ALARM`, wpis `DETECTED` jest jeden; (b) jeden strażnik wykrywa kilku intruzów tylko w jednym ticku (wszystkich, którzy wtedy osiągnęli próg). Tabela `ALLOWED_TRANSITIONS` i `ALARM_STREAK = 2` bez zmian.
- **D5 — wynik:** przegrana (`INTRUDER_SUCCESS`), gdy **którykolwiek** intruz dotrze do celu; wygrana (`INTRUDER_DETECTED`), gdy **wszyscy** są wykryci; inaczej `TICK_LIMIT` przy `tick ≥ max_ticks`. Wykrycie wyprzedza sukces **tego samego** intruza w tym samym ticku. Wykrycie jednego intruza i ucieczka drugiego w tym samym ticku to przegrana. Reguła sama tworzy rozwiązanie „prawie dobre” (złapany jeden z dwóch), którego wymaga DoD E4.
- **D6 — zapis.** Snapshot kanoniczny: nagłówek, blok każdego strażnika, blok każdego intruza (po ID), kamera; `guard_visible_streak` to liczniki per intruz rozdzielone przecinkiem. Dla 1+1 bajt w bajt jak wcześniej. `MARKED`: przy jednym intruzie powód `intruder_in_camera_fov` (bez zmian), przy kilku **każdy** wpis ma `:<id_intruza>`, także `intruder_01`. `to_snapshot()`: klucze `guard_*`/`intruder_*` opisują aktora nr 1 (UI bez zmian), nowe listy `guards` i `intruders`.
- **D7 — kamera** jedna; namierza każdego intruza osobno i raz.
- **D8 — tempo intruza (czekanie jako element trasy) przesunięte do E4b.** Wymaga zmiany kontraktu trasy — `validate()` odrzuca dziś krok `(0,0)` — i składni formatu poziomu. **Plan E4b musi to rozstrzygnąć jawnie.**

**Dowody:**

- **Równoważność 1+1** (sonda na silniku, ten sam skrypt na `4211255` i na E4a, porównanie po każdym ticku od 0: log kanoniczny, snapshot kanoniczny i wszystkie klucze `to_snapshot()` sprzed E4a): 4610 przebiegów, 174 020 porównanych ticków, **0 różnic**. Zbiór: `create()` (wariant wykrycia), `create()` z `guard_view_range = 4` (wariant sukcesu), `create()` z `max_ticks = 20` (wariant limitu), `create()` z `max_ticks = 38` (remis wykrycia z limitem), zagadka, rozwiązanie, 1420 ustawień kamery × patrol zagadki, 1592 przesunięcia węzła × kamera domyślna i × kamera rozwiązania. Ścieżki FSM w zbiorze: `SUSPICION → RETURN` w 452 przebiegach, `ALARM` po 2 tickach w 847, `ALARM` po namierzeniu w 385.
- **5 istniejących golden logów i wszystkie istniejące testy bez zmian** (`git diff 4211255` pusty).
- **Dwa nowe golden logi** (dodane, nie zmienione), wygenerowane silnikiem i zgodne bajt w bajt z niezależną repliką reguł w Pythonie: `tests/fixtures/multi_2x2_all_detected_golden_log.txt` — patrol L0 + drugi strażnik na górnym prostokącie, kamera `(3,3)` w górę; `guard_02` zatrzymuje namierzonego `intruder_02` w 18 ticku, `guard_01` zatrzymuje `intruder_01` w 38 → `INTRUDER_DETECTED`, tick 38. `tests/fixtures/multi_2x2_one_escapes_golden_log.txt` — drugi strażnik po lewej; łapie `intruder_01` w 25 ticku, w tym samym ticku namierzony `intruder_02` dochodzi do celu → `INTRUDER_SUCCESS`, tick 25. Replika odtwarza też bajt w bajt wszystkie 5 wcześniejszych fixture'ów.
- **Mutacje:** strażnik w `ALARM` dalej wykrywa → 5 failures w 3 testach; „którykolwiek wykryty = wygrana” → 11 failures w 6 testach.

**Konsekwencje:** 21 nowych testów w `tests/test_multi_actor.gd` (198 łącznie). Dane scenariuszy 2×2 są zapisane jawnie w teście — `ScenarioL0` nie dostał nowej fabryki. Powody przejść strażnika (`intruder_visible`, …) nie zawierają ID intruza; kogo zatrzymano, mówi wpis `DETECTED`.

---

## 2026-09-28 — Format poziomu v2 i poziom L1 „Synchronizacja” (E4b)

**Kontekst:** 28.09 użytkownik zdecydował, że projekt zamykamy jako grę do portfolio. Zakres: trzy poziomy na istniejących mechanikach, termin 12.10. E4b jest pierwszą z pięciu iteracji tego planu. Plan etapu zatwierdził C z warunkami W1–W7.

**Decyzja — format v2** (`scripts/core/level_data.gd`):

- **D1 — schemat.** Pola: `format_version: 2`, `title`, `briefing`, `grid`, `guards` (niepusta lista obiektów `start/facing/view_range/waypoints` — dokładnie 4 węzły), `intruders` (niepusta lista obiektów `route_corners`), `camera`, `max_ticks`. Zestaw kluczy jest zamknięty jak w v1, a ścieżki błędów mają postać `guards[1].waypoints` i `intruders[0].route_corners[2]`.
  - Mapowanie na `ScenarioL0` bez zmian w klasie: element 0 listy → pola aktora nr 1 (`guard_*`, `intruder_route`), kolejne → `extra_guards` (przez `ScenarioL0.make_guard()`) i `extra_intruder_routes`.
  - `validate()` nazywa strażnika `guards[k]` z pliku `extra_guards[k-1]`.
  - `title` i `briefing` to niepusty tekst i dana prezentacji: zwraca je wynik `LevelData.parse`, nie scenariusz ani snapshot.
- **D2 — wersja i kształt wyniku.** `format_version` jest czytany pierwszy.
  - Brak, zły typ albo wartość spoza {1, 2} to dokładnie jeden problem i koniec parsowania, bo bez wersji nie wiadomo, które pola sprawdzać.
  - `LevelData.parse` na każdej ścieżce (pusty tekst, zły JSON, korzeń nie-obiekt, zła wersja, błąd, sukces) zwraca te same cztery klucze: `scenario`, `problems`, `title`, `briefing`. `title` i `briefing` są niepuste tylko dla poprawnego pliku v2.
  - Czytniki strażnika, intruza i kamery są wspólne dla v1 i v2, więc komunikaty o polach v1 są identyczne jak przed E4b. Zmieniły się dwie rzeczy: komunikat o nieobsługiwanej wersji (teraz „obsługiwane: 1, 2”) i to, że problem z wersją jest jedynym zgłaszanym problemem.
- **D3 — pliki.**
  - `levels/puzzle_01.json` przeszedł na v2: te same dane, tytuł „Kamera i patrol”. Równoważność v1 → v2 pilnują istniejące testy: plik ≡ `ScenarioL0.create_puzzle()` pole po polu i przebieg z pliku bajt w bajt równy `l0_puzzle_default_golden_log.txt`.
  - `levels/l0_incident.json` zostaje w v1 jako regresja parsera v1. Testy błędów v1 psują teraz jego słownik zamiast słownika zagadki.
- **D4 — tempo intruza (D8 z E4a): bez mechaniki czekania.**
  - Opóźnienie wyrażamy geometrią trasy. W L1 intruz 2 startuje dalej i wchodzi na wspólną drogę 14 ticków po intruzie 1.
  - Format pozwala też „czekać” wahadłem, czyli ruchem tam i z powrotem (`_late_route` w `tests/test_multi_actor.gd`).
  - Rdzeń i kontrakt trasy bez zmian: `validate()` dalej odrzuca krok `(0,0)`.
  - **Nowa reguła parsera (v1 i v2):** dwa kolejne takie same narożniki to błąd `…route_corners[i]: (x,y) powtórzony — odcinek zerowy`. Wcześniej `_build_route` po cichu go pomijał, a autor mógł go wziąć za postój. Żaden plik w repo nie miał powtórzonego narożnika.
  - **Powrót do tematu:** dopiero poziom, którego nie da się zbudować bez postoju w miejscu. Wtedy potrzebny jest osobny wpis i zmiana reguły kroku w `validate()`.
- **Napięcie z `CLAUDE.md` („Priorytet: L0, nie architektura pod przyszłe poziomy”):** L1 jest w zakresie z decyzji użytkownika z 28.09, a v2 to najmniejszy format, który go opisuje. Rozstrzygnięcie jak przy L1-D; lista „poza zakresem” jest nietknięta.

**Poziom L1 „Synchronizacja”** (`levels/l1_synchronizacja.json`):

- Dane: 2 strażników (zasięg 4), 2 intruzów, kamera `(3,3)` w dół jak w L0. W planie domyślnym kamera nie widzi żadnej trasy.
  - Patrole: `(12,8) (16,8) (16,11) (12,11)` oraz `(13,9) (17,9) (17,12) (13,12)`.
  - Trasy: `(0,14) (10,14) (10,5) (19,5)` — 29 komórek; `(9,19) (0,19) (0,14) (10,14) (10,5) (19,5)` — 43 komórki.
- **Lekcja:** w planie domyślnym obaj strażnicy zatrzymują `intruder_01` w tym samym, 12 ticku (`ALARM` × 2) i obaj są zajęci (E4a, D4). `intruder_02` dochodzi do celu w 42 ticku. Trzeba przestawić patrol w czasie albo użyć kamery.
- Przebiegi (testy `tests/test_level_l1.gd` na silniku):

| Plan | Wynik |
|---|---|
| domyślny | `INTRUDER_SUCCESS`, tick 42; `intruder_01` wykryty, `intruder_02` u celu |
| R1: węzeł 2 strażnika 2 `(17,9)` → `(17,8)` | `INTRUDER_DETECTED`, tick 40 |
| R2: węzeł 3 strażnika 1 `(16,11)` → `(16,10)` | `INTRUDER_DETECTED`, tick 27 |
| „prawie dobre”: węzeł 2 strażnika 2 → `(17,7)`, o komórkę dalej niż w R1 | `INTRUDER_SUCCESS`, tick 42 |
| R3: „prawie dobre” + kamera `(3,10)` w dół | `INTRUDER_DETECTED`, tick 36 |
| kamera `(3,10)` w dół, patrole domyślne | `INTRUDER_SUCCESS`, tick 42 — obaj strażnicy dalej łapią `intruder_01` |

- **„Prawie dobre” rozpoznajemy po sygnaturze:** strażnik 2 `SUSPICION` w 36 ticku, `RETURN target_lost` w 37. Przegrana w 42 ticku to ten sam tick co w planie domyślnym, czyli koniec trasy `intruder_02`. W R3 ten sam jeden tick widoczności w 36 wystarcza, bo intruz jest namierzony (`ALARM intruder_marked_by_camera`).
- **Przestrzeń planów** (testy wyczerpujące na silniku; plany odrzucane przez `validate()` są pominięte):
  - przesunięcie jednego węzła jednego strażnika na dowolną komórkę: **914 z 3184 wygrywa (28,7%)**. Wygrane wg węzła: strażnik 1 — 119/188/151/44, strażnik 2 — 184/111/93/24. Dla porównania ta sama miara dla zagadki L0: 537/1592 (33,7%, replika);
  - sama kamera przy patrolach domyślnych: **0 z 1396** ustawień wygrywa;
  - informacyjnie, poza testami: w losowej próbce 300 przegrywających planów z jednym przesuniętym węzłem (replika, ziarno 7) 60 ratuje jakieś ustawienie kamery.
- **Źródło liczb:** najpierw niezależna replika reguł w Pythonie. Odtwarza bajt w bajt wszystkie 7 wcześniejszych golden logów (sprawdzenie C, 28.09). Potem ten sam wynik na silniku w testach.

**Dowody:**

- Dwa nowe golden logi, wygenerowane silnikiem i zgodne bajt w bajt (pełny tekst) z repliką:
  - `tests/fixtures/l1_sync_default_golden_log.txt` (tick 42);
  - `tests/fixtures/l1_sync_solution_golden_log.txt` (R3, tick 36).
- 7 wcześniejszych golden logów bez zmian.
- Pełne GdUnit4: 216/216, 0 errors / failures / flaky / skipped / orphans, exit 0. W przebiegu bramki (`report_94`) testy wyczerpujące trwają 2,0 s (kamera) i 4,5 s (węzły), a cała suita 12,5 s.
- **Mutacje:**
  - (a) węzeł 2 strażnika 2 w pliku L1 → `(17,8)`: 13 failures w 6 testach;
  - (b) parser gubi strażników 2..N: 15 errors i 10 failures w 9 testach;
  - (c) parser przepuszcza powtórzony narożnik: 4 failures w 1 teście.
- Poprawka długu z L1-A: 8 instrukcji w `tests/test_scenario.gd` z kontynuacjami zlepionymi w jedną linię wróciło do postaci wielowierszowej. Zmieniło się tylko formatowanie — po usunięciu białych znaków i `\` plik jest identyczny z wersją sprzed zmiany.

**Konsekwencje:**

- 18 nowych testów, 216 łącznie: 9 w `tests/test_level_data.gd`, 9 w `tests/test_level_l1.gd`.
- Gra nadal ładuje wyłącznie `puzzle_01.json`. Wybór poziomu, rysowanie wielu aktorów i edycja wielu patroli należą do E4c.
- `PlanEditor.load_level_file` w gałęzi błędu odczytu pliku zwraca dziś dwa klucze. E4c ujednolici go z czterema kluczami `LevelData.parse`, zanim HUD zacznie czytać tytuł.
- Fabryki `ScenarioL0.create()` i `create_puzzle()` zostają (golden testy).

---

## 2026-09-28 — Krok testów w CI bez `-d`, z limitem czasu (I1b)

**Problem:** krok „Testy GdUnit4” w `.github/workflows/ci.yml` uruchamiał Godota z `-d`. Przy błędzie skryptu `-d` zatrzymuje Godota w debuggerze (`debug>`) zamiast zakończyć proces. Lokalnie w żadnym z trzech zmierzonych przypadków z `-d` (błąd parsowania przy stdin odziedziczonym i przy `</dev/null`, błąd wykonania przy `</dev/null`) proces nie zakończył się sam — uruchomienia ucięto po 90 s. Błąd wykonania w teście nie trafiał do raportu. W CI jedyną granicą był `timeout-minutes: 15` całego joba.

**Pomiary** (lokalnie, Godot 4.7.2, kopia `2aa8616`, każde uruchomienie ucięte `timeout 90`; nie opisują stdin kontenera GitHub):

| wariant | exit | czas | log | wynik |
|---|---|---|---|---|
| zielony, `-d`, `</dev/null` | 0 | 9 s | — | 198/198 |
| zielony, bez `-d`, `</dev/null` | 0 | 10 s | 94 kB | 198/198, 0 orphans |
| błąd parsowania, `-d`, stdin odziedziczony | 124 | 90 s | 50 kB | jeden prompt `debug>`, proces czeka na wejście |
| błąd parsowania, `-d`, `</dev/null` | 124 | 91 s | 6,6 MB | 36 081 × `debug>` — EOF nie kończy procesu, pętla |
| błąd parsowania, bez `-d` | 105 | 4 s | 3 kB | czytelny `Parse Error` z plikiem i linią |
| błąd wykonania w teście, `-d`, `</dev/null` | 124 | 91 s | 8,2 MB | test nie zaraportowany, pętla `debug>` |
| błąd wykonania w teście, bez `-d` | 100 | 9 s | 96 kB | 1 error, test `FAILED` z komunikatem |

**Decyzja** (C, 28.09): krok testów w CI bez `-d`, z `timeout 300` i `timeout-minutes: 8`:

```yaml
timeout-minutes: 8
run: timeout 300 godot --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode -c
```

- **Pierwotną przyczyną jest `-d`.** Bez niego zielony wynik jest identyczny (198/198, 0 orphans), a oba rodzaje błędów kończą krok w kilka sekund z czytelnym raportem.
- **`</dev/null` odrzucone**, choć przewidywał je plan portfolio. Przy `-d` pogarsza sprawę: zamiast zawieszenia daje pętlę 36 081 × `debug>` i 6,6 MB logu w 91 s. Bez `-d` jest zbędne.
- **Progi:** `timeout 300` wynika z czasów jobu testów w CI (53 s – 1 min 23 s wg `gh run`), `timeout-minutes: 8` to druga bariera, niezależna od narzędzi w obrazie. `timeout` pochodzi z coreutils. Job `export-web` na tym samym digeście obrazu używa `mkdir` i `mv` z tego samego pakietu i przechodzi na zielono.
- **Rozjazd z `CLAUDE.md` jest dopuszczalny.** `CLAUDE.md` („Testy z terminala”) podaje nadal komendę lokalną z `-d`, a jej zmiana czeka na decyzję użytkownika. Komenda podstawowa w `README.md` i wpis z 2026-09-21 („Testy headless jako podstawowy tryb walidacji”) już teraz nie używają `-d`, więc CI zgadza się z nimi.

**Weryfikacja na `3794459`** (dokładna linia `run:` z nowego `ci.yml`, `godot` jako plik wykonywalny w `PATH`):

- zielony przebieg w drzewie repo: exit 0, 216/216, 0 errors / failures / flaky / skipped / orphans, 15 s (`report_95`);
- kopia z celowym błędem parsowania w pliku testu: exit 105 po 5 s, log 3 kB, `Parse Error` z plikiem i linią, 0 × `debug>`;
- kopia z błędem wykonania w teście: exit 100 po 28 s, log 105 kB, test `FAILED`, podsumowanie 217 przypadków / 1 error, 0 × `debug>`.

W żadnym przypadku limit `timeout 300` nie zadziałał. Pierwszy przebieg CI po pushu sprawdza B (`gh run`): czy krok jest zielony i ile trwa.

---

## 2026-09-28 — Wielu aktorów w grze i wybór poziomu (E4c)

**Kontekst:** I2 z planu domknięcia projektu jako gry do portfolio. Po E4b rdzeń i format poziomu obsługiwały N strażników × N intruzów, ale gra pokazywała i edytowała tylko aktora nr 1 i ładowała wyłącznie zagadkę. Plan etapu zatwierdził C z warunkami W1–W10. **Rdzeń bez zmian:** 0 linii w `scripts/core/` i `scripts/actors/`; wszystko, czego potrzebuje widok, było już w snapshocie (listy `guards` i `intruders`, E4a).

**Decyzje:**

- **D1 — lista poziomów w edytorze.** `PlanEditor.LEVEL_PATHS` (dziś: `puzzle_01.json`, `l1_synchronizacja.json`) — edytor już był właścicielem draftu i ładowania pliku. `DEFAULT_LEVEL_PATH` zostaje i jest równy `LEVEL_PATHS[0]` (test).
  - `select_level(index)` zastępuje draft planem domyślnym poziomu. Zły indeks albo plik z problemem: `edit_rejected` z pierwszym komunikatem, poziom i draft zostają (plik z problemem dodatkowo `push_error`).
  - `reset_to_puzzle()` → `reset_to_default()`: plan domyślny **bieżącego** poziomu. Awaryjny powrót do `ScenarioL0.create_puzzle()` tylko dla poziomu startowego; inny poziom z błędnym plikiem jest odrzucany jak w `select_level`. Zmiana nazwy dotknęła 1 wywołania w testach (`tests/test_plan_editor.gd`) i 1 w koordynatorze.
  - Zmiana poziomu zaczyna go od planu domyślnego — planu poprzedniego poziomu nie przechowujemy („zapis” jest poza zakresem).
- **D2 — loader.** `PlanEditor.load_level_file` w gałęzi błędu odczytu zwraca te same cztery klucze co `LevelData.parse`.
- **D3 — edytor wielu strażników.** Cel przeciągania to (strażnik, węzeł) albo kamera. Kolejność trafienia: kamera (walidacja nie pozwala jej stać na węźle), potem strażnicy w kolejności ID, w obrębie strażnika pierwszy pasujący węzeł.
  - **Wspólna komórka:** walidacja pozwala dwóm strażnikom mieć węzeł w tej samej komórce; łapie się wtedy strażnik o niższym ID. Konsekwencja: węzła strażnika o wyższym ID nie da się złapać, dopóki nie odsunie się węzła strażnika o niższym ID (test).
  - Start **każdego** strażnika podąża za jego węzłem 0; dalej `validate()` jak w L1-A.
  - **Etykiety węzłów:** przy jednym strażniku `1`–`4` jak w L1-A; przy kilku `k.i` (strażnik k, węzeł i) w kolorze strażnika. Odejście od `S1·W1` z planu nadrzędnego: taki tekst nie mieści się w komórce 28 px.
  - Paleta patroli: złoty (strażnik 1, kolor L1-A), fioletowy, różowy (strażnik 3 — do oceny wzrokowej przy poziomie 3, bo leży bliżej czerwieni alarmu).
- **D4 — widok.** Plansza rysuje z list snapshotu trasę i cel każdego intruza (wspólny cel raz), węzły każdego strażnika w jego kolorze i stożek każdego strażnika.
  - **Komórka trasy ma odcień „przebyta” dopiero wtedy, gdy minęli ją wszyscy intruzi, którzy mają ją na trasie.** Przy regule „którykolwiek” wspólny korytarz L1 wyglądałby na przebyty od ok. 12 ticka, choć intruz 2 dopiero nim idzie — to ukrywałoby lekcję poziomu. Dla jednej trasy bez powrotów reguła daje to samo co w L1-A.
  - Aktor nr 1 każdego typu ma węzeł ze sceny; dla aktorów 2..N widok trzyma pulę `ActorView` (tworzone w miarę potrzeby, ukrywane, nie usuwane). Liczba node'ów jest stała przy przełączaniu L0 ↔ L1 (test).
  - `ActorView` rysuje numer aktora na ciele tylko przy więcej niż jednym aktorze danego typu, więc L0 wygląda jak wcześniej.
- **D5 — koordynator.** Wyróżnienia bieżącego ticka szukają podmiotu zdarzenia na listach `guards` / `intruders` (wcześniej tylko aktor nr 1). Wybór poziomu działa tylko w planowaniu.
- **D6 — HUD.**
  - Pasek `LevelBar` nad planszą (x 32–592, y 8–40): przycisk na poziom, aktywny oznaczony `●`, bez fokusu, nieaktywny w nocy. Kontener nie łapie myszy (`mouse_filter = IGNORE`).
  - Status planowania: poziom z tytułem, opis łamany na 65 znaków, wiersz na każdego strażnika, kamera, intruzi, zasada, limit z tempem, przełączniki. Status nocy: wiersz stanu na każdego strażnika i intruza. **Budżet panelu to 11 wierszy** — L0 i L1 go dotrzymują (test w pętli po `LEVEL_PATHS`); układ 3×3 go przekroczy, co trzeba rozwiązać przy poziomie 3.
  - Porażka przy kilku intruzach mówi, który uciekł: `DANE WYKRADZIONE  —  intruz 2  ·  tick 42  ·  plan [P]`. Przy jednym intruzie teksty jak w L1-A.
  - Panel zdarzeń bez zmian: najdłuższy wiersz w L1 ma 69 znaków (`intruder_visible_consecutive_ticks` i `intruder_in_camera_fov:intruder_02` — po 34 znaki powodu), ok. 540 px przy czcionce 13 px w kolumnie 640 px — przycinanie z planu nadrzędnego okazało się niepotrzebne (zrzut ekranu z okna gry).

**Świadomie pominięte:** klawisze wyboru poziomu (wystarczają przyciski), osobne wyróżnienie planu „prawie dobrego” (widać go w logu i na osi czasu, a tick przegranej go nie odróżnia — decyzja przy poziomie 3), zapis planu między poziomami.

**Dowody:** pełne GdUnit4 231/231; mutacje (a) widok rysuje tylko aktora nr 1 → 2 errors i 4 failures, (b) start dodatkowego strażnika nie podąża za węzłem 0 → 8 failures w 2 testach, (c) wynik bez numeru intruza → 1 failure; zrzuty L1 w planie i w nocy (ticki 12, 16, 20, koniec) z prawdziwego okna gry.

**Konsekwencje:** 15 nowych testów (8 w `tests/test_plan_editor.gd`, 5 w `tests/test_main_scene.gd`, 2 w `tests/test_level_data.gd`). `CLAUDE.md`, sekcja „Zakres”: zdanie o edytorze zaktualizowane poleceniem użytkownika (akceptacja planu portfolio 28.09); lista „poza zakresem” bez zmian.

---

## 2026-09-30 — Poziom 3 „Finał” i poprawki planszy (I3)

**Kontekst:** I3 z planu domknięcia projektu jako gry do portfolio — trzeci i ostatni poziom gry. Plan zatwierdził C z warunkami W1–W9. **Rdzeń bez zmian:** 0 linii w `scripts/core/` i `scripts/actors/` — każda nowa reguła byłaby „elementem L2”, a te zostają poza zakresem. Nazwa „poziom 3 «Finał»” świadomie nie brzmi „L2”: L2 planu nadrzędnego to strefa behawioralna i cinkciarz.

**Decyzja — poziom `levels/final.json`:**

- Trasy:
  - intruz 1: (0,3)→(14,3)→(14,9)→(19,9), 26 komórek;
  - intruz 2: (0,16)→(14,16)→(14,9)→(19,9), 27 komórek;
  - intruz 3: (5,19)→(0,19)→(0,9)→(19,9), 35 komórek.

  Intruzi 1 i 2 dochodzą do skrzyżowania (14,9) w tickach 20 i 21, intruz 3 w 29.
- Strażnicy:
  - strażnik 1: (10,9) (14,9) (14,11) (10,11), zasięg 3;
  - strażnik 2: (1,6) (4,6) (4,11) (1,11), zasięg 4 — łapie intruza 3 i nigdy nie widzi pary.
- Kamera (18,16) w dół — nie widzi żadnej trasy.
- **Lekcja:** przy dwóch strażnikach i trzech intruzach strażnik po alarmie jest zajęty (E4a, D4). Wygrana wymaga więc, żeby jeden strażnik zatrzymał dwóch intruzów **w tym samym ticku** — to jedyny wyjątek od reguły „zajęty” (E4a, D4 b).
  - Niezależna sonda sesji B potwierdziła, że każda z 67 wygranych po przesunięciu jednego węzła ma tick z ≥ 2 intruzami wykrytymi naraz (0 wyjątków).
  - Kamera pomaga: namierzonego intruza wystarczy zobaczyć przez jeden tick.

| Plan | Wynik |
|---|---|
| domyślny | `INTRUDER_SUCCESS`, tick 25 — strażnik 1 łapie intruza 2 za wcześnie (`ALARM` w 18), jest zajęty, gdy intruz 1 dochodzi do skrzyżowania; strażnik 2 łapie intruza 3 w 21 |
| R1: węzeł 1 strażnika 1 (10,9) → (8,9) | `INTRUDER_DETECTED`, tick 21 — w jednym ticku strażnik 1 zatrzymuje intruza 1 i 2, strażnik 2 intruza 3 |
| „prawie dobre”: ten sam węzeł → (9,8) | `INTRUDER_SUCCESS`, tick 26 — strażnik 1 zatrzymuje w 20 tylko intruza 1; intruz 2 dochodzi do celu w ostatnim ticku swojej trasy |
| R2: „prawie dobre” + kamera (12,12) w prawo | `INTRUDER_DETECTED`, tick 21 — `MARKED` intruza 2 w 16, w 20 strażnik 1 zatrzymuje intruza 1 i 2 naraz |
| kamera (12,12) w prawo, patrole domyślne | `INTRUDER_SUCCESS`, tick 25 — sama kamera nie naprawia planu |

- **Przestrzeń planów** (testy wyczerpujące na silniku, filtr `validate()`):
  - przesunięcie jednego węzła: **67 z 3184 wygrywa (2,1%)**; wg węzła strażnik 1 — 5/16/23/23, strażnik 2 — 0/0/0/0. Dla porównania L1: 28,7%, L0: 33,7% — finał jest wyraźnie trudniejszy;
  - sama kamera: **0 z 1280**.
- Status HUD przy 2 × 3 mieści się w budżecie 11 wierszy z E4c: PLAN 10, noc 11.
- **Wyróżnienia „prawie dobrego”** osobno nie dodajemy: powód `SUSPICION` nie ma ID intruza, a przypisanie wymagałoby zmiany rdzenia. W finale odróżnia je i tak wynik (intruz 2, tick 26 zamiast intruza 1, tick 25) oraz log.

**Decyzja — poprawki planszy z recenzji I2:**

- **P1 — oś czasu.** Horyzont = `min(max_ticks, max(40, najdłuższa trasa − 1))`, podwajanie zostaje jako bezpiecznik.
  - Noc nie może trwać dłużej niż najdłuższa trasa: intruz robi krok co tick i nie ma postoju (E4b, D4), więc po tylu tickach każdy jest wykryty albo u celu.
  - L0: 40 (bez zmian), L1: 42 — przegrana jest na końcu osi i kliknięcie w koniec ją pokazuje. Finał: 40.
- **P2 — etykieta węzła 1 przy kilku strażnikach.** W planie strażnik zawsze stoi na swoim W1 i zasłaniał etykietę `k.1`. Teraz stoi ona nad komórką; w zerowym wierszu zostaje w komórce, żeby nie wyjść pod pasek poziomów. Jeden strażnik (L0) bez zmian.
- **P3 — korekta reguły cieniowania z E4c.** Komórka trasy jest „przebyta”, gdy minęli ją wszyscy **niewykryci** intruzi, którzy mają ją na trasie. Wykryty intruz już nie idzie, więc reszta jego trasy niczego nie blokuje. W E4c korytarz L1 zostawał niebieski do końca nocy, choć intruz 2 już nim przeszedł. Gdy wszyscy są wykryci, żadna komórka nie czeka.

**Dowody:**

- Dwa nowe golden logi wygenerował silnik i są zgodne bajt w bajt (pełny tekst) z niezależną repliką reguł:
  - `tests/fixtures/final_default_golden_log.txt` (tick 25);
  - `tests/fixtures/final_solution_golden_log.txt` (R2, tick 21).

  Replika odtwarza bajt w bajt wszystkie 11 golden logów w repo.
- Pełne GdUnit4: 245/245 (liczba z przebiegu bramki w `[REVIEW-REQUEST]`).
- **Mutacje:**
  - (a) plan domyślny finału = R1 (start i węzeł 1 strażnika 1 razem na (8,9)) → 8 failures w 3 testach;
  - (b) horyzont znów od 40 → 5 failures w 2 testach;
  - (c) wykryci znów blokują cieniowanie → 1 failure;
  - Z1, silnik (strażnik wykrywa tylko pierwszego intruza, który osiągnął próg) → 11 failures w 5 testach, w tym R1 i R2 finału oraz oba testy podwójnego wykrycia z E4a. Podwójne zatrzymanie pilnują teraz także testy niezdegenerowane (różne pozycje, próg 2 i próg 1 z namierzenia).

**Konsekwencje:**

- 14 nowych testów, 245 łącznie: 9 w `tests/test_level_final.gd`, 4 w `tests/test_main_scene.gd`, 1 w `tests/test_plan_editor.gd`.
- Jedyna zmiana istniejącego testu: lista tytułów w `test_level_list_starts_with_default_level` dostaje „Finał”.
- Gra ma trzy poziomy; `PlanEditor.LEVEL_PATHS` kończy się na `final.json`.

---

## 2026-09-30 — Pakowanie portfolio: README, zrzuty, wersja i replika (I4)

**Kontekst:** I4 z planu domknięcia projektu jako gry do portfolio — pakowanie po ostatnim poziomie (I3). Plan zatwierdził C z warunkami W1–W12. **Logika gry bez zmian:** 0 linii w `scripts/core/`, `scripts/actors/` i `scripts/presentation/`; jedyny nowy kod to stopka w `scripts/ui/hud.gd`.

**Decyzja — README jako case study:**

- Na górze: gra w trzech zdaniach, link do buildu Web, tabela 3 × 3 zrzutów (plan domyślny, jego noc i noc po poprawce na każdym poziomie) i autorstwo „Proch PC (PPC)”.
- Sekcja „Jak grać” przeniesiona wyżej bez zmian treści, poza dwoma zdaniami nieaktualnymi od I3 (cieniowanie tras liczy tylko niewykrytych intruzów; oś czasu od razu obejmuje najdłuższą trasę). Tabela poziomów jest jedna — ta w „Jak grać”.
- Nowe sekcje: „Jak to jest zbudowane” (rdzeń, cofanie przez odtworzenie, poziomy jako dane, sposoby weryfikacji, CI, proces), „Świadome cięcia” (dawne „Świadome ograniczenia tej iteracji” plus brak akcji na żywo i brak playtestów) oraz „Historia iteracji” — jeden wiersz na etap z odnośnikiem do wpisu w tym pliku.
- Siedem sekcji „Zakres …” (L0, L1-A, L1-C, E4a, E4b, I3, E4c) usunięte: w case study czytały się jak dziennik zmian, a ich treść i liczby są we wpisach tego pliku. Nagłówki, do których odsyłają inne dokumenty, zostały.

**Decyzja — zrzuty:** 9 plików PNG 1280 × 800 w `docs/media/`, nagranych wbudowanym Movie Makerem Godota (`--write-movie`, 30 FPS) z czystej kopii commitu `8c91a82` skryptem sterującym spoza repozytorium, bez pobranych narzędzi. Log sterownika w tym samym przebiegu: poziom 1 — tick 40 → 32, poziom 2 — 42 → 40, finał — 25 → 21. Plik `docs/media/.gdignore` wyłącza katalog z importu Godota, więc obrazy nie tworzą plików `*.import` i nie trafiają do buildu. Film AVI i ewentualny GIF zostają poza repozytorium.

**Decyzja — wersja z jednego źródła:** `config/version="1.0"` w `project.godot`. Stopka HUD „v1.0 · Proch PC” czyta ją z `ProjectSettings`, więc w kodzie nie ma numeru wersji. Stopka stoi w lewej kolumnie pod osią czasu (y 768–792), poza planszą, osią z podpisami, paskiem poziomów, panelem zdarzeń i słupkiem HUD; nie łapie myszy ani fokusu.

**Decyzja — replika reguł w repozytorium:** `tools/replica/` (`simn.py`, `check_golden.py`, `README.md`, tylko biblioteka standardowa Pythona). `python tools/replica/check_golden.py` odtwarza bajt w bajt wszystkie 11 golden logów. Twierdzenie z README o niezależnej implementacji da się więc sprawdzić jedną komendą. Replika nie ma kroku w CI — to osobna decyzja, bo zmienia `.github/`.

**Odstępstwo od planu portfolio:** plan przewidywał decyzję właściciela o warunkach udostępniania kodu przed I4. C świadomie pominął ten warunek startu: I4 nie zawiera ani pliku z takimi warunkami, ani zdania o nich w README. Dopisze się je po decyzji właściciela, przed tagiem v1.0.

**Dowody:**

- Pełne GdUnit4 po `--import`, komendą z `ci.yml`: 246/246, 12/12 suit, 0 errors / failures / flaky / skipped / orphans, exit 0 (`report_102`).
- Mutacja: `config/version` zmieniona w kopii repozytorium → czerwony dokładnie test stopki (1 failure).
- Replika: 11/11, exit 0, bez `__pycache__`. Zmiana jednej linii golden logu finału (tick 21 → 22) → exit 1; mutacja reguły w replice (próg dla namierzonego intruza 1 → 2) → 4 z 11 logów niezgodne.
- `--import` w głównym drzewie: `git status` bez plików `*.import`.

**Konsekwencje:**

- 1 nowy test w `tests/test_main_scene.gd` (stopka dla każdego poziomu w planowaniu i po nocy); istniejące testy układu HUD obejmują stopkę bez zmian.
- Link do strony gry na itch.io i GIF dopisuje się, gdy powstaną.

---

## 2026-10-03 — Projekt zamknięty jako gra do portfolio (I5)

**Kontekst:** 28.09 właściciel zdecydował, że OBIEKT '84 zamykamy jako skończoną grę do portfolio, zamiast prowadzić go do bramki GO/KILL 16.11. Plan przewidywał iteracje I1–I5 (plus I1b dla CI); to ostatnia z nich i kodu nie zmienia.

**Stan w chwili zamknięcia (v1.0):** kod gry z commita `8170c30` (I4) plus ten wpis dokumentacyjny.

- **Trzy poziomy z plików danych.** Każdy ma plan domyślny, który przegrywa, i rozwiązanie sprawdzone testem:

  | Poziom | Plik | Lekcja |
  |---|---|---|
  | 1 · Kamera i patrol | `levels/puzzle_01.json` | kamera namierza, strażnik zatrzymuje |
  | 2 · Synchronizacja | `levels/l1_synchronizacja.json` | strażnik po alarmie jest zajęty |
  | 3 · Finał | `levels/final.json` | jeden strażnik zatrzymuje dwóch intruzów w jednym ticku |

- **Rdzeń:**
  - deterministyczny, klasy `RefCounted`, tick 10 Hz;
  - wielu strażników i wielu intruzów, jedna kamera;
  - FOV całkowitoliczbowy;
  - przewijanie przez odtworzenie przebiegu.
- **Testy:** GdUnit4 246/246 (12 suit, 0 errors / failures / flaky / skipped / orphans, `report_102` — ostatni pełny przebieg, I4, 30.09), 11 golden logów. Replika reguł w Pythonie (`tools/replica/check_golden.py`) odtwarza wszystkie 11 bajt w bajt (11/11, exit 0, uruchomiona ponownie 03.10).
- **Publikacja:** CI — testy bez `-d` z limitem czasu, eksport Web, GitHub Pages. Strona na itch.io i tag `v1.0` — po stronie właściciela.

**Świadomie nieprzetestowane** — wymaga ludzi, a playtesty wypadły razem z GO/KILL:

- czas powrotu do planu < 20 s z perspektywy gracza (MVP, L1-A) — technicznie to jeden klawisz albo przycisk; pomiaru P2a nie było;
- czy gracz rozumie z ekranu regułę „kamera namierza — strażnik zatrzymuje” (MVP, L1-C, pytania Q1–Q2);
- czy bez briefingu czytelne są reguła „zajęty strażnik” (poziom 2) i podwójne zatrzymanie (finał);
- ryzyko, że faza RUN jest nudna: gracz ogląda noc, na którą nie ma już wpływu. Nigdy nie zmierzone.

**Dlaczego nie było decyzji GO/KILL:** bramka 16.11 miała rozstrzygnąć o dalszym czasie na grę na podstawie playtestów i zapisów. Po decyzji z 28.09 gra jest zamknięta niezależnie od wyniku, więc bramka nie ma czego rozstrzygać. `docs/PLAYTEST.md` — protokół ślepej sesji w przeglądarce z etapu L1-E (24.09), który nie miał osobnego wpisu w tym pliku — zostaje w repo jako gotowe narzędzie na wypadek powrotu do projektu.

**Konsekwencje:**

- `docs/MVP_L0.md`: dwa kryteria `[ ]` z adnotacją „Nierozstrzygnięte”, bez zmiany na `[x]`.
- `CLAUDE.md`: status projektu, baza testów i sekcja „Następna sesja” — polecenie właściciela z akceptacji planu portfolio 28.09. Lista „poza zakresem” bez zmian.
- `README.md`, „Historia iteracji”: wiersze L1-E i I5, wiersz L0 z odnośnikiem do tego pliku.
- Nowe prace nad grą tylko na wyraźne polecenie właściciela.

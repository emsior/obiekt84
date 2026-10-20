# OBIEKT '84

**English:** [README.en.md](README.en.md)

**Gra logiczna o planowaniu ochrony.** Bronisz tajnego obiektu przed intruzami, którzy idą jawnymi, stałymi trasami. Rozstawiasz patrole strażników i kamerę, uruchamiasz noc, patrzysz, gdzie obrona pękła, i poprawiasz plan. Symulacja jest deterministyczna: ten sam plan zawsze daje tę samą noc.

**Zagraj w przeglądarce:** <https://emsior.github.io/obiekt84/> — nic nie trzeba instalować, wystarczy mysz (z klawiatury przydaje się najwyżej Spacja).

| Poziom | Plan domyślny | Noc planu domyślnego | Noc po poprawce planu |
|---|---|---|---|
| 1 · Kamera i patrol | ![Poziom 1, plan domyślny](docs/media/01_l0_plan.png) | ![Poziom 1: DANE WYKRADZIONE, tick 40](docs/media/02_l0_dane_wykradzione_t40.png) | ![Poziom 1: OBIEKT ZABEZPIECZONY, tick 32](docs/media/03_l0_obiekt_zabezpieczony_t32.png) |
| 2 · Synchronizacja | ![Poziom 2, plan domyślny](docs/media/04_l1_plan.png) | ![Poziom 2: DANE WYKRADZIONE — intruz 2, tick 42](docs/media/05_l1_dane_wykradzione_t42.png) | ![Poziom 2: OBIEKT ZABEZPIECZONY, tick 40](docs/media/06_l1_obiekt_zabezpieczony_t40.png) |
| 3 · Finał | ![Poziom 3, plan domyślny](docs/media/07_final_plan.png) | ![Poziom 3: DANE WYKRADZIONE — intruz 1, tick 25](docs/media/08_final_dane_wykradzione_t25.png) | ![Poziom 3: OBIEKT ZABEZPIECZONY, tick 21](docs/media/09_final_obiekt_zabezpieczony_t21.png) |

Poprawki na zrzutach: poziom 1 — kamera na `(12,9)` w dół i węzeł 3 z `(16,7)` na `(16,8)`; poziom 2 — węzeł 2.2 z `(17,9)` na `(17,8)`; poziom 3 — węzeł 1.1 z `(10,9)` na `(8,9)`. Zrzuty 1280 × 800 nagrane wbudowanym Movie Makerem Godota.

Projekt i wykonanie: **Proch PC (PPC)**.

## Jak grać

Bronisz obiektu przed intruzami, którzy idą jawnymi trasami do celu (żółty znacznik). Każdy strażnik ma cztery punkty patrolu; jest jedna kamera. Przyciski nad planszą wybierają poziom:

| Poziom | Skład | Czego uczy |
|---|---|---|
| 1 · Kamera i patrol | 1 strażnik, 1 intruz, kamera | kamera namierza, strażnik zatrzymuje |
| 2 · Synchronizacja | 2 strażników, 2 intruzów na tej samej drodze, kamera | strażnik po alarmie jest zajęty — dwóch strażników na jednego intruza to jeden zmarnowany |
| 3 · Finał | 2 strażników, 3 intruzów, kamera | jeden strażnik musi zatrzymać dwóch intruzów w tym samym ticku; kamera pomaga, bo namierzonego wystarczy zobaczyć raz |

Zmiana poziomu zaczyna go od planu domyślnego; plan poprzedniego poziomu nie jest zachowywany.

1. **PLAN.** Okno startuje w fazie planowania poziomu 1 z planem domyślnym. **Plan domyślny każdego poziomu przegrywa.** Na planszy widać patrole (ponumerowane węzły i przerywane ścieżki — przy kilku strażnikach każdy ma swój kolor, a węzły mają numery `k.i`: strażnik k, węzeł i), kamerę, stożki widzenia w pozycji startowej i pełne trasy intruzów — zanim noc się zacznie, widać, co jest pilnowane.
   - **przeciągnij węzeł** — przenosi punkt patrolu na komórkę pod kursorem; każdy strażnik zawsze startuje na swoim węźle 1. Gdy węzły dwóch strażników stoją w tej samej komórce, łapie się węzeł strażnika o niższym numerze,
   - **przeciągnij kamerę** — przenosi kamerę,
   - **klik w kamerę** — obraca ją o 90° zgodnie z ruchem wskazówek zegara.

   Upuszczenie poza planszą, kamery na trasie intruza albo na węźle patrolu, lub węzła na kamerze jest odrzucane: element wraca na miejsce, a pod nagłówkiem przez 2 s widać czerwony powód.

   **Kamera namierza, strażnik zatrzymuje.** Kamera sama nie wykrywa intruza — gdy go zobaczy, oznacza go jako namierzonego (`NAMIERZONY` w HUD, `MARKED` w logu). Od tej chwili wystarczy, że strażnik zobaczy go choć przez jeden tick, żeby podnieść alarm; bez namierzenia potrzebuje dwóch ticków z rzędu. Dlatego wygrana zawsze wymaga strażnika, a w planie domyślnym — zmiany patrolu.
2. **NOC (RUN).** **Spacja** albo przycisk **Uruchom noc** — przebieg rusza od razu. To deterministyczna symulacja: ten sam plan zawsze daje tę samą noc.
3. **Wynik.** Zielone `OBIEKT ZABEZPIECZONY` — wszyscy intruzi wykryci, obrona się udała. Czerwone `DANE WYKRADZIONE` — któryś intruz dotarł do celu; przy kilku intruzach komunikat mówi, który. **P** albo **Wróć do planu** przenosi z powrotem do planowania **z zachowanym planem** — poprawiasz i odpalasz noc ponownie. Wrócić można też w trakcie nocy.

Grę da się obsłużyć samą myszą; z klawiatury potrzebna jest najwyżej Spacja.

### Sterowanie — plan

| Wejście | Działanie |
|---|---|
| przycisk nad planszą | wybór poziomu (tylko w planowaniu) |
| przeciągnij węzeł | przeniesienie punktu patrolu dowolnego strażnika |
| przeciągnij kamerę | przeniesienie kamery |
| klik w kamerę | obrót kamery o 90° w prawo |
| Spacja | uruchom noc |
| `R` | przywróć plan domyślny bieżącego poziomu |
| `[` / `]` | tempo podglądu nocy: wolniej / szybciej |
| `F` / `L` | pokaż/ukryj stożki widzenia / panel zdarzeń |

### Sterowanie — noc

| Klawisz | Działanie |
|---|---|
| `P` | **wróć do planu** z zachowanym planem |
| `[` / `]` | tempo podglądu: wolniej / szybciej |
| Spacja | start / pauza automatycznego przebiegu |
| `N` albo `.` | jeden tick do przodu |
| `,` | **jeden tick wstecz** |
| `Home` / `End` | początek / koniec przebiegu |
| klik w oś czasu | przewinięcie do wskazanego ticka |
| `R` | restart nocy **na tym samym planie** |
| `F` | pokaż/ukryj stożki widzenia kamery i strażnika |
| `L` | pokaż/ukryj panel ostatnich zdarzeń |
| Escape | pauza (powrót do stanu neutralnego) |

### Tempo podglądu

| Tryb | Mnożnik | Odstęp między krokami | Efektywnie |
|---|---|---|---|
| Wolno | 0,5× | 0,2 s | 5 ticków/s |
| Normalnie (domyślne) | 1× | 0,1 s | 10 ticków/s |
| Szybko | 2× | 0,05 s | 20 ticków/s |

Tempo zmienia **wyłącznie odstęp czasu** między kolejnymi wywołaniami `Simulation.step()`. Zawartość ticka, ich kolejność, FOV, FSM, event log i wynik pozostają identyczne — przebieg przy 0,5× i 2× daje bit w bit ten sam kanoniczny log. Rdzeń nadal nie widzi czasu rzeczywistego.

`N` zawsze wykonuje dokładnie jeden tick, niezależnie od tempa. Tempo przeżywa restart (`R`) i przejścia między planem a nocą, a po wyniku terminalnym jego zmiana nie wznawia przebiegu.

Wolne tempo jest po to, żeby dało się zobaczyć moment, w którym strażnik podejmuje decyzję: przejście `SUSPICION → ALARM` trwa przy 1× jedną dziesiątą sekundy.

To samo obsługują przyciski w HUD: **Uruchom noc**, **Wróć do planu**, **Plan domyślny**, trzy przyciski tempa oraz **Start**, **Pauza/Wznów**, **Restart** i krok wstecz / naprzód. Przyciski nie przejmują fokusu, więc Spacja zawsze trafia do gry.

### Warianty incydentu L0 — wyłącznie w testach

Trzy zakończenia silnika L0 (wykrycie w 38 ticku, sukces intruza w 40, limit ticków w 20) nie są już wybierane z UI — od L1-A ich miejsce zajął edytor planu. Żyją dalej jako golden logi w testach, bo pilnują reguł silnika (patrz „Regresja golden log” niżej).

### Co widać na ekranie

Nad planszą: pasek poziomów (aktywny oznaczony `●`). Plansza 20 × 20 po lewej: ciemna podłoga, obrys granicy, trasy intruzów zaznaczone komórka po komórce (komórka zmienia odcień dopiero wtedy, gdy przeszli ją wszyscy niewykryci intruzi, którzy mają ją na trasie), waypointy patroli z pogrubionym aktualnym celem (każdy strażnik w swoim kolorze), żółty marker celu, kamera i strażnicy ze znacznikiem kierunku. Przy kilku strażnikach albo intruzach każdy ma na sobie swój numer. Stożki widzenia zmieniają kolor razem ze stanem strażnika: żółty w `PATROL`, jaśniejszy w `SUSPICION`, czerwony w `ALARM`. W fazie planowania nad planszą są dodatkowo numery węzłów, przerywane ścieżki patroli (strażnik chodzi najpierw w osi X, potem w osi Y) i obrys przeciąganego elementu.

HUD po prawej: komunikat końcowy z perspektywy obrońcy (zielony — obiekt zabezpieczony, czerwony — dane wykradzione, z numerem intruza przy kilku, pomarańczowy — limit ticków), podtytuł fazy albo czerwony powód odrzuconej edycji, status `PAUSED` / `RUNNING` / `FINISHED` z tickiem i tempem, stany wszystkich strażników i intruzów, legenda sterowania dla bieżącej fazy oraz panel dziesięciu ostatnich zdarzeń w kolejności chronologicznej. W fazie planowania panel statusu pokazuje poziom i jego opis, węzły każdego patrolu, pozycję i kierunek kamery, trasy i cele intruzów oraz limit ticków.

**Cofanie i przewijanie.** Klawisz `,` cofa symulację o jeden tick, `Home` i `End` skaczą na początek i koniec przebiegu, a kliknięcie w oś czasu przewija do wskazanego ticka. Nie ma tu historii stanów ani mechanizmu undo — działa to **dzięki determinizmowi rdzenia**: „idź do ticka N" to świeża `Simulation` na danych tej nocy (kopii planu z chwili uruchomienia) i dokładnie N kroków. Ten sam scenariusz zawsze daje ten sam przebieg, więc odtworzony tick jest identyczny z oryginalnym. Po zakończonym incydencie można się cofnąć przed moment wykrycia, zwolnić do 0,5× i obejrzeć decyzję strażnika jeszcze raz — stan przestaje być terminalny i przebieg da się doprowadzić do końca ponownie.

**Oś czasu pod planszą.** Pasek pokazuje, gdzie w przebiegu jesteśmy i kiedy coś się działo: pomarańczowe kreski to ticki decyzji, czerwona to zakończenie, biała to bieżący tick. Oś obejmuje co najmniej 40 ticków, a od razu całą najdłuższą trasę intruza — noc nie może trwać dłużej, bo intruz robi krok co tick, więc wynik zawsze mieści się na osi. Limit scenariusza wynosi 400, więc rozciąganie osi do limitu ścisnęłoby cały przebieg w lewy margines.

**Wyróżnienie decyzji.** Gdy w danym ticku wydarzy się coś innego niż rutynowe minięcie waypointu — przejście FSM strażnika, wykrycie przez kamerę, `DETECTED`, `SUCCESS` albo zakończenie przebiegu — komórki podmiotów, których to dotyczy, dostają biały obrys na planszy, a odpowiadające im wpisy w panelu zdarzeń są oznaczone `►`. Dzięki temu widać, że zmiana na mapie i wiersz w logu to ta sama rzecz. Wyróżnienie znika wraz z następnym tickiem, więc przy tempie 0,5× jest wyraźnie czytelne.

Automatyczny przebieg zatrzymuje się sam po osiągnięciu wyniku terminalnego. Restart tworzy świeżą instancję `Simulation` na tym samym planie i czyści panel zdarzeń.

## Jak to jest zbudowane

Godot 4.7 i GDScript, bez pobranych grafik i dźwięków — plansza i aktorzy są rysowani w `_draw()`. Kod dzieli się na **rdzeń symulacji**, który nie zależy od sceny, i **cienką warstwę prezentacji**, która tylko czyta jego stan ([docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)).

**Deterministyczny rdzeń.**

- Klasy domenowe rozszerzają `RefCounted`: bez node'ów, `SceneTree`, `delta`, czasu systemowego i losowości. Rdzeń działa i testuje się headless.
- Stały tick logiczny 10 Hz. Tempo podglądu (0,5× / 1× / 2×) zmienia tylko odstęp między wywołaniami `step()`, nigdy wynik.
- Pole widzenia na liczbach całkowitych: `dist² ≤ range²`, `dot > 0`, `cross² ≤ dot²` — bez fizyki silnika i bez `atan2()`.
- Wielu strażników i intruzów, przetwarzanych w stałej kolejności ID w każdej z dziewięciu faz ticka.

**Cofanie czasu bez historii stanów.** Oś czasu przewija noc, budując symulację od zera i wykonując N kroków. Działa to tylko dlatego, że rdzeń jest deterministyczny — determinizm jest tu funkcją gry, nie tylko własnością testów.

**Poziomy jako dane.** Trzy poziomy gry to pliki w `levels/` o zamkniętym zestawie pól; czwarty plik, `l0_incident.json`, służy tylko testom. Liczby z JSON przychodzą jako float, więc parser konwertuje je jawnie i odrzuca wartości niecałkowite zamiast je zaokrąglać. Nowy poziom to nowy plik (patrz „Jak dodać poziom”).

**Jak sprawdzam, że gra robi to, co twierdzę.**

- **Golden logi:** 11 zatwierdzonych, kanonicznych zapisów przebiegów (log zdarzeń + stan końcowy) w `tests/fixtures/`. Czerwony golden log oznacza regresję albo świadomą zmianę reguł — nigdy powód do regeneracji pliku.
- **Druga, niezależna implementacja reguł** w Pythonie (`tools/replica/`, tylko biblioteka standardowa) odtwarza wszystkie 11 golden logów bajt w bajt: `python tools/replica/check_golden.py`. Zmiana jednej reguły w replice (próg widoczności dla namierzonego intruza 1 → 2) rozjeżdża 4 z 11 logów.
- **Sondy wyczerpujące w testach:** sama kamera, przy domyślnych patrolach, nie wygrywa w żadnym z 1420 ustawień na poziomie 1, 1396 na poziomie 2 i 1280 w finale. W finale wygrywa 67 z 3184 przesunięć jednego węzła patrolu.
- **Równoważność przy zmianie rdzenia:** przejście na wielu aktorów sprawdzono porównaniem tick po ticku z wersją sprzed zmiany — 4610 przebiegów, 0 różnic — oraz mutacjami reguł, które musiały zapalić testy.
- **Testy GdUnit4**, w tym 50 niezależnych przebiegów tego samego planu z identycznym logiem na każdym poziomie. Wynik ostatniego uruchomienia jest w „Testy headless”.

**CI.** Każdy push na `main` uruchamia testy GdUnit4 headless, eksport Web i publikację na GitHub Pages (`.github/workflows/ci.yml`). Build jest jednowątkowy, więc działa na zwykłym hostingu statycznym bez nagłówków COOP/COEP.

**Proces.** Od L1-B każdy etap przed commitem przechodzi recenzję drugiej sesji; zmiany w grze recenzent sprawdza w osobnej kopii repozytorium pełnymi testami, a zależnie od etapu także sondami i buildem Web sprawdzonym myszą w przeglądarce. Od L1-C plan każdego etapu zmieniającego grę jest zatwierdzany przed implementacją. Decyzje i ich uzasadnienia są w [docs/DECISIONS.md](docs/DECISIONS.md), a skrót etapów — w „Historii iteracji”.

## Świadome cięcia

- **Edytor zmienia tylko patrole i kamerę.** Trasy intruzów, zasięgi, liczba strażników i waypointów oraz limit ticków pochodzą z pliku poziomu (`levels/*.json`). Planu gracza nie da się zapisać — zmiana poziomu zaczyna go od planu domyślnego. Wszystkie trzy poziomy są dostępne od razu.
- **Bez akcji na żywo w trakcie nocy** — gracz planuje i ogląda, noc toczy się sama.
- Brak pathfindingu: intruz ma kompletną listę komórek, strażnik chodzi regułą „najpierw oś X, potem oś Y". Żadnego AStar, NavMesh ani `NavigationAgent2D`.
- Brak ścian i pól zablokowanych: w danych scenariusza nie istnieje takie pojęcie, więc nie ma też okluzji ani algorytmu linii widzenia — FOV to czysty test stożka.
- Brak dźwięku, animacji, shaderów, zapisu, ekonomii, metaprogresji i generowania proceduralnego.
- Strażnik w stanie `SUSPICION` stoi w miejscu, więc `RETURN` trwa zwykle jeden tick. Przejazd powrotny jest pokryty osobnym testem FSM.
- Placeholdery wizualne przeskakują między komórkami. Interpolacja byłaby czysto kosmetyczna.
- **Bez playtestów z graczami.** Projekt zamknięto jako grę do portfolio przed rundą testów; kryteria wymagające ludzi (np. czas powrotu do planu, zrozumienie reguły z ekranu) pozostają niezweryfikowane ([docs/MVP_L0.md](docs/MVP_L0.md)).

## Historia iteracji

| Etap | Co wniósł | Decyzja |
|---|---|---|
| L0 | pionowy wycinek: incydent jednego strażnika i jednego intruza, deterministyczny rdzeń bez UI, HUD i golden logi | [2026-09-21, L0](docs/DECISIONS.md#2026-09-21--vertical-slice-l0-dostęp-prezentacji-do-danych-i-rozmiar-okna) |
| L1-A | faza planowania: edytor patrolu i kamery, powrót z nocy do planu z zachowanym planem | [2026-09-24, L1-A](docs/DECISIONS.md#2026-09-24--interaktywna-faza-planowania-l1-a) |
| L1-B | build Web na GitHub Pages; tło sceny przestało zjadać kliknięcia myszy (uzupełnienie wpisu L1-A) | [2026-09-24, L1-A](docs/DECISIONS.md#2026-09-24--interaktywna-faza-planowania-l1-a) |
| L1-C | kamera namierza, strażnik zatrzymuje; sama kamera nie wygrywa w żadnym z 1420 ustawień | [2026-09-24, L1-C](docs/DECISIONS.md#2026-09-24--kamera-namierza-strażnik-zatrzymuje-l1-c) |
| L1-D | poziom jako dane: `levels/*.json` i ścisły parser | [2026-09-24, E7](docs/DECISIONS.md#2026-09-24--poziom-jako-dane-e7-l1-d) |
| L1-E | protokół ślepej sesji testowej w przeglądarce (`docs/PLAYTEST.md`); playtesty się nie odbyły | [2026-10-03, I5](docs/DECISIONS.md#2026-10-03--projekt-zamknięty-jako-gra-do-portfolio-i5) |
| E4a | rdzeń dla wielu strażników i intruzów; scenariusz 1+1 bajt w bajt jak wcześniej | [2026-09-24, E4a](docs/DECISIONS.md#2026-09-24--rdzeń-dla-wielu-aktorów-e4a) |
| E4b | format poziomu v2 i poziom 2 „Synchronizacja” | [2026-09-28, E4b](docs/DECISIONS.md#2026-09-28--format-poziomu-v2-i-poziom-l1-synchronizacja-e4b) |
| I1b | krok testów w CI bez `-d`, z limitem czasu | [2026-09-28, I1b](docs/DECISIONS.md#2026-09-28--krok-testów-w-ci-bez--d-z-limitem-czasu-i1b) |
| E4c | wielu aktorów na planszy i w edytorze, wybór poziomu | [2026-09-28, E4c](docs/DECISIONS.md#2026-09-28--wielu-aktorów-w-grze-i-wybór-poziomu-e4c) |
| I3 | poziom 3 „Finał”; oś czasu obejmuje najdłuższą trasę intruza | [2026-09-30, I3](docs/DECISIONS.md#2026-09-30--poziom-3-finał-i-poprawki-planszy-i3) |
| I4 | README jako case study, zrzuty, wersja w stopce HUD, replika reguł w repozytorium | [2026-09-30, I4](docs/DECISIONS.md#2026-09-30--pakowanie-portfolio-readme-zrzuty-wersja-i-replika-i4) |
| I5 | zamknięcie projektu jako gry do portfolio (v1.0) | [2026-10-03, I5](docs/DECISIONS.md#2026-10-03--projekt-zamknięty-jako-gra-do-portfolio-i5) |

## Wymagania

| Element | Wersja |
|---|---|
| Godot | **4.7.2.stable.official** (wykryta i używana lokalnie) |
| Język | GDScript |
| Framework testów | **GdUnit4 6.2.1**, tag `v6.2.1`, vendorowany w `addons/gdUnit4/` |

Źródło GdUnit4: <https://github.com/godot-gdunit-labs/gdUnit4>, archiwum przypiętego tagu `v6.2.1`.

Plugin jest w repozytorium świadomie — CI i kolejne sesje nie muszą go pobierać. Wersji nie zmieniamy bez wpisu w [docs/DECISIONS.md](docs/DECISIONS.md).

## Otwarcie projektu

1. Uruchom Godot 4.7.x.
2. **Import** → wskaż `project.godot` w katalogu tego repozytorium.
3. GdUnit4 jest już zarejestrowany w `project.godot`; zakładka **gdUnitConsole** pojawia się na dolnym panelu edytora.

## Uruchomienie

W edytorze: **F5** (scena główna to `res://scenes/main.tscn`).

Z terminala, podstawiając własną ścieżkę do binarki Godota:

```bash
"%GODOT_BIN%" --path .
```

Build Web: <https://emsior.github.io/obiekt84/>.

### Build Web lokalnie

Preset `Web` jest w `export_presets.cfg`: **bez wątków** (`variant/thread_support=false`), bez rozszerzeń natywnych, bez PWA.
Build jednowątkowy nie potrzebuje nagłówków COOP/COEP — działa na zwykłym hostingu statycznym (GitHub Pages, dowolny serwer HTTP).

Wymagane są szablony eksportu Godota **4.7.2** dla Web (`web_nothreads_release.zip`) w katalogu szablonów edytora
(Windows: `%APPDATA%\Godot\export_templates\4.7.2.stable\`). Źródło: oficjalne wydanie `4.7.2-stable` na GitHubie; sumę sprawdź w `SHA512-SUMS.txt` z tego samego wydania.

```bat
"%GODOT_BIN%" --headless --path . --import
"%GODOT_BIN%" --headless --path . --export-release "Web" build/web/index.html
python -m http.server 8060 --bind 127.0.0.1 --directory build/web
```

Build trafia do `build/web/` — katalog jest ignorowany przez Git i **nigdy nie jest commitowany**; w CI powstaje jako artefakt Pages.
Gra otwarta przez `file://` nie wystartuje — potrzebny jest serwer HTTP (`index.wasm` musi mieć typ `application/wasm`).

**Smoke test po każdym eksporcie** (w przeglądarce, na `http://127.0.0.1:8060/`):

1. Konsola: tylko trzy wiersze startowe Godota, zero `ERROR`; wszystkie żądania `200`.
2. Faza PLAN widoczna, oś czasu ukryta.
3. Klik w kamerę obraca ją; przeciągnięcie węzła i kamery zmienia plan; upuszczenie kamery na trasę daje czerwony komunikat.
4. `Uruchom noc` → plan domyślny kończy się `DANE WYKRADZIONE — tick 40`.
5. `Wróć do planu`, sama kamera na (12,9) w dół → nadal `DANE WYKRADZIONE — tick 40` (w logu `MARKED`); potem węzeł 3 z (16,7) na (16,8) → `OBIEKT ZABEZPIECZONY — tick 32`, w logu `guard_alarm`.
6. Klik w oś czasu w nocy przewija przebieg; Spacja nie przewija strony.

## Testy headless

Ustaw najpierw ścieżkę do swojej binarki Godota — repozytorium celowo nie zawiera żadnej ścieżki użytkownika.

**Windows, CMD:**

```bat
set "GODOT_BIN=C:\sciezka\do\Godot_v4.7.2-stable_win64_console.exe"
```

**Windows, PowerShell:**

```powershell
$env:GODOT_BIN = 'C:\sciezka\do\Godot_v4.7.2-stable_win64_console.exe'
```

### Komenda podstawowa — w pełni headless (zweryfikowana lokalnie)

```bat
"%GODOT_BIN%" --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a tests --ignoreHeadlessMode
```

Wynik ostatniego uruchomienia: **246 przypadków testowych, 0 błędów, 0 failures, 0 flaky, 0 skipped, 0 orphans, exit code 0.**

Po dodaniu nowego skryptu z `class_name` (np. `PlanEditor`) trzeba raz odświeżyć cache klas globalnych: `"%GODOT_BIN%" --headless --path . --import`. CI robi ten krok przed testami.

Flaga `--ignoreHeadlessMode` jest wymagana, ponieważ GdUnit4 domyślnie odmawia pracy w trybie headless. Nasze testy nie symulują wejścia przez `Input` — kilka testów sceny tworzy `InputEvent` i podaje go wprost do `_unhandled_input` koordynatora, więc to ograniczenie ich nie dotyczy.

### Komenda alternatywna — runner dostarczony z GdUnit4 (zweryfikowana lokalnie)

```bat
call addons\gdUnit4\runtest.cmd -a tests
```

Ostatnia potwierdzona weryfikacja tej komendy: exit code 0, **92/92** — sprzed dodania suity `tests/test_scenario.gd`. Liczby nie przepisujemy bez ponownego uruchomienia; komenda podstawowa jest zweryfikowana na pełnym, bieżącym zestawie. Uwaga: `runtest.cmd` uruchamia właściwy przebieg **w trybie okienkowym**, nie headless, i w tym repozytorium działa poprawnie wyłącznie wywołany z CMD lub PowerShell. Wywołany przez Git Bash zawiesza się bez wypisania czegokolwiek. Do CI używaj komendy podstawowej.

Raporty XML i HTML lądują w `reports/` (katalog ignorowany przez Git).

### Regresja golden log

`tests/test_l0_golden_log.gd`, `tests/test_multi_actor.gd`, `tests/test_level_l1.gd` i `tests/test_level_final.gd` porównują bieżące przebiegi z **jedenastoma** zatwierdzonymi
artefaktami — po jednym na każdy terminalny wynik silnika L0, dwa dla zagadki (od L1-C), dwa dla wielu aktorów (od E4a), dwa dla poziomu L1 (od E4b) i dwa dla finału (od I3):

| Fixture | Ścieżka | Outcome |
|---|---|---|
| `tests/fixtures/l0_incident_golden_log.txt` | wykrycie intruza przez strażnika | `INTRUDER_DETECTED`, tick 38 |
| `tests/fixtures/l0_success_golden_log.txt` | intruz kończy trasę | `INTRUDER_SUCCESS`, tick 40 |
| `tests/fixtures/l0_tick_limit_golden_log.txt` | wyczerpanie limitu ticków | `TICK_LIMIT`, tick 20 |
| `tests/fixtures/l0_puzzle_default_golden_log.txt` | plan domyślny przegrywa, strażnik nie widzi intruza | `INTRUDER_SUCCESS`, tick 40 |
| `tests/fixtures/l0_puzzle_solution_golden_log.txt` | plan referencyjny: kamera namierza, strażnik zatrzymuje | `INTRUDER_DETECTED`, tick 32 |
| `tests/fixtures/multi_2x2_all_detected_golden_log.txt` | 2 strażników × 2 intruzów: obaj intruzi zatrzymani | `INTRUDER_DETECTED`, tick 38 |
| `tests/fixtures/multi_2x2_one_escapes_golden_log.txt` | 2 × 2: jeden intruz zatrzymany, drugi ucieka w tym samym ticku | `INTRUDER_SUCCESS`, tick 25 |
| `tests/fixtures/l1_sync_default_golden_log.txt` | L1, plan domyślny: obaj strażnicy zatrzymują pierwszego intruza, drugi ucieka | `INTRUDER_SUCCESS`, tick 42 |
| `tests/fixtures/l1_sync_solution_golden_log.txt` | L1, rozwiązanie R3: patrol strażnika 2 przestawiony + kamera `(3,10)` w dół | `INTRUDER_DETECTED`, tick 36 |
| `tests/fixtures/final_default_golden_log.txt` | Finał, plan domyślny: strażnik 1 łapie intruza 2 za wcześnie, intruz 1 ucieka | `INTRUDER_SUCCESS`, tick 25 |
| `tests/fixtures/final_solution_golden_log.txt` | Finał, R2: kamera `(12,12)` w prawo namierza intruza 2, strażnik 1 zatrzymuje intruza 1 i 2 w tym samym ticku | `INTRUDER_DETECTED`, tick 21 |

Warianty sukcesu i limitu to te same dane z `ScenarioL0.create()` z jednym świadomie
zmienionym polem (odpowiednio: mniejszy zasięg widzenia strażnika, krótszy `max_ticks`).
Plan domyślny to `ScenarioL0.create_puzzle()`. Plan referencyjny jest zapisany w teście
jawnie: węzeł 3 przesunięty z `(16,7)` na `(16,8)` i kamera przeniesiona na `(12,9)`, skierowana w dół.
Każda z tych dwóch zmian osobno przegrywa (`tests/test_puzzle_design.gd`).
Wynik wynika z normalnej pracy silnika, nie z wymuszenia. Fixture'y chronią przed zmianą
reguł, której nie wykryje test 50/50 — bo tamten dowodzi tylko, że przebiegi są wzajemnie
identyczne, a nie że nadal zgadzają się z zatwierdzonym zachowaniem.

**Fixture'y są zatwierdzonym kontraktem zachowania L0.** Czerwony test golden log oznacza
albo regresję, albo zamierzoną zmianę reguł — nigdy powód do regeneracji pliku.

Format fixture'u: plik tekstowy z dwiema sekcjami. `[EVENT_LOG]` zawiera kanoniczny
log (`tick|subject|event|reason`, jeden wiersz na zdarzenie), `[FINAL_STATE]` —
kanoniczny snapshot końcowy (`klucz=wartość`, stała kolejność pól). Bez czasu
systemowego, identyfikatorów instancji i danych zależnych od kolejności hash map.

**Fixture'y aktualizują się wyłącznie świadomie**, w osobnym commicie po zamierzonej zmianie kontraktu zachowania L0 —
razem ze zmianą testów i wpisem w `docs/DECISIONS.md`. Test nigdy ich nie nadpisuje.
Czerwonego testu golden log **nie wolno "naprawiać" przez regenerację fixture'u**:
najpierw ustal, czy zmiana zachowania była zamierzona.

### Walidacja danych scenariusza

`tests/test_scenario.gd` pilnuje dwóch rzeczy, których nie widać w samym przebiegu incydentu:

- **`ScenarioL0.validate()` zgłasza błędne dane wejściowe** — waypoint albo trasę poza siatką,
  dziurę lub skos w trasie, niekardynalny kierunek patrzenia, ujemny zasięg, zerowy `max_ticks`,
  start strażnika różny od pierwszego waypointu, kamerę na trasie intruza albo na waypoincie.
  Zwraca **wszystkie** problemy naraz, nie tylko pierwszy. Edytor planu pokazuje graczowi pierwszy z nich. `Simulation.initialize()` zatrzymuje
  się na niepoprawnych danych jawnym komunikatem, zamiast uruchamiać bezwartościowy przebieg.
- **`ScenarioL0.duplicate_data()` kopiuje każde pole.** Test przechodzi po właściwościach klasy
  przez refleksję, więc nowe pole, którego ktoś zapomni dopisać do kopii, zapala test — zamiast
  po cichu przeciekać między przebiegami i psuć determinizm. Niezależność tablic sprawdzona osobno.

Czułość drugiego testu jest potwierdzona: tymczasowe pole pominięte w `duplicate_data()` zapala go
z komunikatem wskazującym nazwę pola.

## Jak dodać poziom

Poziom to plik JSON w `levels/` (format `format_version: 2`; decyzje: `docs/DECISIONS.md`, 2026-09-24, E7 i 2026-09-28, E4b). Wzór — poziom L1, `levels/l1_synchronizacja.json`:

```json
{
  "format_version": 2,
  "title": "Synchronizacja",
  "briefing": "Dwaj intruzi idą tą samą drogą, drugi 14 ticków za pierwszym. Strażnik po alarmie jest zajęty.",
  "grid": [20, 20],
  "guards": [
    {
      "start": [12, 8],
      "facing": [1, 0],
      "view_range": 4,
      "waypoints": [[12, 8], [16, 8], [16, 11], [12, 11]]
    },
    {
      "start": [13, 9],
      "facing": [1, 0],
      "view_range": 4,
      "waypoints": [[13, 9], [17, 9], [17, 12], [13, 12]]
    }
  ],
  "intruders": [
    {
      "route_corners": [[0, 14], [10, 14], [10, 5], [19, 5]]
    },
    {
      "route_corners": [[9, 19], [0, 19], [0, 14], [10, 14], [10, 5], [19, 5]]
    }
  ],
  "camera": {
    "position": [3, 3],
    "facing": [0, 1],
    "range": 5
  },
  "max_ticks": 400
}
```

- Współrzędne i rozmiary to `[x, y]` z liczbami całkowitymi; kierunki (`facing`) wyłącznie kardynalne: `[1, 0]`, `[-1, 0]`, `[0, 1]`, `[0, -1]`.
- `guards` i `intruders` to niepuste listy. Pierwszy element to `guard_01` / `intruder_01`, kolejne dostają kolejne numery. Komunikaty `ScenarioL0.validate()` nazywają strażnika `guards[k]` z pliku `extra_guards[k-1]`, a trasę `intruders[k]` — `extra_intruder_routes[k-1]`.
- `start` każdego strażnika musi być równy pierwszemu z **dokładnie czterech** `waypoints`.
- `route_corners` to narożniki trasy. Kolejne narożniki muszą leżeć w jednej osi i się różnić, a trasa między nimi rozwija się komórka po komórce. Postoju nie ma: późniejsze przyjście intruza daje dłuższa trasa.
- Kamera nie może stać na żadnej trasie intruza ani na żadnym węźle patrolu.
- `title` i `briefing` to niepusty tekst dla gracza.
- Zestaw pól jest zamknięty: brakujące albo nieznane pole, liczba niecałkowita czy zły typ odrzucają cały plik z komunikatem wskazującym pole. `LevelData.parse(text)` zwraca `{scenario, problems, title, briefing}`.
- Format 1 (jeden `guard` i jeden `intruder`, bez tytułu) jest dalej wczytywany — przykład: `levels/l0_incident.json`.
- Wyjątek: zduplikowany klucz w obiekcie JSON nie jest wykrywany — parser JSON Godota bierze ostatnią wartość. Każde pole wpisuj raz.

Sprawdzenie nowego pliku bez uruchamiania gry — w teście GdUnit4 albo skrypcie:

```gdscript
var result := LevelData.parse(FileAccess.get_file_as_string("res://levels/moj_poziom.json"))
print(result["problems"])   # pusta lista = poziom poprawny
```

Żeby poziom pojawił się w grze, dopisz jego ścieżkę do `PlanEditor.LEVEL_PATHS` (`scripts/presentation/plan_editor.gd`); test `test_every_game_level_parses_with_title` sprawdzi, że plik się wczytuje i ma tytuł. Pliki `levels/*.json` trafiają do buildu Web bez zmian w presecie eksportu.

## Struktura

```text
levels/              poziomy jako dane (JSON, format_version 2; l0_incident.json w formacie 1)
scripts/core/        rdzeń domenowy (RefCounted, zero node'ów), w tym parser poziomu
scripts/actors/      FSM strażnika i intruza, kalkulator FOV
scripts/presentation/ widok poziomu, widok podmiotu, edytor planu, koordynator faz i czasu
scripts/ui/          HUD
scenes/              main.tscn, level_l0.tscn
tests/               testy GdUnit4
tests/fixtures/      jedenaście zatwierdzonych golden logów (trzy wyniki L0, dwa plany zagadki, dwa scenariusze 2×2, dwa plany L1, dwa plany finału)
docs/                MVP_L0, ARCHITECTURE, DECISIONS, PLAYTEST
docs/media/          zrzuty ekranu do README (wbudowany Movie Maker Godota)
tools/replica/       niezależna replika reguł w Pythonie i porównanie z golden logami
addons/gdUnit4/      vendorowany plugin w przypiętej wersji 6.2.1
```

Granicę między rdzeniem a prezentacją opisuje [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Licencja

Kod i dane gry: [MIT](LICENSE) (Proch PC). Składniki obce zachowują własne licencje: GdUnit4 w `addons/gdUnit4/` (MIT, plik `addons/gdUnit4/LICENSE`) i czcionki DejaVu w `assets/fonts/` (licencja Bitstream Vera, plik `assets/fonts/LICENSE_DejaVu.txt`).

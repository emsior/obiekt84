# Replika reguł (Python)

Druga, niezależna implementacja reguł rdzenia gry: jeden plik Pythona, bez kodu wspólnego z GDScript. Czyta te same pliki poziomów (`levels/*.json`) i dla każdego golden logu z `tests/fixtures/` odtwarza pełny event log i końcowy snapshot. Wynik porównuje bajt w bajt.

```bash
python tools/replica/check_golden.py
```

Wymaga Pythona 3.8+ i tylko biblioteki standardowej. Kod wyjścia 0 oznacza, że wszystkie golden logi są zgodne. Skrypt zgłasza błąd także wtedy, gdy golden log nie ma przypadku w replice albo przypadek nie ma golden logu.

| Plik | Rola |
|---|---|
| `simn.py` | reguły ticka: ruch, FOV całkowitoliczbowy, kamera, FSM strażników, wynik. Do tego czytanie poziomu w formacie 1 i 2 |
| `check_golden.py` | 11 przypadków: plik poziomu plus zmiany z testu, który generuje dany golden log |

## Po co

- **Drugi zapis tych samych reguł.** Replika jest napisana osobno od kodu GDScript, na podstawie reguł z `docs/ARCHITECTURE.md` i `docs/DECISIONS.md`. Dwie implementacje dają identyczne logi w 11 scenariuszach. Różnica w dowolnej regule pokazuje się jako rozjazd logów. Przykłady takich reguł: kolejność faz, progi wykrycia, remisy w jednym ticku. Przykładowa zmiana: próg dla namierzonego intruza 1 → 2 rozjeżdża 4 z 11 logów.
- **Narzędzie projektowe.** Na replice przeszukano plany poziomów L1 i „Finał”: plan domyślny, rozwiązania, liczba wygranych po przesunięciu jednego węzła. Wybrane liczby potwierdzają potem testy GdUnit4 na silniku.

## Granice

- Źródłem prawdy jest rdzeń GDScript i golden logi. Replika ich nie zastępuje.
- Gdy replika i silnik się różnią, rozstrzyga opis reguł, a rozbieżność trafia do `docs/DECISIONS.md`.
- Replika nie jest częścią gry ani eksportu.

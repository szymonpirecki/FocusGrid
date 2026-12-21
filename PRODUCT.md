# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Osoby szukające krótkich, 1–3 minutowych mikro-sesji treningu koncentracji, widzenia peryferyjnego i refleksu w przerwie od pracy/nauki lub w drodze (na telefonie, często jedną ręką). Drugorzędnie: znajomi i rodzina testujący grę przez link Web/PWA (iPhone i Android bez instalacji).

## Product Purpose

FocusGrid to mobilna gra oparta na klasycznej tablicy Schultego: gracz jak najszybciej odnajduje i klika kolejne liczby od `1` do `N×N` na losowej siatce (`3×3`, `4×4`, `5×5`, `6×6`). Sukces oznacza szybką, bezproblemową pętlę „jeszcze jedna runda” i wyraźną motywację do bicia własnych rekordów czasowych per rozmiar.

## Positioning

Czysta, pozbawiona szumu gra treningowa skupiona wyłącznie na jednej metryce (czasie). Zamiast sztucznego licznika błędów stosuje naturalną karę w postaci 1-sekundowej blokady z pełnoekranowym czerwonym rozmyciem (stoper biegnie dalej) oraz 1-tapowe przełączanie między rozmiarami prosto z okna wyniku.

## Operating Context

- Główny cel dystrybucji: Google Play (Android, Flutter 3.50 / Dart 3.14, pakiet `pl.pirecki.focus_grid`).
- Wczesna walidacja ze znajomymi i rodziną: Web/PWA na GitHub Pages (działające w Safari na iOS i Chrome na Androidzie).
- Projekt jednoosobowy (solo dev) — bez ciężkiego backendu, kont użytkowników i rozbudowanej infrastruktury.

## Capabilities and Constraints

- Zaimplementowane: rozmiary `3×3`, `4×4`, `5×5`, `6×6`; stoper startujący natychmiast po wyświetleniu planszy (zegar monotoniczny); 1-sekundowa blokada + pełnoekranowy czerwony blur po błędnym tapnięciu; lokalny zapis rekordów (PB) per rozmiar w `SharedPreferences` z deltą na ekranie wyniku; wibracje `HapticFeedback`.
- Ograniczenia biznesowe: w kolejnym etapie planowana nienachalna monetyzacja (Google AdMob + IAP „Usuń reklamy”) — nigdy nie może przerywać aktywnej rozgrywki.
- Nierozstrzygnięte jeszcze decyzje: dodatkowe tryby gry (np. odwrotny `N→1`, brak przygasania) oraz historia ostatnich wyników.

## Brand Commitments

- Nazwa: **FocusGrid**.
- Język interfejsu: polski.
- Zatwierdzony kierunek: **Terminal Wayfinding** (system oznakowania lotniskowego Schiphol — nasycona żółć `#F5C400`, czarne pasy decyzyjne `#0B0B0B`, monumentalne cyfry, ostre 2px ramki oraz odwrócony tryb ciemny; szczegóły w `DESIGN.md`).

## Evidence on Hand

- Działający projekt Fluttera w `lib/` i `test/` (25/25 testów jednostkowych i widgetowych, `flutter analyze --fatal-infos` → 0 uwag).
- Brak jeszcze zewnętrznych danych z testów na użytkownikach i brak produkcyjnych statystyk ze sklepu (nie wymyślać metryk ani opinii).

## Product Principles

1. **Jedna metryka — czas:** wszystko służy szybkiemu, uczciwemu pomiarowi i biciu własnego rekordu.
2. **Minimum tarcia w pętli gry:** 1 tap dzieli gracza od powtórki lub zmiany rozmiaru.
3. **Koncentracja ponad dekoracją:** zero rozpraszaczy podczas gry; interfejs schodzi z drogi planszy.
4. **Natychmiastowy, fizyczny feedback:** trafienie, błąd i nowy rekord muszą być odczuwalne w ułamku sekundy.
5. **Pragmatyzm solo deva:** każda funkcja działa lokalnie, deterministycznie i bez zbędnej złożoności.

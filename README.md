# FocusGrid

Gra mobilna oparta na tablicy Schultego (trening koncentracji i widzenia peryferyjnego), tworzona we Flutterze z naciskiem na czystą architekturę, testy automatyczne i gotowość do publikacji w Google Play.

## Architektura (Feature-First)

```text
lib/
├─ core/                     # Motyw, stałe, narzędzia współdzielone
└─ features/
   ├─ game/
   │  ├─ domain/             # Czysty Dart (bez zależności od Fluttera): logika gry
   │  └─ presentation/       # Ekrany i widgety UI
   ├─ stats/                 # Rekordy i historia wyników
   └─ monetization/          # Warstwa reklam (AdMob) i zakupów (IAP) za interfejsem
```

## Komendy deweloperskie

```bash
flutter analyze --fatal-infos   # Analiza statyczna i linter
dart format .                   # Automatyczne formatowanie
flutter test                    # Testy jednostkowe i widgetowe
flutter run -d chrome           # Szybki podgląd w przeglądarce
flutter run                     # Uruchomienie na emulatorze/telefonie Android
```

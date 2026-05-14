# WerkRechner QA-Checkliste

Stand: 13. Mai 2026

## Bereits technisch geprüft
- Debug Build auf iPhone Simulator
- Release Build auf iPhone Simulator
- iPad Simulator Build
- Static Analyze
- Privacy Manifest im App Bundle
- `CFBundleDevelopmentRegion = de`
- Große Schriftgröße ohne sichtbares Layoutbrechen auf dem Rechner-Startscreen
- Dark Mode ohne Kontrastverlust auf dem Rechner-Startscreen

## Manuelle Smoke Tests vor Upload
- `1 + 2 × 3 = 7`
- `sin(90)` im DEG-Modus ergibt `1`
- `sqrt(-1)` zeigt `Nicht definiert`
- `1 ÷ 0` zeigt `Division durch 0`
- MwSt 19% mit `119,00` Brutto ergibt `100,00` Netto und `19,00` MwSt
- Skonto `1.250,00` und `2%` ergibt `1.225,00`
- Marge mit Kosten `80,00` und Verkauf `120,00` ergibt `33,33%`
- Fläche `1.250 m²` nach `ha` ergibt `0,125`
- Rechenverlauf: Eintrag speichern, kopieren, erneut verwenden, einzeln löschen
- Rechenverlauf: Alle Einträge nur nach Bestätigung löschen

## Vor echter Einreichung offen
- Physisches iPhone testen
- App Store Screenshots erstellen
- Support URL und Datenschutz URL live schalten
- App Store Connect App Privacy als „Keine Daten erfasst“ ausfüllen
- Preis in Deutschland auf `2,99 €` setzen

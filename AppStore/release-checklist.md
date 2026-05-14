# WerkRechner Release-Checkliste

## Im Projekt erledigt
- Native SwiftUI iOS App
- iPhone- und iPad-Zielgruppe
- Mindestversion: iOS 17.0
- Bundle ID: `com.terapotikare.werkrechner`
- Version: `1.0`
- Build: `1`
- Offline-App ohne Tracking-SDKs
- `PrivacyInfo.xcprivacy` mit UserDefaults-Begründung für lokalen Verlauf
- App-Icon-Assets
- Deutsche App Store Metadata
- Deutsche Datenschutzrichtlinie

## Vor App Store Upload
- Apple Developer Team und Signing-Zertifikate in Xcode prüfen
- App Store Connect Eintrag für `WerkRechner` erstellen
- Platzhalter für Support-URL und Datenschutz-URL durch echte, gehostete Seiten ersetzen
- Screenshots für iPhone 6,9", iPhone 6,5"/6,7" falls erforderlich, und iPad bei aktivem iPad-Support hochladen
- App Privacy Fragebogen als „Keine Daten erfasst“ ausfüllen
- Required Reason API: UserDefaults nur für lokalen Verlauf angeben
- Preis auf 2,99 EUR als einmaliger Kauf setzen
- Auf einem physischen iPhone testen
- Archive-Build mit Generic iOS Device ausführen

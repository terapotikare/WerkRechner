# WerkRechner Proje Durumu

Tarih: 14 Mayis 2026

## Mevcut Durum

WerkRechner native SwiftUI iOS uygulamasi olarak hazirlandi. Expo, React Native veya Flutter kullanilmadi.

Tamamlanan ana basliklar:

- Alman pazarina uygun Almanca UI
- Bilimsel hesap makinesi
- DEG/RAD modu
- Hafiza tuslari: MC, MR, M+, M-
- MwSt hesaplama: %19 ve %7, Netto/Brutto
- Skonto, Rabatt, Marge, Aufschlag
- Birim donusumleri: uzunluk, alan, hacim, tuketim, agirlik, guc, basinc, tork
- Rechenverlauf: lokal kayit, kopyalama, tekrar kullanma, tek tek silme, toplu silme onayi
- Alman sayi formati: `1.234,56`
- Offline/no tracking vaadi
- App icon assetleri
- Privacy manifest: `PrivacyInfo.xcprivacy`
- App Store metadata ve privacy policy taslaklari
- QA checklist

## Yapilan Teknik Kontroller

- Debug iPhone simulator build: basarili
- Release simulator build: basarili
- iPad simulator build: basarili
- Static analyze: basarili
- Privacy manifest app bundle icinde ve gecerliligi kontrol edildi
- `CFBundleDevelopmentRegion = de`
- Buyuk yazi boyutunda ana ekran tasma testi yapildi ve duzeltildi
- Dark mode ana ekran kontrol edildi

## Kalan Eksikler

1. Fiziksel iPhone test edilmeli.
2. App Store icin GitHub Pages Support URL ve Privacy Policy URL hazirlandi; Pages yayini kontrol edilmeli.
3. App Store screenshot seti hazirlanmali.
4. App Store Connect gizlilik formunda `Data Not Collected / Keine Daten erfasst` secilmeli.
5. Gonderimden once Generic iOS Device ile Archive build alinmali.
6. `AppStore/qa-checklist-de.md` icindeki manuel smoke testler gercek cihazda isaretlenmeli.

## Not

Su an App Store'a upload yapilmadi. Proje gonderim oncesi teknik kaliteye yaklastirildi; kalan isler yayin hazirligi ve gercek cihaz dogrulamasi tarafinda.

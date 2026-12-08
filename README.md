# Football Wall Breaker (iOS)

Joc de îndemânare cu mingi și cărămizi: fiecare nivel e un meci adevărat din turneele finale de fotbal, de la 2026 înapoi până în 1930. Scorul și marcatorii apar pe măsură ce spargi zidul.

- **1.068 de meciuri**, pe ediții și faze. Pornești din 2026; când câștigi finala unei ediții se deschide cea dinaintea ei.
- **Meciul zilei:** un meci pe zi, din orice ediție, cu șir de zile câștigate.
- **7 limbi:** română, engleză, germană, franceză, italiană, spaniolă, maghiară. Numele țărilor vin din sistem.
- Fără reclame, fără cumpărături, fără conturi; nu colectează date.

## Structură

- `Sources/` – aplicația (SwiftUI, iOS 17+). `WallEngine.swift` e motorul jocului, fără legătură cu ecranul.
- `project.yml` – proiectul Xcode se generează cu XcodeGen, în GitHub Actions.
- `tools/strings.py` – textele în 7 limbi → `Sources/Localizable.xcstrings`.
- `tools/build_matches.py` – datele despre meciuri → `Sources/WallMatchData.swift`.
- `tools/icon.py` – iconița.
- `tools/listing.py` – textele din App Store în 7 limbi → `fastlane/metadata/`, cu verificarea limitelor Apple.
- `docs/index.html` – politica de confidențialitate și pagina de suport (GitHub Pages).
- `scripts/` – build, test de anduranță, capturi, semnare în cloud și fișa din App Store.

## Build (fără Mac)

GitHub → Actions → „iOS” → Run workflow:

- `verificare` – compilează pentru simulator și rulează testul de anduranță;
- `capturi` – plus capturi în română și engleză;
- `testflight` – build semnat urcat în TestFlight;
- `app-store` / `fisa` – capturi în 7 limbi și fișa din App Store.

`testflight`, `app-store` și `fisa` au nevoie de secretele `ASC_KEY_ID`, `ASC_ISSUER_ID` și `ASC_PRIVATE_KEY` (aceleași ca la celelalte aplicații).

## De făcut în App Store Connect

- Creează aplicația „Football Wall Breaker” cu Bundle ID-ul `ro.draghicioiu.wallbreaker`.
- Completează chestionarul de vârstă (fără jocuri de noroc, fără conținut sensibil) și declară că aplicația nu colectează date.

## De făcut în GitHub

- Settings → Pages → Deploy from a branch → `main` / `docs`, ca pagina de confidențialitate să fie la adresa din `fastlane/metadata/*/privacy_url.txt` (presupune că repo-ul se numește `wall-breaker-ios`).

## Sursa datelor despre meciuri

`Sources/WallMatchData.swift` conține toate meciurile turneelor finale din 1930–2026: an, fază, echipe, scor, minutele golurilor și marcatorii.

- **1930–2022:** [Fjelstul World Cup Database](https://www.github.com/jfjelstul/worldcup), © 2023 Joshua C. Fjelstul, Ph.D., licență [CC-BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/legalcode). Modificări: doar turneele masculine, selecție de câmpuri, coduri de echipă proprii, ordine cronologică. Fișierul de date generat se distribuie tot sub CC-BY-SA 4.0.
- **2026:** [openfootball/worldcup.json](https://github.com/openfootball/worldcup.json) (domeniu public).

Aceeași mențiune apare în aplicație, la reguli („Sursa datelor”). Aplicația nu folosește nume, sigle sau imagini oficiale ale vreunei competiții.

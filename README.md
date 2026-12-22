# UpdateFeature

Wiederverwendbares **Update-System für eigene macOS-Apps** (Swift/Cocoa + WKWebView, Web-Oberfläche in HTML/JS).
Es ist an keine bestimmte App gebunden: Name, Repository, Texte und Farben werden pro App konfiguriert.
Nutzer der App brauchen kein GitHub-Konto.

> **Ziel:** Neue Apps bekommen mit wenigen Zeilen dieselbe Update-Erfahrung: automatisch nach Updates suchen,
> mit einem Klick aktualisieren, sicher neu starten, „Was ist neu?“ anzeigen – ohne App Store, ohne Apple-Entwicklerkonto.

---

## Was ist enthalten?

| Baustein | Datei | Aufgabe |
|---|---|---|
| **Update-Suche** | `web/updatefeature.js`, `macos/UpdateManager.swift` | Prüft das neueste GitHub-Release beim Start, wenn Internet zurückkommt, beim Zurückkehren ins Fenster und alle 10 Min. |
| **Live-Hinweis (LED)** | `web/updatefeature.js` + `.css` | „Update auf vX verfügbar“ mit pulsierendem Punkt, Versions-Chip wird durchgestrichen – ohne Neustart |
| **Update-Dialog** | `web/updatefeature.js` | Release-Notizen, „Jetzt aktualisieren & neu starten“, „Version überspringen“, „Später“, Fortschrittsbalken |
| **Download** | `UpdateManager.swift` | Öffentliches Release ohne Konto (URLSession mit Fortschritt), privat über `gh` CLI / Token, Ersatzwege |
| **Sichere Installation** | `UpdateManager.swift` | Neue Version *daneben* kopieren → Version prüfen → tauschen → genau **einmal** neu starten |
| **Ergebnis-Kontrolle** | `UpdateManager.swift` | `update-status.json` wird beim nächsten Start ausgewertet → keine Endlos-Update-Schleife |
| **Selbsthilfe** | `UpdateManager.swift` | Vorabprüfung (Schreibrechte, macOS „App-Verwaltung“), manuelle Installation mit 1 Klick, alte Kopie erkannt, „In Programme verschieben“ |
| **Was ist neu?** | `web/whatsnew.js`, `web/changelog.example.js` | Zeigt nach einem Update die Neuerungen seit der zuletzt gesehenen Version (Deutsch/Englisch) |
| **Bauen** | `scripts/build_mac_app.sh` | Swift ohne Xcode-Projekt kompilieren, feste macOS-Mindestversion, Universal Binary, Ad-hoc-Signatur |
| **DMG** | `scripts/build_dmg.sh`, `scripts/dmg_background.swift` | Installationsfenster „App → Applications“ mit Pfeil-Hintergrund und Anleitung |
| **Release** | `scripts/publish_release.sh` | Version hochzählen & eintragen, Changelog → Release-Notizen, DMG bauen, GitHub „Latest Release“ |
| **Beispiel** | `example/` | Lauffähige Mini-App „UFDemo“, die alles zusammen zeigt |

## Schnellstart (neue App)

```bash
# 1. Dateien in die App übernehmen
cp Updatefeature/macos/UpdateManager.swift   MeineApp/macos/
cp Updatefeature/web/updatefeature.{js,css} Updatefeature/web/whatsnew.js  MeineApp/app/uf/
cp Updatefeature/web/changelog.example.js   MeineApp/app/js/changelog.js
cp -R Updatefeature/scripts                  MeineApp/scripts
cp Updatefeature/updatefeature.config.example MeineApp/updatefeature.config   # anpassen!

# 2. Einbinden (Swift: ~10 Zeilen, HTML: 3 Script-Tags) → docs/02-integration.md

# 3. Bauen & testen
./scripts/build_mac_app.sh && open MeineApp.app

# 4. Veröffentlichen
./scripts/publish_release.sh 1.0.0 "Erste Version"
```

**Wichtig:** Damit Nutzer ohne GitHub-Konto Updates bekommen, muss das Repository mit den Releases **öffentlich** sein.

## Dokumentation

1. [Architektur & Abläufe](docs/01-architektur.md) – wie die Teile zusammenspielen (mit Diagrammen)
2. [Integration in eine neue App](docs/02-integration.md) – Schritt für Schritt, inkl. Bridge-Nachrichten
3. [Release-Prozess](docs/03-release-prozess.md) – Versionen, Changelog, `publish_release.sh`, Branch-Workflow
4. [„Was ist neu?“](docs/04-was-ist-neu.md) – Changelog-Format, zweisprachig
5. [Installation & DMG](docs/05-installation-dmg.md) – erster Start, Gatekeeper, „In Programme verschieben“
6. [Fehlerbehebung & Lehren](docs/06-fehlerbehebung.md) – typische Probleme bei Updates/Installation und ihre Lösung
7. [Testen](docs/07-testen.md) – lokal testen vor dem Release, Testschalter, Simulation

## Voraussetzungen

- macOS mit Xcode Command Line Tools (`swiftc`, `hdiutil`, `codesign`)
- [GitHub CLI](https://cli.github.com) `gh`, angemeldet (`gh auth login`) – nur auf dem Entwickler-Mac
- Apps: Swift/Cocoa-Hülle mit `WKWebView`, Oberfläche in HTML/JS

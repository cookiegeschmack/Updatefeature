# 6. Fehlerbehebung & Lehren

Typische Probleme bei Updates und Installation – und wie das UpdateFeature sie verhindert. Bei neuen Apps zuerst hier nachsehen.

## Update-Schleife: „installiert, schließt sich, wieder alte Version“

**Symptom:** Nach „Jetzt aktualisieren“ schließt sich die App, beim nächsten Öffnen wird dasselbe Update erneut
angeboten – endlos.

**Ursachen:**
- macOS-Schutz **„App-Verwaltung“** (ab Ventura): Eine nicht von Apple beglaubigte App darf eine App in
  `/Applications` nicht verändern → `rm`/`mv` scheitern still
- fehlende Schreibrechte (App von einem anderen Benutzer installiert)
- Nutzer öffnet eine **andere Kopie** (DMG, Downloads) als die, die aktualisiert wurde
- einfache Update-Skripte löschen die alte App, kopieren die neue und starten – ohne zu prüfen, ob es geklappt hat

**Lösung im UpdateFeature:**
1. `canReplaceApp()` prüft **vor** dem Beenden Schreibrechte und schreibt testweise eine Datei ins Bundle
   (`Contents/.uf-update-test`) – blockiert macOS, bleibt die App offen und zeigt den Hinweis
2. Austausch nur über Zwischenkopie + Versionsprüfung (`defaults read …CFBundleShortVersionString`), alte App wird
   erst umbenannt, nie vorher gelöscht
3. `update-status.json` + Auswertung beim Start → konkrete Hilfe statt Schleife
4. Hinweis bietet **„Manuell installieren“** (aufgehobene DMG öffnet sich, App beendet sich, Nutzer zieht & ersetzt)
   und **„Systemeinstellungen öffnen“** (Datenschutz & Sicherheit → App-Verwaltung → App erlauben)

Wichtig: Hatte eine App vorher einen **anderen** Updater, muss die erste Version mit dem UpdateFeature eventuell einmal
manuell installiert werden (der alte Updater kennt diese Schutzmaßnahmen nicht).

## App schließt sich beim Update nicht / öffnet sich doppelt

**Ursache:** normales `NSApp.terminate` kann an Hintergrund-Threads hängen; startet das Skript die App, während die alte
noch läuft, sind zwei Fenster offen.

**Lösung:** `quitForUpdate()` sichert Daten (`pagehide`), wartet max. 1,5 s und beendet mit `_exit(0)`. Das Skript
wartet bis zu 8 s auf das Ende des Prozesses, sonst `TERM`, dann `KILL`, beendet weitere Instanzen (`pkill -f <Binary>`)
und startet genau **einmal** (zweiter Versuch nach 3 s nur, wenn nichts läuft). Testschalter: `<PREFIX>_TEST_HANG=1`.

## „App kann nicht geöffnet werden“ auf anderen Macs

**Ursache:** Binary ohne `-target` gebaut → Mindest-macOS = Version des Build-Macs (`minos` zu hoch).

**Lösung:** `build_mac_app.sh` baut mit fester Zielversion und bricht ab, wenn `vtool -show-build` etwas anderes meldet.

## „App ist beschädigt und kann nicht geöffnet werden“

**Ursache:** Quarantäne-Attribut + keine gültige Signatur.

**Lösung:** Beim Bauen `codesign --force --deep --sign -` (ad-hoc), Update-Skript `xattr -cr`. Für Nutzer:
`xattr -cr /Applications/MeineApp.app`.

## Nutzer bekommen keine Updates

**Ursache:** privates Repository – ohne Konto liefert die GitHub-API `404`.

**Lösung:** Repo öffentlich machen. Der Updater nutzt dann `browser_download_url` ohne Anmeldung.
(Zuvor prüfen, dass keine Geheimnisse/privaten E-Mail-Adressen in der Git-Historie stehen.)

## DMG: App läuft „wie von einer externen Festplatte“

**Ursache:** Nutzer startet die App aus dem DMG-Fenster (ohne Layout ist nicht klar, was zu tun ist).

**Lösung:** DMG mit Installationsfenster (Pfeil App → Applications) + App bietet „In Programme verschieben“ an.

## Update-Hinweis erscheint erst nach Neustart

**Lösung:** Live-Prüfung alle 10 Min, bei Fokus und wenn Internet zurückkommt; Hinweis (LED) ohne Dialog,
Toast nur einmal pro Version.

## Klick auf den Hinweis führt auf die GitHub-Seite

**Lösung:** Nie auf die Release-Seite verlinken: in der Mac-App direkt herunterladen & installieren, im Browser die
Datei direkt laden (`…/releases/latest/download/<App>.dmg`).

## Daten nach dem Update weg / veraltet

**Ursache:** localStorage der WebView überschreibt eine native Datendatei.

**Lösung (in der App umzusetzen):** Native Datei (z. B. `~/Library/Application Support/<App>/state.json`) ist maßgeblich, wird vor dem Laden per
Bootstrap-Script bereitgestellt; vor dem Update-Neustart wird `pagehide` ausgelöst, damit die Web-App speichert.

## Kurz-Diagnose

```bash
# Welche Version liegt wo?
defaults read /Applications/MeineApp.app/Contents/Info CFBundleShortVersionString
# Letzter Update-Versuch
cat ~/Library/Application\ Support/MeineApp/update-status.json
# Mindest-macOS des Binaries
vtool -show-build /Applications/MeineApp.app/Contents/MacOS/MeineApp | grep minos
# Release-Stand
gh release view --repo owner/MeineApp
```

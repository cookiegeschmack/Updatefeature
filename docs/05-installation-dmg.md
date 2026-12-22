# 5. Installation & DMG

## Das Installationsfenster

`scripts/build_dmg.sh` erzeugt eine DMG, deren Finder-Fenster so aussieht:

```
┌─────────────────────────────────────────────┐
│            MeineApp installieren             │
│  Ziehe MeineApp auf den Ordner „Applications“│
│  Drag MeineApp onto the “Applications” folder│
│                                              │
│     [App-Icon]   ────────►   [Applications]  │
│      MeineApp                 Applications   │
│                                              │
│          Erster Start – bitte lesen.txt      │
└─────────────────────────────────────────────┘
```

- Hintergrund: `scripts/dmg_background.swift` (1x + 2x → `.background/background.tiff`)
- Layout (Icon-Größe 96, Positionen, keine Symbol-/Pfad-/Statusleiste) per AppleScript an den Finder
- Dazu: Symlink `Applications → /Applications`, Anleitungsdatei

> Beim ersten Bauen fragt macOS evtl. „Terminal möchte Finder steuern“ → erlauben. Ohne Erlaubnis entsteht die DMG
> trotzdem, nur ohne Layout (Skript meldet ⚠︎).

## Erster Start beim Nutzer (Gatekeeper)

Die Apps sind ad-hoc signiert, nicht von Apple beglaubigt. Deshalb:

| macOS | Schritte |
|---|---|
| 15 Sequoia und neuer | App öffnen → Meldung mit „Fertig“ schließen → Systemeinstellungen → Datenschutz & Sicherheit → ganz unten „Dennoch öffnen“ |
| 11 – 14 | Rechtsklick auf die App → „Öffnen“ → „Öffnen“ |
| „… ist beschädigt“ | Terminal: `xattr -cr /Applications/MeineApp.app` |

Nur beim allerersten Mal nötig – Updates über die App laufen danach ohne diese Abfrage (das Update-Skript entfernt
die Quarantäne mit `xattr -cr`).

## „In den Programme-Ordner verschieben?“

Viele Nutzer starten die App direkt aus dem DMG-Fenster oder aus `~/Downloads`. Dann:

- läuft sie von einem schreibgeschützten Laufwerk (`/Volumes/…`) oder per **App Translocation** von einem
  zufälligen, schreibgeschützten Pfad (`…/AppTranslocation/…`)
- schlagen Updates fehl bzw. landen woanders, als der Nutzer die App öffnet → scheinbare Update-Schleife

`UpdateManager.runLaunchChecks()` erkennt das und bietet an, die App mit einem Klick nach `/Applications` zu
kopieren, dort neu zu starten und die DMG auszuwerfen. „Nicht mehr fragen“ wird in
`UserDefaults["uf.skipMoveToApplications"]` gemerkt. Abschalten: `UpdateConfig.offerMoveToApplications = false`.

Liegt in `/Applications` schon eine gleich neue oder neuere Version, wird stattdessen angeboten, **diese** zu öffnen
(„Neuere Version gefunden“).

## Apple Silicon / ältere Macs

`build_mac_app.sh` kompiliert immer mit `-target arm64-apple-macos<LSMinimumSystemVersion>` und prüft danach mit
`vtool`, dass das Binary keine höhere Mindestversion verlangt. Hintergrund: Ohne festes Ziel übernimmt `swiftc` die
macOS-Version des Build-Macs – die App startet dann auf Macs mit älterem macOS nicht („kann nicht geöffnet werden“).
Intel wird mitgebaut, wenn die Toolchain das kann (Universal Binary).

# 1. Architektur & Abläufe

Das Update-System besteht aus drei Schichten:

```
┌──────────────────────────── App (WKWebView) ────────────────────────────┐
│  web/updatefeature.js   – Automatik, Hinweis (LED), Dialog, Fortschritt   │
│  web/whatsnew.js        – „Was ist neu?“ nach dem Update                  │
└──────────────▲───────────────────────────────────────────┬──────────────┘
               │ onCheckResult / onProgress / toast        │ nativeCheckUpdate / nativePerformUpdate /
               │ (evaluateJavaScript)                      │ nativeInstallLocalDMG / nativeOpenURL
┌──────────────┴──────────── macos/UpdateManager.swift ────▼──────────────┐
│  GitHub-API / gh CLI · Download · DMG einhängen · Update-Skript starten   │
│  update-status.json auswerten · Selbsthilfe-Dialoge                       │
└──────────────▲──────────────────────────────────────────────────────────┘
               │ GitHub Releases (Latest) · <App>.dmg
┌──────────────┴──────────── scripts/ (Entwickler-Mac) ───────────────────┐
│  build_mac_app.sh · build_dmg.sh · publish_release.sh                     │
└─────────────────────────────────────────────────────────────────────────┘
```

Im **Browser** (ohne Mac-Hülle) funktioniert `updatefeature.js` allein: Es fragt die GitHub-API direkt ab und lädt
die neueste Datei herunter (nie über die GitHub-Webseite – Nutzer sollen keine Release-Seite sehen müssen).

## 1.1 Update-Suche

```mermaid
flowchart TD
  A[App startet] -->|1,2 s später| B{online?}
  B -- nein --> W[warten auf 'online'-Ereignis]
  B -- ja --> C[nativeCheckUpdate]
  W --> C
  C --> D{gh CLI vorhanden?}
  D -- ja --> E[gh api repos/OWNER/REPO/releases/latest]
  D -- nein / Fehler --> F[GitHub-API per URLSession<br/>öffentlich ohne Token]
  E --> G[onCheckResult]
  F --> G
  G --> H{neuer?}
  H -- nein --> I[Chip: 'aktuellste Version']
  H -- ja, beim Start --> J[Dialog einmal pro Version]
  H -- ja, während Nutzung --> K[nur Hinweis oben + Toast]
  G -- Fehler --> L[nach 5 Min erneut versuchen]
```

Wann geprüft wird (`updatefeature.js`):

| Anlass | Bedingung |
|---|---|
| Start | 1,2 s nach dem Laden, wenn online |
| Internet zurück | `online`-Ereignis, wenn letzte Prüfung fehlschlug oder > 5 Min her |
| Fenster wieder aktiv | `focus` / `visibilitychange`, wenn letzte Prüfung > 5 Min her |
| Regelmäßig | alle 10 Min, solange die App läuft |
| Fehler | erneuter Versuch nach 5 Min |
| Manuell | Klick auf Versions-Chip, Menü „Nach Updates suchen…“, Einstellungen |

Gemerkt (localStorage, Präfix konfigurierbar): `skipped_version` („Version überspringen“), `notified_version`
(Dialog/Toast nur einmal pro Version), optional `github_token` (für private Repos ohne `gh`).

## 1.2 Download

1. **gh CLI** (falls auf dem Mac installiert, z. B. beim Entwickler): `gh release download <tag> --pattern *.dmg`
2. **Öffentlicher Download** über `browser_download_url` mit `URLSession` – Fortschritt 5–82 %
3. Mit Token: API-Asset-URL (`Accept: application/octet-stream`) – für private Repos
4. Scheitert alles: Dialog zeigt „⤓ Direkt herunterladen“ + „Heruntergeladene DMG installieren“
   (sucht `~/Downloads/<App>.dmg` oder öffnet eine Dateiauswahl)

## 1.3 Sichere Installation

```mermaid
sequenceDiagram
  participant App as App (alt)
  participant S as Update-Skript (bash, losgelöst)
  participant FS as /Applications
  App->>App: DMG einhängen (hdiutil, -nobrowse), Version der neuen App lesen
  App->>App: canReplaceApp()? (Schreibrechte, App-Verwaltung-Probe)
  alt nicht erlaubt
    App->>App: DMG aufheben, Hinweis „Manuell installieren / Systemeinstellungen“ – App bleibt offen
  else erlaubt
    App->>S: Skript schreiben & starten
    App->>App: Daten sichern (pagehide) → _exit(0)
    S->>S: warten bis alter Prozess weg (max. 8 s), sonst TERM/KILL, Doppelinstanzen beenden
    S->>FS: ditto neu → .App-neu-$$.app
    S->>S: Version prüfen (defaults read)
    S->>FS: mv App.app → .App-alt-$$.app ; mv neu → App.app
    S->>S: Version erneut prüfen, lsregister
    S->>S: update-status.json {ok:true}
    S->>FS: open App.app (genau einmal; 2. Versuch nach 3 s nur falls nicht läuft)
  end
```

Scheitert ein Schritt, ruft das Skript `fail`: Status `{ok:false, error}` schreiben, Temp-Kopie löschen, **alte App
wieder öffnen**. Die alte App bleibt dabei immer intakt (es wird nie vorher gelöscht).

## 1.4 Beim nächsten Start (`runLaunchChecks` → `checkUpdateOutcome`)

| Situation | Reaktion |
|---|---|
| Status da, laufende Version ≥ erwartete | Toast „Update auf vX installiert ✓“, aufgehobene DMG löschen |
| Status ok, aber eine *andere* Kopie gestartet | „Neuere Version gefunden – öffnen?“ |
| Status fehlgeschlagen | Hinweis mit Grund + „Manuell installieren“ (öffnet aufgehobene DMG, beendet App) / „Systemeinstellungen öffnen“ (App-Verwaltung) |
| Kein Status, aber `/Applications/<App>.app` ist neuer (oder gleich alt und wir laufen aus DMG/Downloads) | „Neuere Version gefunden“ |
| App läuft aus DMG, App Translocation oder `~/Downloads` | „In den Programme-Ordner verschieben?“ (abschaltbar: „Nicht mehr fragen“) |

## 1.5 Dateien zur Laufzeit

| Pfad | Inhalt |
|---|---|
| `~/Library/Application Support/<App>/update-status.json` | Ergebnis des letzten Update-Versuchs (wird beim Start gelesen und gelöscht) |
| `~/Library/Application Support/<App>/<App>-Update.dmg` | aufgehobene DMG für die manuelle Installation |
| `$TMPDIR/uf_update_<pid>.sh`, `uf_move_<pid>.sh` | Hilfsskripte (löschen sich selbst) |
| `/Applications/.<App>-neu-<pid>.app`, `.<App>-alt-<pid>.app` | kurzlebige Zwischenkopien beim Tausch |

## 1.6 Bridge-Schnittstelle

**Web → nativ** (`window.webkit.messageHandlers.<name>.postMessage(...)`):

| Name | Daten | Wirkung |
|---|---|---|
| `nativeCheckUpdate` | `{ manual, token, simulatedCurrentVersion }` | Release prüfen → `onCheckResult` |
| `nativePerformUpdate` | `{ tagName, assetApiUrl, assetBrowserUrl, token }` | herunterladen & installieren → `onProgress` |
| `nativeInstallLocalDMG` | `{ useDownloads }` | `~/Downloads/<App>.dmg` oder Dateiauswahl installieren |
| `nativeOpenURL` | `"https://…"` | im Standardbrowser öffnen |

**Nativ → Web** (`window.UpdateFeature.*`, Name über `UpdateConfig.jsBridge` änderbar):

| Funktion | Daten |
|---|---|
| `onCheckResult(res)` | `{ ok, manual, updateAvailable, currentVersion, latestVersion, tagName, releaseNotes, assetApiUrl, assetBrowserUrl, hasDownloadsDMG, authRequired, statusCode }` |
| `onProgress(p)` | `{ stage: downloading\|mounting\|installing\|error, percent, message }` |
| `toast(text)` | kurze Meldung (z. B. „Update installiert ✓“) |

Bootstrap (vor dem Laden der Seite): `window.__UF_NATIVE__ = true; window.__UF_VERSION__ = "<CFBundleShortVersionString>"`.

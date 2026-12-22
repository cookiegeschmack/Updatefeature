# 2. Integration in eine neue App

Voraussetzung: Die App ist eine Swift/Cocoa-Hülle mit `WKWebView`, die eine Web-Oberfläche aus
`Contents/Resources/app/index.html` lädt. Eine vollständige Mini-App findest du
in [`example/`](../example) – alle relevanten Stellen sind dort mit `// UF:` markiert.

## Schritt 1 – Dateien kopieren

```
MeineApp/
├── updatefeature.config          ← aus updatefeature.config.example (anpassen)
├── macos/
│   ├── main.swift                ← deine App
│   ├── UpdateManager.swift       ← aus Updatefeature/macos/
│   └── Info.plist
├── app/
│   ├── index.html
│   ├── js/changelog.js           ← aus web/changelog.example.js
│   └── uf/                       ← updatefeature.js, updatefeature.css, whatsnew.js
└── scripts/                      ← kompletter Ordner aus Updatefeature/scripts/
```

`updatefeature.config` (Auszug):

```bash
APP_NAME="MeineApp"
GITHUB_REPO="owner/MeineApp"
SWIFT_SOURCES="macos/main.swift macos/UpdateManager.swift"
INDEX_HTML="app/index.html"
CHANGELOG_JS="app/js/changelog.js"
```

## Schritt 2 – Info.plist

Pflichtfelder: `CFBundleExecutable` = `APP_NAME`, `CFBundleShortVersionString`, `CFBundleVersion`,
`LSMinimumSystemVersion` (z. B. `11.0`), `CFBundleIdentifier`. Die Versionsfelder setzt `publish_release.sh`.

## Schritt 3 – Swift (≈ 10 Zeilen)

```swift
// Eigenschaft im AppDelegate
let updater = UpdateManager(config: {
    var c = UpdateConfig(appName: "MeineApp", githubRepo: "owner/MeineApp")
    c.envPrefix = "MEINEAPP"                              // Testschalter MEINEAPP_NO_GH=1 …
    c.language = { UserDefaults.standard.string(forKey: "appLanguage") ?? "de" }   // optional
    return c
}())

// applicationDidFinishLaunching
for name in UpdateManager.messageNames { controller.add(self, name: name) }
controller.addUserScript(WKUserScript(source: updater.bootstrapJS(), injectionTime: .atDocumentStart, forMainFrameOnly: true))
// … WebView & Fenster erzeugen …
updater.webView = webView
updater.window = window
updater.prepareForQuit = { done in /* Daten sichern */ done() }   // optional, Standard: 'pagehide' in der Web-App
updater.runLaunchChecks()

// userContentController(_:didReceive:)
if updater.handle(message) { return }

// applicationShouldTerminate
if updater.isTerminatingForUpdate { return .terminateNow }

// Menü „Nach Updates suchen…“
@objc func checkForUpdates() { updater.triggerManualCheck() }
```

> Hat die App schon eigene `nativeOpenURL`-Behandlung, entweder diese entfernen oder `handle()` vorher aufrufen –
> der Updater nutzt `nativeOpenURL` für Downloads.

**Daten sichern vor dem Neustart:** Standardmäßig löst der Updater in der Web-App `window.dispatchEvent(new Event('pagehide'))`
aus und wartet 0,4 s (max. 1,5 s). Die Web-App sollte bei `pagehide` ihre Daten an die Mac-App übergeben
(z. B. über eine eigene Bridge-Nachricht, die eine `state.json` schreibt). Alternativ `prepareForQuit` setzen.

## Schritt 4 – HTML/JS

```html
<head>
  <meta name="app-version" content="1.0.0">            <!-- Fallback im Browser; publish_release.sh pflegt das -->
  <link rel="stylesheet" href="uf/updatefeature.css">
</head>
<body>
  <header id="topbar">…</header>                      <!-- hier erscheinen Versions-Chip + „Update verfügbar“ -->
  …
  <script src="js/changelog.js"></script>
  <script src="uf/updatefeature.js"></script>
  <script src="uf/whatsnew.js"></script>
  <script>
    WhatsNew.init({ appName: 'MeineApp', icon: 'img/icon-128.png', lang: () => meineSprache() });
    UpdateFeature.init({
      repo: 'owner/MeineApp',
      appName: 'MeineApp',
      dataNoun: { de: 'Deine Notizen', en: 'Your notes' },  // erscheint in „… bleiben beim Update erhalten“
      pillContainer: '#topbar',
      statusTarget: '#settings-update-status',            // optional: Statuszeile in den Einstellungen
      isModalOpen: () => WhatsNew.isOpen() || meineDialogeOffen(),
      lang: () => meineSprache(),                         // 'de' | 'en'
      toast: msg => meinToast(msg)                        // optional: eigene Toasts
    });
  </script>
</body>
```

Optionen `UpdateFeature.init`:

| Option | Standard | Bedeutung |
|---|---|---|
| `repo` | – (Pflicht) | `owner/repo` |
| `appName` | `App` | Anzeige & DMG-Name |
| `assetName` | `<appName>.dmg` | Dateiname im Release |
| `dataNoun` | Deine Daten / Your data | Text im Dialog |
| `pillContainer` | `body` | CSS-Selektor für Chip + Hinweis |
| `versionChip` | `true` | Versions-Chip anzeigen |
| `versionTargets` | `[]` | weitere Selektoren, deren Text auf „vX.Y.Z“ gesetzt wird |
| `statusTarget` | `null` | Selektor für Statustext |
| `storagePrefix` | `uf` | localStorage-Präfix (pro App eindeutig wählen) |
| `liveIntervalMs` / `focusIntervalMs` / `retryMs` | 10 / 5 / 5 Min | Prüf-Rhythmus |
| `autoCheck` | `true` | Automatik an/aus |
| `isModalOpen` | – | Update-Dialog wartet, solange das `true` liefert |
| `lang`, `toast` | Browsersprache / eingebaut | Anpassung |

Öffentliche Funktionen: `UpdateFeature.check({manual})`, `.openModal()`, `.simulate('0.0.1')`, `.currentVersion()`,
`.compareSemver(a,b)`; `WhatsNew.show(true)`, `WhatsNew.isOpen()`.

## Schritt 5 – Aussehen anpassen

Farben über CSS-Variablen in der App überschreiben:

```css
:root { --uf-accent: #3f9468; --uf-good: #2a8a74; --uf-good-soft: #dcf2ec; --uf-surface: #fff; --uf-text: #2d2838; }
```

Die eingebauten Klassen sind alle mit `uf-` vorangestellt und kollidieren nicht mit der App.

## Schritt 6 – Bauen & veröffentlichen

```bash
./scripts/build_mac_app.sh          # nur App
./scripts/build_dmg.sh              # App + DMG mit Installationsfenster
./scripts/publish_release.sh "…"    # Release (siehe docs/03-release-prozess.md)
```

## Checkliste neue App

- [ ] Repo **öffentlich** (sonst bekommen Nutzer ohne GitHub-Konto keine Updates)
- [ ] `APP_NAME` = `CFBundleExecutable` = Name der `.app` = Name der DMG im Release
- [ ] `LSMinimumSystemVersion` gesetzt (z. B. 11.0)
- [ ] `storagePrefix` eindeutig (mehrere Apps im selben Browser)
- [ ] Web-App sichert Daten bei `pagehide`
- [ ] Erstes Release mit `publish_release.sh 1.0.0 "Erste Version"` erstellt
- [ ] Test: App mit niedrigerer Version starten → Update wird angeboten (docs/07-testen.md)

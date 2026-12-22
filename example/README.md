# Beispiel-App „UFDemo“

Minimale Cocoa + WKWebView-App mit eingebautem UpdateFeature.

- `macos/main.swift` – alle Einbindungsstellen mit `// UF:` markiert
- `app/index.html` – Web-Teil: Hinweis oben, Buttons „Nach Updates suchen“, „Update-Dialog mit Beispieldaten“, „Was ist neu?“
- `app/uf` – Verweis (Symlink) auf `../../web` (wird beim Bauen aufgelöst)
- `updatefeature.config` – Konfiguration für die Skripte

```bash
UF_ROOT="$PWD" ../scripts/build_mac_app.sh && open UFDemo.app
```

Als Repository ist nur der Platzhalter `DEIN_GITHUB_NAME/UFDemo` eingetragen. Hinweis und Dialog lassen sich trotzdem
über „Update-Dialog mit Beispieldaten“ ansehen; „Nach Updates suchen“ und „Jetzt aktualisieren“ schlagen damit fehl.
Für echte Tests das eigene öffentliche Repo in `app/index.html`, `macos/main.swift` und `updatefeature.config` eintragen.

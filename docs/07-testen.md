# 7. Testen

## Lokal testen, bevor ein Release live geht

Jedes Release ist sofort bei allen Nutzern sichtbar. Deshalb:

1. Änderungen auf einem **Branch**
2. Web-Teil im Browser testen
3. **Testversion bauen** und starten: `./scripts/build_mac_app.sh && open MeineApp.app`
   - Vorher Daten der App sichern, z. B.: `cp ~/Library/Application\ Support/MeineApp/state.json ~/Library/Application\ Support/MeineApp/state.vor-test.json`
4. Erst nach eigenem Test: mergen & `publish_release.sh`

## Update-Ablauf testen

| Ziel | Vorgehen |
|---|---|
| Dialog/Hinweis ansehen | In der Konsole bzw. per Button: `UpdateFeature.simulate('0.0.1')` (tut so, als wäre 0.0.1 installiert) |
| Echte Installation | Testversion mit niedrigerer Version bauen (Info.plist z. B. `0.9.0`), starten → „Jetzt aktualisieren“ |
| Mac ohne GitHub-CLI (wie bei Nutzern) | `MEINEAPP_NO_GH=1 open -n MeineApp.app` bzw. `MEINEAPP_NO_GH=1 MeineApp.app/Contents/MacOS/MeineApp` |
| Hängende App beim Update | `MEINEAPP_TEST_HANG=1 …` → das Update-Skript muss die App selbst beenden |
| Fehlgeschlagenes Update | `update-status.json` von Hand anlegen (siehe unten) und App starten |
| Alte Kopie / Verschieben | App aus einer gemounteten DMG oder aus `~/Downloads` starten |
| Offline | WLAN aus → Statuszeile „Keine Internetverbindung …“; WLAN an → Prüfung startet automatisch |

`update-status.json` für den Fehlerfall-Test:

```bash
printf '{"expected":"9.9.9","ok":false,"dest":"/Applications/MeineApp.app","error":"macOS hat das Ersetzen der alten Version blockiert.","dmg":""}' \
  > ~/Library/Application\ Support/MeineApp/update-status.json
open MeineApp.app     # → Hinweis „Update konnte nicht automatisch installiert werden“
```

## Update-Skript isoliert testen

Das Skript aus `installFromDMGOrApp` lässt sich mit Test-Ordnern ausführen (empfohlene Fälle):

- **Normalfall:** neue Kopie ersetzt alte, Version stimmt, Status `ok:true`
- **Ordner schreibgeschützt** (`chmod a-w`): alte App bleibt, Status `ok:false` mit „Permission denied“
- **App gesperrt** (`chflags uchg MeineApp.app`): `mv` scheitert, alte App bleibt, Status `ok:false`

## Beispiel-App

```bash
cd example
UF_ROOT="$PWD" ../scripts/build_mac_app.sh
open UFDemo.app
```

Die Demo hat Version 1.0.0 und enthält nur ein Platzhalter-Repo. „Update-Dialog mit Beispieldaten“ zeigt Hinweis und
Dialog ohne Internet; für echte Prüfung und Installation das eigene Repo eintragen (siehe [example/README.md](../example/README.md)).
Der Web-Teil lässt sich auch ohne Mac-Hülle testen: `cd example/app && python3 -m http.server 8766`.

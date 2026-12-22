# 3. Release-Prozess

## Grundsatz

Installierte Apps prüfen immer das **„Latest Release“** auf GitHub. Ein Release ist also sofort bei allen Nutzern
sichtbar – deshalb vorher lokal testen (siehe [07-testen.md](07-testen.md)).

## Empfohlener Arbeitsablauf

```
main ──●────────────────────────●──(Merge)──● Release vX
        \                      /
         ●──●──●  feature/…   ●  Testversion bauen & selbst ausprobieren
```

1. **Branch** für jede Änderung: `git checkout -b feature/name` (oder `fix/name`)
2. Umsetzen, im Browser testen (`python3 -m http.server` im `app/`-Ordner o. Ä.)
3. **Testversion bauen** und öffnen: `./scripts/build_mac_app.sh && open MeineApp.app`
   (die Testversion trägt noch die alte Versionsnummer – das ist gewollt)
4. Changelog-Eintrag für die neue Version in `changelog.js` ergänzen (Deutsch + optional `en`)
5. Commit auf dem Branch
6. **Mergen & veröffentlichen**:

```bash
git checkout main && git pull --ff-only
git merge --no-ff feature/name -m "Merge: …"
git push origin main
./scripts/publish_release.sh 1.7.0 "Titel der Version"
git branch -d feature/name && git push origin --delete feature/name
gh release download v1.7.0 -p MeineApp.dmg --clobber     # optional: DMG lokal zum Weitergeben
```

## `publish_release.sh` im Detail

| Schritt | Was passiert |
|---|---|
| Version | Argument `1.7.0` oder automatisch: max(Info.plist, letztes Release) + Patch |
| Notizen | 2. Argument, sonst letzte Commit-Nachricht; mehrere Punkte mit `;` trennen |
| Version eintragen | `CFBundleShortVersionString` + `CFBundleVersion` in Info.plist, `<meta name="app-version">` in index.html |
| Changelog | Fehlt `version: 'X'` in `changelog.js`, wird ein Eintrag aus den Notizen angelegt (an der Marke `@@CHANGELOG_START@@`) |
| Release-Notizen | `## Was ist neu – <title>` + Punkte aus dem Changelog-Eintrag (erstes `title`/`items` = Deutsch) |
| Bauen | `build_dmg.sh` → `build_mac_app.sh` |
| Commit | Versionsdateien: `chore(release): vX – …` + push |
| Release | `gh release create/upload … --latest`, Titel `<App> vX`; lokale DMG wird danach gelöscht |

## Versionsnummern

- Format `MAJOR.MINOR.PATCH` (Tag mit `v`-Präfix: `v1.7.0`)
- Neue Funktionen → MINOR (1.6.x → 1.7.0), Fehlerbehebungen → PATCH
- Vergleich numerisch pro Stelle (`1.10.0 > 1.9.9`), Suffixe wie `-beta` werden ignoriert

## DMG weitergeben

- Die DMG aus dem Release (oder `gh release download …`) per AirDrop/Mail schicken
- Nutzer brauchen **kein GitHub-Konto** – das Repo muss nur öffentlich sein
- Beim ersten Öffnen fragt macOS nach (keine Apple-Signatur) → Anleitung liegt in der DMG ([05-installation-dmg.md](05-installation-dmg.md))
- Danach kommen alle Updates automatisch in der App

## Private Repos

Funktioniert nur für Macs mit `gh` (angemeldet) oder mit einem in der App hinterlegten Token
(`localStorage['<prefix>_github_token']`). Für alle anderen Nutzer: Repo öffentlich machen. Ein öffentliches Repo enthält
den Quellcode – keine Geheimnisse (Tokens, Passwörter, private E-Mail) einchecken. Tipp: Git-Identität mit
`<id>+<user>@users.noreply.github.com` verwenden.

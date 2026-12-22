# 4. „Was ist neu?“

## Verhalten

| Situation | Anzeige |
|---|---|
| Allererster Start | Eintrag der aktuellen Version („Willkommen! Das steckt in dieser Version:“) |
| Nach einem Update | alle Einträge *nach* der zuletzt gesehenen bis einschließlich der aktuellen Version |
| Manuell (`WhatsNew.show(true)`, z. B. Einstellungen → „Was ist neu?“) | die letzten 3 Versionen |
| Keine passenden Einträge | nichts |

Die zuletzt gesehene Version steht in `localStorage['uf_last_seen_version']` (Schlüssel über `storageKey` änderbar).
Der Update-Dialog wartet automatisch, bis „Was ist neu?“ geschlossen ist (`isModalOpen: () => WhatsNew.isOpen()`).

## Changelog-Format (`changelog.js`)

```js
window.APP_CHANGELOG = [
  // @@CHANGELOG_START@@          ← Marke nicht löschen (publish_release.sh fügt hier ein)
  {
    version: '1.2.0',
    date: '2026-01-15',
    title: 'Englisch & schnellere Suche',
    items: [
      '🌍 MeineApp spricht jetzt Englisch: …',
      '🔎 Die Suche findet Einträge schon beim Tippen: …'
    ],
    en: {                         // optional, NACH items (das Release-Skript liest das erste title/items)
      title: 'English & faster search',
      items: ['🌍 MeineApp now speaks English: …', '🔎 …']
    }
  },
  …
];
```

## Schreibregeln (bewährt)

- Pro Neuerung **ein Punkt**, beginnt mit einem passenden Emoji
- Aus Sicht der Nutzer schreiben („Du kannst jetzt …“), nicht technisch („Refactoring von …“)
- Konkrete Beispiele nennen („z. B. Suche nach „Rechnung 2025““)
- 2–5 Punkte pro Version; Kleinkram zusammenfassen
- Neueste Version oben
- Englisch (`en`) mindestens für die letzten Versionen pflegen, wenn die App mehrsprachig ist

## Release-Notizen

`publish_release.sh` erzeugt daraus automatisch:

```
## Was ist neu – Englisch & schnellere Suche

- 🌍 MeineApp spricht jetzt Englisch: …
- 🔎 Die Suche findet Einträge schon beim Tippen: …
```

Diese Notizen zeigt der Update-Dialog in der App vor dem Aktualisieren an.

/*
 * Änderungsprotokoll für „Was ist neu?“ – neueste Version oben.
 * scripts/publish_release.sh legt einen fehlenden Eintrag automatisch aus der Release-Beschreibung an
 * und erzeugt aus `title` + `items` die GitHub-Release-Notizen.
 * WICHTIG: Die Markierung @@CHANGELOG_START@@ nicht entfernen (dort fügt das Skript neue Einträge ein).
 * Optional `en` NACH `items` ergänzen (das Skript liest das erste title/items = Deutsch).
 */
window.APP_CHANGELOG = [
  // @@CHANGELOG_START@@
  {
    version: '1.1.0',
    date: '2026-11-20',
    title: 'Neue Funktion XY',
    items: [
      '✨ Kurz und nutzerfreundlich beschreiben, was neu ist – ein Punkt pro Neuerung.',
      '🐞 Fehler behoben: …'
    ],
    en: {
      title: 'New feature XY',
      items: [
        '✨ Describe briefly and user-friendly what is new – one point per change.',
        '🐞 Fixed: …'
      ]
    }
  },
  {
    version: '1.0.0',
    date: '2026-11-01',
    title: 'Erste Version',
    items: ['🎉 Erste Version der App.']
  }
];

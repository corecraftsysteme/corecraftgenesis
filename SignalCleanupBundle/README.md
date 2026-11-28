# SignalCleanupBundle

SignalCleanupBundle ist ein Softwarepaket zur deterministischen Bereinigung und Normalisierung numerischer Signaldaten.

## Komponenten

- `SignalNormalizer` normalisiert numerische Signale anhand ihrer Spitzenamplitude.
- `SignalCleaner` entfernt optional den DC-Offset und normalisiert das Ergebnis.
- Unit-Tests validieren das definierte Verhalten.

## Validierung

    npm run validate
    npm test

## Verifizierter Stand

- Version: 0.1.0
- Tests: 16
- Bestanden: 16
- Fehlgeschlagen: 0

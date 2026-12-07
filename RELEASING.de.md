# Veröffentlichungen

[English](RELEASING.md) · [Português](RELEASING.pt-BR.md) · [Español](RELEASING.es.md) · [Français](RELEASING.fr.md) · [Deutsch](RELEASING.de.md) · [Italiano](RELEASING.it.md) · [Nederlands](RELEASING.nl.md)

<!-- translation of RELEASING.md @ 0.7.0 -->


Fenestra ist im Alpha-Stadium. Releases sind **Meilensteine**, nicht jeder Commit.

## Richtlinie

- `main` baut immer. Änderungen sammeln sich unter **Unreleased** in
  [`CHANGELOG.md`](CHANGELOG.md).
- Ein Release gibt es nur, wenn der Maintainer eines anfordert oder ein Meilenstein
  erreicht ist – niemals, weil eine Korrektur gemergt wurde.
- Ein Tag pro Release (`vX.Y.Z`). Niemals ein Tag pro Änderung.
- Der Tag muss zu `VERSION` passen; die CI erzwingt das.
- Patch-Releases gibt es nur, um ein fehlerhaftes Release zu reparieren. Eine
  normale Korrektur wartet auf den nächsten Meilenstein.

## Schritte

1. Verschieben Sie die Einträge aus `Unreleased` in einen neuen Versionsabschnitt in
   `CHANGELOG.md`.
2. Erhöhen Sie `VERSION` und die Versionsangaben der Website (`docs/`); der CI-Job
   `version` schlägt fehl, wenn sie nicht übereinstimmen.
3. Committen Sie als `Release X.Y.Z`.
4. Tag setzen und pushen: `git tag vX.Y.Z && git push origin vX.Y.Z`.
5. Der Release-Workflow baut und veröffentlicht die Assets.
6. Aktualisieren Sie den Homebrew-Tap mit den neuen URLs und SHA-256.
7. Schließen Sie die Issues und den Meilenstein.

## Signierung

Die Windows-Binärdatei wird im Release-Workflow von SignPath Foundation
signiert. Drei Dinge werden einmalig eingerichtet:

- Projekt, Signing Policy und Artifact Configuration in SignPath anlegen. Die
  Konfiguration liegt in
  [`.github/signpath/artifact-configuration.xml`](.github/signpath/artifact-configuration.xml)
  und lehnt eine Binärdatei ab, deren `ProductName` oder `ProductVersion` nicht
  zu `VERSION` passt.
- Den API-Token als Secret `SIGNPATH_API_TOKEN` hinterlegen.
- Die Slugs als Repository-Variablen hinterlegen: `SIGNPATH_ORGANIZATION_ID`,
  `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`,
  `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG`.

Solange diese Variablen fehlen, wird das Release unsigniert veröffentlicht und
der Workflow läuft trotzdem durch. Mit ihnen kommen bei jedem Tag diese Schritte
dazu:

1. Der Workflow lädt `bin/Fenestra.exe` hoch und stellt eine Signaturanfrage.
2. **Ein Maintainer gibt die Anfrage in der SignPath-Weboberfläche frei.**
   Nichts wird automatisch signiert; ohne diese Freigabe wartet der Job und
   schlägt dann fehl.
3. Die signierte Datei ersetzt den Build, und der Job bricht ab, wenn
   `Get-AuthenticodeSignature` nicht `Valid` meldet.
4. `SHA256SUMS` wird über die signierte Datei berechnet, nicht über die
   unsignierte.

Prüfen Sie ein Release, bevor Sie es ankündigen:

```powershell
Get-AuthenticodeSignature .\Fenestra.exe | Format-List Status, SignerCertificate
```

## Versionierung

`0.x` im Alpha-Stadium. Breaking Changes erhöhen die Minor-Version. Korrekturen
fließen in den nächsten Meilenstein, nicht in ein neues Tag. `1.0.0` ist dem ersten
stabilen Release vorbehalten.

# Pubblicare una release

[English](RELEASING.md) · [Português](RELEASING.pt-BR.md) · [Español](RELEASING.es.md) · [Français](RELEASING.fr.md) · [Deutsch](RELEASING.de.md) · [Italiano](RELEASING.it.md) · [Nederlands](RELEASING.nl.md)

<!-- translation of RELEASING.md @ 0.7.0 -->


Fenestra è alpha. Le release sono **milestone**, non ogni commit.

## Politica

- `main` compila sempre. Le modifiche si accumulano sotto **Unreleased** in
  [`CHANGELOG.md`](CHANGELOG.md).
- Una release avviene solo quando il maintainer la chiede, oppure a una milestone —
  mai perché è stata unita una correzione.
- Un tag per release (`vX.Y.Z`). Mai un tag per modifica.
- Il tag deve corrispondere a `VERSION`; la CI lo impone.
- Le release patch esistono solo per correggere una release rotta. Una correzione normale
  aspetta la milestone successiva.

## Passaggi

1. Sposta le voci di `Unreleased` in una nuova sezione di versione in `CHANGELOG.md`.
2. Aggiorna `VERSION` e le stringhe di versione del sito (`docs/`); il job CI `version`
   fallisce se non coincidono.
3. Esegui il commit come `Release X.Y.Z`.
4. Crea il tag e fai il push: `git tag vX.Y.Z && git push origin vX.Y.Z`.
5. Il workflow di release compila e pubblica gli asset.
6. Aggiorna il tap Homebrew con i nuovi URL e lo SHA-256.
7. Chiudi le issue e la milestone.

## Firma del codice

Il binario per Windows è firmato da SignPath Foundation dentro il workflow di
release. Tre cose si configurano una volta sola, all'inizio:

- Creare progetto, signing policy e artifact configuration in SignPath. La
  configurazione è in
  [`.github/signpath/artifact-configuration.xml`](.github/signpath/artifact-configuration.xml)
  e rifiuta un binario il cui `ProductName` o `ProductVersion` non corrisponde a
  `VERSION`.
- Salvare l'API token come secret `SIGNPATH_API_TOKEN`.
- Salvare gli slug come variabili del repository: `SIGNPATH_ORGANIZATION_ID`,
  `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`,
  `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG`.

Finché quelle variabili non esistono, la release esce non firmata e il workflow
passa lo stesso. Con esse, ogni tag aggiunge questi passi:

1. Il workflow carica `bin/Fenestra.exe` e apre una richiesta di firma.
2. **Un manutentore approva la richiesta nell'interfaccia web di SignPath.** Nulla
   viene firmato automaticamente; senza quell'approvazione il job attende e poi
   fallisce.
3. Il file firmato sostituisce la build, e il job si ferma se
   `Get-AuthenticodeSignature` non riporta `Valid`.
4. `SHA256SUMS` viene calcolato sul file firmato, non su quello non firmato.

Controlla una release prima di annunciarla:

```powershell
Get-AuthenticodeSignature .\Fenestra.exe | Format-List Status, SignerCertificate
```

## Versionamento

`0.x` finché è alpha. Le modifiche incompatibili incrementano la versione minor. Le correzioni
vanno nella milestone successiva, non in un nuovo tag. `1.0.0` è riservato alla prima release
stabile.

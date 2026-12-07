# Releases

[English](RELEASING.md) · [Português](RELEASING.pt-BR.md) · [Español](RELEASING.es.md) · [Français](RELEASING.fr.md) · [Deutsch](RELEASING.de.md) · [Italiano](RELEASING.it.md) · [Nederlands](RELEASING.nl.md)


O Fenestra é alpha. Releases são **marcos**, não cada commit.

## Política

- A `main` sempre compila. As mudanças se acumulam em **Unreleased** no
  [`CHANGELOG.md`](CHANGELOG.md).
- Uma release acontece só quando o mantenedor pede, ou num marco — nunca porque
  uma correção foi mesclada.
- Uma tag por release (`vX.Y.Z`). Nunca uma tag por mudança.
- A tag precisa bater com o `VERSION`; o CI verifica.
- Release de patch existe só para consertar uma release quebrada. Correção normal
  espera o próximo marco.

## Passos

1. Mover as entradas de `Unreleased` para uma seção de versão no `CHANGELOG.md`.
2. Subir o `VERSION` e as strings de versão do site (`docs/`); o job `version` do
   CI falha se divergirem.
3. Commit `Release X.Y.Z`.
4. Tag e push: `git tag vX.Y.Z && git push origin vX.Y.Z`.
5. O workflow de release compila e publica os artefatos.
6. Atualizar o tap do Homebrew com as URLs e o SHA-256 novos.
7. Fechar as issues e o milestone.

## Assinatura de código

O binário para Windows é assinado pela SignPath Foundation dentro do workflow de
release. Três coisas são configuradas uma única vez, no início:

- Criar o projeto, a signing policy e a artifact configuration no SignPath. A
  configuração fica em
  [`.github/signpath/artifact-configuration.xml`](.github/signpath/artifact-configuration.xml)
  e recusa um binário cujo `ProductName` ou `ProductVersion` não bata com o
  `VERSION`.
- Gravar o API token como secret `SIGNPATH_API_TOKEN`.
- Gravar os slugs como variáveis do repositório: `SIGNPATH_ORGANIZATION_ID`,
  `SIGNPATH_PROJECT_SLUG`, `SIGNPATH_SIGNING_POLICY_SLUG`,
  `SIGNPATH_ARTIFACT_CONFIGURATION_SLUG`.

Enquanto essas variáveis não existirem, o release sai sem assinatura e o
workflow passa do mesmo jeito. Com elas, cada tag ganha estes passos:

1. O workflow envia o `bin/Fenestra.exe` e abre um pedido de assinatura.
2. **Um mantenedor aprova o pedido na interface web do SignPath.** Nada é
   assinado automaticamente; sem essa aprovação o job espera e falha.
3. O arquivo assinado substitui o build, e o job para se
   `Get-AuthenticodeSignature` não retornar `Valid`.
4. O `SHA256SUMS` é calculado sobre o arquivo assinado, não sobre o sem
   assinatura.

Confira um release antes de anunciá-lo:

```powershell
Get-AuthenticodeSignature .\Fenestra.exe | Format-List Status, SignerCertificate
```

## Versionamento

`0.x` enquanto alpha. Mudanças que quebram sobem a minor. Correções entram no
próximo marco, não numa tag nova. `1.0.0` fica reservado para a primeira versão
estável.

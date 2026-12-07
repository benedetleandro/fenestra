# Fenestra

[English](README.md) · [Português](README.pt-BR.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Italiano](README.it.md) · [Nederlands](README.nl.md)

**Dois cliques em qualquer `dist/index.html`. Ele abre no seu navegador como um site —
porque o Fenestra serviu o arquivo em localhost.**

Sem terminal. Sem `npx serve`. Sem extensão para ativar. Sem janela de navegador
falsa.

> **Status: 1.1.** O servidor e a integração com o navegador funcionam. A associação
> do `.html` exige uma confirmação única do usuário — o Windows não permite que
> um programa se torne o manipulador padrão sozinho.

[**Site →**](https://benedetleandro.github.io/fenestra/) · [Privacidade](https://benedetleandro.github.io/fenestra/privacy.html)

## O problema

Um build moderno (Vite, React, Svelte, qualquer coisa com módulos ES) não roda
em `file://`: o navegador bloqueia módulos por CORS, `/assets/...` aponta para a
raiz do disco e service worker não existe nessa origem. Essas aplicações
precisam de uma origem HTTP.

Normalmente isso significa abrir um terminal e subir um servidor estático. O
Fenestra elimina esse passo: ele **é** o servidor estático, acoplado ao duplo
clique.

## O que ele faz

Ao abrir um `.html`:

1. Lê o arquivo e decide se ele precisa de origem HTTP (módulos ES, caminhos
   absolutos, `fetch`, service worker, manifest).
2. **Se precisa**, serve a pasta que contém o arquivo em `127.0.0.1`, numa porta
   estável, e abre uma aba normal no seu navegador nessa URL.
3. **Se não precisa**, abre o arquivo direto via `file://`. Nenhum servidor é criado.

A porta é a mesma para cada pasta, então `localStorage`, cookies e service
worker sobrevivem entre sessões.

## Instalação

Requisitos: Windows 10/11. O .NET Framework 4.x e o Edge já vêm com o sistema —
e qualquer navegador Chromium ou o Firefox também funciona.

```powershell
git clone https://github.com/benedetleandro/fenestra.git
cd fenestra
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

O binário é `bin\Fenestra.exe`. Sem SDK, sem NuGet, sem internet para compilar.

## Uso

```powershell
Fenestra.exe "C:\projetos\app\dist\index.html"
Fenestra.exe "C:\projetos\app\dist"
Fenestra.exe --serve "C:\caminho\index.html"   # força o servidor
Fenestra.exe --browser chrome "C:\caminho\index.html"
Fenestra.exe --browser firefox                 # define o navegador preferido
Fenestra.exe --browsers                        # lista os navegadores achados
Fenestra.exe --install                          # registra em "Abrir com"
Fenestra.exe --uninstall                        # remove o registro
```

### Tornar padrão para `.html` (uma vez)

1. Rode `Fenestra.exe --install`.
2. Botão direito em qualquer `index.html` → **Abrir com** → **Escolher outro aplicativo**.
3. Selecione **Fenestra** e marque **Sempre usar este aplicativo**.

O Windows permite apenas um programa por extensão, então essa confirmação não
pode ser automatizada. O manipulador é invisível; a janela que abre é o seu
navegador.

### Navegadores

**O navegador do sistema é o padrão.** Chrome, Firefox, Brave, Vivaldi, Opera e
Chromium são detectados automaticamente, e `--browser edge` fixa o Edge. No macOS,
o **Safari** também está na lista.

```powershell
Fenestra.exe --browsers              # o que está instalado
Fenestra.exe --browser chrome        # passa a usar o Chrome
Fenestra.exe --browser default       # deixa o Windows decidir
```

A escolha fica em `%LOCALAPPDATA%\Fenestra\browser.txt` e vale para todos os
duplo cliques seguintes — não precisa passar a flag de novo.

### Sem navegador (testes e CI)

Defina `FENESTRA_NO_OPEN=1` e o servidor sobe sem abrir navegador. A porta fica
em `%LOCALAPPDATA%\Fenestra\sessions\<hash>.txt`.

## Linux

Existe uma build nativa separada em [`linux/`](linux): um binário estático, sem
runtime e sem Wine. Escrito em Go e compilado para `linux/amd64` e `linux/arm64`.
Guia completo: [linux/README.pt-BR.md](linux/README.pt-BR.md).

```bash
chmod +x fenestra-linux-amd64
./fenestra-linux-amd64 ~/projetos/app/dist/index.html
```

O comportamento é o mesmo da build Windows: porta estável por pasta, fallback de
SPA, confinamento de caminho e escolha de navegador.

```bash
./fenestra-linux-amd64 --browsers
./fenestra-linux-amd64 --browser firefox
./fenestra-linux-amd64 --install      # .desktop + xdg-mime
```

O `--install` grava `~/.local/share/applications/fenestra.desktop` e chama
`xdg-mime default`. Precisa de `xdg-utils`, que a maioria dos desktops já tem.

Compilar do código:

```bash
cd linux
CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o fenestra .
```

## macOS

O **CLI** está disponível como binário pronto pelo Homebrew:

```bash
brew tap benedetleandro/fenestra
brew trust benedetleandro/fenestra
brew install fenestra
```

O `brew trust` é uma confirmação única que o Homebrew exige para taps de terceiros.

O **app do Finder** (`Fenestra.app`) não tem binário pronto, de propósito: um
bundle sem assinatura é bloqueado pelo Gatekeeper, e a notarização custa
US$ 99/ano. [`macos/`](macos) é o kit: instale o Go (instalador oficial assinado,
sem aviso), faça `git clone` e rode um comando. O `git clone` não marca os arquivos
com quarentena. Sem git, baixe o ZIP e rode `bash build.command`. Veja
[macos/README.pt-BR.md](macos/README.pt-BR.md).

O kit é compilado e exercitado num runner `macos-latest` real no CI: build,
`codesign --verify`, o droplet recebendo um arquivo via `open -a` e o servidor
respondendo HTTP. Só a interface do Finder fica sem teste (runner é headless).

## Quando funciona

| Caso | Funciona? | Por quê |
|---|---|---|
| Build estático (`dist`, `build`, `out`) | **Sim** | HTML/CSS/JS puro |
| SPA com rotas no cliente | **Sim** | fallback para `index.html` em rotas sem extensão |
| HTML simples de um arquivo | **Sim** | abre via `file://`, sem servidor |
| Projeto fonte (`/src/main.tsx`) | **Não** | precisa do dev server do projeto para compilar |
| App com backend/API | **Não** | o Fenestra serve arquivos; não faz proxy nem roda serviços |
| Entrada em subpasta com `../` | **Não** | a raiz é a pasta do arquivo; `..` é bloqueado por segurança |

Se a detecção errar, `--serve` força a origem HTTP.

## Como funciona

Um arquivo C#, sem dependências, compilado com o `csc.exe` que já vem no Windows.

- **Servidor HTTP/1.1** em `TcpListener`, ligado apenas a `127.0.0.1`.
- **Resolução de caminho**: normaliza, rejeita `..`, `:` e `::$DATA`, confina à
  raiz servida.
- **Porta**: hash FNV-1a da pasta → porta em `51000-63000`, guardada num arquivo
  por pasta e reaproveitada na próxima execução.
- **Fallback de SPA**: 404 sem extensão devolve `index.html`.
- **Instância única**: um segundo duplo clique encontra o servidor ativo e só
  abre outra aba.
- **Ciclo de vida**: encerra quando o navegador aberto por ele fecha, ou após 4 horas
  ociosas se o navegador já estava aberto.

## Segurança

Ferramenta local: só loopback, sem TLS, sem autenticação, sem telemetria. Serve
todos os arquivos sob a pasta aberta — não aponte para um diretório com segredos.
O modelo de ameaça completo está em [SECURITY.md](SECURITY.md) e a [página de privacidade](https://benedetleandro.github.io/fenestra/privacy.html) explica o que o site e o app guardam.

## Política de assinatura de código

Os binários de release para Windows são assinados, então o arquivo carrega uma
identidade de publicador em vez de chegar como download anônimo. Assinatura
gratuita oferecida pelo [SignPath.io](https://about.signpath.io), certificado
pela [SignPath Foundation](https://signpath.org). A assinatura roda no GitHub
Actions, em runner hospedado pelo GitHub, só a partir deste repositório.

- **Papéis**: autores, revisores e aprovadores são os mantenedores do Fenestra —
  hoje um único mantenedor,
  [@benedetleandro](https://github.com/benedetleandro).
- **Aprovação**: cada pedido de assinatura é aprovado manualmente.
- **Escopo**: só `Fenestra.exe`. O Authenticode assina arquivos PE, então os
  binários de Linux e macOS não são cobertos.
- **Estado**: a 1.1.0 é anterior a esta política e não é assinada; os releases
  assinados começam na próxima versão.

Verifique o download antes de executar:

```powershell
Get-AuthenticodeSignature .\Fenestra.exe | Format-List Status, SignerCertificate
Get-FileHash .\Fenestra.exe -Algorithm SHA256   # must match SHA256SUMS
```

No Windows 11 com o **Smart App Control** ativo, um binário sem assinatura é
recusado de imediato — não existe botão "executar mesmo assim" — e o Code
Integrity registra o evento `3077`. É por isso que os releases são assinados, e
por isso um build local recém-compilado pode ser bloqueado nessa máquina.
Política completa:
[code-signing.html](https://benedetleandro.github.io/fenestra/code-signing.html).

## Roadmap

- [ ] `--root <pasta>` para builds cuja entrada fica em subpasta
- [x] Linux: build nativa em Go em [`linux/`](linux), amd64 e arm64
- [x] macOS: CLI via Homebrew e kit do Finder em [`macos/`](macos)
- [ ] Assinatura de código para remover o aviso do SmartScreen
- [ ] Modo portátil (sem `%LOCALAPPDATA%`)
- [ ] Mais testes: HEAD, ETag, range requests, caminhos UTF-8
- [ ] Vídeo de demonstração de 15 segundos

## Privacidade

O site e o app não usam cookies, analytics, publicidade ou telemetria. O único
armazenamento local é o idioma que você escolhe e o aviso de privacidade que
dispensa. Detalhes: [página de privacidade](https://benedetleandro.github.io/fenestra/privacy.html).

## Contribuindo

Ferramenta pequena, superfície pequena. Leia [CONTRIBUTING.md](CONTRIBUTING.md);
a lista de `good first issues` está lá.

## Licença

[MIT](LICENSE) © Fenestra contributors

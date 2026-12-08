# SLSSteamTools-BR

CloudRedirect em português: mantém o [SLSsteam](https://github.com/AceSLS/SLSsteam)
atualizado e leva os saves do Steam Cloud para provedores externos (Google Drive,
OneDrive, S3, R2 ou uma pasta local). Interface Qt6 nativa, sem flatpak e sem
depender do h3adcr-b.

## Componentes

| Componente | Papel |
|---|---|
| [SLSsteam](https://github.com/AceSLS/SLSsteam) | Libera Steam Cloud, tempo de jogo e conquistas em jogos não possuídos. |
| **CloudRedirect** (este repo) | Hook `LD_PRELOAD` que redireciona o Cloud para o provedor escolhido, mais CLI e GUI. |
| [ASSella](https://github.com/niwia/ASSella) | Opcional: baixa depots, chaves e os plugins Lua do SLSsteam. |

## Requisitos

- Steam **nativa**, cliente 64-bit (o SLSsteam só publica `x86_64`).
- `curl` e `7z` (`7zip`) — o resto vem compilado da release.
- Só se precisar compilar do fonte: `git`, `cmake`, compilador C++ e Qt6 de
  desenvolvimento (Core, Quick, QuickControls2, DBus, Network).
- Flatpak não é suportada.

## Instalação

```sh
curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/install.sh | bash
```

O instalador faz duas coisas:

1. **SLSsteam** — baixa a release oficial (`AceSLS/SLSsteam`), instala
   `SLSsteam.so`, `tools/`, `config.yaml` padrão (só se ainda não existir) e o
   netsock, desativa o wrapper antigo do `setup.sh`, trava a atualização do
   cliente (`steam.cfg`) e injeta `LD_AUDIT` (SLSsteam) + `LD_PRELOAD`
   (CloudRedirect) no topo do `steam.sh`.
2. **CloudRedirect** — pega hook, CLI e UI já compilados na release `latest` e
   confere o SHA256. Se um binário não estiver disponível, compila do fonte.
   Instala ícones em todos os tamanhos, a entrada de menu e atualiza o cache
   do KDE.

No cliente 64-bit o hook instalado é o `cloud_redirect64.so` da release
(validado como ELFCLASS64). No cliente 32-bit, o `cloud_redirect.so`.

Reinicie a Steam no fim (o hook só vale para processos novos). Para atualizar,
rode o mesmo comando.

## Plugins Lua (opcional)

Os plugins (`spacebunny`, `styx`, `lobster`, `lettuce`) vêm do ASSella, que
também preenche `AdditionalDepots:`/`DecryptionKeys:`. No Arch, instale antes o
`fuse2`:

```sh
curl -fsSL https://raw.githubusercontent.com/niwia/ASSella/beta/install.sh | bash
```

### Ligar/desligar

```sh
curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/toggle-plugins.sh | bash -s -- off
```

`on`/`off` gravam `Plugins: yes`/`no` em `~/.config/SLSsteam/config.yaml` sem
mexer nos arquivos `.lua`.

## Configuração

`~/.config/SLSsteam/config.yaml`:

| Chave | Valor | Por quê |
|---|---|---|
| `DisableCloud` | `no` | Sem isso o SLSsteam ignora o hook do CloudRedirect. |
| `Plugins` | `yes` | Os plugins Lua do ASSella. |

O instalador ajusta as duas (`DisableCloud` para `no`, `Plugins` para `yes`).

## Scripts avulsos

### Trava do cliente (pin)

Sem argumento o script **trava** o cliente: grava
`BootStrapperInhibitAll=enable` e `BootStrapperForceSelfUpdate=disable` em
`~/.steam/steam/steam.cfg` (backup do arquivo anterior, se houver) e compara a
versão instalada com a build compatível (`1794536281`).

| Ação | Comando |
|---|---|
| Só conferir (não escreve nada) | `curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/pin-client.sh \| bash -s -- status` |
| Travar | `curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/pin-client.sh \| bash` |
| Destravar | `curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/pin-client.sh \| bash -s -- unpin` |

`unpin` remove só essas duas chaves (apaga o `steam.cfg` se ficar vazio).
Para comparar com outra build: `CR_CLIENT_VERSION=<versão>` antes do `bash`.

### Remover o CloudRedirect

```sh
curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/uninstall.sh | bash -s -- --yes
```

Apaga hook, CLI, UI, ícones e entrada de menu. Steam e SLSsteam ficam intocados.
Preserva `~/.config/CloudRedirect/` (config, tokens e saves),
`~/.config/SLSsteam/config.yaml` e `~/.local/share/ACCELA/`.

## Diagnóstico

Coleta logs da Steam, SLSsteam e CloudRedirect, remove dados pessoais e sobe o
pacote para um paste público (o link aparece no terminal):

```sh
curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/diagnose.sh | bash
```

Para gerar o tarball local, sem enviar nada:

```sh
curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/diagnose.sh -o diagnose.sh && DIAG_OUT=~/diag.tar.gz bash diagnose.sh
```

O scrub remove home, usuário, SteamID, e-mail, IPv4, query strings de URL e
cabeçalhos `Authorization`. Minidumps de `/tmp/dumps` ficam de fora por padrão;
use `DIAG_INCLUDE_DUMPS=1` para incluí-los.

## Onde fica cada coisa

| Caminho | O quê |
|---|---|
| `~/.local/share/SLSsteam/` | `SLSsteam.so`, `tools/` e `version` |
| `~/.config/SLSsteam/config.yaml` | config do SLSsteam |
| `~/.local/share/CloudRedirect/` | hook e CLI instalados (`.so`, `_cli`) |
| `~/.local/share/CloudRedirect/app/` | UI Qt6, hook e CLI para reimplantar |
| `~/.config/CloudRedirect/` | `config.json`, `storage/`, `backups/`, `tokens_*.json`, logs |
| `~/.local/share/ACCELA/` | ASSella (AppImage, depots, manifests, plugins) |
| `~/.steam/steam/steam.sh` | injeção `LD_AUDIT` + `LD_PRELOAD` |
| `~/.steam/steam/steam.cfg` | trava do cliente |

O hook só é implantado com o SLSsteam instalado. Sem ele, a UI mostra
"Não implantado" na aba **Instalação** e o botão **Instalar** não prossegue.

## Problemas comuns

- **Ícone genérico no menu**: rode `kbuildsycoca6 --noincremental` e reabra o
  menu. O instalador já faz isso.
- **Steam presa em "Iniciando a sessão"**: o pin está barrando o handoff. Rode
  `pin-client.sh unpin`, abra a Steam para concluir o update e rode `pin`.
- **403 do Google Drive**: é a cota do projeto OAuth compartilhado
  (1000 unidades/min). Espere ~1 minuto; requests isolados voltam a passar.
- **Hook inerte após update da Valve**: as assinaturas do cliente mudam e o
  hook não encontra os alvos. Sem crash; atualize o repo/release.

## Compilar

O CI compila hook e CLI 32/64-bit em container glibc 2.35 e a UI no
`ubuntu-24.04`, e publica tudo na release `latest`. Para recompilar o hook
localmente (podman ou docker):

```sh
./build.sh
```

Se o binário 64-bit não estiver na release, o hook local sai de:

```sh
cmake -S . -B build64 -DCMAKE_BUILD_TYPE=Release
cmake --build build64 --target cloud_redirect cloud_redirect_cli
```

Só a UI é compilada no host, com Qt6:

```sh
cmake -S ui-linux -B ui-linux/build -DCMAKE_BUILD_TYPE=Release
cmake --build ui-linux/build --target cloud-redirect-ui
```

## Créditos

- [crghofficial](https://github.com/crghofficial/cloudredirect) — CloudRedirect original
- [AceSLS](https://github.com/AceSLS/SLSsteam) — SLSsteam
- [niwia](https://github.com/niwia) — ASSella
- [Deadboy666](https://github.com/Deadboy666/h3adcr-b) — inspiração do injetor anterior (não é mais dependência)

## Licença

Segue a licença do upstream. Ver [LICENSE](LICENSE). Issues em
https://github.com/LucianoSkx/SLSSteamTools-BR/issues.

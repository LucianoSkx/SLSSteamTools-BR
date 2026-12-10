# SLSSteamTools-BR

CloudRedirect em português para Steam no Linux: mantém o
[SLSsteam](https://github.com/AceSLS/SLSsteam) e leva os saves do Steam Cloud
para o provedor que você escolher. UI Qt6 nativa.

## Instalar

```sh
curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/install.sh | bash
```

O instalador baixa o SLSsteam e o CloudRedirect, trava a Steam na versão
compatível com o SLSsteam e deixa hook, CLI, UI e atalho prontos. Reinicie a
Steam no fim; para atualizar, rode o mesmo comando.

Requisitos: Steam nativa (cliente 64-bit), `curl` e `7z`. Flatpak não é
suportado.

## Plugins Lua (ASSella)

Baixa depots, chaves e os plugins Lua do SLSsteam (`spacebunny`, `styx`,
`lobster`, `lettuce`), além de preencher `AdditionalDepots:`/`DecryptionKeys:`.
Usa o instalador do próprio upstream e precisa de `libfuse2` (no Arch, `fuse2`):

```sh
curl -fsSL https://raw.githubusercontent.com/niwia/ASSella/beta/install.sh | bash
curl -fsSL https://raw.githubusercontent.com/niwia/ASSella/beta/install.sh | bash -s -- --uninstall
```

Dados em `~/.local/share/ACCELA/`; os `.lua` ficam em
`~/.config/SLSsteam/plugins/`. Para ligar/desligar sem apagar nada:
`scripts/toggle-plugins.sh on|off`.

## Configuração

Credenciais próprias do Google Drive (opcional): crie um projeto no Google Cloud,
ative a **Google Drive API** e um OAuth de tipo **Desktop app** com redirect
`http://localhost:53692/callback`; publique o app para o refresh token não expirar.
Coloque `gdrive_client_id` e `gdrive_client_secret` no mesmo `config.json` e
reconecte o provedor na UI — o escopo é sempre `drive.file` (só os arquivos
criados pelo app), sem aviso de app não verificado, e a cota deixa de ser a do
client público compartilhado.

O hook só carrega com `DisableCloud: no` em
`~/.config/SLSsteam/config.yaml`; o instalador ajusta e mantém `Plugins: yes`.
Também força Online no próximo logon (`WantsOfflineMode`/`AutoLogin` em
`loginusers.vdf` + `ePersonaState: 1`), sem destravar a versão do cliente.

## Remover

```sh
curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/uninstall.sh | bash -s -- --yes
```

Preserva `~/.config/CloudRedirect/` (config, tokens e saves).

## Outros scripts

`pin-client.sh` (trava/destrava o cliente), `toggle-plugins.sh` (liga/desliga
os plugins Lua) e `diagnose.sh` (coleta logs) em `scripts/`.

## Créditos

| Projeto | O que veio dele |
|---|---|
| [crghofficial/cloudredirect](https://github.com/crghofficial/cloudredirect) | Projeto original: protocolo do hook, CLI e UI. |
| [AceSLS/SLSsteam](https://github.com/AceSLS/SLSsteam) | SLSsteam, carregado via `LD_AUDIT`. |
| [niwia/ASSella](https://github.com/niwia/ASSella) | Depots, chaves e plugins Lua. |
| [Deadboy666/h3adcr-b](https://github.com/Deadboy666/h3adcr-b) | Inspiração do injetor anterior (não é mais dependência). |

Licença MIT © 2026 Selectively11, mantida em [LICENSE](LICENSE).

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

## Configuração

O hook só carrega com `DisableCloud: no` em
`~/.config/SLSsteam/config.yaml`; o instalador ajusta e mantém `Plugins: yes`.

## Remover

```sh
curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/uninstall.sh | bash -s -- --yes
```

Preserva `~/.config/CloudRedirect/` (config, tokens e saves).

## Outros scripts

`pin-client.sh` (trava/destrava o cliente), `toggle-plugins.sh` (liga/desliga
os plugins Lua) e `diagnose.sh` (coleta logs) em `scripts/`.

## Créditos

[crghofficial](https://github.com/crghofficial/cloudredirect) (CloudRedirect
original), [AceSLS](https://github.com/AceSLS/SLSsteam) (SLSsteam) e
[niwia](https://github.com/niwia) (ASSella). Licença do upstream:
[LICENSE](LICENSE).

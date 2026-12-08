# slssteamtools-BR

Instalador do CloudRedirect pt-BR (baixa binários da release; hook 32/64-bit + CLI + UI Qt6). Bash + C++/Qt6 + Lua de terceiros.

Escopo: este repo instala o **CloudRedirect** e mantém o **SLSsteam**: baixa a release oficial (AceSLS), instala `.so`/`tools`/`config.yaml` padrão/netsock, injeta `LD_AUDIT` (SLSsteam) e `LD_PRELOAD` (CloudRedirect) no `steam.sh` e trava o cliente em `steam.cfg`. **Nenhum script instala flatpak e o h3adcr-b não é mais usado.**

## Layout

- `scripts/slssteam-run.sh` — baixa a release oficial do SLSsteam, instala `SLSsteam.so`/`tools`/`config.yaml` (só se ausente)/netsock, desativa o wrapper antigo do `setup.sh`, cria/atualiza `steam.cfg` e injeta `LD_AUDIT` + `LD_PRELOAD` no topo do `steam.sh` (após o shebang: o caminho 64-bit do script da Valve retorna antes do fim; se já houver `INJECT_SLS`, só acrescenta o `INJECT_CR`)
- `scripts/install.sh` — roda `slssteam-run.sh` → ajusta `Plugins: yes`/`DisableCloud: no` → baixa hook/CLI 32-bit ou 64-bit e a UI da release `latest` (64-bit valida ELFCLASS64; falha se faltar) → baixa ícones → `.desktop` → `kbuildsycoca6`
- `scripts/toggle-plugins.sh` — standalone, instalável via `curl | bash`; mexe só em `Plugins: yes/no`
- `scripts/pin-client.sh` — standalone; `pin` (padrão)/`unpin`/`status`, mexe só em `~/.steam/steam/steam.cfg` e compara com a build compatível `1794536281` (override `CR_CLIENT_VERSION`)
- `src/`, `ui-linux/` — código próprio (hook C++ 32/64-bit + UI Qt6/QML em pt-BR)
- `cloud_redirect.so`, `cloud_redirect_cli`, `cloud_redirect64.so`, `cloud_redirect_cli64`, `cloud_redirect_ui` — artefatos fora do git: o instalador baixa da release `latest`, publicada pelo CI a cada push na `main`; `./build.sh` gera a cópia 32-bit local (ignorada pelo git)
- `test/` (shell, registrado no ctest) e `tests/` (C++, declarados no CMake só se o `.cpp` existir)

## Scripts shell

- `#!/usr/bin/env bash` + `set -euo pipefail` (exceto `diagnose.sh`, que coleta diagnóstico e segue após falha), helpers `info/ok/warn/die` com cor
- Sem comentários no corpo do código (shebang, cabeçalho de uso e heredocs preservados)
- Scripts standalone: autocontidos, sem depender de checkout (fallback para `raw.githubusercontent.com/.../$BRANCH/...`, `BRANCH="${CR_BRANCH:-main}"`)
- Download é atômico (`baixar`: temp + `mv`); `SLS_TAG`/`SLS_REPO_URL`/`NETSOCK_URL` permitem testar o `slssteam-run.sh` sem rede
- `install.sh` ajusta `Plugins: yes` e `DisableCloud: no` no `config.yaml` e garante a linha `INJECT_CR`; `steam.cfg` e as linhas de injeção vêm do `slssteam-run.sh`
- `uninstall.sh` remove só o CloudRedirect (hook, CLI, UI, ícones, `.desktop`) e a entrada antiga `headcrab.desktop`, se existir; Steam/SLSsteam ficam intactos
- Somente Steam nativo (`~/.local/share/...`); flatpak não é suportada
- SLSsteam espera `Plugins: yes/no` (não `on/off`); os plugins Lua vêm do ASSella, e o `lobster.lua` lê as seções `AdditionalDepots:` e `DecryptionKeys:` (vazias bastam)
- Guard de sinal do hook só via `src/common/crash_guard.h` (`CrashGuard`, jmp_buf por thread, um handler por processo); não reimplementar

## Docs

- README.md documenta a divisão de responsabilidades, a instalação em 1 comando e os one-liners `curl | bash` dos scripts standalone
- URLs raw do README precisam existir na `main` (conferir com `curl -o /dev/null -w '%{http_code}'`)
- Texto telegráfico, sem filler; mensagens e README em pt-BR

## Verificação

- `bash -n` em todo `.sh` alterado
- `./build.sh` (podman/docker) reconstrói o `.so` i386; o hook 64-bit sai de `cmake -S . -B build64`; `ctest --test-dir build_host` e `ctest --test-dir build` (LINUX_32BIT) tem que passar inteiros; `shellcheck -S warning scripts/*.sh test/*.sh` tambem
- CI em `.github/workflows/ci.yml` roda os dois conjuntos em Ubuntu 22.04; o job `linux32` usa o `Dockerfile.builder`
- Teste funcional com `HOME` falso (ex.: `HOME=/tmp/fakehome ./scripts/install.sh`), nunca rodar `install.sh` real sem o usuário pedir (mata a Steam, recompila Qt)
- `toggle off/on` precisa resultar em `Plugins: no/yes` literal
- Antes de dizer pronto: o `.so` da release `latest` e os instalados em `~/.local/share/CloudRedirect/` e `~/.local/share/cloud_redirect/` têm que ser o mesmo binário

## Commits

- Conventional Commits, descrição em pt-BR: `fix(install): ...`, `feat(plugins): ...`, `docs(readme): ...`, `refactor(scripts): ...`

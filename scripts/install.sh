#!/usr/bin/env bash
# ============================================================================
#  Instalador do CloudRedirect pt-BR.
#
#  Baixa o SLSsteam e o CloudRedirect, trava a Steam na versao compativel e
#  deixa tudo pronto: hook, CLI, UI, icones e entrada de menu.
#
#  Uso:  curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/install.sh | bash
# ============================================================================
set -euo pipefail

# ── Caminhos ───────────────────────────────────────────────────────────────
ApplicationDirectory=$HOME/.local/share/applications
IconRoot=$HOME/.local/share/icons/hicolor
CloudRedirectDir=$HOME/.local/share/CloudRedirect
CloudRedirectAppDir=$CloudRedirectDir/app
SteamInstallDir=$HOME/.steam/steam
FlatpakSteamInstallDir=$HOME/.var/app/com.valvesoftware.Steam/.steam/steam

# ── URLs ───────────────────────────────────────────────────────────────────
CR_BRANCH="${CR_BRANCH:-main}"
CR_REL="https://github.com/LucianoSkx/SLSSteamTools-BR/releases/download/latest"
CR_RAW="https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/$CR_BRANCH"
CloudRedirectLib="$CR_REL/cloud_redirect.so"
CloudRedirectCLI="$CR_REL/cloud_redirect_cli"
CloudRedirectUI="$CR_REL/cloud_redirect_ui"
CloudRedirectSums="$CR_REL/SHA256SUMS"

# ── Cores e mensagens ──────────────────────────────────────────────────────
c_reset='\033[0m'; c_green='\033[1;32m'; c_yellow='\033[1;33m'
c_red='\033[1;31m'; c_cyan='\033[1;36m'; c_bold='\033[1m'
info()  { printf "${c_cyan}[info]${c_reset} %s\n" "$*"; }
ok()    { printf "${c_green}[ ok ]${c_reset} %s\n" "$*"; }
warn()  { printf "${c_yellow}[aviso]${c_reset} %s\n" "$*" >&2; }
die()   { printf "${c_red}[erro]${c_reset} %s\n" "$*" >&2; exit 1; }
titulo(){ printf "\n${c_bold}==> %s${c_reset}\n" "$*"; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Download atomico (temp + mv): nunca deixa arquivo parcial no destino.
baixar() {
    local url="$1" alvo="$2"
    curl -fsSL --retry 3 --connect-timeout 15 -o "$TMP/dl.$$" "$url" \
        || die "falha ao baixar $url"
    mv -f "$TMP/dl.$$" "$alvo"
}

# Baixa conferindo o SHA256 publicado junto do artefato.
baixar_verificado() {
    local url="$1" alvo="$2" nome expected actual tmp
    nome="$(basename "$alvo")"
    tmp="$(mktemp "$TMP/verify.XXXXXX")" || die "impossivel criar arquivo temporario"
    baixar "$url" "$tmp"
    baixar "$CloudRedirectSums" "$TMP/SHA256SUMS"
    expected="$(awk -v f="$nome" '$2 == f { print $1 }' "$TMP/SHA256SUMS")"
    actual="$(sha256sum "$tmp" | awk '{ print $1 }')"
    if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
        die "checksum de $nome nao confere (esperado ${expected:-ausente})"
    fi
    mv -f "$tmp" "$alvo"
}

checar_requisitos() {
    local falta=0 cmd
    for cmd in curl sha256sum; do
        command -v "$cmd" >/dev/null 2>&1 || { warn "falta o comando: $cmd"; falta=1; }
    done
    command -v 7z >/dev/null 2>&1 || command -v 7zz >/dev/null 2>&1 \
        || { warn "falta o comando: 7z (pacote 7zip)"; falta=1; }
    [ "$falta" -eq 0 ] || die "instale as dependencias acima e rode de novo"

    if [ -d "$FlatpakSteamInstallDir" ]; then
        die "Steam flatpak detectada; este instalador so suporta Steam nativa"
    fi
    [ -d "$SteamInstallDir" ] || die "Steam nativa nao encontrada em $SteamInstallDir"
}

rodar_slssteam() {
    titulo "1/2  SLSsteam"
    baixar "$CR_RAW/scripts/slssteam-run.sh" "$TMP/slssteam-run.sh"
    bash "$TMP/slssteam-run.sh"
}

exigir_cliente_64() {
    if [ ! -x "$SteamInstallDir/steamrt64/steam" ] \
        || [ ! -e "$SteamInstallDir/.steam-enable-steamrt64-client" ]; then
        die "cliente 64-bit da Steam nao esta ativo em $SteamInstallDir"
    fi
}

el64() {
    [ "$(od -An -tx1 -N5 "$1" | tr -d ' \n')" = "7f454c4602" ]
}

instalar_hook() {
    info "baixando hook e CLI (64-bit)"
    baixar_verificado "$CloudRedirectLib" "$TMP/cloud_redirect.so"
    baixar_verificado "$CloudRedirectCLI" "$TMP/cloud_redirect_cli"
    el64 "$TMP/cloud_redirect.so" || die "cloud_redirect.so publicado nao e 64-bit"
    install -m 755 "$TMP/cloud_redirect.so" "$CloudRedirectDir/cloud_redirect.so"
    install -m 755 "$TMP/cloud_redirect_cli" "$CloudRedirectDir/cloud_redirect_cli"
}

instalar_ui() {
    info "baixando a UI"
    baixar_verificado "$CloudRedirectUI" "$TMP/cloud_redirect_ui"
    install -m 755 "$TMP/cloud_redirect_ui" "$CloudRedirectAppDir/cloud-redirect-ui"
}

instalar_cr() {
    titulo "2/2  CloudRedirect"
    mkdir -p "$CloudRedirectDir" "$CloudRedirectAppDir" "$ApplicationDirectory"

    instalar_hook
    install -m 755 "$CloudRedirectDir/cloud_redirect.so" "$CloudRedirectAppDir/cloud_redirect.so"
    install -m 755 "$CloudRedirectDir/cloud_redirect_cli" "$CloudRedirectAppDir/cloud_redirect_cli"

    instalar_ui

    local tam
    for tam in 16 24 32 48 64 128 256 512; do
        mkdir -p "$IconRoot/${tam}x${tam}/apps"
        baixar "$CR_RAW/ui-linux/src/icons/cloudredirect-$tam.png" "$TMP/icon-$tam.png"
        install -m 644 "$TMP/icon-$tam.png" "$IconRoot/${tam}x${tam}/apps/cloudredirect.png"
    done
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -f -t "$IconRoot" >/dev/null 2>&1 || true
    fi

    cat > "$ApplicationDirectory/cloudredirect.desktop" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=CloudRedirect
GenericName=Gerenciador de saves na nuvem
Comment=Redireciona o Steam Cloud para provedores externos
Exec="$CloudRedirectAppDir/cloud-redirect-ui"
Icon=cloudredirect
Terminal=false
Categories=Game;
EOF
    chmod 755 "$ApplicationDirectory/cloudredirect.desktop"
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database -q "$ApplicationDirectory" >/dev/null 2>&1 || true
    fi
    if command -v kbuildsycoca6 >/dev/null 2>&1; then
        kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
    fi
    ok "hook, CLI e UI instalados em $CloudRedirectDir"
}

# Forca o status Online no proximo logon (sem tocar no pin do cliente):
# WantsOfflineMode=0/AutoLogin=1 no loginusers.vdf + ePersonaState=1 no
# localconfig.vdf. Idempotente; so avisa se a Steam reescrever por cima.
forcar_online() {
    local lu lc
    lu="$SteamInstallDir/config/loginusers.vdf"
    if [ -f "$lu" ]; then
        if grep -q 'WantsOfflineMode' "$lu" && ! grep -qE '"WantsOfflineMode"[[:space:]]+"0"' "$lu"; then
            sed -i -E 's/("WantsOfflineMode"[[:space:]]+)"1"/\10/' "$lu" || warn "nao ajustei WantsOfflineMode em $lu"
        fi
        if ! grep -qE '"AutoLogin"[[:space:]]+"1"' "$lu"; then
            sed -i -E 's/("AutoLogin"[[:space:]]+)"0"/\11/' "$lu" || warn "nao ajustei AutoLogin em $lu"
        fi
    fi
    lc="$(find "$SteamInstallDir/userdata" -maxdepth 3 -name localconfig.vdf -print -quit 2>/dev/null)"
    if [ -n "$lc" ]; then
        if grep -q 'ePersonaState' "$lc" && ! grep -q 'ePersonaState\":1' "$lc"; then
            sed -i -E 's/(ePersonaState\":)[0-9]+/\11/' "$lc" || warn "nao ajustei ePersonaState em $lc"
        fi
    fi
    ok "Steam entra online sozinha no proximo logon (reinicie a Steam)"
}

ajustar_sls_config() {
    local cfg="$HOME/.config/SLSsteam/config.yaml"
    [ -f "$cfg" ] || { warn "config do SLSsteam ausente; ajuste Plugins: yes e DisableCloud: no manualmente"; return 0; }
    if grep -qE '^[[:space:]]*Plugins:[[:space:]]*no' "$cfg"; then
        sed -i -E '/^[[:space:]]*Plugins:/ s/no/yes/' "$cfg" \
            || die "falha ao ajustar Plugins em $cfg"
        ok "Plugins: yes"
    fi
    if grep -qE '^[[:space:]]*DisableCloud:[[:space:]]*yes' "$cfg"; then
        sed -i -E '/^[[:space:]]*DisableCloud:/ s/yes/no/' "$cfg" \
            || die "falha ao ajustar DisableCloud em $cfg"
        ok "DisableCloud: no (CloudRedirect ativo)"
    fi
}

main() {
    printf '%b\n' "${c_bold}CloudRedirect pt-BR${c_reset}"
    checar_requisitos
    rodar_slssteam
    ajustar_sls_config
    forcar_online
    exigir_cliente_64
    instalar_cr

    printf "\n"
    ok "pronto. Reinicie a Steam; a UI abre pelo menu."
}

main "$@"

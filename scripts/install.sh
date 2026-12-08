#!/usr/bin/env bash
# ============================================================================
#  Instalador do CloudRedirect pt-BR (hook + CLI + UI Qt6).
#
#  Steam e SLSsteam NAO sao instalados aqui: quem cuida disso e o
#  slssteam-run.sh, chamado por este script. Aqui entram apenas o hook, a CLI
#  e a UI Qt6 deste repositorio, os icones e a entrada de menu.
#
#  Uso:  curl -fsSL https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/main/scripts/install.sh | bash
# ============================================================================
set -euo pipefail

# ── Caminhos ───────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "$(realpath "$0")")" && pwd)"
ApplicationDirectory=$HOME/.local/share/applications
IconRoot=$HOME/.local/share/icons/hicolor
CloudRedirectDir=$HOME/.local/share/CloudRedirect
CloudRedirectAppDir=$CloudRedirectDir/app
SteamInstallDir=$HOME/.steam/steam
FlatpakSteamInstallDir=$HOME/.var/app/com.valvesoftware.Steam/.steam/steam

# ── URLs ───────────────────────────────────────────────────────────────────
CR_BRANCH="${CR_BRANCH:-main}"
REPO_CR="https://github.com/LucianoSkx/SLSSteamTools-BR.git"
CR_REL="https://github.com/LucianoSkx/SLSSteamTools-BR/releases/download/latest"
CR_RAW="https://raw.githubusercontent.com/LucianoSkx/SLSSteamTools-BR/$CR_BRANCH"
CloudRedirectLib="$CR_REL/cloud_redirect.so"
CloudRedirectCLI="$CR_REL/cloud_redirect_cli"
CloudRedirectLib64="$CR_REL/cloud_redirect64.so"
CloudRedirectCLI64="$CR_REL/cloud_redirect_cli64"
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
    local url="$1" alvo="$2" nome="${3:-}" expected actual tmp
    [ -n "$nome" ] || nome="$(basename "$alvo")"
    tmp="$(mktemp "$TMP/verify.XXXXXX")" || die "impossivel criar arquivo temporario"
    baixar "$url" "$tmp"
    baixar "$CloudRedirectSums" "$TMP/SHA256SUMS"
    expected="$(awk -v f="$nome" '$2 == f { print $1 }' "$TMP/SHA256SUMS")"
    actual="$(sha256sum "$tmp" | awk '{ print $1 }')"
    [ -n "$expected" ] && [ "$expected" = "$actual" ] \
        || die "checksum de $nome nao confere (esperado ${expected:-ausente})"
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

obter_fonte_cr() {
    command -v git >/dev/null 2>&1 || die "instale git para compilar do fonte"
    if [ -d "$SCRIPT_DIR/../ui-linux" ] && [ -d "$SCRIPT_DIR/../.git" ]; then
        FONTE_CR="$(cd "$SCRIPT_DIR/.." && pwd)"
        return 0
    fi

    FONTE_CR="$CloudRedirectDir/src"
    if [ -d "$FONTE_CR/.git" ]; then
        info "atualizando o checkout em $FONTE_CR"
        git -C "$FONTE_CR" fetch --depth 1 origin "$CR_BRANCH" || die "falha ao buscar $CR_BRANCH"
        git -C "$FONTE_CR" reset --hard "origin/$CR_BRANCH" || die "falha ao atualizar"
    else
        info "clonando $REPO_CR ($CR_BRANCH) em $FONTE_CR"
        mkdir -p "$CloudRedirectDir"
        git clone --depth 1 --branch "$CR_BRANCH" "$REPO_CR" "$FONTE_CR" || die "falha ao clonar $REPO_CR"
    fi
}

cliente_64() {
    [ -x "$SteamInstallDir/steamrt64/steam" ] \
        && [ -e "$SteamInstallDir/.steam-enable-steamrt64-client" ]
}

el64() {
    [ "$(od -An -tx1 -N5 "$1" | tr -d ' \n')" = "7f454c4602" ]
}

instalar_hook_64() {
    info "cliente Steam 64-bit: baixando hook e CLI da release"
    if ( baixar_verificado "$CloudRedirectLib64" "$TMP/cloud_redirect64.so" \
            && baixar_verificado "$CloudRedirectCLI64" "$TMP/cloud_redirect_cli64" ) >/dev/null 2>&1 \
        && el64 "$TMP/cloud_redirect64.so"; then
        install -m 755 "$TMP/cloud_redirect64.so" "$CloudRedirectDir/cloud_redirect.so"
        install -m 755 "$TMP/cloud_redirect_cli64" "$CloudRedirectDir/cloud_redirect_cli"
        ok "hook e CLI 64-bit baixados da release"
        return 0
    fi
    warn "binario 64-bit indisponivel na release; compilando do fonte"
    command -v cmake >/dev/null 2>&1 || die "instale cmake para compilar o hook 64-bit"
    obter_fonte_cr
    cmake -S "$FONTE_CR" -B "$FONTE_CR/build64" -DCMAKE_BUILD_TYPE=Release >/dev/null \
        || die "falha ao configurar o build 64-bit"
    cmake --build "$FONTE_CR/build64" --target cloud_redirect cloud_redirect_cli \
        -j"$(nproc 2>/dev/null || echo 2)" >/dev/null \
        || die "falha ao compilar o hook 64-bit"
    install -m 755 "$FONTE_CR/build64/cloud_redirect.so" "$CloudRedirectDir/cloud_redirect.so"
    install -m 755 "$FONTE_CR/build64/cloud_redirect_cli" "$CloudRedirectDir/cloud_redirect_cli"
    el64 "$CloudRedirectDir/cloud_redirect.so" || die "cloud_redirect.so nao e 64-bit"
}

instalar_ui() {
    info "baixando a UI da release"
    if ( baixar_verificado "$CloudRedirectUI" "$TMP/cloud_redirect_ui" ) >/dev/null 2>&1; then
        install -m 755 "$TMP/cloud_redirect_ui" "$CloudRedirectAppDir/cloud-redirect-ui"
        ok "UI baixada da release"
        return 0
    fi
    warn "UI indisponivel na release; compilando do fonte"
    command -v cmake >/dev/null 2>&1 || die "instale cmake para compilar a UI"
    obter_fonte_cr
    pkg-config --exists Qt6Core Qt6Quick 2>/dev/null \
        || die "instale Qt6 em desenvolvimento (Core, Quick, QuickControls2, DBus, Network) para compilar a UI"
    cmake -S "$FONTE_CR/ui-linux" -B "$FONTE_CR/ui-linux/build" -DCMAKE_BUILD_TYPE=Release >/dev/null 2>&1
    cmake --build "$FONTE_CR/ui-linux/build" --target cloud-redirect-ui \
        -j"$(nproc 2>/dev/null || echo 2)" >/dev/null
    [ -x "$FONTE_CR/ui-linux/build/cloud-redirect-ui" ] || die "binario da UI nao encontrado"
    install -m 755 "$FONTE_CR/ui-linux/build/cloud-redirect-ui" "$CloudRedirectAppDir/cloud-redirect-ui"
}

icone_path() {
    local tam="$1" dst="$TMP/icons/cloudredirect-$1.png"
    if [ -n "${FONTE_CR:-}" ] && [ -f "$FONTE_CR/ui-linux/src/icons/cloudredirect-$tam.png" ]; then
        printf '%s\n' "$FONTE_CR/ui-linux/src/icons/cloudredirect-$tam.png"
        return 0
    fi
    [ -f "$dst" ] || { mkdir -p "$TMP/icons"; baixar "$CR_RAW/ui-linux/src/icons/cloudredirect-$tam.png" "$dst"; }
    printf '%s\n' "$dst"
}

instalar_cr() {
    titulo "2/2  CloudRedirect"
    mkdir -p "$CloudRedirectDir" "$CloudRedirectAppDir" "$ApplicationDirectory"

    if cliente_64; then
        instalar_hook_64
    else
        info "baixando hook e CLI ($CR_BRANCH)"
        baixar_verificado "$CloudRedirectLib" "$CloudRedirectDir/cloud_redirect.so"
        baixar_verificado "$CloudRedirectCLI" "$CloudRedirectDir/cloud_redirect_cli"
        chmod 755 "$CloudRedirectDir/cloud_redirect.so"
        chmod 755 "$CloudRedirectDir/cloud_redirect_cli"
        if command -v file >/dev/null 2>&1; then
            file -b "$CloudRedirectDir/cloud_redirect.so" | grep -q 'ELF 32-bit' \
                || die "cloud_redirect.so nao e 32-bit; o runtime da Steam nao vai carregar"
        fi
    fi
    install -m 755 "$CloudRedirectDir/cloud_redirect.so" "$CloudRedirectAppDir/cloud_redirect.so"
    install -m 755 "$CloudRedirectDir/cloud_redirect_cli" "$CloudRedirectAppDir/cloud_redirect_cli"

    instalar_ui

    local tam
    for tam in 16 24 32 48 64 128 256 512; do
        mkdir -p "$IconRoot/${tam}x${tam}/apps"
        install -m 644 "$(icone_path "$tam")" "$IconRoot/${tam}x${tam}/apps/cloudredirect.png"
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

garantir_launcher() {
    local launcher="$SteamInstallDir/steam.sh" tmp cr exp_ln
    [ -f "$launcher" ] || { warn "steam.sh nao encontrado; hook nao religado"; return 0; }
    if grep -q 'cloud_redirect\.so' "$launcher"; then
        ok "o launcher da Steam carrega o CloudRedirect"
        return 0
    fi
    [ -f "$CloudRedirectDir/cloud_redirect.so" ] \
        || { warn "$CloudRedirectDir/cloud_redirect.so ausente; hook nao religado"; return 0; }
    if ! grep -qE '^[[:space:]]*INJECT_SLS=' "$launcher" || ! grep -q 'export \$INJECT_SLS' "$launcher"; then
        warn "steam.sh mudou: ancora do INJECT_SLS nao encontrada; hook nao religado"
        return 0
    fi
    cr="INJECT_CR=\"LD_PRELOAD=$CloudRedirectDir/cloud_redirect.so\""
    exp_ln='export $INJECT_CR &> /dev/null'
    tmp="$(mktemp "${launcher}.tmp.XXXXXX")" || die "impossivel escrever em $launcher"
    awk -v cr="$cr" -v exp_ln="$exp_ln" '
        /^[[:space:]]*INJECT_SLS=/ { print; print "    " cr; next }
        /export \$INJECT_SLS/ { print; print "        " exp_ln; next }
        { print }
    ' "$launcher" > "$tmp"
    bash -n "$tmp" || { rm -f "$tmp"; die "steam.sh ficou invalido; patch nao aplicado"; }
    chmod --reference="$launcher" "$tmp" || { rm -f "$tmp"; die "falha ao preservar as permissoes de $launcher"; }
    mv -f "$tmp" "$launcher" || die "falha ao gravar $launcher"
    ok "hook do CloudRedirect religado no steam.sh"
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
    printf "${c_bold}CloudRedirect pt-BR${c_reset}\n"
    checar_requisitos
    rodar_slssteam
    ajustar_sls_config
    instalar_cr
    garantir_launcher

    printf "\n"
    ok "pronto. Reinicie a Steam; a UI abre pelo menu ou por $CloudRedirectAppDir/cloud-redirect-ui"
    if command -v flatpak >/dev/null 2>&1; then
        if flatpak list --user --app --columns=application 2>/dev/null | grep -qx 'org.cloudredirect.CloudRedirect'; then
            info "removendo o app CloudRedirect duplicado do flatpak (a UI deste repo e a nativa)"
            flatpak uninstall --user org.cloudredirect.CloudRedirect --assumeyes --noninteractive >/dev/null 2>&1 || true
            flatpak uninstall --user --unused --assumeyes --noninteractive >/dev/null 2>&1 || true
            flatpak remote-delete --user cloudredirect --force >/dev/null 2>&1 || true
            ok "app flatpak do CloudRedirect removido"
        fi
    fi
}

main "$@"

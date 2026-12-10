# Política de Privacidade — CloudRedirect

O CloudRedirect é um aplicativo pessoal: ele roda na sua máquina e usa **a sua própria conta do Google Drive** (via OAuth, escopo `drive.file`) para guardar os seus saves. Nenhum dado é coletado por terceiros — exceto se você rodar `scripts/diagnose.sh`, que envia um tarball de logs *scrubbed* para um paste público (uguu/catbox) para você compartilhar o link; use `DIAG_OUT=` para gerar só o arquivo local.

- **O que é acessado**: apenas os arquivos que o próprio aplicativo cria na sua conta do Google Drive (pasta do CloudRedirect), para ler e salvar o estado dos seus saves.
- **Tokens**: as credenciais OAuth ficam na sua máquina (`~/.config/CloudRedirect/`, `config.json`/`tokens_*.json`); o refresh usa o endpoint do Google. O `diagnose.sh` remove segredos dos logs antes do upload.
- **Compartilhamento**: saves vão só para a sua pasta no Drive criada pelo app. Nada é vendido ou usado para publicidade; logs só saem se você rodar o diagnóstico com upload.
- **Remoção**: revogue o acesso do app nas permissões da sua Conta Google e apague a pasta do CloudRedirect no Drive para remover tudo.

Projeto: https://github.com/LucianoSkx/SLSSteamTools-BR

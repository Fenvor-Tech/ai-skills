#!/usr/bin/env bash
# Teste de fumaça (Linux e macOS): instala o banco desta pasta numa HOME temporária
# e passa pelo fluxo inteiro: instalar, iniciar, info, atualizar, remover.
# Não toca na sua HOME de verdade. Uso: bash testes/fumaca.sh
set -eo pipefail

RAIZ="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
FALHAS=0

passo() { printf '\n\033[1m== %s\033[0m\n' "$1"; }
checar() {  # checar "descrição" comando...
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then printf '  \033[32mok\033[0m    %s\n' "$desc"
  else printf '  \033[31mFALHA\033[0m %s\n' "$desc"; FALHAS=$((FALHAS + 1)); fi
}
contar() { find "$1" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l | tr -d ' '; }

export HOME="$T/home" SHELL=/bin/bash
unset AI_SKILLS_HOME AI_SKILLS_DIR AI_SKILLS_REPO
mkdir -p "$HOME/.claude" "$HOME/.codex" "$T/qualquer"
# Uma skill instalada antes por fora do banco (como faria o instalador oficial).
mkdir -p "$HOME/.claude/skills/tdd"
printf -- '---\nname: tdd\ndescription: versão de fora\n---\n' > "$HOME/.claude/skills/tdd/SKILL.md"

# O "download": um .tar.gz desta pasta, igual ao que o GitHub gera.
mkdir -p "$T/src"
cp -R "$RAIZ" "$T/src/ai-skills-main"
rm -rf "$T/src/ai-skills-main/.git"
tar -czf "$T/banco.tar.gz" -C "$T/src" ai-skills-main
export AI_SKILLS_URL="$T/banco.tar.gz"
IA="$HOME/.ai-skills/bin/ai-skills"

passo "1. instalação, rodada de uma pasta qualquer"
cd "$T/qualquer"
# Pela entrada padrão, como no curl | bash (rodado como arquivo, entraria no modo clone).
bash < "$RAIZ/instalar.sh" > "$T/log-instalar.txt" 2>&1 || { cat "$T/log-instalar.txt"; exit 1; }
checar "banco em ~/.ai-skills/banco" test -f "$HOME/.ai-skills/banco/lib/comum.sh"
checar "comando em ~/.ai-skills/bin" test -x "$IA"
checar "PATH no arquivo do shell" grep -qF '# >>> ai-skills >>>' "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile"
checar "36 skills em ~/.claude/skills" test "$(contar "$HOME/.claude/skills")" -eq 36
checar "36 skills em ~/.agents/skills" test "$(contar "$HOME/.agents/skills")" -eq 36
checar "verificação concluída" grep -q 'verificadas' "$T/log-instalar.txt"
checar "skill que já existia foi assumida pelo banco" test -L "$HOME/.claude/skills/tdd"
checar "a original foi para o backup" sh -c "find '$HOME/.ai-skills/backup' -path '*/.claude/skills/tdd/SKILL.md' | grep -q ."
checar "o aviso lista a skill assumida" grep -q 'assumidos' "$T/log-instalar.txt"
# Mostra o log se algo falhou ou se testes de algum autor não passam neste sistema.
if [ "$FALHAS" -gt 0 ] || grep -q 'falharam neste sistema' "$T/log-instalar.txt"; then
  echo "  --- log da instalação"; cat "$T/log-instalar.txt"
fi

passo "2. iniciar dentro de um projeto"
mkdir -p "$T/proj" && cd "$T/proj"
printf '# Meu projeto\n\nRegras minhas.\n' > AGENTS.md
"$IA" iniciar > "$T/log-iniciar.txt" 2>&1 || { cat "$T/log-iniciar.txt"; exit 1; }
checar "bloco no AGENTS.md" grep -q 'ai-skills:inicio' AGENTS.md
checar "conteúdo do usuário mantido" grep -q 'Regras minhas.' AGENTS.md
checar "CLAUDE.md importa o AGENTS.md" grep -q '@AGENTS.md' CLAUDE.md
antes="$(cat AGENTS.md CLAUDE.md)"
"$IA" iniciar >/dev/null 2>&1
checar "rodar de novo não duplica" test "$antes" = "$(cat AGENTS.md CLAUDE.md)"
checar "recusa a pasta pessoal" sh -c "cd '$HOME' && ! '$IA' iniciar"

passo "3. info"
checar "visão geral" sh -c "'$IA' info | grep -q instaladas"
checar "detalhe de um pacote" sh -c "'$IA' info cloudflare | grep -qi audit"
checar "busca por skill" sh -c "'$IA' info /tdd | grep -q mattpocock"

passo "4. instalar só alguns pacotes"
"$IA" instalar --remover >/dev/null 2>&1
checar "instalar --remover limpa" test "$(contar "$HOME/.claude/skills")" -eq 0
"$IA" instalar --pacotes=ponytail,hallmark --agentes=claude >/dev/null 2>&1
checar "7 skills em ~/.claude/skills" test "$(contar "$HOME/.claude/skills")" -eq 7

passo "5. atualizar"
"$IA" atualizar > "$T/log-atualizar.txt" 2>&1 || { cat "$T/log-atualizar.txt"; exit 1; }
checar "reinstala com as mesmas opções" test "$(contar "$HOME/.claude/skills")" -eq 7

passo "6. remover"
"$IA" iniciar --remover >/dev/null 2>&1
checar "bloco tirado do AGENTS.md" sh -c "! grep -q 'ai-skills:inicio' AGENTS.md"
checar "CLAUDE.md criado pelo banco apagado" test ! -e CLAUDE.md
"$IA" remover >/dev/null 2>&1
checar "skills removidas" test "$(contar "$HOME/.claude/skills")" -eq 0
checar "comando removido" test ! -e "$IA"
checar "PATH limpo" sh -c "! grep -qF 'ai-skills' '$HOME/.bashrc' '$HOME/.bash_profile' '$HOME/.profile' 2>/dev/null"

passo "7. instalar de dentro de um clone"
CLONE="$T/src/ai-skills-main"
cd "$T/qualquer"
bash "$CLONE/instalar.sh" > "$T/log-clone.txt" 2>&1 || { cat "$T/log-clone.txt"; exit 1; }
checar "não baixa nada" grep -q 'Usando esta pasta como banco' "$T/log-clone.txt"
checar "comando aponta para o clone" test "$(cd "$(dirname "$(readlink "$IA")")/.." && pwd -P)" = "$(cd "$CLONE" && pwd -P)"
checar "36 skills em ~/.claude/skills" test "$(contar "$HOME/.claude/skills")" -eq 36
"$IA" remover >/dev/null 2>&1
checar "remover limpa" test "$(contar "$HOME/.claude/skills")" -eq 0

echo
if [ "$FALHAS" -eq 0 ]; then printf '\033[32mTudo certo.\033[0m\n'; else printf '\033[31m%s falha(s).\033[0m\n' "$FALHAS"; exit 1; fi

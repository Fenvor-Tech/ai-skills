# shellcheck shell=bash
# Funções compartilhadas pelos comandos do banco de skills (Linux e macOS).
# Este arquivo é carregado com `source`; não execute direto.
#
# Compatível com o bash 3.2 que vem no macOS: sem mapfile, sem arrays
# associativos, sem `set -u` (array vazio quebra no 3.2), sem readlink -f.
# O equivalente para Windows é o ai-skills.ps1; os dois leem os mesmos dados
# (pacote.conf, info.txt, modelos/agents-cabecalho.md, modelos/sobreposicoes.txt).

# Resolve links simbólicos sem readlink -f (que falta em macOS antigos).
caminho_real() {
  local alvo="$1" dir
  while [ -L "$alvo" ]; do
    dir="$(cd -P "$(dirname "$alvo")" && pwd)"
    alvo="$(readlink "$alvo")"
    case "$alvo" in /*) ;; *) alvo="$dir/$alvo" ;; esac
  done
  dir="$(cd -P "$(dirname "$alvo")" 2>/dev/null && pwd)" || return 1
  echo "$dir/$(basename "$alvo")"
}

BANCO="$(cd "$(dirname "$(caminho_real "${BASH_SOURCE[0]}")")/.." && pwd -P)"
PACOTES_DIR="$BANCO/pacotes"
ESTADO_DIR="${AI_SKILLS_HOME:-$HOME/.ai-skills}"
MANIFESTO="$ESTADO_DIR/instalado.txt"
MARCADOR=".ai-skills-origem"   # arquivo dentro de cada skill copiada
MARCADOR_ANTIGO=".ia-skills-origem"   # nome de antes da troca ia -> ai

# Cores só quando a saída é um terminal.
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m'; C_NEG=$'\033[1m'; C_DIM=$'\033[2m'
  C_VERDE=$'\033[32m'; C_AMARELO=$'\033[33m'; C_VERMELHO=$'\033[31m'
  C_CIANO=$'\033[36m'; C_MAGENTA=$'\033[35m'; C_AZUL=$'\033[34m'
else
  C_RESET=""; C_NEG=""; C_DIM=""; C_VERDE=""; C_AMARELO=""
  C_VERMELHO=""; C_CIANO=""; C_MAGENTA=""; C_AZUL=""
fi

ok()     { printf '  %s✓%s %s\n' "$C_VERDE" "$C_RESET" "$*"; }
aviso()  { printf '  %s!%s %s\n' "$C_AMARELO" "$C_RESET" "$*"; }
falha()  { printf '  %s✗%s %s\n' "$C_VERMELHO" "$C_RESET" "$*"; }
titulo() { printf '\n%s%s%s\n' "$C_NEG" "$*" "$C_RESET"; }
erro_fatal() { printf '%serro:%s %s\n' "$C_VERMELHO" "$C_RESET" "$*" >&2; exit 1; }

# ------------------------------------------------------------ pacote.conf
# Todos os valores de uma chave, um por linha.  Uso: conf <id> <CHAVE>
conf() {
  awk -v k="$2=" '{ sub(/\r$/, "") } index($0, k) == 1 { print substr($0, length(k) + 1) }' \
    "$PACOTES_DIR/$1/pacote.conf"
}
# Só o primeiro valor.
conf1() {
  awk -v k="$2=" '{ sub(/\r$/, "") } index($0, k) == 1 { print substr($0, length(k) + 1); exit }' \
    "$PACOTES_DIR/$1/pacote.conf"
}

# Lista os IDs de pacote (pastas com pacote.conf), em ordem alfabética.
listar_pacotes() {
  local d
  for d in "$PACOTES_DIR"/*/; do
    [ -f "$d/pacote.conf" ] && basename "$d"
  done
}

# Carrega os metadados de um pacote em variáveis.
carregar_pacote() {
  local id="$1"
  [ -f "$PACOTES_DIR/$id/pacote.conf" ] || erro_fatal "pacote desconhecido: $id (veja ai-skills info)"
  PACOTE_ID="$id"
  NOME="$(conf1 "$id" NOME)"; REPO="$(conf1 "$id" REPO)"; AUTOR="$(conf1 "$id" AUTOR)"
  LICENCA="$(conf1 "$id" LICENCA)"; RESUMO="$(conf1 "$id" RESUMO)"
  EXTRAS="$(conf "$id" EXTRAS | tr '\n' ' ')"
}

# Imprime o caminho de cada skill (pasta com SKILL.md) de um pacote.
# $2 = 1 inclui as subpastas listadas em EXTRAS (ex.: misc, in-progress).
# Um SKILL.md dentro de outra skill não conta como skill separada.
listar_skills() {
  local id="$1" extras="${2:-0}" base f dir pai e pular achadas=""
  base="$PACOTES_DIR/$id/skills"
  [ -d "$base" ] || return 0
  [ "$id" = "${PACOTE_ID:-}" ] || carregar_pacote "$id"
  while IFS= read -r f; do
    dir="$(dirname "$f")"
    pular=0
    # Uma por linha: o caminho pode ter espaços.
    while IFS= read -r pai; do
      [ -n "$pai" ] && case "$dir/" in "$pai"/*) pular=1 ;; esac
    done <<< "$achadas"
    if [ "$extras" != 1 ]; then
      for e in $EXTRAS; do
        case "$dir/" in "$base/$e"/*) pular=1 ;; esac
      done
    fi
    [ "$pular" = 1 ] && continue
    achadas="$achadas
$dir"
    printf '%s\n' "$dir"
  done < <(find "$base" -name SKILL.md -not -path '*/node_modules/*' | LC_ALL=C sort)
}

# Lê um campo simples do frontmatter de um SKILL.md.
campo_frontmatter() {
  awk -v chave="$2" '
    { sub(/\r$/, "") }
    NR==1 && $0!="---" { exit }
    NR>1 && $0=="---" { exit }
    NR>1 && index($0, chave":")==1 {
      v=substr($0, length(chave)+2); gsub(/^[ \t"]+|[ \t"]+$/, "", v); print v; exit
    }' "$1"
}

# Verifica uma skill: frontmatter válido, nome igual à pasta, descrição,
# e todo link relativo do SKILL.md apontando para um arquivo que existe.
# Imprime os problemas; retorna 1 se houver algum.
verificar_skill() {
  local dir="$1" md="$1/SKILL.md" nome desc problemas=0 alvo
  if [ "$(head -n1 "$md" | tr -d '\r')" != "---" ] || [ "$(awk 'NR>1 { sub(/\r$/, "") } NR>1 && $0=="---" { print "x"; exit }' "$md")" != "x" ]; then
    echo "frontmatter ausente ou sem fechamento"; return 1
  fi
  nome="$(campo_frontmatter "$md" name)"
  [ "$nome" = "$(basename "$dir")" ] || { echo "name: '$nome' difere da pasta '$(basename "$dir")'"; problemas=1; }
  desc="$(campo_frontmatter "$md" description)"
  [ -n "$desc" ] || { echo "description vazia"; problemas=1; }
  # Ignora blocos de código e código inline (são exemplos, não links reais)
  # e alvos sem cara de caminho, como o placeholder "(link)".
  while IFS= read -r alvo; do
    alvo="${alvo%%#*}"
    [ -z "$alvo" ] && continue
    [ -e "$dir/$alvo" ] || { echo "link quebrado: $alvo"; problemas=1; }
  done < <(awk '/^[ \t]*```/{dentro=!dentro; next} !dentro' "$md" | sed -E 's/`[^`]*`//g' \
             | grep -oE '\]\([^)[:space:]]+\)' | sed -E 's/^\]\((.*)\)$/\1/' \
             | grep -vE '^(https?:|mailto:|#|/|<)' | grep -E '[./]' || true)
  return $problemas
}

# Verificação extra declarada no pacote.conf (EXIGE, NODE_TESTE, DICA).
# Imprime linhas com prefixo OK:, FALHA:, DET:, AVISO: ou DICA:.
# Os testes do próprio autor (NODE_TESTE) checam o código dele, não a cópia no banco.
# Se falham neste sistema, viram aviso; com ESTRITO=1 (ai-skills instalar
# --apenas-verificar, usado por quem mantém o banco) contam como erro.
verificar_extra_pacote() {
  local id="$1" dir="$PACOTES_DIR/$1" linha desc args saida falhou=0 testes
  while IFS= read -r linha; do
    [ -n "$linha" ] || continue
    [ -e "$dir/$linha" ] || { echo "FALHA:arquivo ausente: $linha"; falhou=1; }
  done < <(conf "$id" EXIGE)
  testes="$(conf "$id" NODE_TESTE)"
  if [ -n "$testes" ]; then
    if command -v node >/dev/null 2>&1; then
      while IFS= read -r linha; do
        desc="${linha%% | *}"; args="${linha#* | }"
        # args sem aspas de propósito: separa os argumentos e expande os globs.
        # shellcheck disable=SC2086
        if saida="$(cd "$dir" && node $args </dev/null 2>&1)"; then
          echo "OK:$desc"
        else
          if [ "${ESTRITO:-0}" = 1 ]; then
            echo "FALHA:$desc"; falhou=1
          else
            echo "AVISO:testes do autor falharam neste sistema: $desc. As skills são instaladas mesmo assim; os scripts auxiliares podem não funcionar aqui"
          fi
          echo "$saida" | tail -n 12 | sed 's/^/DET:/'
        fi
      done <<< "$testes"
    else
      echo "AVISO:node ausente: checagens não executadas ($(echo "$testes" | sed 's/ | .*//' | paste -sd ',' - | sed 's/,/, /g'))"
    fi
  fi
  while IFS= read -r linha; do [ -n "$linha" ] && echo "DICA:$linha"; done < <(conf "$id" DICA)
  return $falhou
}

# ----------------------------------------------------------- instalação
# Pastas globais de skills de cada agente.
pasta_agente() {
  case "$1" in
    claude) echo "$HOME/.claude/skills" ;;
    agents) echo "$HOME/.agents/skills" ;;
    *) erro_fatal "agente desconhecido: $1 (use claude ou agents)" ;;
  esac
}

# Detecta quais agentes existem na máquina.
detectar_agentes() {
  local achados="" d
  [ -d "$HOME/.claude" ] && achados="claude"
  for d in .agents .codex .cursor .config/opencode .gemini .copilot; do
    if [ -d "$HOME/$d" ]; then achados="${achados:+$achados }agents"; break; fi
  done
  echo "${achados:-claude}"
}

# Origem de uma skill para um agente: o pacote pode trazer uma versão
# própria para o layout .agents em skills-agents/<nome>.
origem_para_agente() {
  local id="$1" dir="$2" agente="$3" alt
  alt="$PACOTES_DIR/$id/skills-agents/$(basename "$dir")"
  if [ "$agente" = agents ] && [ -d "$alt" ]; then echo "$alt"; else echo "$dir"; fi
}

# Marcador de um arquivo copiado: arquivo oculto ao lado (.<nome>.ai-skills-origem).
marcador_de_arquivo() { echo "$(dirname "$1")/.$(basename "$1")$MARCADOR"; }

# Apaga um item colocado pelo banco e o seu marcador.
apagar_nosso() {
  rm -rf "$1" "$(marcador_de_arquivo "$1")" "$(dirname "$1")/.$(basename "$1")$MARCADOR_ANTIGO"
}

# Verdadeiro se o caminho foi posto ali por este banco (link para cá ou cópia marcada).
eh_nosso() {
  local alvo="$1" real
  if [ -L "$alvo" ]; then
    real="$(readlink "$alvo")"
    # Também os links da instalação antiga, de antes da troca ia -> ai.
    case "$real" in "$BANCO"/*|*/.ia-skills/banco/*) return 0 ;; esac
    return 1
  fi
  [ -e "$alvo/$MARCADOR" ] || [ -e "$(marcador_de_arquivo "$alvo")" ] ||
    [ -e "$alvo/$MARCADOR_ANTIGO" ] || [ -e "$(dirname "$alvo")/.$(basename "$alvo")$MARCADOR_ANTIGO" ]
}

# Coloca $origem em $destino (link ou cópia). Respeita o que não é nosso.
# Uso: colocar <origem> <destino> <modo link|copia>
# Retorna 0 instalado, 2 pulado.
# Uma skill de mesmo nome que não veio do banco (instalador oficial, cópia manual)
# é assumida: a original vai para o backup, com o caminho completo, e entra a do banco.
ASSUMIDAS=()
BACKUP_EXEC=""
colocar() {
  local origem="$1" destino="$2" modo="$3" bkp
  mkdir -p "$(dirname "$destino")"
  if [ -e "$destino" ] || [ -L "$destino" ]; then
    if eh_nosso "$destino"; then
      apagar_nosso "$destino"
    else
      [ -n "$BACKUP_EXEC" ] || BACKUP_EXEC="$ESTADO_DIR/backup/$(date +%Y%m%d-%H%M%S)"
      bkp="$BACKUP_EXEC$(dirname "$destino")"
      mkdir -p "$bkp"
      mv "$destino" "$bkp/"
      ASSUMIDAS+=("$destino")
    fi
  fi
  if [ "$modo" = link ]; then
    ln -s "$origem" "$destino"
  else
    cp -R "$origem" "$destino"
    # Só o caminho relativo: a cópia pode ir para o git de um projeto.
    if [ -d "$destino" ]; then
      printf 'ai-skills %s\n' "${origem#"$BANCO"/}" > "$destino/$MARCADOR"
    else
      printf 'ai-skills %s\n' "${origem#"$BANCO"/}" > "$(marcador_de_arquivo "$destino")"
    fi
  fi
  return 0
}

# Converte "a,b,c" em linhas e valida contra a lista de pacotes.
resolver_pacotes() {
  local lista="$1" p
  if [ -z "$lista" ] || [ "$lista" = todos ]; then listar_pacotes; return; fi
  for p in $(echo "$lista" | tr ',' ' '); do
    [ -f "$PACOTES_DIR/$p/pacote.conf" ] || erro_fatal "pacote desconhecido: $p (disponíveis: $(listar_pacotes | tr '\n' ' '))"
    echo "$p"
  done
}

# Verdadeiro se o comando ai-skills deste banco está disponível no terminal.
tem_comando_ia_skills() {
  local c
  c="$(command -v ai-skills 2>/dev/null)" && [ "$(caminho_real "$c")" = "$BANCO/bin/ai-skills" ] && return 0
  [ -L "$ESTADO_DIR/bin/ai-skills" ] && [ "$(caminho_real "$ESTADO_DIR/bin/ai-skills")" = "$BANCO/bin/ai-skills" ]
}

# Pacotes com pelo menos uma skill instalada globalmente.
pacotes_instalados() {
  local id d
  for id in $(listar_pacotes); do
    while IFS= read -r d; do
      if [ -e "$HOME/.claude/skills/$(basename "$d")" ] || [ -e "$HOME/.agents/skills/$(basename "$d")" ]; then
        echo "$id"; break
      fi
    done < <(listar_skills "$id" 1)
  done
}

# Resumo das skills que já existiam e foram assumidas pelo banco.
mostrar_assumidas() {
  [ ${#ASSUMIDAS[@]} -gt 0 ] || return 0
  aviso "${#ASSUMIDAS[@]} item(ns) já existiam por fora do banco e foram assumidos por ele:"
  local p; for p in "${ASSUMIDAS[@]}"; do printf '      %s\n' "$p"; done
  printf '    As versões anteriores estão em %s\n' "$BACKUP_EXEC"
}

#!/usr/bin/env bash
# Instalação do banco de skills de IA no Linux e no macOS.
# Roda em qualquer pasta, sem sudo, git nem gerenciador de pacotes (só bash, curl ou wget, e tar).
#
#   curl -fsSL https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.sh | bash
#
# De dentro de um clone (usa a própria pasta como banco, sem baixar nada):
#   bash instalar.sh
#
# Opções do instalador vão depois de `bash -s --` (ex.: --pacotes=ponytail,mattpocock).
# Variáveis: AI_SKILLS_REPO (dono/repo), AI_SKILLS_RAMO,
# AI_SKILLS_URL (URL ou caminho de um .tar.gz), AI_SKILLS_HOME (padrão ~/.ai-skills).

# baixar URL ARQUIVO
baixar() {
  if command -v curl >/dev/null 2>&1; then curl -fsSL "$1" -o "$2"
  elif command -v wget >/dev/null 2>&1; then wget -qO "$2" "$1"
  else echo "erro: precisa de curl ou wget para baixar" >&2; return 1
  fi
}

# Tudo dentro de uma função: se o download do script for interrompido no meio,
# nada roda pela metade.
principal() {
  set -eo pipefail
  local repo="${AI_SKILLS_REPO:-Fenvor-Tech/ai-skills}"
  local ramo="${AI_SKILLS_RAMO:-main}"
  local base="${AI_SKILLS_HOME:-$HOME/.ai-skills}"
  local bin="$base/bin"

  # Rodado de dentro de um clone: o banco é a própria pasta.
  local clone="" eu="${BASH_SOURCE[0]:-}"
  if [ -z "${AI_SKILLS_DIR:-}" ] && [ -f "$eu" ]; then
    clone="$(cd "$(dirname "$eu")" && pwd -P)"
    [ -f "$clone/lib/comum.sh" ] && [ -f "$clone/comandos/instalar" ] || clone=""
  fi
  local destino="${AI_SKILLS_DIR:-${clone:-$base/banco}}"

  local url="${AI_SKILLS_URL:-}"
  [ -z "$url" ] && [ -s "$base/origem" ] && url="$(cat "$base/origem")"
  [ -z "$url" ] && url="https://github.com/$repo/archive/refs/heads/$ramo.tar.gz"

  printf '\n\033[1mBanco de skills de IA\033[0m\n'

  # Instalação de antes da troca de nome (ia-skills -> ai-skills): leva para a pasta nova.
  local antigo="$HOME/.ia-skills" f tmp
  if [ -z "${AI_SKILLS_HOME:-}" ] && [ -d "$antigo" ]; then
    if [ ! -e "$base" ]; then
      mv "$antigo" "$base"
      echo "  Instalação antiga movida de $antigo para $base"
    else
      echo "  aviso: a pasta antiga $antigo ainda existe; pode apagar com: rm -rf \"$antigo\"" >&2
    fi
  fi
  [ -L "$bin/ia-skills" ] && rm -f "$bin/ia-skills"
  for f in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile"; do
    [ -f "$f" ] && grep -qF '# >>> ia-skills >>>' "$f" || continue
    tmp="$(mktemp)"
    awk '/# >>> ia-skills >>>/{p=1; next} /# <<< ia-skills <<</{p=0; next} !p' "$f" > "$tmp"
    cat "$tmp" > "$f"; rm -f "$tmp"
  done

  echo "  Banco em: $destino"
  mkdir -p "$base"

  # 1. Baixar ou atualizar o banco
  if [ -n "$clone" ]; then
    echo "  Usando esta pasta como banco (sem baixar nada)."
  elif [ -d "$destino/.git" ]; then
    # Cópia feita com git clone: atualiza pelo git.
    if command -v git >/dev/null 2>&1 && git -C "$destino" remote get-url origin >/dev/null 2>&1; then
      echo "  Atualizando com git pull..."
      git -C "$destino" pull --quiet --ff-only
    else
      echo "  Cópia sem repositório remoto: usando como está."
    fi
  else
    AI_TMP="$(mktemp -d "$base/.baixando.XXXXXX")"
    trap 'rm -rf "$AI_TMP"' EXIT
    if [ -f "$url" ]; then
      echo "  Usando o arquivo $url"
      cp "$url" "$AI_TMP/banco.tar.gz"
    else
      echo "  Baixando $url"
      baixar "$url" "$AI_TMP/banco.tar.gz" || { echo "erro: não consegui baixar $url" >&2; exit 1; }
    fi
    mkdir "$AI_TMP/x"
    tar -xzf "$AI_TMP/banco.tar.gz" -C "$AI_TMP/x"
    local novo="" d
    for d in "$AI_TMP/x"/*/; do novo="${d%/}"; break; done
    [ -n "$novo" ] && [ -f "$novo/comandos/instalar" ] || { echo "erro: o arquivo baixado não é o banco de skills" >&2; exit 1; }
    if [ -e "$destino" ]; then
      [ -f "$destino/lib/comum.sh" ] || { echo "erro: $destino já existe e não é o banco. Apague ou use AI_SKILLS_HOME=outra/pasta" >&2; exit 1; }
      mv "$destino" "$AI_TMP/antigo"
    fi
    mkdir -p "$(dirname "$destino")"
    mv "$novo" "$destino"
    # Guarda de onde baixou, para o ai-skills atualizar (arquivo local não).
    if [ -f "$url" ]; then rm -f "$base/origem"; else echo "$url" > "$base/origem"; fi
  fi

  # 2. Comando ai-skills
  mkdir -p "$bin"
  if [ -e "$bin/ai-skills" ] && [ ! -L "$bin/ai-skills" ]; then
    echo "  aviso: $bin/ai-skills existe e não é deste banco; mantido" >&2
  else
    ln -sfn "$destino/bin/ai-skills" "$bin/ai-skills"
  fi

  # 3. PATH: põe ~/.ai-skills/bin nos arquivos de configuração do shell
  local linha arquivos=""
  if [ "$bin" = "$HOME/.ai-skills/bin" ]; then
    linha='export PATH="$HOME/.ai-skills/bin:$PATH"'
  else
    linha="export PATH=\"$bin:\$PATH\""
  fi
  case "${SHELL:-}" in
    */zsh) arquivos="$HOME/.zshrc" ;;
    */bash) if [ "$(uname -s)" = Darwin ]; then arquivos="$HOME/.bash_profile"; else arquivos="$HOME/.bashrc"; fi ;;
  esac
  for f in "$HOME/.zshrc" "$HOME/.bashrc"; do [ -f "$f" ] && arquivos="$arquivos
$f"; done
  [ -z "$(echo "$arquivos" | tr -d '[:space:]')" ] && arquivos="$HOME/.profile"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    grep -qF '# >>> ai-skills >>>' "$f" 2>/dev/null && continue
    printf '\n# >>> ai-skills >>>\n%s\n# <<< ai-skills <<<\n' "$linha" >> "$f"
    echo "  PATH: comando ai-skills adicionado em $f"
  done <<< "$(echo "$arquivos" | awk 'NF && !visto[$0]++')"

  # 4. Instalar as skills (sem opções: repete as da última instalação)
  local opcoes=()
  if [ $# -gt 0 ]; then
    opcoes=("$@")
  elif [ -s "$base/ultima-instalacao" ]; then
    while IFS= read -r f; do [ -n "$f" ] && opcoes+=("$f"); done < "$base/ultima-instalacao"
  fi
  "$destino/comandos/instalar" "${opcoes[@]}" </dev/null

  # 5. Como continuar
  printf '\n\033[1mComo usar\033[0m\n'
  case ":$PATH:" in
    *":$bin:"*) ;;
    *)
      echo "  1. Feche e abra o terminal (para o comando ai-skills passar a existir)."
      case "${SHELL:-}" in */fish) echo "     No fish, rode antes: fish_add_path $bin" ;; esac
      ;;
  esac
  echo "  2. Entre na pasta do seu projeto e prepare-o:"
  echo "       cd /caminho/do/projeto"
  echo "       ai-skills iniciar"
  echo "  Outros: ai-skills info · ai-skills atualizar · ai-skills remover"
}

principal "$@"

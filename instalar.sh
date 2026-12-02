#!/usr/bin/env bash
# Instalação do banco de skills de IA no Linux e no macOS.
#
#   curl -fsSL https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.sh | bash
#
# Pode rodar em qualquer pasta: o banco sempre vai para ~/.ia-skills.
# Não precisa de sudo, git nem gerenciador de pacotes: só bash, curl (ou wget)
# e tar, que já vêm no sistema.
#
# Com opções do instalador (as mesmas de `ia-skills instalar`):
#   curl -fsSL .../instalar.sh | bash -s -- --pacotes=ponytail,mattpocock
#
# Variáveis opcionais: IA_SKILLS_REPO (dono/repo), IA_SKILLS_RAMO,
# IA_SKILLS_URL (URL completa do .tar.gz, ou o caminho de um .tar.gz já baixado),
# IA_SKILLS_HOME (padrão ~/.ia-skills).

# Tudo dentro de uma função: se o download do script for interrompido no meio,
# nada roda pela metade.
principal() {
  set -eo pipefail
  local repo="${IA_SKILLS_REPO:-Fenvor-Tech/ai-skills}"
  local ramo="${IA_SKILLS_RAMO:-main}"
  local base="${IA_SKILLS_HOME:-$HOME/.ia-skills}"
  local destino="${IA_SKILLS_DIR:-$base/banco}"
  local bin="$base/bin"
  local url="${IA_SKILLS_URL:-}"
  [ -z "$url" ] && [ -s "$base/origem" ] && url="$(cat "$base/origem")"
  [ -z "$url" ] && url="https://github.com/$repo/archive/refs/heads/$ramo.tar.gz"

  printf '\n\033[1mBanco de skills de IA\033[0m\n'
  echo "  Instalando em: $destino"
  echo "  (o lugar é sempre esse, não importa em que pasta você rodou o comando)"
  mkdir -p "$base"

  # 1. Baixar ou atualizar o banco
  if [ -d "$destino/.git" ]; then
    # Cópia feita com git clone: atualiza pelo git.
    if command -v git >/dev/null 2>&1 && git -C "$destino" remote get-url origin >/dev/null 2>&1; then
      echo "  Atualizando com git pull..."
      git -C "$destino" pull --quiet --ff-only
    else
      echo "  Cópia de desenvolvimento sem repositório remoto: usando como está."
    fi
  else
    IA_TMP="$(mktemp -d "$base/.baixando.XXXXXX")"
    trap 'rm -rf "$IA_TMP"' EXIT
    if [ -f "$url" ]; then
      echo "  Usando o arquivo $url"
      cp "$url" "$IA_TMP/banco.tar.gz"
    else
      echo "  Baixando $url"
      if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$IA_TMP/banco.tar.gz"
      elif command -v wget >/dev/null 2>&1; then
        wget -qO "$IA_TMP/banco.tar.gz" "$url"
      else
        echo "erro: precisa de curl ou wget para baixar" >&2; exit 1
      fi
    fi
    mkdir "$IA_TMP/x"
    tar -xzf "$IA_TMP/banco.tar.gz" -C "$IA_TMP/x"
    local novo="" d
    for d in "$IA_TMP/x"/*/; do novo="${d%/}"; break; done
    [ -n "$novo" ] && [ -f "$novo/comandos/instalar" ] || { echo "erro: o arquivo baixado não é o banco de skills" >&2; exit 1; }
    if [ -e "$destino" ]; then
      [ -f "$destino/lib/comum.sh" ] || { echo "erro: $destino já existe e não é o banco. Apague ou use IA_SKILLS_HOME=outra/pasta" >&2; exit 1; }
      mv "$destino" "$IA_TMP/antigo"
    fi
    mkdir -p "$(dirname "$destino")"
    mv "$novo" "$destino"
    # Guarda de onde baixou, para o ia-skills atualizar (arquivo local não).
    if [ -f "$url" ]; then rm -f "$base/origem"; else echo "$url" > "$base/origem"; fi
  fi

  # 2. Comando ia-skills
  mkdir -p "$bin"
  if [ -e "$bin/ia-skills" ] && [ ! -L "$bin/ia-skills" ]; then
    echo "  aviso: $bin/ia-skills existe e não é deste banco; mantido" >&2
  else
    ln -sfn "$destino/bin/ia-skills" "$bin/ia-skills"
  fi

  # 3. PATH: põe ~/.ia-skills/bin nos arquivos de configuração do shell
  local linha arquivos="" f
  if [ "$bin" = "$HOME/.ia-skills/bin" ]; then
    linha='export PATH="$HOME/.ia-skills/bin:$PATH"'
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
    grep -qF '# >>> ia-skills >>>' "$f" 2>/dev/null && continue
    printf '\n# >>> ia-skills >>>\n%s\n# <<< ia-skills <<<\n' "$linha" >> "$f"
    echo "  PATH: comando ia-skills adicionado em $f"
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
      echo "  1. Feche e abra o terminal (para o comando ia-skills passar a existir)."
      case "${SHELL:-}" in */fish) echo "     No fish, rode antes: fish_add_path $bin" ;; esac
      ;;
  esac
  echo "  2. Entre na pasta do seu projeto e prepare-o:"
  echo "       cd /caminho/do/projeto"
  echo "       ia-skills iniciar"
  echo "  Outros: ia-skills info · ia-skills atualizar · ia-skills remover"
}

principal "$@"

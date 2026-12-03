# Banco de Skills de IA

[![testes](https://github.com/Fenvor-Tech/ai-skills/actions/workflows/testes.yml/badge.svg)](https://github.com/Fenvor-Tech/ai-skills/actions/workflows/testes.yml)
[![licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-blue.svg)](LICENSE)
![Linux | macOS | Windows](https://img.shields.io/badge/Linux%20%7C%20macOS%20%7C%20Windows-suportados-informational)

Cinco coleções de skills para agentes de código num repositório só, com um comando para instalar, preparar projetos e consultar os comandos. Funciona com Claude Code, Codex, Cursor, OpenCode, Gemini CLI e GitHub Copilot.

| Pacote | O que faz | Skills | Original |
|---|---|---|---|
| [`cloudflare`](#cloudflare-security-audit) | Auditoria de segurança em 6 fases | 1 | [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) |
| [`hallmark`](#hallmark) | Páginas novas que não parecem geradas por IA | 1 | [nutlope/hallmark](https://github.com/nutlope/hallmark) |
| [`ponytail`](#ponytail) | A menor mudança que resolve | 6 | [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) |
| [`impeccable`](#impeccable) | 24 comandos para melhorar e revisar interfaces | 1 | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) |
| [`mattpocock`](#matt-pocock-skills) | Fluxo de engenharia: grilling, spec, tickets, TDD | 27 (+13 extras) | [mattpocock/skills](https://github.com/mattpocock/skills) |

---

## Instalação

Rode em **qualquer pasta**, **sem administrador** (nada de `sudo`). Não precisa instalar nada antes.

### Com token do GitHub (repositório privado, sem git)

**1. Crie um token**, uma vez: [github.com/settings/personal-access-tokens/new](https://github.com/settings/personal-access-tokens/new)

- **Resource owner:** `Fenvor-Tech`
- **Repository access:** *Only select repositories* → `ai-skills`
- **Permissions → Contents:** *Read-only*

Se a organização não permitir esse tipo de token, use um [token clássico](https://github.com/settings/tokens/new) com a permissão `repo`.

**2. Rode o comando do seu sistema.** Ele pede o token, que não aparece na tela enquanto você cola.

Linux e macOS (Terminal):

```bash
printf 'Token do GitHub: '; read -rs T; echo; curl -fsSL -H "Authorization: token $T" https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.sh | IA_SKILLS_TOKEN="$T" bash; unset T
```

Windows (PowerShell):

```powershell
$env:IA_SKILLS_TOKEN = [Net.NetworkCredential]::new('', (Read-Host 'Token do GitHub' -AsSecureString)).Password; irm https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.ps1 -Headers @{Authorization = "token $env:IA_SKILLS_TOKEN"} | iex
```

O token não fica salvo. O `ia-skills atualizar` pede de novo quando precisar.

### Com git clone

```bash
git clone https://github.com/Fenvor-Tech/ai-skills.git
cd ai-skills
bash instalar.sh                                     # Linux e macOS
powershell -ExecutionPolicy Bypass -File instalar.ps1   # Windows
```

- **A pasta do clone vira o banco.** Não mova nem apague essa pasta depois.
- **`ia-skills atualizar`** faz `git pull`.
- **Login:** no Windows, o Git for Windows abre o navegador para entrar no GitHub. No macOS, o login fica salvo nas Chaves. No Linux, o git pede usuário e senha: na senha, cole um **token**, porque o GitHub não aceita a senha da conta.

### Se o repositório for público

```bash
curl -fsSL https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.sh | bash       # Linux e macOS
```

```powershell
irm https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.ps1 | iex             # Windows
```

### Onde fica cada coisa

| | Linux e macOS | Windows |
|---|---|---|
| Banco (sem clone) | `~/.ia-skills/banco` | `%USERPROFILE%\.ia-skills\banco` |
| Comando `ia-skills` | `~/.ia-skills/bin`, no PATH | `%USERPROFILE%\.ia-skills\bin`, no PATH do usuário |
| Skills do Claude Code | `~/.claude/skills` | `%USERPROFILE%\.claude\skills` |
| Skills de Codex, Cursor, OpenCode, Gemini e Copilot | `~/.agents/skills` | `%USERPROFILE%\.agents\skills` |

### Depois de instalar

1. **Feche e abra o terminal** para o comando `ia-skills` passar a existir.
2. **Reinicie o agente** para ele carregar as skills.
3. **Em cada projeto**, dentro da pasta dele:

   ```bash
   ia-skills iniciar
   ```

4. **No agente, uma vez por projeto:**
   - `/setup-matt-pocock-skills`
   - `/impeccable init`, se o projeto tem interface

---

## Comandos

| Comando | O que faz |
|---|---|
| `ia-skills iniciar` | Prepara o projeto da pasta atual: põe o mapa das skills no `AGENTS.md`, faz o `CLAUDE.md` importá-lo e ajusta o `.gitignore`. Rodar de novo atualiza sem duplicar |
| `ia-skills info [pacote\|skill]` | Mostra os comandos e prompts de cada skill |
| `ia-skills instalar [opções]` | Verifica e instala as skills de novo |
| `ia-skills atualizar` | Baixa a versão nova e reinstala com as mesmas opções |
| `ia-skills remover` | Desinstala as skills e o comando |

**Opções do `instalar`:**

| Opção | Efeito |
|---|---|
| `--pacotes=hallmark,ponytail` | Só esses pacotes |
| `--skills=tdd,grill-me` | Só essas skills |
| `--extras` | Inclui os extras do Matt Pocock |
| `--agentes=claude,agents` | Para onde instalar (padrão: os agentes detectados) |
| `--modo=copia` | Copia em vez de criar links para o banco |
| `--forcar` | Substitui uma skill de mesmo nome que não veio do banco (a original vai para `~/.ia-skills/backup`) |
| `--remover` | Desinstala as skills |
| `--apenas-verificar` | Só verifica |

Para ficar só com alguns pacotes: `ia-skills instalar --remover` e depois `ia-skills instalar --pacotes=...`.

**Opções do `iniciar`:**

| Opção | Efeito |
|---|---|
| `--local` | Copia as skills para dentro do projeto, para o time recebê-las pelo git |
| `--pacotes=a,b` | Só esses pacotes no `AGENTS.md` |
| `--sem-regras-ponytail` | Deixa as regras do Ponytail fora do `AGENTS.md` |
| `--remover` | Tira o que o `iniciar` pôs no projeto |

---

## Skills

Os comandos usam a sintaxe do Claude Code (`/nome`). No Codex, troque `/` por `$`. Skills "automáticas" o agente também usa sozinho quando a tarefa pede.

### Cloudflare Security Audit

[cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) · skill `security-audit` · MIT

Auditoria de segurança em 6 fases: reconhecimento, caça guiada por cobertura, validação adversarial, saída estruturada, verificação independente e relatório (`REPORT.md`, `FINDINGS-DETAIL.md`, `NEEDS-VALIDATION.md`, em `~/security-audit-skill/<repo>/run-N`). Não tem slash command: ativa pelo pedido.

| Prompt | Efeito |
|---|---|
| `security audit this codebase` | Auditoria completa |
| `find security vulnerabilities in ./src` | Só uma pasta |
| `audit the diff between main and feature/x` | Só um diff |
| `do a security review, output to ~/audits/x` | Escolhe onde salvar |
| `faça uma auditoria de segurança deste código` | Em português também funciona |
| "esse endpoint tem IDOR?" | Modo guia: responde sem rodar a auditoria nem criar arquivos |

- **Perfis**, ditos no pedido: `quick`, `standard` (padrão), `deep`. Orçamento: "with a budget of 40 agents".
- **Domínios com prompts próprios:** IA e LLM, web e autenticação, client-side, supply chain, cloud, RPC e mensageria, esgotamento de recursos, isolamento de dados, desktop e mobile, memória e binários.

```bash
ia-skills instalar --pacotes=cloudflare
npx skills add https://github.com/cloudflare/security-audit-skill --skill security-audit --global   # oficial
```

### Hallmark

[nutlope/hallmark](https://github.com/nutlope/hallmark) · skill `hallmark` · MIT · [usehallmark.com](https://www.usehallmark.com)

Design de páginas novas que não parecem feitas por IA. Escolhe entre 50 temas, constrói a página e passa um linter contra os sinais de página gerada. Nunca mexe num design existente se você não pedir pelo nome.

| Comando | Efeito |
|---|---|
| `/hallmark <descrição>` | Cria uma página nova |
| `/hallmark redesign <caminho>` | Redesenha mantendo o conteúdo e a fiação |
| `/hallmark audit <caminho>` | Só relatório |
| `go ahead` | Pula as perguntas iniciais |
| `use the Dusk theme` | Escolhe um tema pelo nome |
| `custom` | Design próprio, sem tema |
| `lock the system` | Grava um `design.md` para as próximas páginas |
| `just the <componente>` | Só um botão, card, modal... |
| `keep the layout` / `polish` | No redesign: troca só o visual / corrige só o que parece gerado |

```bash
node ~/.ia-skills/banco/pacotes/hallmark/skills/hallmark/scripts/sloplint.mjs <pasta> --render   # linter (precisa de puppeteer-core e Chrome)
ia-skills instalar --pacotes=hallmark
npx skills add nutlope/hallmark -g                                                              # oficial
```

### Ponytail

[DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) · 6 skills · MIT

O dev sênior que troca 50 linhas por uma: antes de escrever código, procura se já existe no projeto, na biblioteca padrão ou na plataforma. Nunca corta validação, tratamento de erro, segurança ou acessibilidade. O `ia-skills iniciar` deixa as regras sempre ativas pelo `AGENTS.md`.

| Comando | Efeito |
|---|---|
| `/ponytail [lite\|full\|ultra\|off]` | Liga, muda o nível ou desliga (padrão `full`; `ultra` questiona até o pedido) |
| `/ponytail-review [staged\|branch\|<PR>]` | Revisa o diff: bugs, segurança, carga, testes, o que cortar |
| `/ponytail-audit` | A mesma revisão no repositório inteiro |
| `/ponytail-debt` | Lista os atalhos marcados com `shortcut:` |
| `/ponytail-gain` | Placar do benchmark |
| `/ponytail-help` | Referência rápida |

```bash
ia-skills instalar --pacotes=ponytail
# oficial no Claude Code (níveis persistentes e contador de custo):
#   /plugin marketplace add DietrichGebert/ponytail
#   /plugin install ponytail@ponytail
```

### Impeccable

[pbakaus/impeccable](https://github.com/pbakaus/impeccable) · skill `impeccable` · Apache-2.0 · [impeccable.style/docs](https://impeccable.style/docs)

Vocabulário de design para melhorar interfaces que já existem. Formato: `/impeccable <comando> <alvo>`, por exemplo `/impeccable bolder the pricing cards`. Sozinho, `/impeccable` lista os comandos.

| Grupo | Comandos |
|---|---|
| Configurar | `init` (escreve `PRODUCT.md`, rode primeiro) · `document` (escreve `DESIGN.md`) · `extract` · `shape` |
| Avaliar | `critique` (revisão de UX) · `audit` (acessibilidade, performance, responsivo; P0 a P3) |
| Direcionar | `bolder` · `quieter` · `distill` · `colorize` · `typeset` · `layout` · `animate` · `delight` · `overdrive` |
| Finalizar | `polish` · `harden` · `clarify` · `adapt` · `optimize` · `onboard` |
| Ao vivo | `live` (escolhe um elemento no navegador e alterna variantes) · `generate` |
| Utilitários | `pin <comando>` (cria atalho, ex.: `/audit`) · `doctor` |

```bash
npx impeccable detect src/                 # detector de "AI slop", sem agente (aceita URL e --sarif)
ia-skills instalar --pacotes=impeccable
npx impeccable install                     # oficial, inclui o hook que roda o detector a cada edição
```

### Matt Pocock Skills

[mattpocock/skills](https://github.com/mattpocock/skills) · 27 skills (+13 extras) · MIT

Skills pequenas para engenharia de verdade. Primeiro, uma vez por projeto: **`/setup-matt-pocock-skills`** (issue tracker, labels e pasta dos docs). Fluxo sugerido: `/grill-with-docs` → `/to-spec` → `/to-tickets` → `/implement`.

| Comando | Efeito |
|---|---|
| `/ask-matt` | Indica qual skill serve para a situação |
| `/grill-me` | Entrevista implacável sobre um plano |
| `/grill-with-docs` | Entrevista e atualiza `GLOSSARY.md` e ADRs |
| `/to-spec` | Transforma a conversa numa spec no issue tracker |
| `/to-tickets` | Quebra o plano em tickets com dependências |
| `/implement` | Implementa com TDD e code review antes do commit |
| `/implement-spec` | Implementa uma spec inteira com subagentes em paralelo |
| `/wayfinder` | Planeja algo grande demais para uma sessão |
| `/triage` | Faz a triagem de issues e PRs |
| `/improve-codebase-architecture` | Relatório de melhorias de arquitetura |
| `/retro` | Retrospectiva da sessão |
| `/handoff` | Resume a conversa para outro agente continuar |
| `/teach` | Ensina um conceito em várias sessões |
| `/to-questionnaire` | Transforma uma decisão em questionário |
| `/wait-what` | Reexplica a última resposta em linguagem simples |

**Automáticas:** `tdd`, `diagnosing-bugs`, `codebase-design`, `domain-modeling`, `code-review` (padrões do repo e spec), `pr`, `prototype`, `research`, `wizard`, `grilling`, `writing-for-agents`.

**Extras** (`--extras`): `git-guardrails-claude-code`, `setup-pre-commit`, `migrate-to-shoehorn`, `scaffold-exercises` e skills em beta (`chief-of-staff`, `loop-me`, `software-factory`, entre outras).

```bash
ia-skills instalar --pacotes=mattpocock
claude plugin install mattpocock-skills@claude-plugins-official   # oficial, Claude Code
npx skills@latest add mattpocock/skills -a <agente>               # oficial, outros agentes
```

---

## Quando usar qual

O `ia-skills iniciar` grava estas regras no `AGENTS.md`:

| Situação | Use |
|---|---|
| Página ou site novo | `hallmark` |
| Melhorar uma interface existente | `impeccable` |
| Revisar um diff | `/ponytail-review` (bugs, o que cortar) ou `code-review` (padrões e spec) |
| Qualidade do repositório | `/ponytail-audit` |
| Segurança | `security-audit` |
| Alinhar antes de codar | `/grill-with-docs` ou `/grill-me` |

---

## Requisitos

| Sistema | Precisa (já vem instalado) |
|---|---|
| Linux | bash, curl ou wget, tar |
| macOS | bash ou zsh, curl, tar |
| Windows 10 e 11 | PowerShell 5.1 ou mais novo |

Opcional: **Node 18+** (validadores do Cloudflare, scripts do Hallmark) e **git** (instalação por clone).

## Problemas comuns

| Problema | Solução |
|---|---|
| `404` ao instalar | O repositório é privado: use a instalação com token ou com git clone |
| `Authentication failed` no git | O GitHub não aceita a senha da conta: na senha, cole um token |
| `ia-skills: comando não encontrado` | Feche e abra o terminal. No fish: `fish_add_path ~/.ia-skills/bin` |
| Windows: "execução de scripts desabilitada" | Rode o `.ps1` com `powershell -ExecutionPolicy Bypass -File <arquivo>` |
| Skills não aparecem no agente | Reinicie o agente e confira com `ia-skills info` |
| Skills em dobro | Você tem o plugin oficial e o pacote do banco: remova um dos dois |
| "já existe e não veio do banco" | Uma skill com o mesmo nome foi instalada por outro caminho. Use `--forcar` para trocar |

---

## Licenças

As skills estão em `pacotes/` **sem alterações**, cada uma com o `LICENSE` original e o commit copiado em `ORIGEM.md`:

- Cloudflare Security Audit: © Cloudflare, MIT.
- Hallmark: © Together AI, MIT (fotos com licença própria, listadas em `photos.json`).
- Ponytail: © Dietrich Gebert, MIT.
- Impeccable: © Paul Bakaus, Apache-2.0 (veja `NOTICE.md`).
- Matt Pocock Skills: © Matt Pocock, MIT.

O restante do repositório é © 2026 Bruno, sob a [licença MIT](LICENSE). Para manter o banco, veja o [CONTRIBUTING.md](CONTRIBUTING.md).

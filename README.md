# Banco de Skills de IA

[![testes](https://github.com/Fenvor-Tech/ai-skills/actions/workflows/testes.yml/badge.svg)](https://github.com/Fenvor-Tech/ai-skills/actions/workflows/testes.yml)
[![licença: MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-blue.svg)](LICENSE)
![Linux | macOS | Windows](https://img.shields.io/badge/Linux%20%7C%20macOS%20%7C%20Windows-suportados-informational)

Cinco coleções de skills para agentes de código, juntas num repositório só, com três comandos para instalar, ativar num projeto e consultar.

| Pacote | O que faz | Skills | Licença | Repositório original |
|---|---|---|---|---|
| [`cloudflare`](#1-cloudflare-security-audit) | Auditoria de segurança do código em 6 fases, com verificação adversarial | 1 | MIT | [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) |
| [`hallmark`](#2-hallmark) | Design de páginas novas que não parecem geradas por IA | 1 | MIT | [nutlope/hallmark](https://github.com/nutlope/hallmark) |
| [`ponytail`](#3-ponytail) | Modo "dev sênior preguiçoso": a menor mudança que resolve | 6 | MIT | [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) |
| [`impeccable`](#4-impeccable) | 24 comandos de design para melhorar e revisar interfaces | 1 | Apache-2.0 | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) |
| [`mattpocock`](#5-matt-pocock-skills) | Fluxo de engenharia: grilling, spec, tickets, TDD, review | 27 (+13 extras) | MIT | [mattpocock/skills](https://github.com/mattpocock/skills) |

Funciona no **Linux, macOS e Windows** e com Claude Code, Codex, Cursor, OpenCode, Gemini CLI, GitHub Copilot e outros agentes que leem a pasta de skills padrão. A instalação é um comando só, sem administrador e sem instalar nada antes: veja [Instalação](#instalação).

---

## Instalação

Um comando, igual para todo mundo: copie e cole o do seu sistema. Ele já vem com o endereço do banco, então não há nada para trocar.

### Linux e macOS

Abra o **Terminal** e cole:

```bash
curl -fsSL https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.sh | bash
```

### Windows

Abra o **PowerShell** (menu Iniciar → digite "PowerShell" → Enter) e cole:

```powershell
irm https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.ps1 | iex
```

### Onde rodar e o que acontece

- **Em qualquer pasta.** Não precisa ir para a raiz nem para pasta nenhuma: o terminal pode estar onde abriu. O banco vai sempre para o mesmo lugar, dentro da sua pasta de usuário.
- **Sem administrador.** Não use `sudo` nem "Executar como administrador". Tudo fica na sua pasta de usuário.
- **Sem instalar nada antes.** Usa só o que já vem no sistema: `bash`, `curl` (ou `wget`) e `tar` no Linux e no macOS; o PowerShell no Windows 10 e 11. Não precisa de git, Homebrew, Chocolatey, winget, npm nem Python.
- **Funciona com o bash 3.2 que vem no macOS**, com zsh (o padrão do macOS) e com o PowerShell 5.1 que vem no Windows.

O que fica onde:

| | Linux e macOS | Windows |
|---|---|---|
| O banco | `~/.ia-skills/banco` | `C:\Users\<você>\.ia-skills\banco` |
| O comando `ia-skills` | `~/.ia-skills/bin`, adicionado ao PATH no `~/.zshrc` ou `~/.bashrc` | `C:\Users\<você>\.ia-skills\bin`, adicionado ao PATH do usuário |
| Skills do Claude Code | `~/.claude/skills` | `C:\Users\<você>\.claude\skills` |
| Skills de Codex, Cursor, OpenCode, Gemini e Copilot | `~/.agents/skills` | `C:\Users\<você>\.agents\skills` |

As skills ficam ligadas ao banco: links simbólicos no Linux e no macOS, *junctions* no Windows, que não exigem administrador. Por isso o `ia-skills atualizar` atualiza todas de uma vez.

### Depois de instalar

1. **Feche e abra o terminal**, para o comando `ia-skills` passar a existir.
2. **Reinicie o agente** (Claude Code, Codex, Cursor...), para ele carregar as skills.
3. **Prepare cada projeto.** Este comando, sim, roda *dentro da pasta do projeto*:

   ```bash
   cd caminho/do/seu/projeto
   ia-skills iniciar
   ```

4. Abra o agente nessa pasta e rode os comandos de configuração que o `iniciar` lista no fim, como `/setup-matt-pocock-skills` e `/impeccable init`.

No dia a dia:

```bash
ia-skills info           # comandos de cada skill
ia-skills atualizar      # baixa a versão nova e reinstala
ia-skills remover        # desinstala tudo
```

### Instalar só alguns pacotes

```bash
# Linux e macOS
curl -fsSL https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.sh | bash -s -- --pacotes=ponytail,mattpocock
```

```powershell
# Windows
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.ps1))) --pacotes=ponytail,mattpocock
```

Também dá para instalar tudo e depois ajustar com `ia-skills instalar --pacotes=...`.

Para mexer no banco a partir de um clone com git, veja o [CONTRIBUTING.md](CONTRIBUTING.md).

---

## Os comandos do banco

Os mesmos comandos funcionam no Linux, no macOS e no Windows.

| Comando | Quando |
|---|---|
| `ia-skills instalar` | 1x por máquina (a instalação em uma linha já roda) |
| `ia-skills iniciar [projeto]` | 1x por projeto. Sem caminho, usa a pasta atual |
| `ia-skills info [pacote\|skill]` | Para consultar comandos |
| `ia-skills atualizar` | Baixa a versão nova do banco e reinstala com as mesmas opções da última instalação |
| `ia-skills remover` | Desinstala as skills e o comando `ia-skills` |
| `ia-skills sincronizar` | Para quem mantém o banco (veja o [CONTRIBUTING.md](CONTRIBUTING.md)) |

### `ia-skills instalar`: instalar e verificar

O instalador em uma linha já roda este comando. Use-o de novo para mudar o que está instalado. Faz três coisas:

1. **Pré-requisitos.** Confere o Node 18+, que é opcional, e avisa o que deixa de funcionar sem ele.
2. **Verificação.** Em cada skill, confere se o `SKILL.md` tem frontmatter válido, se o `name` bate com a pasta, se a descrição existe e se todos os links internos apontam para arquivos que existem. Depois roda as checagens próprias de cada pacote:
   - Cloudflare: os 65 testes dos validadores `validate-findings` e `validate-coverage-ledger` (com Node)
   - Hallmark: `refcheck`, nas 101 referências, e a validação dos 50 temas (com Node)
   - Impeccable: o launcher do motor e o manifesto de checksums
   - Ponytail: as regras sempre ativas que o `iniciar` usa

   As checagens ficam declaradas no `pacote.conf` de cada pacote (`EXIGE` e `NODE_TESTE`).
3. **Instalação** nas pastas globais de skills:
   - `claude` → `~/.claude/skills` (Claude Code), mais os 5 subagentes do Impeccable em `~/.claude/agents`
   - `agents` → `~/.agents/skills` (Codex, Cursor, OpenCode, Gemini CLI, Copilot). O Impeccable ganha aqui a build própria desse formato.

Se alguma skill tiver problema (frontmatter, link quebrado, arquivo faltando), nada é instalado. Os testes próprios de cada autor são diferentes: se falharem no seu sistema, aparece um aviso e as skills são instaladas mesmo assim. Com `--apenas-verificar`, essas falhas também contam como erro.

| Opção | Efeito |
|---|---|
| `--agentes=claude,agents` | Para onde instalar. O padrão detecta os agentes que existem na máquina |
| `--pacotes=hallmark,ponytail` | Só esses pacotes |
| `--skills=tdd,grill-me` | Só essas skills, de qualquer pacote |
| `--extras` | Inclui as skills `misc` e `in-progress` do Matt Pocock |
| `--modo=link` (padrão) | Cria links para o banco, então um `ia-skills atualizar` atualiza todas as instalações. **Não mova a pasta do banco depois disso.** |
| `--modo=copia` | Faz cópias independentes |
| `--forcar` | Substitui uma skill de mesmo nome que não veio do banco. A original é guardada em `~/.ia-skills/backup/` |
| `--apenas-verificar` | Só verifica, não instala nada. Aqui os testes dos autores também contam como erro |
| `--oficial` | No fim, mostra os instaladores oficiais que adicionam hooks |
| `--remover` | Desinstala tudo o que o banco instalou. Usa o registro em `~/.ia-skills/instalado.txt` |

Skills que você já tinha com o mesmo nome nunca são sobrescritas sem `--forcar`.

### `ia-skills iniciar`: preparar um projeto

Roda uma vez por projeto, **dentro da pasta do projeto**: `cd caminho/do/projeto` e depois `ia-skills iniciar`. Também aceita o caminho: `ia-skills iniciar caminho/do/projeto`. Ele se recusa a rodar na sua pasta pessoal e na pasta do banco. Sem `--pacotes`, usa os pacotes instalados na máquina.

1. **Confere a instalação.** Avisa se alguma skill não está instalada globalmente.
2. **Escreve um bloco no `AGENTS.md`** do projeto, que Codex, Cursor, OpenCode e Gemini leem. O bloco traz:
   - o mapa das skills: para que serve cada uma e como chamar
   - a regra para quando duas skills servem para a mesma coisa (veja [Quando usar qual](#quando-usar-qual))
   - as regras sempre ativas do Ponytail, que é o jeito que o próprio Ponytail recomenda para agentes sem plugin
3. **Faz o `CLAUDE.md` importar o `AGENTS.md`** com `@AGENTS.md`, para o Claude Code ler o mesmo conteúdo sem duplicar texto.
4. **Adiciona ao `.gitignore`** as entradas temporárias do Impeccable, conforme o README dele.
5. **Lista o que rodar no agente**: os comandos de configuração que dependem de conversa e não podem ser automatizados (`/setup-matt-pocock-skills`, `/impeccable init`).

O bloco fica entre `<!-- ia-skills:inicio -->` e `<!-- ia-skills:fim -->`. O que você escrever fora dele não é tocado. Rodar de novo atualiza o bloco, sem duplicar.

| Opção | Efeito |
|---|---|
| `--pacotes=a,b` | Só esses pacotes no bloco (padrão: os instalados). O bloco reflete sempre a última execução |
| `--local` | Copia as skills para dentro do projeto (`.claude/skills` e `.agents/skills`), para o time recebê-las pelo git |
| `--agentes=claude,agents` | Com `--local`: para quais formatos copiar |
| `--extras` | Com `--local`: inclui os extras do Matt Pocock |
| `--sem-regras-ponytail` | Deixa as regras do Ponytail fora do `AGENTS.md` |
| `--remover` | Tira os blocos e as cópias locais |

### `ia-skills info`: comandos de cada skill

```bash
ia-skills info                 # visão geral: pacotes, skills e quantas estão instaladas
ia-skills info cloudflare      # comandos e prompts de um pacote
ia-skills info tdd             # descobre de qual pacote é uma skill e mostra o pacote
ia-skills info --todos         # tudo, em detalhe
```

### `ia-skills atualizar`: receber versões novas

Baixa a versão mais nova do banco (cerca de 7 MB) e troca a pasta `~/.ia-skills/banco` por ela. Se o banco foi clonado com git, usa `git pull`. Depois roda o instalador de novo com as mesmas opções da última instalação, guardadas em `~/.ia-skills/ultima-instalacao`. Assim tudo é verificado de novo e as skills novas são instaladas. Rodar o comando de instalação de novo faz a mesma coisa.

---

## Estrutura

```
ia-skills/
├── instalar.sh  instalar.ps1   # instalação em uma linha (Linux/macOS e Windows)
├── bin/                        # o comando ia-skills (bash e PowerShell)
├── comandos/                   # instalar, iniciar, info, sincronizar
├── lib/  modelos/              # funções compartilhadas e textos do AGENTS.md
├── pacotes/<id>/               # as skills de cada repositório, sem alteração
└── testes/                     # teste de ponta a ponta, rodado no CI nos três sistemas
```

Só as pastas de skill foram copiadas dos repositórios originais. Sites, testes, benchmarks e código de build ficaram de fora. Os detalhes de cada pasta e o formato do `pacote.conf` estão no [CONTRIBUTING.md](CONTRIBUTING.md).

---

## As skills

Em cada pacote, "Instalar só ele" mostra o comando pelo banco (`ia-skills instalar --pacotes=<id>`) e o instalador oficial do autor. Quem ainda não tem o banco instala só um pacote assim (troque `hallmark` pelo id do pacote):

```bash
# Linux e macOS
curl -fsSL https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.sh | bash -s -- --pacotes=hallmark
```

```powershell
# Windows
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.ps1))) --pacotes=hallmark
```

Os comandos abaixo usam a sintaxe do Claude Code (`/nome`). No Codex, troque `/` por `$`, por exemplo `$hallmark`. Skills marcadas como "automática" o agente também usa por conta própria quando a tarefa se encaixa.

### 1. Cloudflare Security Audit

**Repositório:** https://github.com/cloudflare/security-audit-skill · **Skill:** `security-audit` · **Licença:** MIT

Transforma o agente num auditor de segurança. Foi a semente do sistema de descoberta de vulnerabilidades da Cloudflare, descrito em [Build your own vulnerability harness](https://blog.cloudflare.com/build-your-own-vulnerability-harness). A auditoria completa tem 6 fases:

1. **Reconhecimento.** Mapeia arquitetura, fronteiras de confiança e superfícies de entrada em `architecture.md` e `coverage-ledger.json`.
2. **Caça guiada por cobertura.** Agentes "caçadores" isolados, um por unidade do ledger, e críticos de cobertura procurando lacunas.
3. **Validação.** Cada candidato vai para um verificador novo, que tenta refutá-lo.
4. **Saída estruturada.** Os registros `confirmed`, `needs_validation` e `rejected` vão para `findings.json`, validado por schema.
5. **Verificação independente.** Agentes novos conferem cada afirmação final.
6. **Relatório:** `REPORT.md`, `FINDINGS-DETAIL.md` e `NEEDS-VALIDATION.md`.

**Prompts.** A skill ativa sozinha e não tem slash command:

| Prompt | Efeito |
|---|---|
| `security audit this codebase` | Auditoria completa |
| `find security vulnerabilities in ./src` | Auditoria limitada a uma pasta |
| `do a security review, output to ~/audits/meu-projeto` | Escolhe onde salvar os relatórios |
| `faça uma auditoria de segurança completa deste código` | Funciona em português também |

**Modos.** O *modo guia* é o padrão para perguntas e revisões pontuais, por exemplo "esse endpoint tem IDOR?", e não cria arquivos. A *auditoria completa* só roda com pedido explícito ("audit", "pen-test", "full review") ou quando você pede relatório.

**Perfis**, ditos no pedido: `quick` (uma rodada, para alvo pequeno), `standard` (o padrão) e `deep` (para alvo grande ou crítico). Também dá para limitar o custo com um orçamento, por exemplo "with a budget of 40 agents".

**Auditoria parcial.** Você pode restringir a caminhos ("audit only ./services/billing"), ao diff entre duas refs ("audit the diff between main and feature/x"), a um subsistema ou a um domínio.

**Domínios especializados.** Cada um tem um arquivo com prompts de caça próprios, que a skill escolhe conforme o alvo ou que você pode pedir pelo nome:

| Arquivo | Cobre |
|---|---|
| `AI-AND-LLM.md` | Prompt injection, envenenamento de memória, ferramentas e MCP, saída do modelo |
| `WEB-PROTOCOL-AND-AUTH.md` | Request smuggling, cache, sessão, CSRF, JWT, OAuth/OIDC, SAML, MFA, passkeys |
| `CLIENT-SIDE.md` | XSS/DOM, postMessage, CORS, WebSocket, clickjacking, prototype pollution |
| `SUPPLY-CHAIN-AND-RELEASE.md` | Dependências, CI, assinatura, atualização, plugins e extensões |
| `CLOUD-AND-DEPLOYMENT.md` | IAM, IaC, containers e Kubernetes, serverless, ingress |
| `PROTOCOLS-RPC-AND-MESSAGING.md` | gRPC, GraphQL, protobuf, filas, brokers, webhooks |
| `RESOURCE-EXHAUSTION-AND-AVAILABILITY.md` | CPU, memória, filas, cotas, gasto do operador |
| `DATA-ISOLATION-AND-LIFECYCLE.md` | Multi-tenant, cache e busca, export, backup, exclusão |
| `DESKTOP-MOBILE-AND-LOCAL-IPC.md` | Deep links, webviews, helpers privilegiados, sockets, XPC, D-Bus |
| `MEMORY-SAFETY-AND-BINARY.md` | C/C++/unsafe, parsers, FFI, kernel, concorrência |
| `ATTACK-CLASSES.md` | Classes gerais: injection, authz, SSRF, path traversal e outras |

**Bom saber.** Os relatórios vão para `~/security-audit-skill/<repo>/run-N`, fora do repositório. As rodadas se somam: nos testes da Cloudflare, uma rodada sozinha achou cerca de metade do que várias rodadas acharam. Para executar código do alvo, a skill exige um sandbox do sistema operacional; sem ele, só lê o código.

**Instalar só ele:**

```bash
ia-skills instalar --pacotes=cloudflare                       # pelo banco
npx skills add https://github.com/cloudflare/security-audit-skill --skill security-audit --global   # oficial
```

---

### 2. Hallmark

**Repositório:** https://github.com/nutlope/hallmark · **Skill:** `hallmark` · **Licença:** MIT · **Site:** [usehallmark.com](https://www.usehallmark.com)

Skill de design, da Together AI, para páginas que não parecem feitas por IA. Escolhe 3 temas de um catálogo de 50 e constrói a página em volta da ação que o visitante veio fazer. Depois passa um linter num navegador de verdade contra os sinais de página gerada: o "eyebrow" acima de cada título, labels em caixa alta espaçada, uma palavra colorida no título, gradiente roxo-azul, card dentro de card, formulário que agradece sem enviar nada. No fim, um revisor com contexto limpo dá a palavra final.

As regras vêm em três níveis. O **Floor** nunca é violado: contraste, foco, movimento reduzido, nada de fatos inventados, layout que funciona no celular. Os **Reflex** são vícios de modelo, que podem ser dispensados com justificativa registrada. Os **Finish** são acabamento e nunca bloqueiam.

**Comandos:**

| Comando | Efeito |
|---|---|
| `/hallmark <descrição da página>` | Cria uma página nova |
| `/hallmark redesign <caminho>` | Redesenho completo que mantém o conteúdo e a fiação (links, formulários, handlers) |
| `/hallmark audit <caminho>` | Só gera relatório |
| `use hallmark to build ...` | Força a skill quando ela não ativa sozinha |

**Durante a construção**, em texto:

| Diga | Efeito |
|---|---|
| `go ahead` | Pula as 4 perguntas iniciais (material, público, ação, tom). A skill infere e diz o que escolheu |
| `custom` | Sem tema: design próprio a partir do seu prompt |
| `use the Dusk theme` | Escolhe um tema pelo nome: Dusk, Cobalt, Studio, Atelier, Ribbon, Furrow, Dose... |
| `lock the system` | Grava um `design.md` para todas as páginas usarem o mesmo sistema |
| `just the <componente>` | Trabalha só num botão, card, modal, nav... |
| `keep the layout` / `restyle` | No redesign, mantém o layout e troca só o sistema visual |
| `polish` | No redesign, corrige só o que parece gerado |

Hallmark nunca mexe num design que já existe se você não pedir pelo nome. Ele nunca inventa números, depoimentos ou logos. Quando faltam fotos, usa imagens de um acervo de 755 fotos com licença aberta, com crédito na página.

**Linha de comando:**

```bash
node ~/.ia-skills/banco/pacotes/hallmark/skills/hallmark/scripts/sloplint.mjs <arquivo-ou-pasta> --render   # linter em 8 larguras de tela
node ~/.ia-skills/banco/pacotes/hallmark/skills/hallmark/scripts/install-hook.mjs --global                 # hook do Floor no Claude Code
```

**Requisitos:** Node 18+. O `--render` e os screenshots precisam de `npm i -g puppeteer-core` e do Chrome. Sem eles, as checagens estáticas continuam rodando.

**Instalar só ele:**

```bash
ia-skills instalar --pacotes=hallmark          # pelo banco
npx skills add nutlope/hallmark -g           # oficial
# ou, como plugin do Claude Code:
#   /plugin marketplace add nutlope/hallmark
#   /plugin install hallmark@hallmark        (aí ele é chamado como /hallmark:hallmark)
```

---

### 3. Ponytail

**Repositório:** https://github.com/DietrichGebert/ponytail · **Skills:** `ponytail`, `ponytail-review`, `ponytail-audit`, `ponytail-debt`, `ponytail-gain`, `ponytail-help` · **Licença:** MIT

Coloca no agente aquele dev sênior que olha 50 linhas e troca por uma. Antes de escrever código, ele para no primeiro degrau que resolve: (1) precisa existir? (2) já tem no código? (3) a biblioteca padrão faz? (4) um recurso da plataforma faz? (5) uma dependência já instalada faz? (6) cabe numa linha? (7) só então, o mínimo que funciona, com um teste pequeno se tiver lógica. Validação, tratamento de erro, segurança e acessibilidade nunca são cortados. No benchmark do autor: −53% de código, −41% de tempo, −26% de custo, e 98% da lógica de risco com teste, contra 68% sem a skill.

**Comandos:**

| Comando | Efeito |
|---|---|
| `/ponytail` | Liga no nível padrão (`full`), ou mostra o nível atual |
| `/ponytail lite` | Faz o que foi pedido e cita a opção menor em uma linha |
| `/ponytail full` | A menor mudança completa, com teste onde a lógica pede |
| `/ponytail ultra` | Também questiona o pedido e discorda antes de construir |
| `/ponytail off` | Desliga. "stop ponytail" e "normal mode" também funcionam |
| `/ponytail-review` | Revisa o diff: bugs, segurança, carga real, testes, desempenho, o que cortar. Aceita um alvo: `staged`, `branch` ou o link de um PR |
| `/ponytail-audit` | A mesma revisão no repositório inteiro, ordenada pelo que corrigir primeiro |
| `/ponytail-debt` | Junta os comentários `shortcut:` num registro de dívida técnica |
| `/ponytail-gain` | Mostra o placar do benchmark |
| `/ponytail-help` | Cartão de referência |

**Como o banco ativa.** O `ia-skills iniciar` põe as regras compactas do Ponytail no `AGENTS.md` do projeto, e assim elas ficam sempre ativas em qualquer agente. Os comandos acima vêm das skills. O que só o plugin oficial dá, por usar hooks: o nível persistir entre conversas e a "band" de custo e tokens acima do prompt do Claude Code.

**Instalar só ele:**

```bash
ia-skills instalar --pacotes=ponytail          # pelo banco
# Claude Code, plugin oficial (dois prompts separados):
#   /plugin marketplace add DietrichGebert/ponytail
#   /plugin install ponytail@ponytail
codex plugin marketplace add DietrichGebert/ponytail && codex plugin add ponytail@ponytail   # Codex
gemini extensions install https://github.com/DietrichGebert/ponytail                         # Gemini CLI
opencode plugin add @dietrichgebert/ponytail                                                 # OpenCode
```

Para os outros agentes, o guia completo é o [INSTALL.md](https://github.com/DietrichGebert/ponytail/blob/main/INSTALL.md) do repositório. Se instalar o plugin oficial, tire o pacote do banco para não ter as skills em dobro: `ia-skills instalar --remover` e depois `ia-skills instalar --pacotes=cloudflare,hallmark,impeccable,mattpocock`.

---

### 4. Impeccable

**Repositório:** https://github.com/pbakaus/impeccable · **Skill:** `impeccable` · **Licença:** Apache-2.0 · **Docs:** [impeccable.style/docs](https://impeccable.style/docs)

Dá ao agente vocabulário de design. Em vez de "deixa mais bonito", você diz `/impeccable bolder the pricing cards` e ele carrega um roteiro escrito para aquele movimento. Tem um revisor de UX (`critique`), uma auditoria técnica (`audit`) e um detector de "AI slop" com 62 regras determinísticas, sem LLM nem chave de API. É mais forte em interfaces que já existem: aponte para uma página ou componente e itere. Alvos estreitos dão resultados melhores.

**Formato:** `/impeccable <comando> <alvo>`, por exemplo `/impeccable critique the onboarding flow`. Também aceita pedido livre, como `/impeccable redo this hero section`. Sozinho, `/impeccable` lista os comandos.

| Grupo | Comandos |
|---|---|
| **Configurar** | `init` entrevista você e escreve `PRODUCT.md` (rode primeiro) · `document` lê o código e escreve `DESIGN.md` · `extract` leva padrões repetidos para o design system · `shape` planeja a UX antes do código |
| **Avaliar** | `critique` é uma revisão de UX com nota por heurística · `audit` é um relatório técnico de acessibilidade, performance, tema e responsivo, com prioridades de P0 a P3 |
| **Direcionar** | `bolder` dá força a um design sem graça · `quieter` acalma um design agressivo · `distill` tira o que sobra · `colorize` põe cor numa interface cinza · `typeset` cuida de fontes e hierarquia · `layout` de espaçamento e ritmo · `animate` adiciona transições · `delight` dá personalidade · `overdrive` vai a shaders, física de mola e efeitos de scroll |
| **Finalizar** | `polish` é a última passada · `harden` cobre erros, i18n, overflow e casos de borda · `clarify` reescreve textos confusos · `adapt` cuida de telas e dispositivos · `optimize` de desempenho · `onboard` do primeiro uso e dos estados vazios |
| **Iterar ao vivo** | `live` abre o dev server com uma camada para escolher um elemento e alternar variantes (Vite, Next, SvelteKit, Astro, Nuxt, HTML) · `generate` gera variantes de um elemento |
| **Utilitários** | `pin <comando>` cria um atalho (`/impeccable pin audit` vira `/audit`) · `doctor` acha configuração quebrada ou velha · `craft` é um apelido antigo |

**Detector na linha de comando** (CI, sem agente):

```bash
npx impeccable detect src/                    # varre uma pasta
npx impeccable detect http://localhost:5173   # página renderizada: contraste, texto pequeno...
npx impeccable detect --sarif src/            # para o GitHub code scanning
npx impeccable detect --list-rules            # todas as regras
```

**Bom saber.** O motor da skill é um binário baixado uma vez para `~/.impeccable/bin` no primeiro uso. Em designs novos, a skill busca direções visuais no catálogo de impeccable.style e, com a telemetria ligada, registra anonimamente qual você escolheu. Para desligar: `npx impeccable telemetry off` ou `DO_NOT_TRACK=1`. Para apps nativos, defina `## Platform` no `PRODUCT.md` como `ios`, `android` ou `adaptive`.

**Instalar só ele:**

```bash
ia-skills instalar --pacotes=impeccable    # pelo banco: skill e subagentes, sem o hook
npx impeccable install                   # oficial, na raiz do projeto: skill e hook de design
# Claude Code: /plugin marketplace add pbakaus/impeccable, depois /plugin para instalar
```

O instalador oficial também configura o **hook de design**, que roda o detector em cada arquivo de UI que o agente edita. Se quiser o hook, use o instalador oficial em vez do pacote do banco, para não ter duas cópias da skill.

---

### 5. Matt Pocock Skills

**Repositório:** https://github.com/mattpocock/skills · **Licença:** MIT

Skills pequenas e combináveis para engenharia de verdade, não para "vibe coding". Atacam quatro falhas comuns de agentes:

- o agente não fez o que você queria → sessões de *grilling*
- o agente fala demais → linguagem compartilhada em `GLOSSARY.md`
- o código não funciona → TDD e diagnóstico disciplinado
- o projeto virou uma bola de lama → design de módulos profundos

**Primeiro passo, uma vez por repositório:** `/setup-matt-pocock-skills`. Ele pergunta qual issue tracker usar (GitHub, GitLab, arquivos locais ou outro), quais labels de triagem e onde salvar os docs (`docs/agents/`).

**Engenharia: você chama**

| Comando | Efeito |
|---|---|
| `/ask-matt` | Indica qual skill ou fluxo serve para a sua situação |
| `/grill-with-docs` | Entrevista sobre o plano e atualiza `GLOSSARY.md` e ADRs no caminho |
| `/to-spec` | Transforma a conversa numa spec e publica no issue tracker |
| `/to-tickets` | Quebra o plano em tickets "tracer bullet", com os bloqueios declarados |
| `/implement` | Implementa a spec ou os tickets, com TDD e code review antes do commit |
| `/implement-spec` | Implementa uma spec inteira numa branch, com subagentes em paralelo |
| `/wayfinder` | Planeja algo grande demais para uma sessão, como um mapa de tickets de decisão |
| `/triage` | Move issues e PRs por uma máquina de estados de triagem |
| `/improve-codebase-architecture` | Procura oportunidades de "deepening" e gera um relatório HTML |
| `/retro` | Retrospectiva da sessão: o que melhorar no ambiente do agente |

**Engenharia: automáticas** (o agente usa quando a tarefa pede; você também pode chamar)

| Skill | Efeito |
|---|---|
| `tdd` | Red-green-refactor, uma fatia vertical por vez |
| `diagnosing-bugs` | Reproduzir → minimizar → hipótese → instrumentar → corrigir → teste de regressão |
| `codebase-design` | Vocabulário de módulos profundos: interface pequena, costura limpa |
| `domain-modeling` | Afia os termos do domínio e os ADRs |
| `code-review` | Revisão em dois eixos (padrões do repo e aderência à spec), em subagentes paralelos |
| `pr` | Formato do corpo do PR: resumo visual, evidência de antes e depois, risco do merge |
| `prototype` | Protótipo descartável para responder uma pergunta de design |
| `research` | Pesquisa em fontes primárias e salva um Markdown com citações |
| `wizard` | Gera um assistente em bash para passos que só um humano pode fazer |

**Produtividade**

| Comando | Efeito |
|---|---|
| `/grill-me` | Entrevista implacável sobre um plano, até resolver cada ramo |
| `/handoff` | Compacta a conversa num documento para outro agente continuar |
| `/teach` | Ensina um conceito ao longo de várias sessões |
| `/to-questionnaire` | Transforma uma decisão num questionário para quem pode responder |
| `/wait-what` | Reexplica a última mensagem em linguagem simples |
| `grilling` (automática) | A base de entrevista que as skills de grill usam |
| `writing-for-agents` (automática) | Como escrever skills, `AGENTS.md` e `CLAUDE.md` |

**Fluxo sugerido:** `/grill-with-docs` → `/to-spec` → `/to-tickets` → `/implement`.

**Extras** (`ia-skills instalar --extras`), que o próprio autor não inclui no plugin:

- `misc`: `git-guardrails-claude-code` (hooks que bloqueiam git perigoso), `setup-pre-commit` (Husky, lint-staged, typecheck e testes), `migrate-to-shoehorn`, `scaffold-exercises`
- `in-progress` (beta, pode mudar): `chief-of-staff`, `claude-handoff`, `loop-me`, `perfect-docs`, `setup-ts-deep-modules`, `software-factory`, `writing-beats`, `writing-fragments`, `writing-shape`

**Instalar só ele:**

```bash
ia-skills instalar --pacotes=mattpocock                              # pelo banco
ia-skills instalar --skills=grill-me,tdd                             # só algumas skills
claude plugin install mattpocock-skills@claude-plugins-official    # Claude Code, oficial
codex plugin marketplace add mattpocock/skills && codex plugin add mattpocock-skills@mattpocock   # Codex
npx skills@latest add mattpocock/skills -a <agente>                # outros (cursor, opencode...)
```

`code-review` também é o nome de uma skill nativa do Claude Code. Se as duas aparecerem, a do Matt é a que fala em "Standards" e "Spec".

---

## Quando usar qual

Algumas skills se sobrepõem. O `ia-skills iniciar` grava estas regras no `AGENTS.md` para o agente escolher sozinho:

| Situação | Use | Não use |
|---|---|---|
| Página ou site **novo** | `hallmark` | |
| Melhorar uma interface que **já existe** | `impeccable` | `hallmark`, a menos que você peça `/hallmark redesign` |
| Revisar um diff: bugs, carga, o que cortar | `/ponytail-review` | |
| Revisar um diff contra os padrões do repo e a spec | `code-review` (Matt Pocock) | |
| Qualidade geral do repositório | `/ponytail-audit` | |
| Vulnerabilidades de segurança | `security-audit` | `/ponytail-audit`, que trata segurança como um item entre vários |
| Alinhar o que vai ser feito antes de codar | `/grill-with-docs` ou `/grill-me` | |

---

## Requisitos

| | Precisa | Já vem no sistema? |
|---|---|---|
| Linux | `bash`, `curl` ou `wget`, `tar` | Sim, nas distribuições comuns |
| macOS | `bash` 3.2 ou `zsh`, `curl`, `tar` | Sim |
| Windows 10 e 11 | PowerShell 5.1 ou mais novo | Sim |

Opcionais, em qualquer sistema:

- **Node 18+**, recomendado. Sem ele as skills funcionam, mas sem os validadores do Cloudflare, os scripts do Hallmark e os hooks.
- **git**, só para quem clona o banco ou roda o `ia-skills sincronizar`.
- **npx**, só para os instaladores oficiais e o detector do Impeccable.

## Problemas comuns

- **As skills não aparecem no agente.** Reinicie o agente depois de instalar. Confira com `ia-skills info` se aparecem como instaladas (●).
- **`ia-skills: comando não encontrado`** (no Windows: *não é reconhecido como nome de cmdlet*). Feche e abra o terminal: o PATH só vale em terminais novos. Se continuar, use o caminho completo: `~/.ia-skills/bin/ia-skills` no Linux e no macOS, `%USERPROFILE%\.ia-skills\bin\ia-skills.cmd` no Windows. No shell fish, rode `fish_add_path ~/.ia-skills/bin` uma vez.
- **Windows: "a execução de scripts foi desabilitada neste sistema".** Não acontece com o `irm ... | iex` nem com o comando `ia-skills`, que já passam por cima dessa política só para o banco. Se aparecer ao rodar um `.ps1` direto, use `powershell -ExecutionPolicy Bypass -File <arquivo>.ps1`.
- **O download é bloqueado** (antivírus ou rede da empresa). Baixe o banco pelo navegador: no GitHub, *Code* → *Download ZIP* (ou `.tar.gz`). Depois rode o instalador apontando para o arquivo baixado:

  ```bash
  # Linux e macOS (baixe o instalar.sh também, pelo navegador)
  IA_SKILLS_URL=~/Downloads/ia-skills-main.tar.gz bash ~/Downloads/instalar.sh
  ```

  ```powershell
  # Windows: extraia o .zip e rode, de dentro da pasta extraída
  $env:IA_SKILLS_URL = "$HOME\Downloads\ia-skills-main.zip"
  powershell -ExecutionPolicy Bypass -File .\instalar.ps1
  ```
- **Skills duplicadas.** Você tem o plugin oficial e o pacote do banco ao mesmo tempo. Remova um dos dois (veja a seção de cada pacote).
- **Links quebrados depois de mover a pasta do banco.** No modo link, as skills apontam para o banco. Rode `ia-skills instalar` de novo no lugar novo, ou instale com `--modo=copia`.
- **"já existe e não veio do banco".** Existe uma skill com o mesmo nome que você instalou por outro caminho. Ela é mantida. Use `--forcar` para trocar; a original vai para backup.

## Licenças e créditos

Cada pacote mantém a licença do autor original, no `LICENSE` da própria pasta, e o commit copiado fica em `ORIGEM.md`. As skills estão aqui **sem alterações**.

- Cloudflare Security Audit: © Cloudflare, MIT.
- Hallmark: © Together AI, MIT. As fotos listadas em `photos.json` mantêm cada uma a sua licença (CC0, domínio público, CC BY ou CC BY-SA)
- Ponytail: © Dietrich Gebert, MIT.
- Impeccable: © Paul Bakaus, Apache-2.0 (veja `NOTICE.md` na pasta).
- Matt Pocock Skills: © Matt Pocock, MIT.

O código do banco (`instalar.sh`, `instalar.ps1`, `bin/`, `comandos/`, `lib/`, `modelos/`, `testes/`), os arquivos `pacote.conf` e `info.txt` e a documentação são © 2026 Bruno, sob a licença MIT (veja [LICENSE](LICENSE)). Essa licença não se aplica às skills dentro de `pacotes/`, que seguem a licença de cada autor.

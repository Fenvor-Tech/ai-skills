# Contribuindo

Guia para quem mantém o banco: como ele está organizado, como testar, como atualizar os pacotes e como adicionar um novo. Para usar as skills, veja o [README](README.md).

## Estrutura

```
ai-skills/
├── instalar.sh            # instalação em uma linha no Linux e no macOS (curl | bash)
├── instalar.ps1           # instalação em uma linha no Windows (irm | iex)
├── bin/
│   ├── ai-skills          # o comando ai-skills no Linux e no macOS (bash)
│   └── ai-skills.ps1      # o comando ai-skills no Windows (PowerShell 5.1+)
├── comandos/              # os subcomandos bash, chamados pelo bin/ai-skills
│   ├── instalar           # verifica e instala as skills
│   ├── iniciar            # prepara um projeto (AGENTS.md, CLAUDE.md, .gitignore)
│   ├── info               # mostra os comandos de cada skill
│   └── sincronizar        # busca de novo dos repositórios originais
├── lib/
│   └── comum.sh           # funções compartilhadas pelos comandos bash
├── modelos/               # textos que o iniciar põe no AGENTS.md
│   ├── agents-cabecalho.md
│   └── sobreposicoes.txt  # regras de "quando usar qual"
├── pacotes/<id>/          # um pacote por repositório original
│   ├── pacote.conf        # metadados, o que copiar, verificações, texto do AGENTS.md
│   ├── info.txt           # comandos e prompts mostrados pelo ai-skills info
│   ├── ORIGEM.md          # repositório, commit e data da cópia
│   ├── LICENSE            # licença original
│   └── skills/            # as skills, sem alteração
├── testes/
│   ├── fumaca.sh          # teste de ponta a ponta no Linux e no macOS
│   └── fumaca.ps1         # o mesmo no Windows
└── .github/workflows/testes.yml   # roda os testes nos três sistemas
```

As versões bash e PowerShell não compartilham código, mas leem os mesmos dados (`pacote.conf`, `info.txt`, `modelos/`). Tudo o que muda de um pacote para outro fica nesses arquivos, não no código.

## Rodando a partir de um clone

```bash
git clone https://github.com/Fenvor-Tech/ai-skills.git
cd ai-skills
bin/ai-skills instalar --apenas-verificar     # Linux e macOS
```

```powershell
powershell -ExecutionPolicy Bypass -File bin\ai-skills.ps1 instalar --apenas-verificar   # Windows
```

Para instalar a partir do clone, com o comando `ai-skills` no PATH, rode `bash instalar.sh` (Windows: `powershell -ExecutionPolicy Bypass -File instalar.ps1`). O clone vira o banco: as skills apontam para ele, então não mova a pasta, e o `ai-skills atualizar` faz `git pull`.

Os instaladores decidem de onde vem o banco nesta ordem: `AI_SKILLS_DIR`; a própria pasta, se rodados de dentro de um clone; senão, baixam para `~/.ai-skills/banco`.

Uma skill de mesmo nome que não veio do banco é assumida: vai para `~/.ai-skills/backup/<data>/<caminho completo>` e entra a do banco (`colocar` em `lib/comum.sh`, `Colocar` em `bin/ai-skills.ps1`). Links e marcadores da instalação antiga, de quando o comando se chamava `ia-skills`, também contam como do banco. Os instaladores movem `~/.ia-skills` para `~/.ai-skills`, e o `iniciar` troca os blocos com o marcador antigo.

## Testes

```bash
bash testes/fumaca.sh                                              # Linux e macOS
powershell -ExecutionPolicy Bypass -File testes\fumaca.ps1         # Windows
```

O teste empacota a pasta atual como se fosse o download do GitHub e passa pelo fluxo inteiro: instalar de uma pasta qualquer, `iniciar` num projeto (duas vezes, para checar que não duplica), `info`, instalação parcial, `atualizar`, `iniciar --remover`, `remover` e a instalação a partir de um clone.

- No Linux e no macOS, roda numa pasta pessoal temporária. Não toca na sua.
- No Windows, a pasta pessoal não pode ser trocada. O teste só roda no CI ou com `-UsarMinhaPasta`, e remove o que instalou ao final.

O GitHub Actions roda os testes a cada push no Ubuntu, no macOS (com o bash 3.2 do sistema) e no Windows (com o PowerShell 5.1 e o 7).

### Compatibilidade

O banco precisa rodar sem instalar nada, então o código segue o que vem de fábrica em cada sistema:

- **bash 3.2** (o do macOS): nada de `mapfile`, arrays associativos, `${var,,}` nem `readlink -f`. Use as funções de `lib/comum.sh`, como `caminho_real`.
- **Ferramentas BSD e busybox**: só opções POSIX de `sed`, `awk`, `find` e `tar`.
- **PowerShell 5.1**: nada de `??`, `&&`, ternário nem `Join-Path` com mais de dois caminhos. O `bin/ai-skills.ps1` precisa ter BOM UTF-8, senão o 5.1 lê os acentos errado.
- **Sem administrador**: links simbólicos no Linux e no macOS, *junctions* no Windows.

## Atualizando os pacotes

```bash
bin/ai-skills sincronizar              # todos (precisa de git)
bin/ai-skills sincronizar impeccable   # só um
```

O `sincronizar` clona cada repositório original e substitui só o que está listado em `COPIAR` no `pacote.conf`. Se a estrutura do original tiver mudado, o pacote fica como estava e o comando avisa. O commit copiado fica em `pacotes/<id>/ORIGEM.md`.

O ciclo fica assim:

1. `bin/ai-skills sincronizar`
2. `bin/ai-skills instalar --apenas-verificar` e `bash testes/fumaca.sh`
3. Se um comando ou skill mudou, atualizar `info.txt`, `BLOCO=` e o README
4. Commit e push. Quem usa recebe com `ai-skills atualizar`.

As skills em `pacotes/*/skills/` nunca são editadas à mão. Elas são cópias exatas, e o próximo `sincronizar` desfaria a mudança.

## Formato do `pacote.conf`

Uma chave por linha, `CHAVE=valor`. Chaves repetidas viram listas. Linhas com `#` são comentários.

| Chave | Para quê |
|---|---|
| `NOME`, `REPO`, `AUTOR`, `LICENCA`, `RESUMO` | Metadados mostrados pelo `info` e pelo `instalar` |
| `COPIAR=origem -> destino` | O que o `sincronizar` copia do repositório original para o pacote |
| `EXTRAS=pasta` | Subpastas de `skills/` instaladas só com `--extras` |
| `EXIGE=caminho` | Arquivo que precisa existir para a verificação passar |
| `NODE_TESTE=descrição \| argumentos` | Roda `node <argumentos>` na pasta do pacote durante a verificação. Pulado sem Node. Se falhar, é só aviso na instalação e erro no `--apenas-verificar` |
| `DICA=texto` | Aviso mostrado na verificação |
| `BLOCO=linha` | Linha do mapa de skills que o `iniciar` põe no `AGENTS.md` |
| `REGRAS=arquivo` | Arquivo de regras incluído no `AGENTS.md`, com `REGRAS_TITULO` e `REGRAS_IGNORAR` (prefixo de linhas a pular) |
| `GITIGNORE=arquivo` | Bloco que o `iniciar` acrescenta ao `.gitignore` do projeto. A primeira linha serve de marcador |
| `CONFIGURAR=/comando \| descrição` | Comando a rodar no agente depois do `iniciar` |
| `PRONTO=texto` | Linha de "já está ativo" no fim do `iniciar` |

## Formato do `info.txt`

```
## Título da seção
/comando :: descrição
- observação solta
```

O `## ` vira título, `::` separa comando e descrição, e `- ` vira item de lista.

## Adicionando um pacote

1. Crie `pacotes/<id>/pacote.conf` com os metadados e as linhas `COPIAR`.
2. Rode `bin/ai-skills sincronizar <id>`. Ele baixa o repositório e cria `skills/`, `LICENSE` e `ORIGEM.md`.
3. Escreva `info.txt` e as linhas `BLOCO`, `CONFIGURAR` e `PRONTO`.
4. Se o pacote se sobrepõe a outro, adicione uma linha em `modelos/sobreposicoes.txt` (`pacote1,pacote2 | regra`).
5. Rode a verificação e os testes. O teste confere o total de skills (hoje 36), então atualize esse número.
6. Adicione o pacote à tabela e às seções do README, e a licença dele em "Licenças e créditos".

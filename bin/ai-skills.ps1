# ai-skills.ps1 — comando do banco de skills no Windows.
# Usa só o PowerShell 5.1 que já vem no Windows 10 e 11 (e funciona no PowerShell 7).
# Chamado pelo ai-skills.cmd que o instalar.ps1 cria em %USERPROFILE%\.ai-skills\bin.
# Num clone do repositório: powershell -ExecutionPolicy Bypass -File bin\ai-skills.ps1 <comando>.
# Faz o mesmo que a versão bash (bin/ai-skills e comandos/), lendo os mesmos dados:
# pacote.conf, info.txt, modelos\agents-cabecalho.md, modelos\sobreposicoes.txt.

$ErrorActionPreference = 'Stop'
Set-StrictMode -Off

$Banco = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)   # bin\ -> raiz
$PacotesDir = Join-Path $Banco 'pacotes'
if ($env:AI_SKILLS_HOME) { $Estado = $env:AI_SKILLS_HOME } else { $Estado = Join-Path $HOME '.ai-skills' }
$Manifesto = Join-Path $Estado 'instalado.txt'
$Marcador = '.ai-skills-origem'
$MarcadorAntigo = '.ia-skills-origem'   # nome de antes da troca ia -> ai
$script:Assumidas = @()
$script:BackupExec = ''
$EhWindows = ($PSVersionTable.PSEdition -eq 'Desktop') -or ($IsWindows -eq $true)
$Utf8 = New-Object System.Text.UTF8Encoding $false
try { [Console]::OutputEncoding = $Utf8 } catch {}

# O PowerShell transforma "a,b" numa lista quando o script é chamado direto; junta de volta.
$Argv = @(foreach ($a in $args) { if ($a -is [array]) { $a -join ',' } else { [string]$a } })

# ------------------------------------------------------------------ saída
function Ok($t)     { Write-Host '  ✓ ' -ForegroundColor Green -NoNewline; Write-Host $t }
function Aviso($t)  { Write-Host '  ! ' -ForegroundColor Yellow -NoNewline; Write-Host $t }
function Falha($t)  { Write-Host '  ✗ ' -ForegroundColor Red -NoNewline; Write-Host $t }
function Titulo($t) { Write-Host ''; Write-Host $t -ForegroundColor White }
function Dica($t)   { Write-Host "  · dica: $t" -ForegroundColor DarkGray }
function Fatal($t)  { Write-Host "erro: $t" -ForegroundColor Red; exit 1 }

function Ler-Linhas($p) { [IO.File]::ReadAllLines($p, $Utf8) }
function Ler-Texto($p)  { [IO.File]::ReadAllText($p, $Utf8) }
function Gravar-Texto($p, $t) { [IO.File]::WriteAllText($p, $t, $Utf8) }
function Juntar($a, $b) { Join-Path $a $b }

# ------------------------------------------------------------ pacote.conf
function Conf($id, $chave) {
  $k = "$chave="
  @(Ler-Linhas (Juntar (Juntar $PacotesDir $id) 'pacote.conf') |
    Where-Object { $_.StartsWith($k) } | ForEach-Object { $_.Substring($k.Length) })
}
function Conf1($id, $chave) { $v = @(Conf $id $chave); if ($v.Count) { $v[0] } else { '' } }

function Listar-Pacotes {
  @(Get-ChildItem -LiteralPath $PacotesDir -Directory |
    Where-Object { Test-Path -LiteralPath (Juntar $_.FullName 'pacote.conf') } |
    ForEach-Object { $_.Name } | Sort-Object)
}

# Pastas de skill (com SKILL.md) de um pacote. Uma skill dentro de outra não conta.
function Listar-Skills($id, [bool]$extras) {
  $base = Juntar (Juntar $PacotesDir $id) 'skills'
  if (-not (Test-Path -LiteralPath $base)) { return @() }
  $sep = [IO.Path]::DirectorySeparatorChar
  $dirs = @(Get-ChildItem -LiteralPath $base -Recurse -Filter 'SKILL.md' -File |
    Where-Object { $_.FullName -notmatch 'node_modules' } | ForEach-Object { $_.DirectoryName })
  $ext = @(Conf $id 'EXTRAS')
  $saida = @()
  foreach ($d in $dirs) {
    $aninhada = $false
    foreach ($o in $dirs) { if ($o -ne $d -and $d.StartsWith($o + $sep)) { $aninhada = $true } }
    if ($aninhada) { continue }
    if (-not $extras) {
      $pular = $false
      foreach ($e in $ext) { if ($d.StartsWith((Juntar $base $e) + $sep)) { $pular = $true } }
      if ($pular) { continue }
    }
    $saida += $d
  }
  $arr = [string[]]$saida
  [Array]::Sort($arr, [StringComparer]::Ordinal)
  @($arr)
}
function Nomes-Skills($id, [bool]$extras) { @(Listar-Skills $id $extras | ForEach-Object { Split-Path -Leaf $_ } | Sort-Object) }

# ------------------------------------------------------------ verificação
function Campo-Frontmatter($linhas, $chave) {
  for ($i = 1; $i -lt $linhas.Count; $i++) {
    if ($linhas[$i] -eq '---') { break }
    if ($linhas[$i].StartsWith("$chave" + ':')) { return $linhas[$i].Substring($chave.Length + 1).Trim().Trim('"').Trim() }
  }
  ''
}

function Verificar-Skill($dir) {
  $md = Juntar $dir 'SKILL.md'
  $linhas = @(Ler-Linhas $md)
  $fecha = $false
  for ($i = 1; $i -lt $linhas.Count; $i++) { if ($linhas[$i] -eq '---') { $fecha = $true; break } }
  if ($linhas.Count -eq 0 -or $linhas[0] -ne '---' -or -not $fecha) { return @('frontmatter ausente ou sem fechamento') }
  $prob = @()
  $nome = Campo-Frontmatter $linhas 'name'
  if ($nome -ne (Split-Path -Leaf $dir)) { $prob += "name: '$nome' difere da pasta '$(Split-Path -Leaf $dir)'" }
  if (-not (Campo-Frontmatter $linhas 'description')) { $prob += 'description vazia' }
  # Ignora blocos de código e código inline (exemplos) e alvos sem cara de caminho.
  $dentro = $false
  foreach ($l in $linhas) {
    if ($l -match '^[ \t]*```') { $dentro = -not $dentro; continue }
    if ($dentro) { continue }
    $sem = $l -replace '`[^`]*`', ''
    foreach ($m in [regex]::Matches($sem, '\]\(([^)\s]+)\)')) {
      $alvo = $m.Groups[1].Value
      if ($alvo -match '^(https?:|mailto:|#|/|<)' -or $alvo -notmatch '[./]') { continue }
      $alvo = ($alvo -split '#')[0]
      if ($alvo -and -not (Test-Path -LiteralPath (Juntar $dir $alvo))) { $prob += "link quebrado: $alvo" }
    }
  }
  @($prob)
}

# EXIGE, NODE_TESTE e DICA do pacote.conf. Devolve linhas com prefixo, como no bash.
# Os testes do próprio autor (NODE_TESTE) checam o código dele, não a cópia no banco.
# Se falham neste sistema, viram aviso; com --apenas-verificar contam como erro.
function Verificar-Extra($id, [bool]$estrito) {
  $dir = Juntar $PacotesDir $id
  $res = @()
  foreach ($e in @(Conf $id 'EXIGE')) { if (-not (Test-Path -LiteralPath (Juntar $dir $e))) { $res += "FALHA:arquivo ausente: $e" } }
  $testes = @(Conf $id 'NODE_TESTE')
  if ($testes.Count) {
    if (Get-Command node -ErrorAction SilentlyContinue) {
      foreach ($t in $testes) {
        $partes = $t -split ' \| ', 2
        $argv = @()
        Push-Location -LiteralPath $dir
        try {
          foreach ($tok in ($partes[1] -split '\s+')) {
            if ($tok -match '[*?]') { $argv += @(Get-ChildItem -Path $tok | ForEach-Object { $_.FullName }) } else { $argv += $tok }
          }
          $antes = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
          $saida = (& node @argv 2>&1 | Out-String)
          $codigo = $LASTEXITCODE
          $ErrorActionPreference = $antes
        } finally { Pop-Location }
        if ($codigo -eq 0) { $res += "OK:$($partes[0])" }
        else {
          if ($estrito) { $res += "FALHA:$($partes[0])" }
          else { $res += "AVISO:testes do autor falharam neste sistema: $($partes[0]). As skills são instaladas mesmo assim; os scripts auxiliares podem não funcionar aqui" }
          $res += @(($saida -split "`r?`n") | Select-Object -Last 12 | ForEach-Object { "DET:$_" })
        }
      }
    } else {
      $res += 'AVISO:node ausente: checagens não executadas (' + ((@($testes | ForEach-Object { ($_ -split ' \| ')[0] })) -join ', ') + ')'
    }
  }
  foreach ($d in @(Conf $id 'DICA')) { $res += "DICA:$d" }
  @($res)
}

# ------------------------------------------------------------- instalação
function Pasta-Agente($a) {
  switch ($a) {
    'claude' { return (Juntar (Juntar $HOME '.claude') 'skills') }
    'agents' { return (Juntar (Juntar $HOME '.agents') 'skills') }
    default  { Fatal "agente desconhecido: $a (use claude ou agents)" }
  }
}
function Detectar-Agentes {
  $r = @()
  if (Test-Path -LiteralPath (Juntar $HOME '.claude')) { $r += 'claude' }
  foreach ($d in '.agents', '.codex', '.cursor', '.gemini', '.copilot', (Juntar '.config' 'opencode')) {
    if (Test-Path -LiteralPath (Juntar $HOME $d)) { $r += 'agents'; break }
  }
  if (-not $r.Count) { $r = @('claude') }
  @($r)
}
function Origem-Para-Agente($id, $dir, $agente) {
  $alt = Juntar (Juntar (Juntar $PacotesDir $id) 'skills-agents') (Split-Path -Leaf $dir)
  if ($agente -eq 'agents' -and (Test-Path -LiteralPath $alt)) { $alt } else { $dir }
}
function Marcador-De-Arquivo($p) { Juntar (Split-Path -Parent $p) ('.' + (Split-Path -Leaf $p) + $Marcador) }

function Existe($p) { [bool](Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue) }

function Eh-Nosso($p) {
  $i = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
  if (-not $i) { return $false }
  if ($i.LinkType) {
    $alvo = [string](@($i.Target)[0])
    # Também os links da instalação antiga, de antes da troca ia -> ai.
    return ($alvo.ToLowerInvariant().StartsWith($Banco.ToLowerInvariant()) -or ($alvo -match '[\\/]\.ia-skills[\\/]banco[\\/]'))
  }
  $antigo = Juntar (Split-Path -Parent $p) ('.' + (Split-Path -Leaf $p) + $MarcadorAntigo)
  (Test-Path -LiteralPath (Juntar $p $Marcador)) -or (Test-Path -LiteralPath (Marcador-De-Arquivo $p)) -or
    (Test-Path -LiteralPath (Juntar $p $MarcadorAntigo)) -or (Test-Path -LiteralPath $antigo)
}

function Apagar-Nosso($p) {
  $i = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
  if ($i -and $i.LinkType) {
    # Nunca Remove-Item -Recurse num link: no PowerShell 5.1 isso apaga o conteúdo do alvo.
    if ($EhWindows -and $i.PSIsContainer) { cmd /c rmdir "$p" | Out-Null } else { [IO.File]::Delete($p) }
  } elseif ($i) {
    Remove-Item -LiteralPath $p -Recurse -Force
  }
  $antigo = Juntar (Split-Path -Parent $p) ('.' + (Split-Path -Leaf $p) + $MarcadorAntigo)
  foreach ($m in (Marcador-De-Arquivo $p), $antigo) { if (Test-Path -LiteralPath $m) { Remove-Item -LiteralPath $m -Force } }
}

function Mostrar-Assumidas {
  if (-not $script:Assumidas.Count) { return }
  Aviso "$($script:Assumidas.Count) item(ns) já existiam por fora do banco e foram assumidos por ele:"
  $script:Assumidas | ForEach-Object { Write-Host "      $_" }
  Write-Host "    As versões anteriores estão em $($script:BackupExec)"
}

# Coloca origem em destino (link ou cópia).
# Uma skill de mesmo nome que não veio do banco (instalador oficial, cópia manual)
# é assumida: a original vai para o backup, com o caminho completo, e entra a do banco.
function Colocar($origem, $destino, $modo) {
  $pai = Split-Path -Parent $destino
  if (-not (Test-Path -LiteralPath $pai)) { New-Item -ItemType Directory -Force -Path $pai | Out-Null }
  if (Existe $destino) {
    if (Eh-Nosso $destino) { Apagar-Nosso $destino }
    else {
      if (-not $script:BackupExec) { $script:BackupExec = Juntar (Juntar $Estado 'backup') (Get-Date -Format 'yyyyMMdd-HHmmss') }
      $bkp = Juntar $script:BackupExec ($pai -replace '^([A-Za-z]):', '$1')
      New-Item -ItemType Directory -Force -Path $bkp | Out-Null
      Move-Item -LiteralPath $destino -Destination $bkp
      $script:Assumidas += $destino
    }
  }
  $ehPasta = Test-Path -LiteralPath $origem -PathType Container
  $rel = 'ai-skills ' + $origem.Substring($Banco.Length + 1).Replace('\', '/')
  if ($modo -eq 'link' -and $ehPasta) {
    # Junction no Windows: não precisa de administrador nem do Modo de Desenvolvedor.
    if ($EhWindows) { New-Item -ItemType Junction -Path $destino -Target $origem | Out-Null }
    else { New-Item -ItemType SymbolicLink -Path $destino -Target $origem | Out-Null }
  } else {
    Copy-Item -LiteralPath $origem -Destination $destino -Recurse -Force
    if ($ehPasta) { Gravar-Texto (Juntar $destino $Marcador) "$rel`n" }
    else { Gravar-Texto (Marcador-De-Arquivo $destino) "$rel`n" }
  }
  $true
}

function Resolver-Pacotes($lista) {
  $todos = Listar-Pacotes
  if (-not $lista -or $lista -eq 'todos') { return $todos }
  @(foreach ($p in ($lista -split '[, ]+' | Where-Object { $_ })) {
    if ($todos -notcontains $p) { Fatal "pacote desconhecido: $p (disponíveis: $($todos -join ' '))" }
    $p
  })
}

function Instalada($nome) {
  (Existe (Juntar (Pasta-Agente 'claude') $nome)) -or (Existe (Juntar (Pasta-Agente 'agents') $nome))
}
function Pacotes-Instalados {
  @(foreach ($id in Listar-Pacotes) {
    foreach ($d in (Listar-Skills $id $true)) { if (Instalada (Split-Path -Leaf $d)) { $id; break } }
  })
}
function Tem-Comando { Test-Path -LiteralPath (Juntar (Juntar $Estado 'bin') 'ai-skills.cmd') }

# Lê --chave=valor e --flag de uma lista de argumentos.
function Opcoes($lista, $validas) {
  $o = @{ posicionais = @() }
  foreach ($a in $lista) {
    if ($a -match '^--([a-z-]+)=(.*)$') { $o[$Matches[1]] = $Matches[2] }
    elseif ($a -match '^--([a-z-]+)$') { $o[$Matches[1]] = $true }
    elseif ($a -match '^-') { Write-Host "opção desconhecida: $a"; exit 2 }
    else { $o.posicionais += $a }
  }
  foreach ($k in @($o.Keys)) { if ($k -ne 'posicionais' -and $validas -notcontains $k) { Write-Host "opção desconhecida: --$k (veja: ai-skills <comando> --help)"; exit 2 } }
  $o
}

# ================================================================ instalar
function Cmd-Instalar($lista) {
  $o = Opcoes $lista @('agentes', 'pacotes', 'skills', 'extras', 'modo', 'forcar', 'apenas-verificar', 'oficial', 'remover', 'help')
  if ($o.help) {
    Write-Host @'
Uso: ai-skills instalar [opções]

  --agentes=claude,agents   Para onde instalar (padrão: detecta)
                              claude -> %USERPROFILE%\.claude\skills (Claude Code)
                              agents -> %USERPROFILE%\.agents\skills (Codex, Cursor, OpenCode, Gemini...)
  --pacotes=a,b             Só esses pacotes (padrão: todos)
  --skills=a,b              Só essas skills, de qualquer pacote
  --extras                  Inclui as skills misc e in-progress do Matt Pocock
  --modo=link|copia         link (padrão, junction): ai-skills atualizar já atualiza tudo
  --forcar                  Instala mesmo se a verificação encontrar problemas
  --apenas-verificar        Só verifica
  --oficial                 Mostra os instaladores oficiais que adicionam hooks
  --remover                 Desinstala o que o banco instalou
'@
    return
  }
  $modo = 'link'; if ($o.modo) { $modo = $o.modo }
  if ($modo -ne 'link' -and $modo -ne 'copia') { Fatal "modo inválido: $modo (use link ou copia)" }
  $forcar = [bool]$o.forcar
  $extras = [bool]$o.extras

  if ($o.remover) {
    Titulo 'Removendo o que o banco instalou'
    if (-not (Test-Path -LiteralPath $Manifesto)) { Aviso "nada registrado em $Manifesto"; return }
    $n = 0
    foreach ($alvo in (Ler-Linhas $Manifesto)) {
      if (-not $alvo -or -not (Existe $alvo)) { continue }
      if (Eh-Nosso $alvo) { Apagar-Nosso $alvo; $n++ } else { Aviso "mantido (não é mais do banco): $alvo" }
    }
    Remove-Item -LiteralPath $Manifesto -Force
    Ok "$n item(ns) removido(s)"
    return
  }

  $ids = @(Resolver-Pacotes $o.pacotes)
  $filtro = @()
  if ($o.skills) {
    $filtro = @($o.skills -split ',' | Where-Object { $_ })
    $extras = $true
    foreach ($s in $filtro) {
      $achou = $false
      foreach ($id in $ids) { if ((Nomes-Skills $id $true) -contains $s) { $achou = $true } }
      if (-not $achou) { Fatal "skill desconhecida: $s (veja ai-skills info --todos)" }
    }
    $ids = @($ids | Where-Object { $i = $_; @(Nomes-Skills $i $true | Where-Object { $filtro -contains $_ }).Count -gt 0 })
  }
  function Skills-Do-Pacote($id) { @(Listar-Skills $id $extras | Where-Object { -not $filtro.Count -or $filtro -contains (Split-Path -Leaf $_) }) }

  if ($o.agentes) { $agentes = @($o.agentes -split ',' | Where-Object { $_ }) } else { $agentes = Detectar-Agentes }
  foreach ($a in $agentes) { Pasta-Agente $a | Out-Null }

  Write-Host "Banco de skills · $Banco" -ForegroundColor White
  Titulo '1. Pré-requisitos'
  Ok "PowerShell $($PSVersionTable.PSVersion)"
  if (Get-Command node -ErrorAction SilentlyContinue) { Ok "node $(node --version)" }
  else { Aviso 'node ausente (opcional): as skills funcionam; ficam de fora os testes do Cloudflare, os scripts do Hallmark e os hooks' }

  Titulo '2. Verificação das skills'
  $total = 0; $erros = 0
  foreach ($id in $ids) {
    Write-Host ''
    Write-Host "  $(Conf1 $id 'NOME') " -ForegroundColor Cyan -NoNewline; Write-Host "($id)" -ForegroundColor DarkGray
    $skills = @(Skills-Do-Pacote $id)
    if (-not $skills.Count) { Falha 'nenhuma skill encontrada'; $erros++; continue }
    $boas = 0
    foreach ($d in $skills) {
      $total++
      $p = @(Verificar-Skill $d)
      if ($p.Count) { Falha "$(Split-Path -Leaf $d): $($p -join '; ')"; $erros++ } else { $boas++ }
      $alt = Juntar (Juntar (Juntar $PacotesDir $id) 'skills-agents') (Split-Path -Leaf $d)
      if (Test-Path -LiteralPath $alt) {
        $p = @(Verificar-Skill $alt)
        if ($p.Count) { Falha "$(Split-Path -Leaf $d) (build .agents): $($p -join '; ')"; $erros++ }
      }
    }
    Ok "$boas/$($skills.Count) skill(s) com frontmatter e links válidos"
    if ($filtro.Count) { continue }
    foreach ($l in (Verificar-Extra $id ([bool]$o.'apenas-verificar'))) {
      $tipo, $txt = $l -split ':', 2
      switch ($tipo) {
        'OK' { Ok $txt } 'FALHA' { Falha $txt; $erros++ } 'DET' { Write-Host "      $txt" -ForegroundColor DarkGray }
        'AVISO' { Aviso $txt } 'DICA' { Dica $txt }
      }
    }
  }
  Write-Host ''
  if ($erros) {
    Write-Host "$erros problema(s) encontrado(s). " -ForegroundColor Red -NoNewline
    if ($o.'apenas-verificar' -or -not $forcar) { Write-Host 'Nada foi instalado. Corrija ou use --forcar.'; exit 1 }
    Write-Host 'Continuando por causa de --forcar.'
  } else { Write-Host "  $total skill(s) verificadas, nenhum problema." -ForegroundColor Green }
  if ($o.'apenas-verificar') { return }

  Titulo "3. Instalação ($modo) para: $($agentes -join ' ')"
  New-Item -ItemType Directory -Force -Path $Estado | Out-Null
  $registro = @(); if (Test-Path -LiteralPath $Manifesto) { $registro = @(Ler-Linhas $Manifesto) }
  foreach ($agente in $agentes) {
    $pasta = Pasta-Agente $agente
    $n = 0
    foreach ($id in $ids) {
      foreach ($d in (Skills-Do-Pacote $id)) {
        $dest = Juntar $pasta (Split-Path -Leaf $d)
        Colocar (Origem-Para-Agente $id $d $agente) $dest $modo | Out-Null
        $n++; if ($registro -notcontains $dest) { $registro += $dest }
      }
      $ag = Juntar (Juntar $PacotesDir $id) 'claude-agents'
      if ($agente -eq 'claude' -and (Test-Path -LiteralPath $ag) -and -not $filtro.Count) {
        foreach ($f in (Get-ChildItem -LiteralPath $ag -Filter '*.md' -File)) {
          $dest = Juntar (Juntar (Juntar $HOME '.claude') 'agents') $f.Name
          Colocar $f.FullName $dest $modo | Out-Null
          if ($registro -notcontains $dest) { $registro += $dest }
        }
      }
    }
    Ok "$n skill(s) em $pasta"
  }
  Gravar-Texto $Manifesto (($registro -join "`n") + "`n")
  Mostrar-Assumidas
  $guardar = @($lista | Where-Object { $_ -ne '--forcar' -and $_ -ne '--oficial' })
  Gravar-Texto (Juntar $Estado 'ultima-instalacao') (($guardar -join "`n") + "`n")

  Titulo 'Pronto'
  Write-Host '  Reinicie o agente para ele carregar as skills.'
  Write-Host '  Próximo passo, em cada projeto:  ' -NoNewline; Write-Host 'cd C:\caminho\do\projeto  e depois  ai-skills iniciar' -ForegroundColor White
  Write-Host '  Ver os comandos de cada skill:    ' -NoNewline; Write-Host 'ai-skills info' -ForegroundColor White
  if ($modo -eq 'link') { Write-Host "  As skills apontam para $Banco; não mova essa pasta." -ForegroundColor DarkGray }
  if ($o.oficial) {
    Titulo 'Instaladores oficiais (opcionais, adicionam hooks)'
    Write-Host @'
  Impeccable: hook do detector de slop. Tire a cópia do banco e rode o oficial na raiz do projeto:
      ai-skills instalar --remover ; ai-skills instalar --pacotes=cloudflare,hallmark,ponytail,mattpocock
      npx impeccable install
  Ponytail: níveis persistentes e a "band" no Claude Code. No Claude Code, em dois prompts:
      /plugin marketplace add DietrichGebert/ponytail
      /plugin install ponytail@ponytail
    Depois: ai-skills instalar --remover ; ai-skills instalar --pacotes=cloudflare,hallmark,impeccable,mattpocock
'@
    $hook = Juntar (Juntar (Juntar (Juntar (Juntar $PacotesDir 'hallmark') 'skills') 'hallmark') 'scripts') 'install-hook.mjs'
    Write-Host "  Hallmark: node `"$hook`" --global"
  }
}

# ================================================================= iniciar
$Ini = '<!-- ai-skills:inicio · gerado pelo banco ai-skills; edite fora deste bloco -->'
$Fim = '<!-- ai-skills:fim -->'

# Troca o bloco gerenciado de um arquivo ($conteudo vazio = remove). Mantém o fim de linha do arquivo.
function Escrever-Bloco($arq, $conteudo) {
  $nl = "`n"; $linhas = @()
  if (Test-Path -LiteralPath $arq) {
    $texto = Ler-Texto $arq
    if ($texto -match "`r`n") { $nl = "`r`n" }
    $linhas = @($texto -split "`r?`n")
    if ($linhas.Count -and $linhas[-1] -eq '') { $linhas = @($linhas | Select-Object -SkipLast 1) }
  }
  $novo = @(); $pulando = $false; $achou = $false
  foreach ($l in $linhas) {
    if ($l -match '(ai|ia)-skills:inicio') { $pulando = $true; $achou = $true; if ($conteudo) { $novo += ($conteudo -split "`n") }; continue }
    if ($pulando -and $l -match '(ai|ia)-skills:fim') { $pulando = $false; continue }
    if (-not $pulando) { $novo += $l }
  }
  if (-not $achou) {
    if (-not $conteudo) { return }
    if (($novo -join '').Trim()) { $novo += '' }
    $novo += ($conteudo -split "`n")
  }
  if (-not (($novo -join '').Trim())) { if (Test-Path -LiteralPath $arq) { Remove-Item -LiteralPath $arq -Force }; return }
  Gravar-Texto $arq (($novo -join $nl) + $nl)
}

function Gerar-Bloco($ids, [bool]$comRegras) {
  $b = @($Ini)
  $b += @((Ler-Texto (Juntar (Juntar $Banco 'modelos') 'agents-cabecalho.md')).TrimEnd() -split "`r?`n")
  $b += ''
  foreach ($id in $ids) { $b += @(Conf $id 'BLOCO') }
  $b += ''
  $sobre = @()
  foreach ($l in (Ler-Linhas (Juntar (Juntar $Banco 'modelos') 'sobreposicoes.txt'))) {
    if (-not $l -or $l.StartsWith('#')) { continue }
    $pacs, $txt = $l -split ' \| ', 2
    $todos = $true
    foreach ($p in ($pacs -split ',')) { if ($ids -notcontains $p.Trim()) { $todos = $false } }
    if ($todos) { $sobre += $txt }
  }
  if ($sobre.Count) { $b += 'Quando duas skills servem para a mesma coisa:'; $b += ''; $b += $sobre; $b += '' }
  if ($comRegras) {
    foreach ($id in $ids) {
      $arq = Conf1 $id 'REGRAS'; if (-not $arq) { continue }
      $tit = Conf1 $id 'REGRAS_TITULO'; if (-not $tit) { $tit = 'Regras sempre ativas' }
      $ign = Conf1 $id 'REGRAS_IGNORAR'
      $b += "### $tit"; $b += ''
      $r = @(); $i = 0
      foreach ($l in (Ler-Linhas (Juntar (Juntar $PacotesDir $id) $arq))) {
        $i++
        if ($i -eq 1 -and $l.StartsWith('# ')) { continue }
        if ($ign -and $l.StartsWith($ign)) { continue }
        if ($l.StartsWith('## ')) { $l = '#### ' + $l.Substring(3) }
        $r += $l
      }
      while ($r.Count -and $r[0] -eq '') { $r = @($r | Select-Object -Skip 1) }
      $b += $r; $b += ''
    }
  }
  $b += $Fim
  $b -join "`n"
}

function Cmd-Iniciar($lista) {
  $o = Opcoes $lista @('pacotes', 'local', 'agentes', 'extras', 'sem-regras-ponytail', 'sem-regras', 'remover', 'help')
  if ($o.help) {
    Write-Host @'
Uso: ai-skills iniciar [caminho-do-projeto] [opções]

Prepara o projeto: bloco no AGENTS.md (mapa das skills e regras do Ponytail),
CLAUDE.md importando o AGENTS.md, .gitignore do Impeccable e a lista do que rodar
no agente. Sem caminho, usa a pasta atual. Rodar de novo atualiza sem duplicar.

  --pacotes=a,b          Só esses pacotes (padrão: os instalados)
  --local                Copia as skills para dentro do projeto (vão pelo git)
  --agentes=claude,agents  Com --local: para quais layouts copiar
  --extras               Com --local: inclui os extras do Matt Pocock
  --sem-regras-ponytail  Não põe as regras sempre ativas no AGENTS.md
  --remover              Desfaz o que o iniciar fez
'@
    return
  }
  if ($o.posicionais.Count -gt 1) { Fatal 'só um caminho de projeto por vez' }
  if ($o.posicionais.Count) { $proj = $o.posicionais[0] } else { $proj = (Get-Location).Path }
  if (-not (Test-Path -LiteralPath $proj -PathType Container)) { Fatal "pasta não existe: $proj" }
  $proj = (Resolve-Path -LiteralPath $proj).Path.TrimEnd('\', '/')
  if ($proj -eq $Banco) { Fatal 'esta é a pasta do banco. Entre na pasta do projeto (cd C:\caminho\do\projeto) e rode ai-skills iniciar' }
  if ($proj -eq $HOME.TrimEnd('\', '/')) { Fatal 'esta é a sua pasta pessoal, não um projeto. Entre na pasta do projeto: cd C:\caminho\do\projeto' }
  $local = [bool]$o.local
  $comRegras = -not ($o.'sem-regras-ponytail' -or $o.'sem-regras')
  $pac = $o.pacotes
  if (-not $pac -and -not $local -and -not $o.remover) { $pac = (Pacotes-Instalados) -join ',' }
  $ids = @(Resolver-Pacotes $pac)
  if ($o.agentes) { $agentes = @($o.agentes -split ',' | Where-Object { $_ }) } else { $agentes = @('claude', 'agents') }

  Write-Host "Iniciando skills em $proj" -ForegroundColor White

  if ($o.remover) {
    Titulo 'Desfazendo'
    foreach ($arq in 'AGENTS.md', 'CLAUDE.md') {
      $p = Juntar $proj $arq
      if ((Test-Path -LiteralPath $p) -and ((Ler-Texto $p) -match '(ai|ia)-skills:inicio')) { Escrever-Bloco $p ''; Ok "bloco removido de $arq" }
    }
    $n = 0
    foreach ($b in @('.claude', 'skills'), @('.agents', 'skills'), @('.claude', 'agents')) {
      $base = Juntar (Juntar $proj $b[0]) $b[1]
      if (-not (Test-Path -LiteralPath $base)) { continue }
      foreach ($item in (Get-ChildItem -LiteralPath $base -Force)) {
        if ($item.Name.StartsWith('.')) { continue }
        if (Eh-Nosso $item.FullName) { Apagar-Nosso $item.FullName; $n++ }
      }
    }
    foreach ($v in @('.claude', 'skills'), @('.claude', 'agents'), @('.agents', 'skills'), @('.claude', ''), @('.agents', '')) {
      $p = Juntar $proj $v[0]; if ($v[1]) { $p = Juntar $p $v[1] }
      if ((Test-Path -LiteralPath $p) -and -not @(Get-ChildItem -LiteralPath $p -Force).Count) { Remove-Item -LiteralPath $p -Force }
    }
    if ($n) { Ok "$n cópia(s) local(is) removida(s)" }
    Aviso 'as entradas no .gitignore foram mantidas (são inofensivas)'
    return
  }

  if ($local) {
    Titulo '1. Copiando skills para dentro do projeto'
    foreach ($agente in $agentes) {
      if ($agente -eq 'claude') { $pasta = Juntar (Juntar $proj '.claude') 'skills' } else { $pasta = Juntar (Juntar $proj '.agents') 'skills' }
      $n = 0
      foreach ($id in $ids) {
        foreach ($d in (Listar-Skills $id ([bool]$o.extras))) {
          Colocar (Origem-Para-Agente $id $d $agente) (Juntar $pasta (Split-Path -Leaf $d)) 'copia' | Out-Null; $n++
        }
        $ag = Juntar (Juntar $PacotesDir $id) 'claude-agents'
        if ($agente -eq 'claude' -and (Test-Path -LiteralPath $ag)) {
          foreach ($f in (Get-ChildItem -LiteralPath $ag -Filter '*.md' -File)) { Colocar $f.FullName (Juntar (Juntar (Juntar $proj '.claude') 'agents') $f.Name) 'copia' | Out-Null }
        }
      }
      Ok "$n skill(s) em $pasta"
    }
    Mostrar-Assumidas
  } else {
    Titulo '1. Conferindo a instalação'
    $faltando = @()
    foreach ($id in $ids) { foreach ($d in (Listar-Skills $id $false)) { if (-not (Instalada (Split-Path -Leaf $d))) { $faltando += (Split-Path -Leaf $d) } } }
    if (-not $faltando.Count) { Ok 'todas as skills escolhidas estão instaladas' }
    else { Aviso "não instaladas: $($faltando -join ' ')"; Aviso 'rode ai-skills instalar, ou use --local para copiá-las para o projeto' }
  }

  Titulo '2. AGENTS.md e CLAUDE.md'
  $agentsMd = Juntar $proj 'AGENTS.md'
  $jaTinha = (Test-Path -LiteralPath $agentsMd) -and ((Ler-Texto $agentsMd) -match '(ai|ia)-skills:inicio')
  Escrever-Bloco $agentsMd (Gerar-Bloco $ids $comRegras)
  if ($jaTinha) { Ok 'AGENTS.md: bloco atualizado' } else { Ok 'AGENTS.md: bloco adicionado' }
  $claudeMd = Juntar $proj 'CLAUDE.md'
  $importa = $false
  if (Test-Path -LiteralPath $claudeMd) {
    foreach ($l in (Ler-Linhas $claudeMd)) { if ($l -notlike '*ai-skills:*' -and $l -match '^@(\./)?AGENTS\.md\s*$') { $importa = $true } }
    # Um bloco com o marcador antigo (ia-skills) é sempre reescrito com o novo.
    if ((Ler-Texto $claudeMd) -like '*ia-skills:inicio*') { $importa = $false }
  }
  if ($importa) { Ok 'CLAUDE.md já importa o AGENTS.md' }
  else { Escrever-Bloco $claudeMd "$Ini`n@AGENTS.md`n$Fim"; Ok 'CLAUDE.md: importa @AGENTS.md' }

  $tituloGi = $false
  foreach ($id in $ids) {
    $gi = Conf1 $id 'GITIGNORE'; if (-not $gi) { continue }
    if (-not $tituloGi) { Titulo '3. .gitignore'; $tituloGi = $true }
    $conteudo = @(Ler-Linhas (Juntar (Juntar $PacotesDir $id) $gi))
    $giProj = Juntar $proj '.gitignore'
    $atual = @(); if (Test-Path -LiteralPath $giProj) { $atual = @(Ler-Linhas $giProj) }
    if ($atual -contains $conteudo[0]) { Ok "entradas do $(Conf1 $id 'NOME') já presentes" }
    else {
      $texto = ''; if (Test-Path -LiteralPath $giProj) { $texto = Ler-Texto $giProj }
      if ($texto -and -not $texto.EndsWith("`n")) { $texto += "`n" }
      if ($texto) { $texto += "`n" }
      Gravar-Texto $giProj ($texto + ($conteudo -join "`n") + "`n")
      Ok "entradas temporárias do $(Conf1 $id 'NOME') adicionadas"
    }
  }

  Titulo 'Pronto. Abra o agente nesta pasta e rode, uma vez:'
  $passo = 1
  foreach ($id in $ids) {
    foreach ($l in (Conf $id 'CONFIGURAR')) {
      $c, $d = $l -split ' \| ', 2
      Write-Host "  $passo. " -NoNewline; Write-Host $c -ForegroundColor Cyan -NoNewline; Write-Host "  $d" -ForegroundColor DarkGray
      $passo++
    }
  }
  if ($passo -eq 1) { Write-Host '  (nada a configurar)' }
  $prontos = @(foreach ($id in $ids) { Conf $id 'PRONTO' })
  if ($prontos.Count) { Write-Host ''; Write-Host '  Já funcionam sem configurar:' -ForegroundColor White; $prontos | ForEach-Object { Write-Host "    • $_" } }
  Write-Host ''; Write-Host '  Ver todos os comandos: ' -NoNewline; Write-Host 'ai-skills info' -ForegroundColor White
}

# ==================================================================== info
function Renderizar($arq) {
  foreach ($l in (Ler-Linhas $arq)) {
    if ($l.StartsWith('## ')) { Write-Host ''; Write-Host "  $($l.Substring(3))" -ForegroundColor Magenta }
    elseif ($l -like '* :: *') {
      $c, $d = $l -split ' :: ', 2
      if ($c.Length -le 34) { Write-Host ('    ' + $c.PadRight(35)) -ForegroundColor Cyan -NoNewline; Write-Host $d }
      else { Write-Host "    $c" -ForegroundColor Cyan; Write-Host ('    ' + ''.PadRight(35) + $d) }
    }
    elseif ($l.StartsWith('- ')) { Write-Host '    • ' -ForegroundColor DarkGray -NoNewline; Write-Host $l.Substring(2) }
    elseif ($l) { Write-Host "    $l" }
  }
}

function Info-Detalhe($id) {
  Write-Host ''
  Write-Host "━━ $(Conf1 $id 'NOME') " -ForegroundColor White -NoNewline
  Write-Host "($id · $(Conf1 $id 'AUTOR') · $(Conf1 $id 'LICENCA'))" -ForegroundColor DarkGray
  Write-Host "   $(Conf1 $id 'RESUMO')"
  Write-Host "   $(Conf1 $id 'REPO')" -ForegroundColor Blue
  Write-Host ''
  Write-Host '  Skills ' -ForegroundColor Magenta -NoNewline; Write-Host '(● instalada  ○ não instalada)' -ForegroundColor DarkGray
  $nomes = @(Nomes-Skills $id $true)
  for ($i = 0; $i -lt $nomes.Count; $i += 3) {
    Write-Host '    ' -NoNewline
    for ($j = $i; $j -lt [Math]::Min($i + 3, $nomes.Count); $j++) {
      if (Instalada $nomes[$j]) { Write-Host '● ' -ForegroundColor Green -NoNewline } else { Write-Host '○ ' -ForegroundColor DarkGray -NoNewline }
      Write-Host $nomes[$j].PadRight(32) -NoNewline
    }
    Write-Host ''
  }
  $info = Juntar (Juntar $PacotesDir $id) 'info.txt'
  if (Test-Path -LiteralPath $info) { Renderizar $info }
  Write-Host ''
}

function Cmd-Info($lista) {
  $alvo = ''; if ($lista.Count) { $alvo = $lista[0] }
  if ($alvo -eq '-h' -or $alvo -eq '--help') {
    Write-Host "Uso: ai-skills info [pacote | skill | --todos]"; return
  }
  if (-not $alvo) {
    Write-Host "Banco de skills · $Banco" -ForegroundColor White
    foreach ($id in (Listar-Pacotes)) {
      $nucleo = @(Nomes-Skills $id $false); $todas = @(Nomes-Skills $id $true)
      $inst = @($nucleo | Where-Object { Instalada $_ }).Count
      $extra = ''; if ($todas.Count -gt $nucleo.Count) { $extra = ", +$($todas.Count - $nucleo.Count) extras" }
      Write-Host ''
      Write-Host ('  ' + $id.PadRight(13)) -ForegroundColor Cyan -NoNewline
      Write-Host "$(Conf1 $id 'NOME')  " -ForegroundColor White -NoNewline
      Write-Host "($inst/$($nucleo.Count) instaladas$extra)" -ForegroundColor DarkGray
      Write-Host ('  ' + ''.PadRight(13) + (Conf1 $id 'RESUMO'))
      $linha = ''
      foreach ($n in $nucleo) {
        if (($linha + ' ' + $n).Length -gt 74) { Write-Host ('  ' + ''.PadRight(13) + $linha.Trim()) -ForegroundColor DarkGray; $linha = '' }
        $linha += " $n"
      }
      if ($linha) { Write-Host ('  ' + ''.PadRight(13) + $linha.Trim()) -ForegroundColor DarkGray }
    }
    Write-Host ''
    Write-Host '  Detalhes e comandos:  ' -NoNewline; Write-Host 'ai-skills info <pacote>' -ForegroundColor White -NoNewline; Write-Host '   (ex.: ai-skills info cloudflare)'
    Write-Host '  Tudo de uma vez:      ' -NoNewline; Write-Host 'ai-skills info --todos' -ForegroundColor White
    Write-Host '  Claude Code, Cursor e OpenCode usam /skill; Codex usa $skill.'
    return
  }
  if ($alvo -eq '--todos' -or $alvo -eq 'todos') { foreach ($id in (Listar-Pacotes)) { Info-Detalhe $id }; return }
  $alvo = $alvo.TrimStart('/', '$')
  if ((Listar-Pacotes) -contains $alvo) { Info-Detalhe $alvo; return }
  foreach ($id in (Listar-Pacotes)) {
    if ((Nomes-Skills $id $true) -contains $alvo) { Write-Host "$alvo faz parte do pacote $id." -ForegroundColor White; Info-Detalhe $id; return }
  }
  Fatal "não encontrei pacote ou skill '$alvo'. Veja ai-skills info"
}

# ============================================================== dispatcher
function Ajuda {
  Write-Host 'Uso: ai-skills <comando> [opções]' -ForegroundColor White
  Write-Host @"

  iniciar [projeto]     prepara o projeto; sem caminho, usa a pasta atual
  info [pacote|skill]   comandos e prompts de cada skill
  atualizar             baixa a versão nova do banco e reinstala com as mesmas opções
  instalar [opções]     verifica e instala as skills de novo (ex.: --pacotes=ponytail)
  remover               desinstala as skills e este comando

Cada comando aceita --help. Banco em: $Banco
"@
}

$cmd = 'ajuda'; $resto = @()
if ($Argv.Count) { $cmd = $Argv[0] }
if ($Argv.Count -gt 1) { $resto = @($Argv[1..($Argv.Count - 1)]) }

switch ($cmd) {
  { $_ -eq 'instalar' -or $_ -eq 'instalarskills' } { Cmd-Instalar $resto; break }
  'iniciar' { Cmd-Iniciar $resto; break }
  'info' { Cmd-Info $resto; break }
  'atualizar' {
    # Roda o instalador a partir do texto (não do arquivo): ele substitui esta pasta.
    $env:AI_SKILLS_DIR = $Banco
    $codigo = Ler-Texto (Juntar $Banco 'instalar.ps1')
    & ([scriptblock]::Create($codigo)) @resto
    break
  }
  'remover' {
    Cmd-Instalar @('--remover')
    $bin = Juntar $Estado 'bin'
    if (Test-Path -LiteralPath $bin) { Remove-Item -LiteralPath $bin -Recurse -Force; Ok 'comando ai-skills removido' }
    if ($EhWindows) {
      $p = [Environment]::GetEnvironmentVariable('Path', 'User')
      if ($p) {
        $antigo = Juntar (Juntar $HOME '.ia-skills') 'bin'   # nome de antes da troca ia -> ai
        $novo = (@($p -split ';' | Where-Object { $_ -and $_.TrimEnd('\') -ne $bin -and $_.TrimEnd('\') -ne $antigo }) -join ';')
        if ($novo -ne $p) { [Environment]::SetEnvironmentVariable('Path', $novo, 'User'); Ok 'PATH do usuário: entrada removida' }
      }
    }
    foreach ($f in 'ultima-instalacao', 'origem') { $p = Juntar $Estado $f; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } }
    Write-Host ''
    Write-Host "  O banco continua em $Banco. Para apagar de vez:"
    Write-Host "    Remove-Item -Recurse -Force `"$Banco`""
    break
  }
  { $_ -eq 'ajuda' -or $_ -eq '-h' -or $_ -eq '--help' } { Ajuda; break }
  default { Write-Host "comando desconhecido: $cmd"; Write-Host ''; Ajuda; exit 2 }
}

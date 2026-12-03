# Teste de fumaça (Windows; também roda no PowerShell 7 do Linux e do macOS):
# instala o banco desta pasta e passa pelo fluxo inteiro: instalar, iniciar,
# info, atualizar, remover.
#
#   powershell -ExecutionPolicy Bypass -File testes\fumaca.ps1
#
# Usa uma pasta pessoal temporária quando o sistema deixa. No Windows a pasta
# pessoal não muda por variável de ambiente; aí o teste só roda no CI (variável CI)
# ou com -UsarMinhaPasta, e ao final remove o que instalou.
param([switch]$UsarMinhaPasta)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Raiz = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$Ps = (Get-Process -Id $PID).Path
$T = Join-Path ([IO.Path]::GetTempPath()) ('ai-skills-teste-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$script:Falhas = 0

function Passo($t) { Write-Host ''; Write-Host "== $t" -ForegroundColor White }
function Checar($desc, [scriptblock]$teste) {
  $r = $false; try { $r = [bool](& $teste) } catch {}
  if ($r) { Write-Host "  ok    $desc" -ForegroundColor Green }
  else { Write-Host "  FALHA $desc" -ForegroundColor Red; $script:Falhas++ }
}
function Contar($p) { if (Test-Path -LiteralPath $p) { @(Get-ChildItem -LiteralPath $p -Force).Count } else { 0 } }
function Rodar($log) {  # Rodar <log> <comando> <args...>: guarda a saída; mostra se falhar
  $cmd = $args[0]; $resto = @($args | Select-Object -Skip 1)
  $ErrorActionPreference = 'Continue'   # no 5.1, stderr de programa externo vira erro com 'Stop'
  $saida = & $cmd @resto 2>&1 | Out-String
  $codigo = $LASTEXITCODE
  Set-Content -LiteralPath (Join-Path $T $log) -Value $saida
  return $codigo
}

try {
  New-Item -ItemType Directory -Force -Path $T | Out-Null
  $env:HOME = Join-Path $T 'home'; $env:USERPROFILE = $env:HOME
  foreach ($v in 'AI_SKILLS_HOME', 'AI_SKILLS_DIR', 'AI_SKILLS_REPO') { Remove-Item "env:$v" -ErrorAction SilentlyContinue }
  New-Item -ItemType Directory -Force -Path $env:HOME | Out-Null

  # A pasta pessoal que um PowerShell novo enxerga.
  $H = (& $Ps -NoProfile -Command '$HOME' | Out-String).Trim()
  if ($H -ne $env:HOME) {
    if (-not $env:CI -and -not $UsarMinhaPasta) {
      throw "Neste sistema a pasta pessoal não pode ser trocada ($H). Rode com -UsarMinhaPasta para testar nela mesma."
    }
    Write-Host "Usando a pasta pessoal de verdade: $H" -ForegroundColor Yellow
  }
  $EhWindows = ($PSVersionTable.PSEdition -eq 'Desktop') -or ($IsWindows -eq $true)
  foreach ($d in '.claude', '.codex') { New-Item -ItemType Directory -Force -Path (Join-Path $H $d) | Out-Null }
  # Uma skill instalada antes por fora do banco (como faria o instalador oficial).
  $fora = Join-Path (Join-Path (Join-Path $H '.claude') 'skills') 'tdd'
  New-Item -ItemType Directory -Force -Path $fora | Out-Null
  Set-Content -LiteralPath (Join-Path $fora 'SKILL.md') -Value "---`nname: tdd`ndescription: versão de fora`n---"
  $skillsClaude = Join-Path (Join-Path $H '.claude') 'skills'
  $skillsAgents = Join-Path (Join-Path $H '.agents') 'skills'
  $bin = Join-Path (Join-Path $H '.ai-skills') 'bin'
  if ($EhWindows) { $Ia = Join-Path $bin 'ai-skills.cmd' } else { $Ia = Join-Path $bin 'ai-skills' }

  # O "download": um .zip desta pasta, igual ao que o GitHub gera.
  $src = Join-Path (Join-Path $T 'src') 'ai-skills-main'
  New-Item -ItemType Directory -Force -Path (Split-Path $src) | Out-Null
  Copy-Item -LiteralPath $Raiz -Destination $src -Recurse
  Remove-Item -LiteralPath (Join-Path $src '.git') -Recurse -Force -ErrorAction SilentlyContinue
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = Join-Path $T 'banco.zip'
  [IO.Compression.ZipFile]::CreateFromDirectory($src, $zip, [IO.Compression.CompressionLevel]::Fastest, $true)
  $env:AI_SKILLS_URL = $zip

  Passo '1. instalação, rodada de uma pasta qualquer'
  $qualquer = Join-Path $T 'qualquer'; New-Item -ItemType Directory -Force -Path $qualquer | Out-Null
  Set-Location $qualquer
  # Como no irm | iex (rodado como arquivo, entraria no modo clone).
  $c = Rodar 'log-instalar.txt' $Ps -NoProfile -ExecutionPolicy Bypass -Command "Get-Content -Raw -LiteralPath '$(Join-Path $Raiz 'instalar.ps1')' | Invoke-Expression; exit [int](-not `$?)"
  if ($c) { Get-Content (Join-Path $T 'log-instalar.txt'); throw "instalar.ps1 saiu com código $c" }
  Checar 'banco em .ai-skills\banco' { Test-Path (Join-Path (Join-Path (Join-Path $H '.ai-skills') 'banco') 'bin') }
  Checar 'comando em .ai-skills\bin' { Test-Path -LiteralPath $Ia }
  if ($EhWindows) {
    Checar 'bin no PATH do usuário' { ([Environment]::GetEnvironmentVariable('Path', 'User') -split ';') -contains $bin }
  }
  Checar '36 skills em .claude\skills' { (Contar $skillsClaude) -eq 36 }
  Checar '36 skills em .agents\skills' { (Contar $skillsAgents) -eq 36 }
  Checar 'verificação concluída' { (Get-Content -Raw (Join-Path $T 'log-instalar.txt')) -match 'verificadas' }
  Checar 'skill que já existia foi assumida pelo banco' { [bool](Get-Item -LiteralPath $fora -Force).LinkType }
  Checar 'a original foi para o backup' { [bool](Get-ChildItem -LiteralPath (Join-Path (Join-Path $H '.ai-skills') 'backup') -Recurse -Force -Filter SKILL.md | Where-Object { $_.FullName -match '[\\/]\.claude[\\/]skills[\\/]tdd[\\/]' }) }
  Checar 'o aviso lista a skill assumida' { (Get-Content -Raw (Join-Path $T 'log-instalar.txt')) -match 'assumidos' }
  # Mostra o log se algo falhou ou se testes de algum autor não passam neste sistema.
  $log = Get-Content -Raw (Join-Path $T 'log-instalar.txt')
  if ($script:Falhas -or $log -match 'falharam neste sistema') { Write-Host '  --- log da instalação'; Write-Host $log }

  Passo '2. iniciar dentro de um projeto'
  $proj = Join-Path $T 'proj'; New-Item -ItemType Directory -Force -Path $proj | Out-Null
  Set-Location $proj
  Set-Content -LiteralPath AGENTS.md -Value "# Meu projeto`n`nRegras minhas."
  $c = Rodar 'log-iniciar.txt' $Ia iniciar
  if ($c) { Get-Content (Join-Path $T 'log-iniciar.txt'); throw "iniciar saiu com código $c" }
  Checar 'bloco no AGENTS.md' { (Get-Content -Raw AGENTS.md) -match 'ai-skills:inicio' }
  Checar 'conteúdo do usuário mantido' { (Get-Content -Raw AGENTS.md) -match 'Regras minhas\.' }
  Checar 'CLAUDE.md importa o AGENTS.md' { (Get-Content -Raw CLAUDE.md) -match '@AGENTS\.md' }
  $antes = (Get-FileHash AGENTS.md).Hash + (Get-FileHash CLAUDE.md).Hash
  Rodar 'log-iniciar2.txt' $Ia iniciar | Out-Null
  Checar 'rodar de novo não duplica' { $antes -eq ((Get-FileHash AGENTS.md).Hash + (Get-FileHash CLAUDE.md).Hash) }
  Set-Location $H
  Checar 'recusa a pasta pessoal' { (Rodar 'log-home.txt' $Ia iniciar) -ne 0 }
  Set-Location $proj

  Passo '3. info'
  Checar 'visão geral' { (& $Ia info | Out-String) -match 'instaladas' }
  Checar 'detalhe de um pacote' { (& $Ia info cloudflare | Out-String) -match 'audit' }
  Checar 'busca por skill' { (& $Ia info /tdd | Out-String) -match 'mattpocock' }

  Passo '4. instalar só alguns pacotes'
  Rodar 'log-rem.txt' $Ia instalar --remover | Out-Null
  Checar 'instalar --remover limpa' { (Contar $skillsClaude) -eq 0 }
  & $Ia instalar --pacotes=ponytail,hallmark --agentes=claude | Out-Null   # direto, como a pessoa digita
  Checar '7 skills em .claude\skills (vírgula nas opções)' { (Contar $skillsClaude) -eq 7 }

  Passo '5. atualizar'
  $c = Rodar 'log-atualizar.txt' $Ia atualizar
  if ($c) { Get-Content (Join-Path $T 'log-atualizar.txt') }
  Checar 'atualizar sem erro' { $c -eq 0 }
  Checar 'reinstala com as mesmas opções' { (Contar $skillsClaude) -eq 7 }

  Passo '6. remover'
  Rodar 'log-remover-proj.txt' $Ia iniciar --remover | Out-Null
  Checar 'bloco tirado do AGENTS.md' { -not ((Get-Content -Raw AGENTS.md) -match 'ai-skills:inicio') }
  Checar 'CLAUDE.md criado pelo banco apagado' { -not (Test-Path CLAUDE.md) }
  Rodar 'log-remover.txt' $Ia remover | Out-Null
  Checar 'skills removidas' { (Contar $skillsClaude) -eq 0 }
  Checar 'comando removido' { -not (Test-Path -LiteralPath $Ia) }
  if ($EhWindows) {
    Checar 'PATH do usuário limpo' { -not (([Environment]::GetEnvironmentVariable('Path', 'User') -split ';') -contains $bin) }
  }

  Passo '7. instalar de dentro de um clone'
  Set-Location $qualquer
  $c = Rodar 'log-clone.txt' $Ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $src 'instalar.ps1')
  if ($c) { Get-Content (Join-Path $T 'log-clone.txt'); throw "instalar.ps1 do clone saiu com código $c" }
  Checar 'não baixa nada' { (Get-Content -Raw (Join-Path $T 'log-clone.txt')) -match 'Usando esta pasta como banco' }
  Checar 'comando aponta para o clone' { (Get-Content -Raw -LiteralPath $Ia) -match [regex]::Escape($src) }
  Checar '36 skills em .claude\skills' { (Contar $skillsClaude) -eq 36 }
  Rodar 'log-remover2.txt' $Ia remover | Out-Null
  Checar 'remover limpa' { (Contar $skillsClaude) -eq 0 }
} finally {
  Set-Location ([IO.Path]::GetTempPath())
  Remove-Item -LiteralPath $T -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
if ($script:Falhas -eq 0) { Write-Host 'Tudo certo.' -ForegroundColor Green }
else { Write-Host "$($script:Falhas) falha(s)." -ForegroundColor Red; exit 1 }

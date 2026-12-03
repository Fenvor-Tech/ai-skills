# Instalação do banco de skills de IA no Windows (PowerShell 5.1+, já vem no Windows 10 e 11).
# Roda em qualquer pasta, sem administrador, git nem gerenciador de pacotes.
#
#   irm https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.ps1 | iex
#
# De dentro de um clone (usa a própria pasta como banco, sem baixar nada):
#   powershell -ExecutionPolicy Bypass -File instalar.ps1
#
# Variáveis: AI_SKILLS_REPO (dono/repo), AI_SKILLS_RAMO,
# AI_SKILLS_URL (URL ou caminho de um .zip), AI_SKILLS_HOME (padrão %USERPROFILE%\.ai-skills).

& {
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'   # sem isso o download fica muito lento no PowerShell 5.1
  # O PowerShell transforma "a,b" numa lista; junta de volta.
  $opcoes = @(foreach ($a in $args) { if ($a -is [array]) { $a -join ',' } else { [string]$a } })
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
  $ehWindows = ($PSVersionTable.PSEdition -eq 'Desktop') -or ($IsWindows -eq $true)

  $repo = 'Fenvor-Tech/ai-skills'; if ($env:AI_SKILLS_REPO) { $repo = $env:AI_SKILLS_REPO }
  $ramo = 'main'; if ($env:AI_SKILLS_RAMO) { $ramo = $env:AI_SKILLS_RAMO }
  $base = Join-Path $HOME '.ai-skills'; if ($env:AI_SKILLS_HOME) { $base = $env:AI_SKILLS_HOME }
  # Rodado de dentro de um clone: o banco é a própria pasta.
  $clone = ''
  if (-not $env:AI_SKILLS_DIR -and $PSScriptRoot -and
      (Test-Path -LiteralPath (Join-Path (Join-Path $PSScriptRoot 'lib') 'comum.sh')) -and
      (Test-Path -LiteralPath (Join-Path (Join-Path $PSScriptRoot 'bin') 'ai-skills.ps1'))) { $clone = $PSScriptRoot }
  $destino = Join-Path $base 'banco'
  if ($env:AI_SKILLS_DIR) { $destino = $env:AI_SKILLS_DIR } elseif ($clone) { $destino = $clone }
  $bin = Join-Path $base 'bin'
  $arqOrigem = Join-Path $base 'origem'
  $url = $env:AI_SKILLS_URL
  if (-not $url -and (Test-Path -LiteralPath $arqOrigem)) { $url = (Get-Content -LiteralPath $arqOrigem -TotalCount 1).Trim() }
  if (-not $url) { $url = "https://github.com/$repo/archive/refs/heads/$ramo.zip" }

  Write-Host ''
  Write-Host 'Banco de skills de IA' -ForegroundColor White

  # Instalação de antes da troca de nome (ia-skills -> ai-skills): leva para a pasta nova.
  $antigo = Join-Path $HOME '.ia-skills'
  if (-not $env:AI_SKILLS_HOME -and (Test-Path -LiteralPath $antigo)) {
    if (-not (Test-Path -LiteralPath $base)) { Move-Item -LiteralPath $antigo -Destination $base; Write-Host "  Instalação antiga movida de $antigo para $base" }
    else { Write-Host "  aviso: a pasta antiga $antigo ainda existe; pode apagar com: Remove-Item -Recurse -Force `"$antigo`"" -ForegroundColor Yellow }
  }
  foreach ($velho in (Join-Path $bin 'ia-skills.cmd'), (Join-Path $bin 'ia-skills')) { Remove-Item -LiteralPath $velho -Force -ErrorAction SilentlyContinue }
  if ($ehWindows) {
    $p = [Environment]::GetEnvironmentVariable('Path', 'User')
    $binAntigo = Join-Path $antigo 'bin'
    if ($p -and (($p -split ';') | Where-Object { $_.TrimEnd('\') -eq $binAntigo })) {
      [Environment]::SetEnvironmentVariable('Path', ((@($p -split ';' | Where-Object { $_ -and $_.TrimEnd('\') -ne $binAntigo })) -join ';'), 'User')
    }
  }

  Write-Host "  Banco em: $destino"
  New-Item -ItemType Directory -Force -Path $base | Out-Null

  # 1. Baixar ou atualizar o banco
  if ($clone) {
    Write-Host '  Usando esta pasta como banco (sem baixar nada).'
  } elseif (Test-Path -LiteralPath (Join-Path $destino '.git')) {
    $git = Get-Command git -ErrorAction SilentlyContinue
    if ($git) { Write-Host '  Atualizando com git pull...'; git -C $destino pull --quiet --ff-only }
    else { Write-Host '  Cópia feita com git, mas o git não está disponível: usando como está.' }
  } else {
    $tmp = Join-Path $base ('.baixando.' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
      $zip = Join-Path $tmp 'banco.zip'
      $local = Test-Path -LiteralPath $url -PathType Leaf
      if ($local) { Write-Host "  Usando o arquivo $url"; Copy-Item -LiteralPath $url -Destination $zip }
      else { Write-Host "  Baixando $url"; Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $zip }
      $x = Join-Path $tmp 'x'
      # .NET direto, não Expand-Archive: aberto de dentro do PowerShell 7, o 5.1 carrega
      # o módulo de .zip do 7 e falha ("Cannot find an overload for ExtractToDirectory").
      Add-Type -AssemblyName System.IO.Compression.FileSystem
      [IO.Compression.ZipFile]::ExtractToDirectory($zip, $x)
      $novo = Get-ChildItem -LiteralPath $x -Directory | Select-Object -First 1
      if (-not $novo -or -not (Test-Path -LiteralPath (Join-Path (Join-Path $novo.FullName 'bin') 'ai-skills.ps1'))) { throw 'o arquivo baixado não é o banco de skills' }
      if (Test-Path -LiteralPath $destino) {
        if (-not (Test-Path -LiteralPath (Join-Path (Join-Path $destino 'lib') 'comum.sh'))) { throw "$destino já existe e não é o banco. Apague ou use AI_SKILLS_HOME" }
        Move-Item -LiteralPath $destino -Destination (Join-Path $tmp 'antigo')
      }
      Move-Item -LiteralPath $novo.FullName -Destination $destino
      # Guarda de onde baixou, para o ai-skills atualizar (arquivo local não).
      if ($local) { Remove-Item -LiteralPath $arqOrigem -Force -ErrorAction SilentlyContinue }
      else { Set-Content -LiteralPath $arqOrigem -Value $url }
    } finally {
      Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
    # Arquivos baixados da internet ficam marcados; o PowerShell pode recusar rodá-los.
    if ($ehWindows) { Get-ChildItem -LiteralPath $destino -Recurse -File | Unblock-File }
  }

  # 2. Comando ai-skills
  New-Item -ItemType Directory -Force -Path $bin | Out-Null
  $script = Join-Path (Join-Path $destino 'bin') 'ai-skills.ps1'
  if ($ehWindows) {
    # PSModulePath vazio: chamado de um terminal PowerShell 7, o 5.1 herdaria as pastas de
    # módulos do 7 e carregaria módulos incompatíveis. Vazio, ele usa as próprias.
    $cmd = "@echo off`r`nsetlocal`r`nset `"PSModulePath=`"`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"$script`" %*`r`n"
    [IO.File]::WriteAllText((Join-Path $bin 'ai-skills.cmd'), $cmd, (New-Object System.Text.ASCIIEncoding))
    # 3. PATH do usuário (não precisa de administrador)
    $atual = [Environment]::GetEnvironmentVariable('Path', 'User')
    $partes = @(); if ($atual) { $partes = @($atual -split ';' | Where-Object { $_ }) }
    if (-not ($partes | Where-Object { $_.TrimEnd('\') -eq $bin })) {
      [Environment]::SetEnvironmentVariable('Path', ((@($partes) + $bin) -join ';'), 'User')
      Write-Host "  PATH: comando ai-skills adicionado ao PATH do usuário"
    }
    if (-not (($env:Path -split ';') -contains $bin)) { $env:Path = "$bin;$env:Path" }
  } else {
    # PowerShell fora do Windows (para testes): um script de shell no lugar do .cmd.
    $sh = Join-Path $bin 'ai-skills'
    [IO.File]::WriteAllText($sh, "#!/bin/sh`nexec pwsh -NoProfile -File `"$script`" `"`$@`"`n")
    chmod +x $sh
  }

  # 4. Instalar as skills (sem opções: repete as da última instalação)
  $ultima = Join-Path $base 'ultima-instalacao'
  if (-not $opcoes.Count -and (Test-Path -LiteralPath $ultima)) { $opcoes = @(Get-Content -LiteralPath $ultima | Where-Object { $_ }) }
  $ps = (Get-Process -Id $PID).Path
  & $ps -NoProfile -ExecutionPolicy Bypass -File $script instalar @opcoes
  if ($LASTEXITCODE) { Write-Host "A instalação terminou com erro (código $LASTEXITCODE)." -ForegroundColor Red; return }

  # 5. Como continuar
  Write-Host ''
  Write-Host 'Como usar' -ForegroundColor White
  Write-Host '  1. Feche e abra o terminal (para o comando ai-skills passar a existir).'
  Write-Host '  2. Entre na pasta do seu projeto e prepare-o:'
  Write-Host '       cd C:\caminho\do\projeto'
  Write-Host '       ai-skills iniciar'
  Write-Host '  Outros: ai-skills info · ai-skills atualizar · ai-skills remover'
} @args

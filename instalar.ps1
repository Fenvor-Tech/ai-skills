# Instalação do banco de skills de IA no Windows (PowerShell 5.1+, já vem no Windows 10 e 11).
# Roda em qualquer pasta, sem administrador, git nem gerenciador de pacotes.
#
# Repositório privado (pede um token do GitHub, que não aparece na tela):
#   $env:IA_SKILLS_TOKEN = [Net.NetworkCredential]::new('', (Read-Host 'Token do GitHub' -AsSecureString)).Password; irm https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.ps1 -Headers @{Authorization = "token $env:IA_SKILLS_TOKEN"} | iex
#
# Repositório público:
#   irm https://raw.githubusercontent.com/Fenvor-Tech/ai-skills/main/instalar.ps1 | iex
#
# De dentro de um clone (usa a própria pasta como banco, sem baixar nada):
#   powershell -ExecutionPolicy Bypass -File instalar.ps1
#
# Variáveis: IA_SKILLS_TOKEN (ou GITHUB_TOKEN), IA_SKILLS_REPO (dono/repo), IA_SKILLS_RAMO,
# IA_SKILLS_URL (URL ou caminho de um .zip), IA_SKILLS_HOME (padrão %USERPROFILE%\.ia-skills).

& {
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'   # sem isso o download fica muito lento no PowerShell 5.1
  # O PowerShell transforma "a,b" numa lista; junta de volta.
  $opcoes = @(foreach ($a in $args) { if ($a -is [array]) { $a -join ',' } else { [string]$a } })
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
  $ehWindows = ($PSVersionTable.PSEdition -eq 'Desktop') -or ($IsWindows -eq $true)

  $repo = 'Fenvor-Tech/ai-skills'; if ($env:IA_SKILLS_REPO) { $repo = $env:IA_SKILLS_REPO }
  $ramo = 'main'; if ($env:IA_SKILLS_RAMO) { $ramo = $env:IA_SKILLS_RAMO }
  $base = Join-Path $HOME '.ia-skills'; if ($env:IA_SKILLS_HOME) { $base = $env:IA_SKILLS_HOME }
  $token = $env:IA_SKILLS_TOKEN; if (-not $token) { $token = $env:GITHUB_TOKEN }
  Remove-Item Env:IA_SKILLS_TOKEN -ErrorAction SilentlyContinue
  # Pela API, o download aceita token (repositório privado).
  $urlApi = "https://api.github.com/repos/$repo/zipball/$ramo"

  # Rodado de dentro de um clone: o banco é a própria pasta.
  $clone = ''
  if (-not $env:IA_SKILLS_DIR -and $PSScriptRoot -and
      (Test-Path -LiteralPath (Join-Path (Join-Path $PSScriptRoot 'lib') 'comum.sh')) -and
      (Test-Path -LiteralPath (Join-Path (Join-Path $PSScriptRoot 'bin') 'ia-skills.ps1'))) { $clone = $PSScriptRoot }
  $destino = Join-Path $base 'banco'
  if ($env:IA_SKILLS_DIR) { $destino = $env:IA_SKILLS_DIR } elseif ($clone) { $destino = $clone }
  $bin = Join-Path $base 'bin'
  $arqOrigem = Join-Path $base 'origem'
  $url = $env:IA_SKILLS_URL
  if (-not $url -and (Test-Path -LiteralPath $arqOrigem)) { $url = (Get-Content -LiteralPath $arqOrigem -TotalCount 1).Trim() }
  if (-not $url) { if ($token) { $url = $urlApi } else { $url = "https://github.com/$repo/archive/refs/heads/$ramo.zip" } }

  function Baixar($u, $arq, $tok) {
    $h = @{}; if ($tok) { $h['Authorization'] = "token $tok" }
    Invoke-WebRequest -UseBasicParsing -Uri $u -OutFile $arq -Headers $h
  }

  Write-Host ''
  Write-Host 'Banco de skills de IA' -ForegroundColor White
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
      else {
        Write-Host "  Baixando $url"
        try { Baixar $url $zip $token }
        catch {
          # Sem token e com terminal: pode ser repositório privado. Pede o token e tenta pela API.
          $interativo = [Environment]::UserInteractive -and -not [Console]::IsInputRedirected
          if ($token -or $env:IA_SKILLS_URL -or -not $interativo) {
            throw "não consegui baixar $url ($($_.Exception.Message)). Repositório privado? Use a instalação com token ou git clone (veja o README)."
          }
          Write-Host '  Não consegui baixar. Se o repositório é privado, cole um token do GitHub.'
          $token = [Net.NetworkCredential]::new('', (Read-Host '  Token (não aparece na tela)' -AsSecureString)).Password
          if (-not $token) { throw 'sem token, nada foi baixado' }
          $url = $urlApi
          Write-Host "  Baixando $url"
          try { Baixar $url $zip $token } catch { throw "download falhou. O token tem acesso a ${repo}? ($($_.Exception.Message))" }
        }
      }
      $token = $null
      $x = Join-Path $tmp 'x'
      # .NET direto, não Expand-Archive: aberto de dentro do PowerShell 7, o 5.1 carrega
      # o módulo de .zip do 7 e falha ("Cannot find an overload for ExtractToDirectory").
      Add-Type -AssemblyName System.IO.Compression.FileSystem
      [IO.Compression.ZipFile]::ExtractToDirectory($zip, $x)
      $novo = Get-ChildItem -LiteralPath $x -Directory | Select-Object -First 1
      if (-not $novo -or -not (Test-Path -LiteralPath (Join-Path (Join-Path $novo.FullName 'bin') 'ia-skills.ps1'))) { throw 'o arquivo baixado não é o banco de skills' }
      if (Test-Path -LiteralPath $destino) {
        if (-not (Test-Path -LiteralPath (Join-Path (Join-Path $destino 'lib') 'comum.sh'))) { throw "$destino já existe e não é o banco. Apague ou use IA_SKILLS_HOME" }
        Move-Item -LiteralPath $destino -Destination (Join-Path $tmp 'antigo')
      }
      Move-Item -LiteralPath $novo.FullName -Destination $destino
      # Guarda de onde baixou, para o ia-skills atualizar (arquivo local não).
      if ($local) { Remove-Item -LiteralPath $arqOrigem -Force -ErrorAction SilentlyContinue }
      else { Set-Content -LiteralPath $arqOrigem -Value $url }
    } finally {
      Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
    # Arquivos baixados da internet ficam marcados; o PowerShell pode recusar rodá-los.
    if ($ehWindows) { Get-ChildItem -LiteralPath $destino -Recurse -File | Unblock-File }
  }

  # 2. Comando ia-skills
  New-Item -ItemType Directory -Force -Path $bin | Out-Null
  $script = Join-Path (Join-Path $destino 'bin') 'ia-skills.ps1'
  if ($ehWindows) {
    # PSModulePath vazio: chamado de um terminal PowerShell 7, o 5.1 herdaria as pastas de
    # módulos do 7 e carregaria módulos incompatíveis. Vazio, ele usa as próprias.
    $cmd = "@echo off`r`nsetlocal`r`nset `"PSModulePath=`"`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"$script`" %*`r`n"
    [IO.File]::WriteAllText((Join-Path $bin 'ia-skills.cmd'), $cmd, (New-Object System.Text.ASCIIEncoding))
    # 3. PATH do usuário (não precisa de administrador)
    $atual = [Environment]::GetEnvironmentVariable('Path', 'User')
    $partes = @(); if ($atual) { $partes = @($atual -split ';' | Where-Object { $_ }) }
    if (-not ($partes | Where-Object { $_.TrimEnd('\') -eq $bin })) {
      [Environment]::SetEnvironmentVariable('Path', ((@($partes) + $bin) -join ';'), 'User')
      Write-Host "  PATH: comando ia-skills adicionado ao PATH do usuário"
    }
    if (-not (($env:Path -split ';') -contains $bin)) { $env:Path = "$bin;$env:Path" }
  } else {
    # PowerShell fora do Windows (para testes): um script de shell no lugar do .cmd.
    $sh = Join-Path $bin 'ia-skills'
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
  Write-Host '  1. Feche e abra o terminal (para o comando ia-skills passar a existir).'
  Write-Host '  2. Entre na pasta do seu projeto e prepare-o:'
  Write-Host '       cd C:\caminho\do\projeto'
  Write-Host '       ia-skills iniciar'
  Write-Host '  Outros: ia-skills info · ia-skills atualizar · ia-skills remover'
} @args

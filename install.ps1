# Installs VibeGen Visuals on Windows: gets the newest version, checks that it arrived whole, and starts its installer.
# irm https://raw.githubusercontent.com/imrishabhchauhan/vibegen-visuals-releases/main/install.ps1 | iex
& {
  $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
  $from = if ($env:VIBEGEN_FROM) { $env:VIBEGEN_FROM } else { 'https://github.com/imrishabhchauhan/vibegen-visuals-releases/releases/latest/download' }
  $name = 'VibeGen Visuals'; $work = Join-Path ([IO.Path]::GetTempPath()) ('vibegen-' + [guid]::NewGuid()); New-Item -ItemType Directory $work | Out-Null
  try {
    if (-not [Environment]::Is64BitOperatingSystem) { throw "$name needs a 64-bit Windows." }
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    Write-Host 'Looking for the newest version...'
    try { Invoke-WebRequest "$from/latest.yml" -OutFile "$work\list" -UseBasicParsing } catch { throw 'The newest version could not be found. Check your internet and try again.' }
    $list = Get-Content "$work\list" -Raw
    if ($list -notmatch '(?m)^\s*- url: ([A-Za-z0-9._-]+\.exe)\s*$') { throw 'The list of versions is damaged. Try again later.' }
    $file = $Matches[1]
    if ($list -notmatch '(?m)^\s+sha512: (\S+)\s*$') { throw 'The list of versions is damaged. Try again later.' }
    $sum = $Matches[1]; $setup = Join-Path $work $file
    Write-Host "Getting $name (about 130 MB)..."
    try { Invoke-WebRequest "$from/$file" -OutFile $setup -UseBasicParsing } catch { throw 'The download stopped. Check your internet and try again.' }
    $sha = [Security.Cryptography.SHA512]::Create(); $s = [IO.File]::OpenRead($setup); try { $got = [Convert]::ToBase64String($sha.ComputeHash($s)) } finally { $s.Dispose(); $sha.Dispose() }
    if ($got -cne $sum) { throw 'The file did not arrive whole. Run this line again.' }
    Write-Host 'Installing...'
    # Not -Wait: that would also wait for the app, which the installer opens at the end. The handle keeps the exit code.
    $p = if ($env:VIBEGEN_NO_START) { Start-Process $setup -ArgumentList '/S' -PassThru } else { Start-Process $setup -PassThru }
    $null = $p.Handle; $p.WaitForExit()
    if ($p.ExitCode) { throw "The installer stopped with code $($p.ExitCode)." }
    Write-Host "Done. $name is installed."
  } catch { Write-Host $_.Exception.Message -ForegroundColor Red; if ($env:VIBEGEN_NO_START) { exit 1 } }
  finally { Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue }
}

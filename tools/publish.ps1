# Publica no GitHub (e no site do GitHub Pages) as mudanças em data.js.
$ErrorActionPreference = 'Stop'
$env:Path = 'C:\Program Files\Git\cmd;C:\Program Files\GitHub CLI;' + $env:Path
Set-Location (Split-Path -Parent $PSScriptRoot)
git add data.js index.html img tools README.md CLAUDE.md .gitignore .nojekyll
$changes = git diff --cached --name-only
if (-not $changes) { Write-Output 'Nada mudou; nada a publicar.'; exit 0 }
$msg = 'Atualização diária ' + (Get-Date -Format 'yyyy-MM-dd')
git commit -q -m $msg
git push -q origin main
if ($LASTEXITCODE -ne 0) { Write-Output 'ERRO: falha no git push.'; exit 1 }
Write-Output ("Publicado: " + ($changes -join ', '))
Write-Output 'Site: https://marlonred.github.io/epic7-meta/ (leva 1-2 minutos para refletir)'

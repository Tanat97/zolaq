# Zolaq: plan the queue, check and build the page, then push it to GitHub. ASCII only.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
& "$PSScriptRoot\planla.ps1"; if ($LASTEXITCODE) { exit 1 }
& "$PSScriptRoot\yayimla.ps1"; if ($LASTEXITCODE) { exit 1 }
git add -- xeberler docs
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) { Write-Output 'Nothing new to publish.'; exit 0 }
git commit -q -m ("Xeberler: " + [DateTime]::UtcNow.AddHours(4).ToString('yyyy-MM-dd HH:mm')) -m 'Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>'
if ($LASTEXITCODE) { exit 1 }
git push -q origin main
if ($LASTEXITCODE) { Write-Output 'XETA  push failed: the commit is saved locally.'; exit 1 }
Write-Output 'OK: pushed. The site updates in a minute or two.'

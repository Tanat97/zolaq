# Zolaq: check the articles, take in changes made in the admin panel, plan the queue, build, push. ASCII only.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$by = 'Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>'
function Save-Work([string]$msg) {
  git add -- xeberler docs
  git diff --cached --quiet
  if ($LASTEXITCODE -eq 0) { return }
  git commit -q -m $msg -m $by
  if ($LASTEXITCODE) { Write-Output 'XETA  commit failed'; exit 1 }
}
& "$PSScriptRoot\yayimla.ps1" -YalnizYoxla; if ($LASTEXITCODE) { exit 1 }
$stamp = [DateTime]::UtcNow.AddHours(4).ToString('yyyy-MM-dd HH:mm')
Save-Work "Xeberler: $stamp"
foreach ($try in 1..3) {
  # docs\index.html is rebuilt below, so on a retry our side of it can win
  if ($try -eq 1) { git pull -q --rebase origin main } else { git pull -q --rebase -X theirs origin main }
  if ($LASTEXITCODE) { git rebase --abort; Write-Output 'XETA  the same article was changed on GitHub. Compare it with git diff HEAD origin/main, keep the GitHub version, then run again.'; exit 1 }
  & "$PSScriptRoot\planla.ps1"; if ($LASTEXITCODE) { exit 1 }
  & "$PSScriptRoot\yayimla.ps1"; if ($LASTEXITCODE) { exit 1 }
  Save-Work "Novbe: $stamp"
  git push -q origin main
  if (-not $LASTEXITCODE) { Write-Output 'OK: pushed. The site updates in a minute or two.'; exit 0 }
}
Write-Output 'XETA  push failed: the commit is saved locally.'; exit 1

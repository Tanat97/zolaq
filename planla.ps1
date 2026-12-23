# Zolaq: gives every unreleased article a release time ("cixis").
# New articles and articles still waiting are sorted by importance ("vaciblik", 10 = most important)
# and spread at equal intervals from now until the next research run. ASCII only (PowerShell 5.1).
param([string]$Indi)   # test only: pretend that Baku time is yyyy-MM-ddTHH:mm
$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false, $true)
$inv = [Globalization.CultureInfo]::InvariantCulture
$fmt = 'yyyy-MM-ddTHH:mm'
if ($Indi) { $now = [DateTime]::ParseExact($Indi, $fmt, $inv) } else { $now = [DateTime]::UtcNow.AddHours(4) }
$nowText = $now.ToString($fmt, $inv)

# Research runs at 00, 06, 12 and 18. The queue lasts 30 minutes longer, while the next run is still writing.
$next = $now.Date.AddHours(([Math]::Floor($now.Hour / 6) + 1) * 6)
if (($next - $now).TotalHours -lt 2) { $next = $next.AddHours(6) }
$end = $next.AddMinutes(30)

$queue = @()
foreach ($f in Get-ChildItem (Join-Path $PSScriptRoot 'xeberler') -Filter *.json) {
  $raw = [IO.File]::ReadAllText($f.FullName, $utf8)
  $x = $raw | ConvertFrom-Json
  if ($x.cixis -and [string]::CompareOrdinal($x.cixis, $nowText) -le 0) { continue }   # already out
  if ($x.sabit) { continue }   # release time was set by hand in the admin panel
  $v = 5; if ($null -ne $x.vaciblik) { $v = [int]$x.vaciblik }
  $queue += [pscustomobject]@{ File = $f.FullName; Raw = $raw; Id = $x.id; V = $v; Date = [string]$x.tarix }
}
if (-not $queue) { Write-Output 'Queue is empty.'; exit 0 }

$queue = @($queue | Sort-Object @{ Expression = 'V'; Descending = $true }, @{ Expression = 'Date'; Descending = $true })
$step = ($end - $now).TotalMinutes / $queue.Count
for ($i = 0; $i -lt $queue.Count; $i++) {
  $q = $queue[$i]
  $t = $now.AddMinutes([Math]::Floor($i * $step)).ToString($fmt, $inv)
  $body = [regex]::Replace($q.Raw, '(?m)^\s*"cixis"\s*:\s*"[^"]*",\r?\n', '')
  $at = $body.IndexOf('"etibar"')
  if ($at -lt 0) { Write-Output "XETA  $($q.Id): no etibar field"; exit 1 }
  [IO.File]::WriteAllText($q.File, $body.Insert($at, "`"cixis`": `"$t`",`n  "), $utf8)
  Write-Output ("{0}  [{1}]  {2}" -f $t, $q.V, $q.Id)
}
Write-Output ("{0} article(s), one every {1} minutes." -f $queue.Count, [Math]::Floor($step))

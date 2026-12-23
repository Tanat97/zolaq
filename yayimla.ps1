# Zolaq: checks every article in xeberler\*.json and builds docs\index.html from sablon\index.html
# Nothing is written if any article fails. ASCII only, so PowerShell 5.1 reads it correctly.
param([switch]$YalnizYoxla)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$utf8 = New-Object Text.UTF8Encoding($false, $true)
$errors = @(); $items = @(); $ids = @{}; $urls = @{}

function U([string]$s) { [regex]::Unescape($s) }
$topics = @((U 'S\u00fcni intellekt'), (U 'Siyas\u0259t v\u0259 \u00e7ipl\u0259r'), (U '\u0130nvestorlar v\u0259 m\u00fcsahib\u0259l\u0259r'), (U '\u015eirk\u0259tl\u0259r v\u0259 startaplar'), (U '\u0130stifad\u0259\u00e7i yenilikl\u0259ri'), (U 'Trendl\u0259r'))
$two = U 'iki m\u0259nb\u0259'; $official = U 'r\u0259smi m\u0259nb\u0259'; $one = U 't\u0259k m\u0259nb\u0259'; $unofficial = U 'qeyri-r\u0259smi'
$now = [DateTime]::UtcNow.AddHours(4)

foreach ($f in Get-ChildItem (Join-Path $root 'xeberler') -Filter *.json | Sort-Object Name) {
  $n = $f.Name
  try { $raw = [IO.File]::ReadAllText($f.FullName, $utf8).Trim(); $x = $raw | ConvertFrom-Json }
  catch { $errors += "${n}: invalid JSON or not UTF-8"; continue }

  foreach ($k in 'id','tarix','movzu','basliq','xulase','niye','etibar') {
    if (-not ($x.$k -is [string]) -or -not $x.$k.Trim()) { $errors += "${n}: missing field '$k'" }
  }
  if ($x.id -notmatch '^[a-z0-9-]+$') { $errors += "${n}: id must be a-z, 0-9 and '-'" }
  elseif ($ids[$x.id]) { $errors += "${n}: id already used in $($ids[$x.id])" } else { $ids[$x.id] = $n }
  if ($x.id -in 'lent','haqqinda') { $errors += "${n}: reserved id" }

  $d = [DateTime]::MinValue
  $okDate = [DateTime]::TryParseExact([string]$x.tarix, [string[]]@('yyyy-MM-dd','yyyy-MM-ddTHH:mm'), [Globalization.CultureInfo]::InvariantCulture, 'None', [ref]$d)
  if (-not $okDate) { $errors += "${n}: tarix must be yyyy-MM-dd or yyyy-MM-ddTHH:mm (Baku time)" }
  elseif ($d -gt $now) { $errors += "${n}: tarix is in the future" }

  if ($x.movzu -notin $topics) { $errors += "${n}: unknown movzu" }
  if (@($x.metn).Count -lt 2) { $errors += "${n}: metn needs at least 2 paragraphs" }

  $hosts = @()
  foreach ($m in @($x.menbeler | Where-Object { $_ })) {
    $u = $null
    if (-not $m.ad -or -not [Uri]::TryCreate([string]$m.url, 'Absolute', [ref]$u) -or $u.Scheme -ne 'https') { $errors += "${n}: every source needs 'ad' and an https 'url'"; continue }
    $hosts += $u.Host -replace '^www\.', ''
  }
  if ($hosts.Count -eq 0) { if ($x.etibar -ne $unofficial) { $errors += "${n}: no source" } }
  elseif ($m1 = @($x.menbeler)[0].url) {
    if ($urls[$m1]) { $errors += "${n}: same main source as $($urls[$m1]) (duplicate story?)" } else { $urls[$m1] = $n }
  }
  $distinct = @($hosts | Sort-Object -Unique).Count
  if ($x.etibar -notin $two, $official, $one, $unofficial) { $errors += "${n}: unknown etibar" }
  if ($x.etibar -eq $two -and $distinct -lt 2) { $errors += "${n}: 'iki menbe' needs two different sites" }

  if ($null -ne $x.vaciblik -and ($x.vaciblik -isnot [int] -or $x.vaciblik -lt 1 -or $x.vaciblik -gt 10)) { $errors += "${n}: vaciblik must be a whole number from 1 to 10" }
  if ($null -ne $x.cixis -and $x.cixis -notmatch '^\d{4}-\d\d-\d\dT\d\d:\d\d$') { $errors += "${n}: cixis must be yyyy-MM-ddTHH:mm" }
  if ($x.sekil) {
    if ([string]$x.sekil.url -match "^sekiller/[a-z0-9-]+\.jpg$") {   # uploaded in the admin panel
      if (-not (Test-Path (Join-Path $root ("docs\" + $x.sekil.url.Replace("/", "\"))))) { $errors += "${n}: image file docs/$($x.sekil.url) is missing" }
    } else { foreach ($k in "url", "sehife") { $v = $null
      if (-not [Uri]::TryCreate([string]$x.sekil.$k, "Absolute", [ref]$v) -or $v.Scheme -ne "https" -or $v.Host -notmatch "(^|\.)(wikimedia\.org|staticflickr\.com|flickr\.com)$") { $errors += "${n}: sekil.$k must be an https Wikimedia or Flickr address (use sekil.ps1)" } } }
    if (-not $x.sekil.ad) { $errors += "${n}: sekil needs 'ad' (author and licence)" }
  }
  elseif ([string]$x.video.url -notmatch "^https://((www\.|m\.)?youtube\.com/(watch\?v=|live/)|youtu\.be/)[\w-]{11}") { $errors += "${n}: no image. Add sekil (sekil.ps1) or a YouTube video; an article without an image is never published" }
  if ($x.video) {
    $v = $null
    if (-not $x.video.ad -or -not [Uri]::TryCreate([string]$x.video.url, "Absolute", [ref]$v) -or $v.Scheme -ne "https") { $errors += "${n}: video needs 'ad' and an https 'url'" }
  }

  $items += [pscustomobject]@{ Key = $(if ($x.tarix.Length -gt 10) { $x.tarix } else { "$($x.tarix)T99" }); Raw = $raw }
}

if ($errors) { $errors | ForEach-Object { Write-Output "XETA  $_" }; Write-Output "Nothing published: $($errors.Count) error(s)."; exit 1 }
if (-not $items) { Write-Output 'No articles.'; exit 1 }
if ($YalnizYoxla) { Write-Output "OK: $($items.Count) article(s) valid."; exit 0 }

$js = 'window.XEBERLER=[' + "`n" + (($items | Sort-Object Key | ForEach-Object { $_.Raw }) -join ",`n") + "`n];"
$js = $js.Replace('<', '\u003c')
$page = [IO.File]::ReadAllText((Join-Path $root 'sablon\index.html'), $utf8)
if (-not $page.Contains('/*XEBERLER*/')) { Write-Output 'XETA  sablon\index.html has no /*XEBERLER*/ mark'; exit 1 }
[IO.File]::WriteAllText((Join-Path $root 'docs\index.html'), $page.Replace('/*XEBERLER*/', $js), $utf8)
Write-Output "OK: $($items.Count) article(s) written to docs\index.html"

# Zolaq: finds freely licensed photos on Wikimedia Commons. ASCII only.
# Usage: sekil.ps1 "Jensen Huang" [-Say 6]             text search
#        sekil.ps1 "Category:Jensen Huang" [-Say 6]    files of one Commons category (works when search is busy)
# Prints ready "sekil" lines to paste into an article.
param([Parameter(Mandatory = $true)][string]$Axtar, [int]$Say = 6)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding($false)
if ($Axtar -like "Category:*") { $gen = "generator=categorymembers&gcmtype=file&gcmlimit=40&gcmsort=timestamp&gcmdir=desc&gcmtitle=" + [Uri]::EscapeDataString($Axtar) }
else { $gen = "generator=search&gsrnamespace=6&gsrlimit=25&gsrsearch=" + [Uri]::EscapeDataString("$Axtar filetype:bitmap") }
$u = "https://commons.wikimedia.org/w/api.php?action=query&format=json&$gen&prop=imageinfo&iiprop=url%7Csize%7Cextmetadata&iiurlwidth=960"
$wc = New-Object Net.WebClient; $wc.Encoding = [Text.Encoding]::UTF8
$wc.Headers.Add('User-Agent', 'NewsSiteImageLookup/1.0')
$r = $null
foreach ($try in 1..3) {
  try { $r = $wc.DownloadString($u) | ConvertFrom-Json; break }
  catch [Net.WebException] {
    if ($try -eq 3 -or -not $_.Exception.Response -or [int]$_.Exception.Response.StatusCode -ne 429) { throw }
    $wait = 0; [void][int]::TryParse($_.Exception.Response.Headers["Retry-After"], [ref]$wait)
    if ($wait -gt 120) { throw }
    Start-Sleep -Seconds ([Math]::Max($wait, 10))
    $wc.Headers["User-Agent"] = "NewsSiteImageLookup/1.0"
  }
}
if ($r.error) { Write-Output ("XETA  Commons: " + $r.error.code + ". Try later, or use a Category: name."); exit 1 }
if (-not $r.query) { Write-Output 'No image found.'; exit 0 }
function Clean($s) { (([Net.WebUtility]::HtmlDecode(([string]$s -replace '<[^>]+>', ' '))) -replace '["\\]', '' -replace '\s+', ' ').Trim() }
$n = 0
foreach ($p in ($r.query.pages.PSObject.Properties.Value | Sort-Object index)) {
  if (-not $p.imageinfo) { continue }
  $i = $p.imageinfo[0]; $m = $i.extmetadata
  $lic = Clean $m.LicenseShortName.value
  if ($lic -notmatch '^(CC BY|CC0|Public domain|PDM)' -or $lic -match 'NC|ND') { continue }
  if ($i.mime -and $i.mime -notlike "image/*") { continue }
  if ($i.width -lt 900 -or $i.width / $i.height -lt 1.15 -or $i.width / $i.height -gt 2.6) { continue }
  $who = Clean $m.Artist.value; if (-not $who) { $who = 'Wikimedia Commons' }
  if ($who.Length -gt 60) { $who = $who.Substring(0, 57) + '...' }
  Write-Output ('  "sekil": {"url": "' + ($i.thumburl -replace "\?.*$", "") + '", "ad": "' + "$who, $lic" + '", "sehife": "' + $i.descriptionurl + '"},')
  $n++; if ($n -ge $Say) { break }
}
if (-not $n) { Write-Output 'No suitable image (free licence, landscape, 900 px or wider).' }

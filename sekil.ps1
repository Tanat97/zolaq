# Zolaq: finds freely licensed photos for the names in a headline (Wikidata logos and portraits, Openverse incl. Flickr, Wikimedia Commons). ASCII only.
# Usage: sekil.ps1 "Roblox","Montana" [-Say 5] [-Vereq C:\path\sheet.png]
#   Every word (a name from the headline) is searched on its own. A photo is listed only if that word is in its title or tags.
#   -Vereq draws the numbered candidates on one picture: look at it before choosing.
# Prints numbered "sekil" lines to paste into an article.
param([Parameter(Mandatory = $true)][string[]]$Axtar, [int]$Say = 5, [string]$Vereq)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding($false)
if ($Axtar.Count -eq 1) { $Axtar = @($Axtar[0] -split '\s*,\s*' | Where-Object { $_ }) }   # powershell -File passes one string
function Get-Bytes([string]$u) {
  foreach ($try in 1..2) {
    $q = [Net.WebRequest]::Create($u); $q.UserAgent = 'NewsSiteImageLookup/1.0'; $q.Timeout = 9000
    try { $r = $q.GetResponse(); $m = New-Object IO.MemoryStream; $r.GetResponseStream().CopyTo($m); $r.Close(); return ,$m.ToArray() }
    catch [Net.WebException] {
      $c = 0; if ($_.Exception.Response) { $c = [int]$_.Exception.Response.StatusCode }
      if ($c -ne 429 -or $try -eq 2 -or $u -like "*openverse*") { return $null }
      Start-Sleep -Seconds 5
    }
  }
}
function Get-Json([string]$u) { $b = Get-Bytes $u; if ($b) { [Text.Encoding]::UTF8.GetString($b) | ConvertFrom-Json } }
function Clean($s) { (([Net.WebUtility]::HtmlDecode(([string]$s -replace '<[^>]+>', ' '))) -replace '["\\]', '' -replace '\s+', ' ').Trim() }
function Short($s) { if ($s.Length -gt 60) { $s.Substring(0, 57) + '...' } else { $s } }
function Fits($w, $h) { $w -ge 900 -and $h -gt 0 -and $w / $h -ge 1.15 -and $w / $h -le 2.6 }

$used = @{}   # photos that other articles already show
foreach ($f in Get-ChildItem (Join-Path $PSScriptRoot 'xeberler') -Filter *.json -ErrorAction SilentlyContinue) {
  if ([IO.File]::ReadAllText($f.FullName) -match '"sehife":\s*"([^"]+)"') { $used[$matches[1]] = 1 }
}
$busy = $false; $all = @(); $seen = @{}
foreach ($word in $Axtar) {
  $e = [Uri]::EscapeDataString($word); $found = @()
  # Wikidata: the official logo (P154) and the main picture (P18) of the company, product or person with this name
  $r = Get-Json "https://www.wikidata.org/w/api.php?action=wbsearchentities&format=json&language=en&type=item&limit=6&search=$e"
  $ents = @($r.search | Where-Object { $_ })
  if ($ents) {
    $r = Get-Json "https://www.wikidata.org/w/api.php?action=wbgetentities&format=json&props=claims&ids=$(($ents | ForEach-Object { $_.id }) -join "%7C")"
    $files = @()
    foreach ($t in $ents) { foreach ($prop in "P154", "P18") {
      $cl = @($r.entities.($t.id).claims.$prop | Where-Object { $_ -and $_.rank -ne "deprecated" -and $_.mainsnak.datavalue })
      $cl = @($cl | Where-Object { $_.rank -eq "preferred" }) + @($cl | Where-Object { $_.rank -ne "preferred" } | Select-Object -Last 1) | Select-Object -First 1
      if ($cl) { $files += [pscustomobject]@{ File = "File:" + $cl.mainsnak.datavalue.value; Logo = ($prop -eq "P154"); Note = "$($t.label): $($t.description)" } }
    } }
    if ($files) {
      $files = @($files | Select-Object -First 8); $names = [Uri]::EscapeDataString(($files | ForEach-Object { $_.File }) -join "|")
      $r = Get-Json "https://commons.wikimedia.org/w/api.php?action=query&format=json&titles=$names&prop=imageinfo&iiprop=url%7Csize%7Cextmetadata&iiurlwidth=960"
      foreach ($t in $files) {
        $p = $r.query.pages.PSObject.Properties.Value | Where-Object { $_.title -eq $t.File.Replace("_", " ") -and $_.imageinfo } | Select-Object -First 1
        if (-not $p) { continue }
        $i = $p.imageinfo[0]; $m = $i.extmetadata; $lic = Clean $m.LicenseShortName.value
        if ($lic -notmatch "^(CC BY|CC0|Public domain|PDM)" -or $lic -match "NC|ND" -or $i.width -lt 200 -or (-not $t.Logo -and -not (Fits $i.width $i.height))) { continue }
        $who = Clean $m.Artist.value; if (-not $who) { $who = "Wikimedia Commons" }
        $found += [pscustomobject]@{ Title = $(if ($t.Logo) { "LOGO  " } else { "" }) + $t.Note; Text = $word; Url = ($i.thumburl -replace "\?.*$", ""); Page = $i.descriptionurl; By = "$(Short $who), $lic"; Logo = $t.Logo }
      }
    }
  }
  $r = $null; if (-not $busy) { $r = Get-Json "https://api.openverse.org/v1/images/?q=$e&license=by,by-sa,cc0,pdm&page_size=20&mature=false" }
  if (-not $r -and -not $busy) { $busy = $true; Write-Output "NOTE  Openverse is busy, using the other libraries" }
  foreach ($p in @($r.results | Where-Object { $_ })) {
    if (-not (Fits $p.width $p.height)) { continue }
    if (([Uri]$p.url).Host -notmatch '(^|\.)(staticflickr\.com|wikimedia\.org)$') { continue }
    $lic = switch ($p.license) { 'cc0' { 'CC0' } 'pdm' { 'Public domain' } default { "CC $($p.license.ToUpper()) $($p.license_version)" } }
    $url = [string]$p.url; $page = [string]$p.foreign_landing_url
    if ($url -match '^https://upload\.wikimedia\.org/wikipedia/commons/(\w/\w\w)/([^/?]+)') {
      $n = $matches[2]; $page = "https://commons.wikimedia.org/wiki/File:$n"
      if ([string]$p.url -match '/commons/(\w/\w\w)/([^/?]+)') { $url = "https://thumb.wikimedia.org/wikipedia/commons/thumb/$($matches[1])/$($matches[2])/960px-$($matches[2])" }
    }
    $text = "$($p.title) " + ((@($p.tags | Where-Object { $_ } | ForEach-Object { $_.name })) -join ' ')
    $found += [pscustomobject]@{ Title = Clean $p.title; Text = $text; Url = $url; Page = $page; By = "$(Short (Clean $p.creator)), $lic" }
  }
  $txt = [Uri]::EscapeDataString("intitle:" + [char]34 + $word + [char]34 + " filetype:bitmap"); $cat = [Uri]::EscapeDataString("Category:$word")
  foreach ($gen in "generator=search&gsrnamespace=6&gsrlimit=25&gsrsearch=$txt", "generator=categorymembers&gcmtype=file&gcmlimit=40&gcmsort=timestamp&gcmdir=desc&gcmtitle=$cat") {
    if (@($found | Where-Object { $_.Page -and -not $used[$_.Page] }).Count -ge $Say * 2) { break }
    $r = Get-Json "https://commons.wikimedia.org/w/api.php?action=query&format=json&$gen&prop=imageinfo&iiprop=url%7Csize%7Cextmetadata&iiurlwidth=960"
    if (-not $r.query) { continue }
    foreach ($p in ($r.query.pages.PSObject.Properties.Value | Sort-Object index)) {
      if (-not $p.imageinfo) { continue }
      $i = $p.imageinfo[0]; $m = $i.extmetadata; $lic = Clean $m.LicenseShortName.value
      if ($lic -notmatch '^(CC BY|CC0|Public domain|PDM)' -or $lic -match 'NC|ND' -or -not (Fits $i.width $i.height)) { continue }
      $who = Clean $m.Artist.value; if (-not $who) { $who = 'Wikimedia Commons' }
      # members of a category with this very name are about it, whatever their title is
      $text = if ($gen -like '*categorymembers*') { $word } else { $p.title }
      $found += [pscustomobject]@{ Title = ($p.title -replace '^File:', '' -replace '\.\w+$', ''); Text = $text; Url = ($i.thumburl -replace '\?.*$', ''); Page = $i.descriptionurl; By = "$(Short $who), $lic" }
    }
  }
  $n = 0
  foreach ($c in $found) {
    $hit = $true; foreach ($t in ($word -split '\s+')) { if ($c.Text.IndexOf($t, [StringComparison]::OrdinalIgnoreCase) -lt 0) { $hit = $false } }
    if (-not $hit -or $seen[$c.Page] -or ($used[$c.Page] -and -not $c.Logo)) { continue }
    $seen[$c.Page] = 1; $c | Add-Member Word $word; $all += $c; $n++
    if ($n -ge $Say) { break }
  }
  if (-not $n) { Write-Output "NOTE  no free photo for '$word'" }
}
if (-not $all) { Write-Output 'No suitable image. Try another name from the headline.'; exit 0 }
if ($Vereq) {
  Add-Type -AssemblyName System.Drawing
  $rows = [Math]::Ceiling($all.Count / 4); $b = New-Object Drawing.Bitmap 1280, ($rows * 215); $g = [Drawing.Graphics]::FromImage($b); $g.Clear('White')
  # small copies of all candidates at once
  [Net.ServicePointManager]::DefaultConnectionLimit = 4
  $small = @($all | ForEach-Object { $_.Url -replace "/960px-", "/330px-" -replace "_b\.jpg$", "_n.jpg" })
  $jobs = @($small | ForEach-Object { $w = New-Object Net.WebClient; $w.Headers.Add("User-Agent", "NewsSiteImageLookup/1.0"); $w.DownloadDataTaskAsync($_) })
  try { [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]$jobs, 20000) } catch { }
  $ft = New-Object Drawing.Font 'Segoe UI', 11
}
for ($k = 0; $k -lt $all.Count; $k++) {
  $c = $all[$k]; $ok = $true
  if ($Vereq) {
    $x = ($k % 4) * 320; $y = [Math]::Floor($k / 4) * 215; $ok = $false
    $d = $null; if ($jobs[$k].Status -eq "RanToCompletion") { $d = $jobs[$k].Result } elseif ($jobs[$k].IsFaulted) { $d = Get-Bytes $small[$k] }
    if ($d) { try { $g.FillRectangle([Drawing.Brushes]::Lavender, [single]$x, [single]$y, 310, 180); $im = [Drawing.Image]::FromStream((New-Object IO.MemoryStream(,$d))); $h = [Math]::Min(180, 310 * $im.Height / $im.Width); $g.DrawImage($im, [single]$x, [single]$y, [single]($h * $im.Width / $im.Height), [single]$h); $im.Dispose(); $ok = $true } catch { } }
    $g.DrawString("$($k + 1)  $($c.Word)$(if ($c.Logo) { ' (logo)' })", $ft, [Drawing.Brushes]::Black, [single]$x, [single]($y + 184))
  }
  if (-not $ok) { continue }   # the picture does not open: do not offer it
  Write-Output ("#$($k + 1) [$($c.Word)] $($c.Title)")
  Write-Output ('  "sekil": {"url": "' + $c.Url + '", "ad": "' + $c.By + '", "sehife": "' + $c.Page + '"' + $(if ($c.Logo) { ', "logo": true' }) + '},')
}
if ($Vereq) { $b.Save($Vereq); $b.Dispose(); Write-Output "Sheet: $Vereq" }

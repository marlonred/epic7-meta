# Coletor de dados do E7GW (https://e7gw.xyz) para o app "Epic 7 GvG Meta".
# Uso:  powershell -ExecutionPolicy Bypass -File tools\scraper.ps1
# Gera data.js (heróis, defesas mais comuns do Top 50 de GvG e os times de ataque
# que mais vencem cada uma) e baixa para img/heroes/ os retratos que faltarem
# (o reconhecimento de screenshot precisa das imagens no mesmo domínio).
# É educado com o site: uma página de cada vez, com pausa entre elas.
param([int]$DelayMs = 350, [int]$MaxDefenses = 0)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$base = 'https://e7gw.xyz'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Get-Html([string]$url) {
  for ($try = 1; $try -le 3; $try++) {
    try {
      $wc = New-Object System.Net.WebClient
      $wc.Encoding = [Text.Encoding]::UTF8
      $wc.Headers.Add('User-Agent', 'Mozilla/5.0 (fan app epic7-meta; daily refresh)')
      return $wc.DownloadString($url)
    } catch {
      if ($try -eq 3) { throw }
      Start-Sleep -Seconds (2 * $try)
    }
  }
}
function Dec([string]$s) { [System.Net.WebUtility]::HtmlDecode($s).Trim() }
function Num([string]$s) { [double](($s -replace '[^0-9.]', '')) }
function Slugs([string]$html) {
  $o = @(); foreach ($m in [regex]::Matches($html, '/img/heroes/([a-z0-9\-]+)\.png')) { $o += $m.Groups[1].Value }; , $o
}

# 1) Heróis
Write-Output 'Heróis...'
$hh = Get-Html "$base/heroes"
$heroes = [ordered]@{}
$rx = '<a href="/hero/([a-z0-9\-]+)" class="hero-card"[^>]*data-element="([a-z]*)" data-class="([a-z\-]*)"[^>]*>.*?<div class="hc-name">([^<]+)</div>.*?<span class="text-gold">(★+)</span>'
foreach ($m in [regex]::Matches($hh, $rx)) {
  $heroes[$m.Groups[1].Value] = [ordered]@{ n = (Dec $m.Groups[4].Value); el = $m.Groups[2].Value; cl = $m.Groups[3].Value; st = $m.Groups[5].Value.Length }
}
Write-Output ("  {0} heróis" -f $heroes.Count)
if ($heroes.Count -lt 300) { throw 'Poucos heróis encontrados; o layout do site mudou?' }

# 2) Defesas
Write-Output 'Defesas...'
$dh = Get-Html "$base/defenses"
$report = ([regex]::Match($dh, '([A-Z][a-z]{2} \d{1,2}) top-50 report')).Groups[1].Value
$split = $dh.IndexOf('Other tracked defenses')
$defs = @()
foreach ($m in [regex]::Matches($dh, '(?s)<tr data-def-team="[^"]*">(.*?)</tr>')) {
  $row = $m.Groups[1].Value
  $isTop = $m.Index -lt $split
  $nums = @([regex]::Matches($row, '<td class="num[^"]*">([0-9.,%]+)</td>') | ForEach-Object { $_.Groups[1].Value })
  $url = Dec ([regex]::Match($row, 'href="(https://e7gw\.xyz/counters\?[^"]+)"')).Groups[1].Value
  $d = [ordered]@{ h = (Slugs $row); top = $isTop; url = $url }
  if ($isTop) {
    $d.rank = [int](Num ([regex]::Match($row, 'class="rank[^"]*">(\d+)<')).Groups[1].Value)
    $d.b = [int](Num $nums[0]); $d.w = [int](Num $nums[1])
    $d.hold = Num ([regex]::Match($row, 'data-v="([0-9.]+)"')).Groups[1].Value
  } else {
    $d.b = [int](Num $nums[1]); $d.best = Num $nums[2]
  }
  $defs += $d
}
Write-Output ("  {0} defesas ({1} no top 50)" -f $defs.Count, @($defs | Where-Object { $_.top }).Count)
if ($MaxDefenses -gt 0) { $defs = $defs | Select-Object -First $MaxDefenses }

# 3) Times de ataque de cada defesa
$i = 0
foreach ($d in $defs) {
  $i++
  Write-Progress -Activity 'Counters' -Status ($d.h -join ' / ') -PercentComplete (100 * $i / $defs.Count)
  try { $ch = Get-Html $d.url } catch { Write-Output ("  falhou: " + $d.url); continue }
  $a = $ch.IndexOf('data-tab-panel="data"'); $z = $ch.IndexOf('data-tab-panel=', $a + 20); if ($z -lt 0) { $z = $ch.Length }
  $panel = if ($a -ge 0) { $ch.Substring($a, $z - $a) } else { '' }
  $cs = @()
  foreach ($r in [regex]::Matches($panel, '(?s)<tr data-filter-team="[^"]*"\s*>(.*?)</tr>')) {
    $row = $r.Groups[1].Value
    $n = @([regex]::Matches($row, '<td class="num[^"]*">([0-9,]+)</td>') | ForEach-Object { [int](Num $_.Groups[1].Value) })
    $wr = Num ([regex]::Match($row, 'class="bar-n">([0-9.]+)%')).Groups[1].Value
    if ($n.Count -ge 2) { $cs += [ordered]@{ h = (Slugs $row); b = $n[0]; w = $n[1]; wr = $wr } }
  }
  $d.c = $cs
  $d.cap = ([regex]::Match($ch, 'captured ([A-Z][a-z]{2} \d{1,2}, \d{4})')).Groups[1].Value
  $trap = Dec ([regex]::Match($ch, 'Trap designations:\s*<b>([^<]*)</b>')).Groups[1].Value
  if ($trap -and $trap -ne 'none') { $d.trap = $trap }
  $d.comm = [int](Num ([regex]::Match($ch, 'Community <span[^>]*>\((\d+)\)')).Groups[1].Value)
  Start-Sleep -Milliseconds $DelayMs
}
Write-Progress -Activity 'Counters' -Completed

# 4) Retratos que faltam
$used = @($defs | ForEach-Object { $_.h; $_.c | ForEach-Object { $_.h } }) + @($heroes.Keys) | Sort-Object -Unique
$imgDir = Join-Path $root 'img\heroes'
$new = 0
foreach ($s in $used) {
  $p = Join-Path $imgDir "$s.png"
  if (-not (Test-Path $p)) {
    try { (New-Object System.Net.WebClient).DownloadFile("$base/img/heroes/$s.png", $p); $new++; Start-Sleep -Milliseconds 120 } catch { Write-Output "  sem imagem: $s" }
  }
}
Write-Output ("  {0} retratos novos" -f $new)

# 5) data.js
$out = [ordered]@{
  generated = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
  source = [ordered]@{ name = 'E7GW'; url = 'https://e7gw.xyz'; report = $report; note = 'Ataques observados no Top 50 de Guild War (e7bot)' }
  heroes = $heroes
  defenses = $defs
}
$json = $out | ConvertTo-Json -Depth 8 -Compress
$js = "// Gerado automaticamente por tools/scraper.ps1 a partir do E7GW (e7gw.xyz)`nwindow.E7_DATA = $json;`n"
$dest = Join-Path $root 'data.js'
if (Test-Path $dest) { Copy-Item $dest (Join-Path $root 'data.prev.js') -Force }
[IO.File]::WriteAllText($dest, $js, (New-Object Text.UTF8Encoding $false))
Write-Output ("data.js: {0:N0} KB, {1} defesas, relatório {2}" -f ($js.Length / 1KB), $defs.Count, $report)

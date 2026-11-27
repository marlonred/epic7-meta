# Consulta os counters de uma ou duas defesas de GvG direto do data.js.
# Usado pelo Claude quando o usuário manda um print: ele reconhece os heróis e roda isto.
# Exemplos:
#   tools\counter.ps1 -Team1 "Frieren, Renoa, Lisette"
#   tools\counter.ps1 -Team1 "frieren,renoa,lisette" -Team2 "genesis-ras,school-nurse-yulha,rhianna-and-luciella" -Missing "straze"
#   tools\counter.ps1 -Find "yulha"          (lista heróis cujo nome contém o texto)
param([string]$Team1 = '', [string]$Team2 = '', [string]$Missing = '', [string]$Find = '', [int]$Top = 8)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$raw = [IO.File]::ReadAllText((Join-Path $root 'data.js'), [Text.Encoding]::UTF8)
$json = $raw.Substring($raw.IndexOf('{')).TrimEnd().TrimEnd(';')
$D = $json | ConvertFrom-Json
$H = @{}; $D.heroes.PSObject.Properties | ForEach-Object { $H[$_.Name] = $_.Value }
function N($s) { if ($H[$s]) { $H[$s].n } else { $s } }
function Resolve-Hero([string]$t) {
  $t = $t.Trim(); if (-not $t) { return $null }
  $slug = ($t.ToLower() -replace '[^a-z0-9]+', '-').Trim('-')
  if ($H[$slug]) { return $slug }
  $exact = @($H.Keys | Where-Object { $H[$_].n -ieq $t }); if ($exact.Count) { return $exact[0] }
  $part = @($H.Keys | Where-Object { $H[$_].n -like "*$t*" -or $_ -like "*$slug*" })
  if ($part.Count -eq 1) { return $part[0] }
  if ($part.Count -gt 1) { throw "'$t' é ambíguo: " + (($part | ForEach-Object { N $_ }) -join ', ') }
  throw "Herói não encontrado: '$t'"
}
function LB($w, $b) { if (-not $b) { return 0 }; $z = 1.645; $p = $w / $b; ($p + $z * $z / (2 * $b) - $z * [math]::Sqrt(($p * (1 - $p) + $z * $z / (4 * $b)) / $b)) / (1 + $z * $z / $b) }
function Key($a) { ($a | Sort-Object) -join '|' }

if ($Find) { $H.Keys | Where-Object { $H[$_].n -like "*$Find*" -or $_ -like "*$Find*" } | Sort-Object | ForEach-Object { "{0,-40} {1} ({2}, {3})" -f $_, $H[$_].n, $H[$_].el, $H[$_].cl }; exit }

$miss = @($Missing -split ',' | Where-Object { $_.Trim() } | ForEach-Object { Resolve-Hero $_ })
Write-Output ("Dados: E7GW, relatório Top 50 de {0} (gerado {1})" -f $D.source.report, $D.generated)
$results = @()
foreach ($pair in @(@(1, $Team1), @(2, $Team2))) {
  if (-not $pair[1]) { continue }
  $team = @($pair[1] -split ',' | ForEach-Object { Resolve-Hero $_ } | Where-Object { $_ })
  Write-Output ''
  Write-Output ("=== Time {0}: {1} ===" -f $pair[0], (($team | ForEach-Object { N $_ }) -join ' / '))
  $def = $D.defenses | Where-Object { (Key $_.h) -eq (Key $team) } | Select-Object -First 1
  $list = @()
  if ($def) {
    if ($def.top) { Write-Output ("#{0} defesa mais usada, segura {1}% em {2} batalhas" -f $def.rank, $def.hold, $def.b) } else { Write-Output ("{0} batalhas observadas" -f $def.b) }
    if ($def.trap) { Write-Output ("ARMADILHA: " + $def.trap) }
    Write-Output $def.url
    $list = @($def.c | ForEach-Object { [pscustomobject]@{ h = $_.h; b = $_.b; w = $_.w; wr = $_.wr; lb = (LB $_.w $_.b) } })
  } else {
    Write-Output 'Defesa exata não está nos dados. Usando defesas com 2 destes 3 heróis:'
    $sim = @($D.defenses | Where-Object { @($_.h | Where-Object { $team -contains $_ }).Count -eq 2 } | Sort-Object b -Descending)
    $sim | Select-Object -First 4 | ForEach-Object { Write-Output ("  - {0} ({1} batalhas)" -f (($_.h | ForEach-Object { N $_ }) -join ' / '), $_.b) }
    $agg = @{}
    foreach ($s in $sim) { foreach ($c in $s.c) { $k = Key $c.h; if (-not $agg[$k]) { $agg[$k] = [pscustomobject]@{ h = $c.h; b = 0; w = 0; wr = 0; lb = 0 } }; $agg[$k].b += $c.b; $agg[$k].w += $c.w } }
    $list = @($agg.Values | ForEach-Object { $_.wr = [math]::Round(100 * $_.w / $_.b, 2); $_.lb = LB $_.w $_.b; $_ })
  }
  $list = @($list | Where-Object { -not (@($_.h | Where-Object { $miss -contains $_ }).Count) } | Sort-Object lb -Descending)
  $list | Select-Object -First $Top | ForEach-Object { Write-Output ("  {0,6}%  {1,5} bat.  {2}" -f $_.wr, $_.b, (($_.h | ForEach-Object { N $_ }) -join ' / ')) }
  $results += , $list
}
if ($results.Count -eq 2) {
  Write-Output ''
  Write-Output '=== Melhor dupla para a torre (sem repetir heróis) ==='
  $pairs = foreach ($x in $results[0]) { foreach ($y in $results[1]) { if (-not @($x.h | Where-Object { $y.h -contains $_ }).Count) { [pscustomobject]@{ x = $x; y = $y; s = $x.lb * $y.lb } } } }
  $pairs | Sort-Object s -Descending | Select-Object -First 3 | ForEach-Object {
    Write-Output ("  T1: {0} ({1}%)  +  T2: {2} ({3}%)  => {4:N1}% de vencer as duas" -f (($_.x.h | ForEach-Object { N $_ }) -join ' / '), $_.x.wr, (($_.y.h | ForEach-Object { N $_ }) -join ' / '), $_.y.wr, ($_.x.wr * $_.y.wr / 100))
  }
}

param(
  [string]$DataPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'data/tonow.json'),
  [string]$OutPath = ''
)
# Refreshes the four London areas in data/tonow.json from the TfL road disruption feed.
# Leaves national items, Surrey and South East untouched (no automated source for them yet).
$ErrorActionPreference = 'Stop'
if (-not $OutPath) { $OutPath = $DataPath }
$inv = [Globalization.CultureInfo]::InvariantCulture

$tz = $null
foreach ($id in 'Europe/London', 'GMT Standard Time') { try { $tz = [TimeZoneInfo]::FindSystemTimeZoneById($id); break } catch {} }
if (-not $tz) { $tz = [TimeZoneInfo]::Utc }
$now = [DateTime]::UtcNow
$nowUk = [TimeZoneInfo]::ConvertTimeFromUtc($now, $tz)

$feed = Invoke-RestMethod 'https://api.tfl.gov.uk/Road/all/Disruption?stripContent=false' -TimeoutSec 60
if (-not $feed -or $feed.Count -lt 1) { throw 'TfL feed returned no items; leaving data unchanged.' }

# borough keyword -> area key
$map = [ordered]@{
  'barking and dagenham'='eastlondon'; 'newham'='eastlondon'; 'tower hamlets'='eastlondon'; 'hackney'='eastlondon'
  'waltham forest'='eastlondon'; 'havering'='eastlondon'; 'redbridge'='eastlondon'; 'greenwich'='eastlondon'; 'bexley'='eastlondon'
  'richmond'='southwestlondon'; 'kingston'='southwestlondon'; 'merton'='southwestlondon'; 'sutton'='southwestlondon'
  'wandsworth'='southwestlondon'; 'hounslow'='southwestlondon'; 'lambeth'='southwestlondon'; 'croydon'='southwestlondon'
  'hammersmith'='southwestlondon'
  'barnet'='northlondon'; 'enfield'='northlondon'; 'haringey'='northlondon'; 'islington'='northlondon'; 'camden'='northlondon'
  'brent'='northwestlondon'; 'harrow'='northwestlondon'; 'ealing'='northwestlondon'; 'hillingdon'='northwestlondon'
}
$regionName = @{ eastlondon='East London'; southwestlondon='South West London'; northlondon='North London'; northwestlondon='North West London' }
$areas = @{ eastlondon=@(); southwestlondon=@(); northlondon=@(); northwestlondon=@() }

function Fmt([string]$iso) {
  if (-not $iso) { return '' }
  $d = [DateTime]::Parse($iso, $inv, [Globalization.DateTimeStyles]::AdjustToUniversal -bor [Globalization.DateTimeStyles]::AssumeUniversal)
  $uk = [TimeZoneInfo]::ConvertTimeFromUtc($d, $tz)
  return $uk.ToString('ddd d MMM', $inv)
}

$dropped = 0
foreach ($x in $feed) {
  if ($x.endDateTime) {
    $end = [DateTime]::Parse($x.endDateTime, $inv, [Globalization.DateTimeStyles]::AdjustToUniversal -bor [Globalization.DateTimeStyles]::AssumeUniversal)
    if ($end -lt $now) { $dropped++; continue }
  }
  $loc = [string]$x.location
  # Match only the borough names in the LAST bracketed group, never the road name.
  $bm = [regex]::Matches($loc, '\(([^()]*)\)')
  $low = if ($bm.Count -gt 0) { $bm[$bm.Count - 1].Groups[1].Value.ToLower() } else { '' }
  $key = $null
  if (@($x.corridorIds) -contains 'a40') {
    # Westway / A40 corridor sits in Westminster; keep it under North West London as before
    $key = 'northwestlondon'
  } else {
    foreach ($k in $map.Keys) { if ($low.Contains($k)) { $key = $map[$k]; break } }
  }
  if (-not $key) { $dropped++; continue }
  $road = ($loc -replace '\([^)]*\)', '' -replace '[\[\]]', '').Trim() -replace '\s+', ' '
  $road = [Globalization.CultureInfo]::InvariantCulture.TextInfo.ToTitleCase($road.ToLower()) -replace '^(A|B|M)(\d+)', '$1$2'
  $comments = ([string]$x.comments -replace '[\[\]]', '' -replace '\s+', ' ').Trim()
  $cat = (([string]$x.category) + ' ' + ([string]$x.subCategory)).ToLower()
  if ($cat -match 'collision|accident|incident') { $type = 'accident' }
  elseif ($x.hasClosures -or $comments -match '(?i)\bclosed\b') { $type = 'closure' }
  else { $type = 'planned' }
  switch ([string]$x.severity) { 'Severe' { $sev = 'high' } 'Serious' { $sev = 'high' } 'Moderate' { $sev = 'medium' } default { $sev = 'low' } }
  $detail = $comments
  if ($x.currentUpdate) { $detail = ($detail + ' ' + ([string]$x.currentUpdate).Trim()).Trim() }
  if ($detail.Length -gt 300) { $detail = $detail.Substring(0, 297) + '...' }
  $endTxt = Fmt $x.endDateTime
  if (-not $endTxt) { $endTxt = 'Ongoing' }
  $areas[$key] += [ordered]@{
    type = $type; road = $road; location = $loc -replace '\[|\]', ''; region = $regionName[$key]; detail = $detail
    severity = $sev; start = (Fmt $x.startDateTime); end = $endTxt; source = 'TfL'; url = 'https://tfl.gov.uk/traffic/status'
  }
}

$data = Get-Content $DataPath -Raw | ConvertFrom-Json
$stamp = $nowUk.ToString('ddd d MMM yyyy HH:mm', $inv) + ' UK'

foreach ($k in 'eastlondon', 'southwestlondon') { $data.southeast.areas.$k = @($areas[$k]) }
foreach ($k in 'northlondon', 'northwestlondon') { $data.northlondon.areas.$k = @($areas[$k]) }
$data.southeast.checkedAt = $stamp
$data.northlondon.checkedAt = $stamp
# updatedAt is deliberately NOT touched: it tracks the national feed, which this job does not refresh.
$data | Add-Member -NotePropertyName londonUpdatedAt -NotePropertyValue $now.ToString('yyyy-MM-ddTHH:mm:ssZ') -Force

$json = $data | ConvertTo-Json -Depth 10
[IO.File]::WriteAllText($OutPath, $json, (New-Object Text.UTF8Encoding($false)))
Write-Output ("feed={0} dropped_or_unmapped={1} east={2} sw={3} north={4} nw={5} -> {6}" -f $feed.Count, $dropped, $areas.eastlondon.Count, $areas.southwestlondon.Count, $areas.northlondon.Count, $areas.northwestlondon.Count, $OutPath)

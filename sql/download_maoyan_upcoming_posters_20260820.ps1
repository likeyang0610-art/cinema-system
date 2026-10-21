$ErrorActionPreference = 'Stop'
$sqlPath = 'D:\Codex\cinema-system\sql\sync_maoyan_upcoming_20260820.sql'
$posterDirectory = 'D:\Codex\cinema-system\frontend\public\posters'
$sql = Get-Content -Raw -Encoding UTF8 -LiteralPath $sqlPath
$pattern = "\((\d+),(\d+),'(?:''|[^'])*','(https://[^']+)'\)"
$matches = [regex]::Matches($sql, $pattern)

if ($matches.Count -ne 123) {
  throw "Expected 123 poster records, found $($matches.Count)."
}

foreach ($match in $matches) {
  $order = [int]$match.Groups[1].Value
  $url = $match.Groups[3].Value
  $extension = if ($url -match '\.png$') { 'png' } else { 'jpg' }
  $fileName = 'maoyan-upcoming-{0:D3}.{1}' -f $order, $extension
  $destination = Join-Path $posterDirectory $fileName
  Invoke-WebRequest -Uri ($url + '?imageView2/1/w/640/h/880') -OutFile $destination -UseBasicParsing `
    -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/140.0 Safari/537.36' `
    -Headers @{ Referer = 'https://www.maoyan.com/' }
  Write-Host "Downloaded $order/123 $fileName"
}

Write-Host "Downloaded all 123 Maoyan upcoming posters."

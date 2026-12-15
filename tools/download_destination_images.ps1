<#
  Travelism - download destination photos from Wikimedia Commons.

  What it does:
    1. Searches Wikimedia Commons (freely licensed photos) for each destination.
    2. Downloads the first suitable JPEG (at least 1000 px wide) as a
       1200 px wide copy into assets\images\destinations\<id>.jpg
    3. Records the photographer and licence in
         assets\images\destinations\credits.json   (shown in the app)
         assets\images\destinations\CREDITS_DOWNLOADED.md (for your report)

  How to run (from the project folder G:\Atheef\Travelism):
    powershell -ExecutionPolicy Bypass -File tools\download_destination_images.ps1

  IMPORTANT: Open every downloaded photo and check that it really shows the
  place. If a photo is wrong, replace that file with another freely
  licensed photo and update its line in credits.json and the credits file.
  Existing photos are NOT overwritten (delete a file to download it again).
#>

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$projectRoot = Split-Path -Parent $PSScriptRoot
$imageDir = Join-Path $projectRoot 'assets\images\destinations'
$creditsJsonPath = Join-Path $imageDir 'credits.json'
$creditsMdPath = Join-Path $imageDir 'CREDITS_DOWNLOADED.md'
$userAgent = 'TravelismCoursework/1.0 (university student project; image credits recorded)'

# Destination ID -> search words used on Wikimedia Commons.
$searches = [ordered]@{
  'sigiriya'      = 'Sigiriya rock fortress'
  'kandy'         = 'Kandy lake Temple of the Tooth'
  'ella'          = 'Nine Arches Bridge Ella'
  'galle_fort'    = 'Galle Fort lighthouse'
  'mirissa'       = 'Mirissa beach Sri Lanka'
  'nuwara_eliya'  = 'Nuwara Eliya tea plantation'
  'yala'          = 'Yala National Park elephant'
  'trincomalee'   = 'Nilaveli beach Trincomalee'
  'meemure'       = 'Meemure village Knuckles'
  'riverston'     = 'Riverston Matale Sri Lanka'
  'kalpitiya'     = 'Kalpitiya lagoon Sri Lanka'
  'ritigala'      = 'Ritigala monastery ruins'
  'liptons_seat'  = 'Lipton Seat Haputale'
  'delft_island'  = 'Delft island Sri Lanka'
}

function Remove-Html([string]$text) {
  if (-not $text) { return 'Unknown author' }
  return (($text -replace '<[^>]+>', '') -replace '\s+', ' ').Trim()
}

# Keep any credits already recorded.
$credits = [ordered]@{}
if (Test-Path $creditsJsonPath) {
  $existing = Get-Content $creditsJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
  foreach ($p in $existing.PSObject.Properties) { $credits[$p.Name] = $p.Value }
}
# Keep rows from earlier runs, so re-running never loses credits.
if (Test-Path $creditsMdPath) {
  $mdLines = @(Get-Content $creditsMdPath -Encoding UTF8)
} else {
  $mdLines = @('# Downloaded photo credits', '',
    '| File | Photographer | Licence | Source |', '|---|---|---|---|')
}

foreach ($id in $searches.Keys) {
  $target = Join-Path $imageDir "$id.jpg"
  if (Test-Path $target) {
    Write-Host "SKIP  $id (file already exists)"
    continue
  }

  # Pause between requests: Wikimedia answers "429 Too Many Requests"
  # if a script asks too quickly.
  Start-Sleep -Seconds 4

  $query = [uri]::EscapeDataString("$($searches[$id]) filetype:bitmap")
  $url = 'https://commons.wikimedia.org/w/api.php?action=query&format=json' +
         '&generator=search&gsrnamespace=6&gsrlimit=15' +
         "&gsrsearch=$query" +
         '&prop=imageinfo&iiprop=url|extmetadata|mime|size&iiurlwidth=1200'
  try {
    $response = Invoke-RestMethod -Uri $url -UserAgent $userAgent
  } catch {
    Write-Warning "FAIL  $id - search failed: $($_.Exception.Message)"
    continue
  }
  if (-not $response.query) {
    Write-Warning "NONE  $id - no results"
    continue
  }

  $pages = $response.query.pages.PSObject.Properties |
    ForEach-Object { $_.Value } |
    Sort-Object { [int]$_.index }

  $chosen = $null
  foreach ($page in $pages) {
    $info = $page.imageinfo[0]
    if ($info.mime -eq 'image/jpeg' -and [int]$info.width -ge 1000) {
      $chosen = $page
      break
    }
  }
  if (-not $chosen) {
    Write-Warning "NONE  $id - no suitable JPEG found"
    continue
  }

  $info = $chosen.imageinfo[0]
  $artist = Remove-Html $info.extmetadata.Artist.value
  $licence = Remove-Html $info.extmetadata.LicenseShortName.value
  try {
    Invoke-WebRequest -Uri $info.thumburl -OutFile $target -UserAgent $userAgent
  } catch {
    Write-Warning "FAIL  $id - download failed: $($_.Exception.Message)"
    continue
  }

  $credits[$id] = "$artist, $licence, via Wikimedia Commons"
  $mdLines += "| $id.jpg | $artist | $licence | $($info.descriptionurl) |"
  Write-Host "OK    $id <- $($chosen.title)"
}

# Write UTF-8 WITHOUT a byte-order mark (Flutter's JSON reader needs this).
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($creditsJsonPath, ($credits | ConvertTo-Json), $utf8NoBom)
[System.IO.File]::WriteAllText($creditsMdPath, ($mdLines -join "`r`n"), $utf8NoBom)

Write-Host ''
Write-Host "Done. Check every photo in $imageDir"
Write-Host 'Then run:  flutter run   (images are bundled as assets)'

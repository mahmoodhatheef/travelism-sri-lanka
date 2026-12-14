# Destination photo credits

One photo per destination is expected in this folder, named exactly as below
(lowercase, .jpg). Until a photo is present, the app shows a sage-green
placeholder, so nothing breaks.

## Easiest way: the download script
From the project folder run:

```powershell
powershell -ExecutionPolicy Bypass -File tools\download_destination_images.ps1
```

It downloads freely licensed photos from Wikimedia Commons, writes
`credits.json` (the app shows each credit on the Destination Details screen)
and `CREDITS_DOWNLOADED.md` (photographer, licence and source link for your
report). **Open every photo and check that it really shows the place.**

## Manual alternative
Use only freely licensed photos (Wikimedia Commons CC BY / CC BY-SA, Unsplash,
Pexels), about 1200 px wide and under ~300 KB, and add a line to
`credits.json`, e.g. `{"ella": "Jane Doe, CC BY-SA 4.0, via Wikimedia Commons"}`.

| File name | Destination |
|---|---|
| sigiriya.jpg | Sigiriya |
| kandy.jpg | Kandy |
| ella.jpg | Ella |
| galle_fort.jpg | Galle Fort |
| mirissa.jpg | Mirissa |
| nuwara_eliya.jpg | Nuwara Eliya |
| yala.jpg | Yala National Park |
| trincomalee.jpg | Trincomalee |
| meemure.jpg | Meemure |
| riverston.jpg | Riverston |
| kalpitiya.jpg | Kalpitiya |
| ritigala.jpg | Ritigala |
| liptons_seat.jpg | Lipton's Seat |
| delft_island.jpg | Delft Island |

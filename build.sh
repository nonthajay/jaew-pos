#!/bin/sh
# สร้างโฟลเดอร์ docs/ สำหรับขึ้นเว็บ (GitHub Pages) และติดตั้งเป็นแอปได้ (PWA)
# index.html ต้นฉบับเขียนแบบ artifact (ไม่มีหัว html) จึงต้องห่อก่อน
set -e
cd "$(dirname "$0")"
BUILD=$(date +%Y%m%d%H%M%S)
SWREG='<script>if("serviceWorker" in navigator){navigator.serviceWorker.register("sw.js")}</script>'
mkdir -p docs/icons
{
  printf '<!doctype html>\n<html lang="th"><head><meta charset="utf-8">\n'
  printf '<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">\n'
  printf '<meta name="theme-color" content="#c4321d">\n'
  printf '<link rel="manifest" href="manifest.webmanifest">\n'
  printf '<link rel="icon" href="icons/icon-192.png">\n'
  printf '<link rel="apple-touch-icon" href="icons/apple-touch-icon.png">\n'
  printf '<style>:root{color-scheme:light;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}body{margin:0;font:14px system-ui}img{max-width:100%%}[hidden]{display:none!important}</style>\n'
  printf '</head><body>\n'
  cat index.html
  printf '\n%s\n</body></html>\n' "$SWREG"
} > docs/index.html
sed -e 's#</head>#<meta name="theme-color" content="\#c4321d">\n<link rel="manifest" href="manifest-owner.webmanifest">\n<link rel="icon" href="icons/icon-192.png">\n<link rel="apple-touch-icon" href="icons/apple-touch-icon.png">\n</head>#' \
    -e "s#</body>#$SWREG\n</body>#" owner.html > docs/owner.html
sed "s/__BUILD__/$BUILD/" sw.js > docs/sw.js
cp supabase-config.js manifest.webmanifest manifest-owner.webmanifest docs/
cp icons/*.png docs/icons/
echo "built docs/ ($BUILD): $(ls docs | tr '\n' ' ')"

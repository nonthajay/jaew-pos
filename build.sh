#!/bin/sh
# สร้างโฟลเดอร์ docs/ สำหรับขึ้นเว็บ (GitHub Pages หรือโฮสต์ static อื่น)
# index.html ต้นฉบับเขียนแบบ artifact (ไม่มีหัว html) จึงต้องห่อก่อน
set -e
cd "$(dirname "$0")"
mkdir -p docs
{
  printf '<!doctype html>\n<html lang="th"><head><meta charset="utf-8">\n'
  printf '<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">\n'
  printf '<meta name="theme-color" content="#c4321d">\n'
  printf '<style>:root{color-scheme:light;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}body{margin:0;font:14px system-ui}img{max-width:100%%}[hidden]{display:none!important}</style>\n'
  printf '</head><body>\n'
  cat index.html
  printf '\n</body></html>\n'
} > docs/index.html
cp owner.html supabase-config.js docs/
echo "built docs/: $(ls docs | tr '\n' ' ')"

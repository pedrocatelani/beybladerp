#!/usr/bin/env bash
# Gera os PNGs de assets/brand a partir dos HTML desta pasta (Chrome headless).
set -e
cd "$(dirname "$0")"
CHROME="${CHROME:-/c/Program Files/Google/Chrome/Application/chrome.exe}"
OUT="$(cd ../../assets/brand && pwd -W)"
for spec in icon_foreground:1024x1024 icon:1024x1024 splash:1152x1152 logo_light:500x600 logo_dark:500x600; do
  name="${spec%%:*}"; size="${spec##*:}"
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --default-background-color=00000000 --virtual-time-budget=8000 \
    --window-size="${size/x/,}" --screenshot="$OUT/$name.png" "file:///$(pwd -W)/$name.html"
done

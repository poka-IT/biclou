#!/usr/bin/env bash
# Lossy-but-invisible compression of the generated brand PNGs.
# pngquant keeps 90-100 quality (gradients stay smooth), oxipng then
# recompresses losslessly and strips metadata. Run from the repository root
# after tool/brand/make_icons.py.
set -euo pipefail

files=(
  assets/brand/logo.png
  assets/brand/store/*.png
  android/app/src/main/res/mipmap-*/*.png
  android/app/src/main/res/drawable-*/*.png
  ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png
  ios/Runner/Assets.xcassets/LaunchImage.imageset/*.png
)

before=$(cat "${files[@]}" | wc -c)
for f in "${files[@]}"; do
  # The App Store refuses an icon with an alpha channel: keep those lossless.
  case "$f" in
    *AppIcon.appiconset/*|*store/icon_1024.png) ;;
    *) pngquant --quality=90-100 --speed 1 --skip-if-larger --force --ext .png "$f" || true ;;
  esac
  oxipng -o 4 --strip safe --quiet "$f"
done
after=$(cat "${files[@]}" | wc -c)
echo "brand PNGs: $before -> $after bytes"

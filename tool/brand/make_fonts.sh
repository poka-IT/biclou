#!/usr/bin/env bash
# Build the static, subset font files bundled in assets/fonts from the
# Google Fonts variable masters (OFL).
#
# Usage: bash tool/brand/make_fonts.sh <dir holding Inter.ttf and Bricolage.ttf>
#   Inter.ttf     = ofl/inter/Inter[opsz,wght].ttf
#   Bricolage.ttf = ofl/bricolagegrotesque/BricolageGrotesque[opsz,wdth,wght].ttf
# Requires fontTools (python3 -m fontTools).
set -euo pipefail

src=$1
out=assets/fonts
py=${PYTHON:-python3}
mkdir -p "$out"
work=$(mktemp -d)

# Latin, Latin extended, combining marks, punctuation, currency, arrows, math minus.
unicodes="U+0000-024F,U+0300-036F,U+1E00-1EFF,U+2000-206F,U+20A0-20CF,U+2100-214F,U+2190-21FF,U+2212,U+2215,U+2248,U+2260,U+2264-2265,U+FB00-FB06"

instance() { # <master> <out name> <axis=value>...
  local master=$1 name=$2
  shift 2
  "$py" -I -m fontTools.varLib.instancer "$master" "$@" -o "$work/$name.ttf" -q
  "$py" -I -m fontTools.subset "$work/$name.ttf" --unicodes="$unicodes" \
    --layout-features='*' --name-IDs='*' --notdef-outline --output-file="$out/$name.ttf"
}

for w in 400 500 600 700; do
  instance "$src/Inter.ttf" "Inter-$w" "wght=$w" "opsz=14"
done
for w in 600 700 800; do
  instance "$src/Bricolage.ttf" "BricolageGrotesque-$w" "wght=$w" "opsz=28" "wdth=100"
done
rm -rf "$work"
ls -la "$out"

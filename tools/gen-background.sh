#!/bin/bash
# Draws the theme's still background: a dot grid on the dark panel colour,
# lightly grained, with a few thin rules and geometric marks. The moving lines
# and marks are drawn over them by the nier.core plugin.
# Usage: gen-background.sh [output-directory]
set -euo pipefail

out="${1:-$(dirname "$(readlink -f "$0")")/../theme/nier-automata/backgrounds}"
mkdir -p "$out"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

W=3840 H=2160 G=64          # G is the grid pitch
mid='#262520' dark='#141311' dot='#4e4b42' line='#dad4bb' accent='#cd664d'

# One grid cell: a small square dot in its corner, and a larger cell four
# pitches wide that carries a brighter dot, so the grid reads at two scales.
magick -size ${G}x${G} xc:none -fill "$dot" -draw "rectangle 0,0 2,2" "$work/cell.png"
magick -size $((G * 4))x$((G * 4)) xc:none -fill '#6b6759' -draw "rectangle 0,0 3,3" "$work/cell4.png"

# A small tile of grain, repeated over the still. At this strength the repeat
# cannot be seen, and a tile keeps the files far smaller than fresh noise.
magick -size 128x128 xc:gray50 -depth 16 -attenuate 0.12 +noise Gaussian -colorspace Gray "$work/grain.png"

base() {
  # Flat across the middle and darker towards the corners. The falloff is
  # worked out at 16 bits and broken up by the grain before it is cut to 8,
  # so it does not show as bands, least of all blurred behind the lock screen.
  magick -size ${W}x${H} -depth 16 radial-gradient:white-black \
    -sigmoidal-contrast 5x35% +level-colors "$dark","$mid" \
    \( -size ${W}x${H} tile:"$work/grain.png" \) \
    -compose Overlay -composite -compose over \
    \( -size ${W}x${H} tile:"$work/cell.png" \) -composite \
    \( -size ${W}x${H} tile:"$work/cell4.png" \) -composite \
    "$1"
}

# A corner bracket with its inside angle at x,y. sx and sy give the direction
# its arms point in.
bracket() {
  local x=$1 y=$2 sx=$3 sy=$4 len=${5:-96}
  echo "line $x,$y $((x + sx * len)),$y line $x,$y $x,$((y + sy * len))"
}

# A ruler: a baseline with a tick every half pitch, a taller one every fourth.
ruler() {
  local x=$1 y=$2 count=$3 i h out
  out="line $x,$y $((x + count * G / 2)),$y"
  for ((i = 0; i <= count; i++)); do
    h=10; ((i % 4 == 0)) && h=22
    out+=" line $((x + i * G / 2)),$y $((x + i * G / 2)),$((y - h))"
  done
  echo "$out"
}

# An ornament strip, as along the game's menu headings: small squares at half
# a pitch, every fourth one a short dash. x,y is its top left corner.
ornament() {
  local x=$1 y=$2 count=$3 i x0 out=""
  for ((i = 0; i < count; i++)); do
    x0=$((x + i * G / 2))
    if ((i % 4 == 0)); then
      out+=" rectangle $x0,$((y + 2)) $((x0 + 20)),$((y + 3))"
    else
      out+=" rectangle $x0,$y $((x0 + 5)),$((y + 5))"
    fi
  done
  echo "$out"
}

base "$work/base.png"

# The YoRHa logo in the line colour, at a given width. It is a white-on-black
# mask in assets/; it is Square Enix's mark, traced from a fan wallpaper, and
# is here for personal use. Without the file, the still is drawn without it.
logo="$(dirname "$(readlink -f "$0")")/../assets/yorha-logo-mask.png"
logo_layer() {
  local w=$1 h=$(($1 * 702 / 1600))
  magick -size ${w}x${h} xc:"$line" \( "$logo" -resize ${w}x${h}! -evaluate multiply 0.6 \) \
    -alpha off -compose CopyOpacity -composite "$2"
}

# The grid with a large mark off-centre: two concentric circles, a cross
# through them, and a column of squares, like a targeting reticle at rest.
# The logo sits to its left, on the same centre line.
cx=2752 cy=1088
with_logo=()
if [[ -r $logo ]]; then
  logo_layer 960 "$work/logo3.png"
  with_logo=("$work/logo3.png" -geometry +620+$((cy - 210)) -compose over -composite)
fi
magick "$work/base.png" \
  -fill none -stroke "$line" -strokewidth 2 \
  -draw "stroke-opacity 0.22 circle $cx,$cy $((cx + 448)),$cy" \
  -draw "stroke-opacity 0.38 circle $cx,$cy $((cx + 320)),$cy" \
  -draw "stroke-opacity 0.20 line $((cx - 640)),$cy $((cx + 640)),$cy line $cx,$((cy - 640)) $cx,$((cy + 640))" \
  -draw "stroke-opacity 0.60 $(bracket $((cx - 352)) $((cy - 352)) 1 1 64) $(bracket $((cx + 352)) $((cy - 352)) -1 1 64) $(bracket $((cx - 352)) $((cy + 352)) 1 -1 64) $(bracket $((cx + 352)) $((cy + 352)) -1 -1 64)" \
  -draw "stroke-opacity 0.30 line 192,1920 3648,1920" \
  -draw "stroke-opacity 0.12 line 192,1908 3648,1908" \
  -draw "stroke-opacity 0.40 $(ruler 192 1876 16)" \
  -draw "stroke-opacity 0.50 rectangle 256,384 320,448 rectangle 256,512 320,576 rectangle 256,640 320,704" \
  -stroke none -fill "$line" \
  -draw "fill-opacity 0.55 rectangle 272,400 304,432" \
  -draw "fill-opacity 0.70 rectangle $((cx - 6)),$((cy - 6)) $((cx + 6)),$((cy + 6))" \
  -draw "fill-opacity 0.42 $(ornament 2304 1884 40)" \
  -fill "$accent" -draw "fill-opacity 0.9 rectangle 272,656 304,688" \
  "${with_logo[@]}" \
  -depth 8 "$out/3-grid-marks.png"

echo "Wrote $out/3-grid-marks.png"

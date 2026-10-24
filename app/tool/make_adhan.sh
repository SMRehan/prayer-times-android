#!/bin/sh
# Turns a full adhan recording into the two files the app plays, in res/raw:
#   adhan_full.ogg      the whole call to prayer
#   adhan_takbeer.ogg   only the takbeer (the opening Allahu Akbar), cut from START to END
#
# Usage: tool/make_adhan.sh <full-adhan.(mp3|ogg|m4a|wav)> <takbeer-start> <takbeer-end>
#   times in seconds or mm:ss, e.g. tool/make_adhan.sh ~/adhan.mp3 0 14.5
# Only use a recording you are licensed to ship (see docs/build/adhan-audio.md).
set -eu
if [ "$#" -ne 3 ]; then
  sed -n '2,9p' "$0"
  exit 2
fi
in="$1"; start="$2"; end="$3"
out="$(cd "$(dirname "$0")/.." && pwd)/android/app/src/main/res/raw"
mkdir -p "$out"
ffmpeg -y -loglevel error -i "$in" -vn -ac 1 -ar 48000 -c:a libopus -b:a 48k "$out/adhan_full.ogg"
ffmpeg -y -loglevel error -i "$in" -ss "$start" -to "$end" -vn -ac 1 -ar 48000 \
  -af "afade=t=out:st=$(awk "BEGIN{print ($end)-($start)-0.4}"):d=0.4" -c:a libopus -b:a 48k "$out/adhan_takbeer.ogg"
ls -la "$out"

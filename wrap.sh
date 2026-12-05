#!/bin/sh
# VCEEncC wrapper for AMD Radeon RX 570 (Polaris).
# 1) Force the VAAPI backend: AMF is unavailable on this card/driver
#    (VCEEncC --check-hw fails and KonomiTV refuses to start).
# 2) Anamorphic outputs (e.g. 1440x1080 with --dar 16:9) are scaled to
#    square pixels (1920x1080): the web player ignores SAR and would
#    otherwise display the picture squeezed to 4:3.
REAL=/code/server/thirdparty/VCEEncC/VCEEncC-real.elf
DAR=""; RES=""; prev=""
for a in "$@"; do
  case "$prev" in
    --dar) DAR="$a" ;;
    --output-res) RES="$a" ;;
  esac
  prev="$a"
done
NEWRES="$RES"
if [ "$DAR" = "16:9" ] && [ -n "$RES" ]; then
  W="${RES%x*}"; H="${RES#*x}"
  TW=$(( (H * 16 / 9 + 1) / 2 * 2 ))
  if [ "$W" != "$TW" ]; then NEWRES="${TW}x${H}"; fi
fi
if [ "$NEWRES" != "$RES" ]; then
  n=$#; i=0; prev=""
  while [ $i -lt $n ]; do
    a="$1"; shift
    if [ "$prev" = "--output-res" ]; then a="$NEWRES"; fi
    prev="$a"
    set -- "$@" "$a"
    i=$((i + 1))
  done
fi
exec "$REAL" --backend vaapi "$@"

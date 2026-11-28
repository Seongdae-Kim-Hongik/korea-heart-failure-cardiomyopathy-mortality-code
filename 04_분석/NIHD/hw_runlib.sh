#!/bin/bash
# Part of the public analysis code for mortality from other heart disease (I26-I51) in Korean districts, 2011-2024 (MIT licence). Inputs are read from environment variables; see README.md.
: "${HW_HO:?HW_HO 없음 — source ./env.sh first}"
HW_RSLOT_DIR="${HW_RSLOT_DIR:-${TMPDIR:-.}/rslots_${HW_HO}}"
hw_cap(){ local c f="${HW_RSLOT_CAP_FILE:-${HW_ROOT:-.}/02_분석/rslot_cap}"
  if [ -f "$f" ]; then c=$(tr -dc '0-9' < "$f"); fi
  [ -n "$c" ] || c="${HW_RSLOT_CAP:-${SK_RSLOTS:-3}}"; echo "$c"; }
hw_slots(){ local n=0 s; for s in "$HW_RSLOT_DIR"/s*; do [ -d "$s" ] && n=$((n+1)); done; echo "$n"; }
wl(){ local cap n l mx="${HW_LOAD_MAX:-30}"
  while :; do
    cap=$(hw_cap); n=$(hw_slots); l=$(sysctl -n vm.loadavg 2>/dev/null | awk '{print $2}'); [ -n "$l" ] || l=$(awk '{print $1}' /proc/loadavg 2>/dev/null || echo 0)
    if [ "$n" -lt "$cap" ] && awk -v l="$l" -v m="$mx" 'BEGIN{exit !(l<=m)}'; then return 0; fi
    echo "[wait] $(date '+%T') 슬롯 $n/$cap · load1 $l (상한 $mx)"; sleep "${HW_WL_SLEEP:-30}"
  done; }
hw_years(){ local y="${HW_YEARS:-2011-2024}"
  [[ "$y" =~ ^(20[0-9]{2})-(20[0-9]{2})$ ]] || { echo "HW_YEARS 형식 YYYY-YYYY: $y" >&2; return 2; }
  export HW_YEARS="$y" HW_Y0="${BASH_REMATCH[1]}" HW_Y1="${BASH_REMATCH[2]}"; }
hw_wait_s7(){ local f="$1/S7_multiverse_summary.csv" pid="${2:-}"
  while [ ! -s "$f" ]; do
    if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null && [ ! -s "$f" ]; then echo "S7 요약 없음·병합 프로세스 끝남: $f" >&2; return 1; fi
    sleep 20; done; }
hw_years || return 2 2>/dev/null || exit 2

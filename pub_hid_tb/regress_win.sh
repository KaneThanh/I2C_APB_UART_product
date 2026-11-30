#!/bin/bash
# regress_win.sh — thay cho `make regress` trên máy Windows không có make (Git Bash + Questa FSE 25.1).
# Cách dùng: bash regress_win.sh [suite] [seed] [out_dir] [rtl...]
#   suite: public | hidden | all, mặc định hidden;  seed mặc định 1;  out_dir mặc định run_win;  rtl mặc định ../src/*.v
#   out_dir và rtl tính theo thư mục đang đứng khi truyền vào.
# Biến môi trường: QUESTA_BIN, VSIM_OPTS (mặc định -nocvg vì license Starter không có covergroup).
# Kết quả: <out_dir>/res_<seed>/summary.csv và <out_dir>/res_<seed>/<mã>/sim.log. Logic PASS/FAIL giống Makefile.
HERE=$(cd "$(dirname "$0")" && pwd)
Q=${QUESTA_BIN:-/d/Questa25.1/qts25/questa_fse/win64}
VSIM_OPTS=${VSIM_OPTS--nocvg}
SUITE=${1:-hidden}; SEED=${2:-1}; LIB=${3:-$HERE/run_win}; if [ $# -ge 3 ]; then shift 3; else shift $#; fi
[ -f "$HERE/suites/$SUITE.txt" ] || { echo "không có suite $SUITE"; exit 2; }
case $SUITE in public) FILES_F=files.f ;; *) FILES_F=files_hidden.f ;; esac
RTL=()
if [ $# -gt 0 ]; then
  for f in "$@"; do RTL+=("$(cd "$(dirname "$f")" && pwd)/$(basename "$f")"); done
else
  RTL=("$HERE"/../src/*.v)
fi
mkdir -p "$LIB" || exit 2
LIB=$(cd "$LIB" && pwd)
cd "$HERE" || exit 2
rm -rf "$LIB/work" && "$Q/vlib" "$LIB/work" > /dev/null || exit 2
LC_ALL=C "$Q/vlog" -sv -mfcu -lint -quiet -work "$LIB/work" -f $FILES_F "${RTL[@]}" > "$LIB/vlog.log" 2>&1
if [ $? -ne 0 ] || grep -qE "^\*\* (Warning|Error)" "$LIB/vlog.log"; then grep -E "^\*\* (Warning|Error)" "$LIB/vlog.log" | head; exit 1; fi
OUT=$LIB/res_$SEED; mkdir -p "$OUT"
echo "test,seed,checks,errors,result,seconds" > "$OUT/summary.csv"
np=0; nf=0
for t in $(grep -vE '^\s*(#|$)' "suites/$SUITE.txt" | tr -d '\r'); do
  d=$OUT/$t; mkdir -p "$d"; echo 2 > "$d/sim.status"; ts=$(date +%s)
  (cd "$d" && LC_ALL=C "$Q/vsim" -c -quiet -suppress 2685,2718 $VSIM_OPTS -lib ../../work tb_top +TEST=$t +SEED=$SEED \
     -do "onfinish stop; run -all; quit -code [exec cat sim.status]" > sim.log 2>&1)
  rc=$?; sec=$(( $(date +%s) - ts ))
  ce=$(sed -nE 's/^# (PASS|FAIL) [^ ]+ checks=([0-9]+) errors=([0-9]+).*/\2,\3/p' "$d/sim.log" | tail -1); [ -n "$ce" ] || ce=","
  if [ $rc -eq 0 ] && grep -qE "^# PASS $t( |$)" "$d/sim.log" && ! grep -qE "^# (\*\* (Error|Fatal)|FAIL)" "$d/sim.log"; then
    res=PASS; np=$((np+1)); else res=FAIL; nf=$((nf+1)); fi
  echo "$t,$SEED,$ce,$res,$sec" >> "$OUT/summary.csv"
  printf "%-7s %-4s %4ss\n" "$t" "$res" "$sec"
done
echo "TOTAL PASS=$np FAIL=$nf -> $OUT/summary.csv"
[ $nf -eq 0 ]

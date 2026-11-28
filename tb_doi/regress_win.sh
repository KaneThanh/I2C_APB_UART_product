#!/bin/bash
# regress_win.sh — thay cho `make regress` trên máy Windows không có make (Git Bash + QuestaSim 10.7c).
# Cách dùng (chạy từ doi-tests/): bash regress_win.sh <suite> [seed] [out_dir] [rtl...]
#   suite: public | doi | doi_g1 … doi_g7 | all;  seed mặc định 1;  out_dir mặc định run_win;  rtl mặc định ../rtl/*.v (trong repo) hoặc ../APB_UART_Git/i2c-apb-uart/rtl/*.v (workspace)
# Kết quả: <out_dir>/res_<seed>/summary.csv và <out_dir>/res_<seed>/<mã>/sim.log. Logic PASS/FAIL giống Makefile.
Q=${QUESTA_BIN:-/c/questasim64_10.7c/win64}
SUITE=${1:-doi}; SEED=${2:-1}; LIB=${3:-run_win}; if [ $# -ge 3 ]; then shift 3; else shift $#; fi
if [ -d ../rtl ]; then DEF_RTL=../rtl; else DEF_RTL=../APB_UART_Git/i2c-apb-uart/rtl; fi   # repo: ../rtl; workspace: bản clone
RTL=${*:-$(ls $DEF_RTL/*.v)}
mkdir -p "$LIB" && rm -rf "$LIB/work" && "$Q/vlib" "$LIB/work" > /dev/null
LC_ALL=C "$Q/vlog" -sv -mfcu -lint -quiet -work "$LIB/work" -f files.f $RTL > "$LIB/vlog.log" 2>&1
if [ $? -ne 0 ] || grep -qE "^\*\* (Warning|Error)" "$LIB/vlog.log"; then grep -E "^\*\* (Warning|Error)" "$LIB/vlog.log" | head; exit 1; fi
OUT=$LIB/res_$SEED; mkdir -p "$OUT"
echo "test,seed,checks,errors,result,seconds" > "$OUT/summary.csv"
np=0; nf=0
for t in $(grep -vE '^\s*(#|$)' "suites/$SUITE.txt" | tr -d '\r'); do
  d=$OUT/$t; mkdir -p "$d"; echo 2 > "$d/sim.status"; ts=$(date +%s)
  (cd "$d" && LC_ALL=C "$Q/vsim" -c -quiet -suppress 2685,2718 -lib ../../work tb_top +TEST=$t +SEED=$SEED \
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

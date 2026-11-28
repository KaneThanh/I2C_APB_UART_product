#!/bin/bash
# run1.sh <libdir> <outdir> <test> <seed>
W=$1; O=$2; t=$3; s=$4
d=$O/${t}_$s; rm -rf $d; mkdir -p $d; cd $d; echo 2 > sim.status
st=$(date +%s)
timeout 3600 xrun -R -64bit -q -xmlibdirname $W/xcelium.d +TEST=$t +SEED=$s -svseed $s > sim.log 2>&1
line=$(grep -E "^(PASS|FAIL) $t " sim.log | tail -1)
ce=$(echo "$line" | sed -nE 's/^(PASS|FAIL) [^ ]+ checks=([0-9]+) errors=([0-9]+).*/\2,\3/p'); [ -n "$ce" ] || ce=","
if [ "$(cat sim.status)" = 0 ] && echo "$line" | grep -q "^PASS" && ! grep -qE "^FAIL|\*E,|\*F," sim.log; then r=PASS; else r=FAIL; fi
echo "$t,$s,$ce,$r,$(( $(date +%s)-st ))"

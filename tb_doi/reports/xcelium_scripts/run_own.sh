#!/bin/bash
W=$1; c=$2; s=$3
t=tb_$(echo $c | tr 'A-Z' 'a-z' | tr '.-' '__')
d=$W/out/${c}_$s; rm -rf $d; mkdir -p $d; cd $d; st=$(date +%s)
timeout 3600 xrun -R -64bit -q -xmlibdirname $W/xcelium.d -snapshot $t -svseed $s > sim.log 2>&1; rc=$?
n=$(grep -cE "^\s*PASS $c\s*$" sim.log)
if [ $rc = 0 ] && [ "$n" = 1 ] && ! grep -qE "FAIL|\*E,|\*F,|Assertion .* failed|ERROR" sim.log; then r=PASS; else r=FAIL; fi
echo "$c,$s,$r,$(( $(date +%s)-st ))"

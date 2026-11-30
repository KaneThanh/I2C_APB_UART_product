#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
venv=${VIRTUAL_ENV:-/tmp/claude-1007/-home-xthanh-k68-Workspace-i2c-apb-uart/9968020a-bf4d-4aef-baa1-2d542876b168/scratchpad/venv}
export PATH="$venv/bin:/usr/bin:/bin"
unset PYTHONHOME COCOTB_TESTCASE COCOTB_TEST_FILTER
seeds=(1 7 2026 12345 424242)
pids=()
for seed in "${seeds[@]}"; do
    dir="results/$seed"
    mkdir -p "$dir"
    (
        echo "Running public suite with RANDOM_SEED=$seed"
        rc=0
        make RANDOM_SEED="$seed" SIM_BUILD="$dir/sim_build" COCOTB_RESULTS_FILE="$dir/results.xml" >"$dir/run.log" 2>&1 || rc=$?
        python -m cocotb_tools.check_results "$dir/results.xml" >>"$dir/run.log" 2>&1 || rc=$?
        exit "$rc"
    ) &
    pids+=("$!")
done
rc=0
for pid in "${pids[@]}"; do
    wait "$pid" || rc=1
done
python summarize.py "${seeds[@]}" || rc=1
exit "$rc"

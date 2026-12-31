#!/usr/bin/env bash
# Usage: bash run.sh   (needs Icarus Verilog: iverilog and vvp)
set -u
cd "$(dirname "$0")"
mkdir -p results build

iverilog -g2012 -Wall -o build/sim.vvp rtl/controller.v tb/tb_controller.v || exit 1
vvp -n build/sim.vvp > results/simulation.log 2>&1
good=$?
cat results/simulation.log

# Negative check: the testbench must FAIL against a deliberately wrong design
iverilog -g2012 -Wall -o build/faulty.vvp tb/controller_faulty.v tb/tb_controller.v || exit 1
vvp -n build/faulty.vvp +NOWRITE > results/fault-injection.log 2>&1
bad=$?

if [ $good -eq 0 ] && [ $bad -ne 0 ]; then
    echo "OK: real design passed, faulty design was caught"
else
    echo "PROBLEM: real design exit=$good, faulty design exit=$bad"; exit 1
fi

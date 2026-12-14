#!/bin/bash
# ----------------------------------------------------------------------------
# run_sim.sh
# Random simulation of the arbiter, the control group for the formal results.
#
# Run from this directory (sim):
#     bash run_sim.sh            all three parts
#     bash run_sim.sh A          one part (A, B or C)
#
#   Part A  original design, five seeds in each stimulus mode, and the depth
#           of the first timeout for three thresholds
#   Part B  fixed design, the same checks must stay silent
#   Part C  every injected bug (mutant) in the two stimulus modes that respect
#           the environment assumptions. Mutant 7 is the original design.
#
# The simulator is found automatically: xrun, irun, vcs, vsim or iverilog.
# vsim is ModelSim or Questa.
# Set SIM to force one of them, for example   SIM=vsim bash run_sim.sh A
# Set CYCLES to change the length of one run (default 200000).
#
# Output
#   ../results/sim/<name>.log     full output of each run
#   ../results/sim_summary.txt    one SUMMARY line for each run
#   ../results/sim_scenarios.txt  the scenario table of each run of part A
# ----------------------------------------------------------------------------
set -u
cd "$(dirname "$0")"

PART=${1:-ALL}
CYCLES=${CYCLES:-200000}
SRC="arb_tb.sv ../rtl/arb.sv ../rtl/arb_ref.sv"
OUT=../results/sim
WORK=work_sim
mkdir -p "$OUT" "$WORK"

if [ -z "${SIM:-}" ]; then
    for s in xrun irun vcs vsim iverilog; do
        if command -v "$s" >/dev/null 2>&1; then SIM=$s; break; fi
    done
fi
if [ -z "${SIM:-}" ]; then
    echo "run_sim.sh: no simulator found (xrun, irun, vcs, vsim, iverilog)"
    exit 1
fi
echo "run_sim.sh: simulator $SIM, $CYCLES cycles for each run"

FIX=0
MUT=0

# build <fix> <mut>   compile the testbench for one design variant
build() {
    FIX=$1; MUT=$2
    local defs="+define+ARB_NO_SVA +define+TB_FIX_RR=$FIX +define+TB_MUT=$MUT"
    case $SIM in
        xrun|irun)
            ;;                       # compiled together with the run
        vcs)
            ( cd "$WORK" && vcs -sverilog -q $defs \
                ../arb_tb.sv ../../rtl/arb.sv ../../rtl/arb_ref.sv \
                -o simv_${FIX}_${MUT} > build_${FIX}_${MUT}.log 2>&1 ) \
                || echo "run_sim.sh: build failed, see $WORK/build_${FIX}_${MUT}.log"
            ;;
        vsim)
            ( cd "$WORK" && rm -rf lib_${FIX}_${MUT} && vlib lib_${FIX}_${MUT} \
                && vlog -sv -quiet -work lib_${FIX}_${MUT} $defs \
                ../arb_tb.sv ../../rtl/arb.sv ../../rtl/arb_ref.sv \
                > build_${FIX}_${MUT}.log 2>&1 ) \
                || echo "run_sim.sh: build failed, see $WORK/build_${FIX}_${MUT}.log"
            ;;
        iverilog)
            iverilog -g2012 -DARB_NO_SVA -DTB_FIX_RR=$FIX -DTB_MUT=$MUT \
                -o "$WORK/tb_${FIX}_${MUT}.vvp" $SRC \
                || echo "run_sim.sh: build failed"
            ;;
    esac
}

# run <name> <mode> <seed> <thr>   one simulation of the variant built last
run() {
    local name=$1 mode=$2 seed=$3 thr=$4
    local args="+MODE=$mode +SEED=$seed +THR=$thr +CYCLES=$CYCLES"
    local log="$OUT/$name.log"
    case $SIM in
        xrun|irun)
            $SIM -sv -q +define+ARB_NO_SVA +define+TB_FIX_RR=$FIX \
                +define+TB_MUT=$MUT $SRC $args > "$log" 2>&1
            ;;
        vcs)
            "$WORK/simv_${FIX}_${MUT}" $args > "$log" 2>&1
            ;;
        vsim)
            ( cd "$WORK" && vsim -c -quiet -lib lib_${FIX}_${MUT} arb_tb $args \
                -do "run -all; quit -f" ) > "$log" 2>&1
            ;;
        iverilog)
            vvp -n "$WORK/tb_${FIX}_${MUT}.vvp" $args > "$log" 2>&1
            ;;
    esac
    # ModelSim and Questa put "# " in front of every line that the design
    # prints. Remove it so that all simulators give the same log format.
    if [ "$SIM" = vsim ]; then
        sed -i 's/^# \{0,1\}//' "$log"
    fi
    if grep -q "^SUMMARY" "$log"; then
        grep "^SUMMARY" "$log" | sed "s/^SUMMARY/$name/" >> ../results/sim_summary.txt
        echo "  $name  $(grep '^SUMMARY' "$log" | sed 's/.*first_fail/first_fail/')"
    else
        echo "$name  NO RESULT, see $log" >> ../results/sim_summary.txt
        echo "  $name  NO RESULT, see $log"
    fi
}

# first line of the summary: which simulator produced the numbers
case $SIM in
    iverilog)  SIMVER=$(iverilog -V 2>/dev/null | head -1) ;;
    xrun|irun) SIMVER=$($SIM -version 2>/dev/null | head -1) ;;
    vsim)      SIMVER=$(vsim -version 2>/dev/null | head -1) ;;
    *)         SIMVER=$SIM ;;
esac
echo "simulator: ${SIMVER:-$SIM}   cycles for each run: $CYCLES" > ../results/sim_summary.txt

# ---------------------------------------------------------------- part A
if [ "$PART" = ALL ] || [ "$PART" = A ]; then
    echo "Part A  original design"
    : > ../results/sim_scenarios.txt
    build 0 0
    for mode in 0 1 2; do
        for seed in 1 2 3 4 5; do
            run A_orig_mode${mode}_seed${seed} $mode $seed 16
            sed -n '/^arb_tb/,/^ Checks/p' "$OUT/A_orig_mode${mode}_seed${seed}.log" \
                | grep -v "^ Checks" >> ../results/sim_scenarios.txt
        done
    done
    for thr in 64 1000 16383; do
        CYCLES_KEEP=$CYCLES
        CYCLES=$((thr + 100))
        run A_orig_depth_thr${thr} 3 1 $thr
        sed -n '/^arb_tb/,/^ Checks/p' "$OUT/A_orig_depth_thr${thr}.log" \
            | grep -v "^ Checks" >> ../results/sim_scenarios.txt
        CYCLES=$CYCLES_KEEP
    done
fi

# ---------------------------------------------------------------- part B
if [ "$PART" = ALL ] || [ "$PART" = B ]; then
    echo "Part B  fixed design"
    build 1 0
    for seed in 1 2 3 4 5; do
        run B_fixed_mode0_seed${seed} 0 $seed 16
        run B_fixed_mode4_seed${seed} 4 $seed 3
        run B_fixed_mode2_seed${seed} 2 $seed 16
    done
fi

# ---------------------------------------------------------------- part C
if [ "$PART" = ALL ] || [ "$PART" = C ]; then
    echo "Part C  mutants"
    for m in 1 2 3 4 5 6 7 8 9 10 11 12 13; do
        if [ "$m" = 7 ]; then build 0 0; else build 1 "$m"; fi
        run C_mut${m}_typical 0 1 16
        run C_mut${m}_busy    4 1 3
    done
fi

echo "run_sim.sh: wrote ../results/sim_summary.txt"

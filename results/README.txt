Reports written by the scripts are stored here.

This file lists which script writes which report. A letter in angle brackets,
such as <N>, stands for a number in the file name.


Formal reports

A formal run writes two files with the same name. The .rpt file is the full
result table of JasperGold. The .csv file holds the same results with one
property in each line. A loop script also writes one .txt file with one line
for each run.

  Report name             Script                  Design and setup
  ----------------------  ----------------------  ---------------------------------------------
  t1_B_no_assume          t1_B_no_assume.tcl      original, no assumptions
  t1_E_with_assume        t1_E_with_assume.tcl    original, with assumptions
  t1_I_fixed              t1_I_fixed.tcl          fixed, with assumptions
  t2_B_orig_vs_fixed      t2_B_orig_vs_fixed.tcl  original against fixed
  t2_C_overconstrain_1    t2_C_overconstrain.tcl  original against fixed, OVER 1
  t3_live_fix<F>_fair<L>  t3_live_all.tcl         liveness, FIX <F> is 0 or 1, FAIR <L> is 0 to 4
  t3_live_all.txt         t3_live_all.tcl         one line for each FIX and FAIR
  t3_depth_thr64          t3_depth.tcl            original, threshold fixed at 64
  t4_mutants_base_m<N>    t4_mutants_base.tcl     mutant <N> is 1 to 12, the 13 assertions of step 2
  t4_mutants_base.txt     t4_mutants_base.tcl     one line for each mutant, KILLED or SURVIVED
  t4_mutants_extra_m<N>   t4_mutants_extra.tcl    mutant <N>, the extended assertion set
  t4_mutants_extra.txt    t4_mutants_extra.tcl    one line for each mutant, KILLED or SURVIVED
  t5_extra_props_fix1     t5_extra_props.tcl      fixed, the extended assertion set

t3_live.tcl writes the same name t3_live_fix<F>_fair<L> for one choice of FIX
and FAIR. In the mutant runs every bug is injected into the fixed design.
Mutant 7 is the original design. A KILLED line names the assertions that fail.

t4_one_mutant.tcl writes t4_one_mutant_m<N>_extra0, the full result table of
mutant <N> with the 13 assertions of step 2. This folder has it for mutants 3
to 6. These four reports and t3_depth_thr64 are from a second run on
2026-12-18.


Simulation output

Written by sim/run_sim.sh. This folder holds part A, the runs of the original
design.

  File                            Content
  ------------------------------  ----------------------------------------------------------
  sim_summary.txt                 the first line names the simulator, then one line for each run
  sim_scenarios.txt               the scenario table of each run
  sim/A_orig_mode<M>_seed<S>.log  full log, mode <M> is 0 to 2, seed <S> is 1 to 5
  sim/A_orig_depth_thr<T>.log     full log, mode 3, threshold <T> is 64, 1000 or 16383

Mode 0 is the typical testbench. Mode 1 is mode 0 with a new threshold now and
then. In mode 2 every input is random in every cycle. In mode 3 only channel 4
requests. In sim_summary.txt, first_fail gives the first cycle with a failed
check for the base checks and the extra checks. 0 means never. The stored
files also have a ref number and three ref lines. They come from an earlier
version of the testbench and are not used.


Names with no report here

The scripts below write the names on the left. This folder has no report with
these names.

  Name                               Script
  ---------------------------------  ----------------------------------
  t2_A_self_equiv                    t2_A_self_equiv.tcl
  t2_C_overconstrain_2               t2_C_overconstrain.tcl with OVER 2
  t3_depth_thr<THR>                  t3_depth.tcl with THR other than 64
  t4_one_mutant_m<MUT>_extra<EXTRA>  t4_one_mutant.tcl, other than mutants 3 to 6 with EXTRA 0
  t5_extra_props_fix0                t5_extra_props.tcl with FIX 0
  sim/B_fixed_mode<M>_seed<S>.log    sim/run_sim.sh, part B
  sim/C_mut<N>_typical.log           sim/run_sim.sh, part C
  sim/C_mut<N>_busy.log              sim/run_sim.sh, part C

# Formal verification of a 5-channel arbiter

CSEE E6863 Formal Verification of Hardware and Software Systems, final project.

Team members are Yunyang Lu, Yubo Wang and Junze Jiang.

This folder holds the source code and the scripts of the project. The design is a 5-channel arbiter. Channels 0 and 1 have strict priority. Channels 2, 3 and 4 share the bus in round-robin order. A counter raises a timeout flag when channel 4 holds the bus for too long. The tool is Cadence JasperGold (FPV app). A small random simulation is used as a control group.

## Folder layout

| Path | Content |
|---|---|
| `rtl/arb.sv` | The arbiter with inline assertions, covers and assumptions. Parameters select the design variant and the property set. |
| `rtl/arb_ref.sv` | Reference model written from the specification text. |
| `rtl/ref_wrapper.sv` | Compares `arb.sv` with the reference model in every cycle. |
| `rtl/two_arb_wrapper.sv` | Compares two copies of `arb.sv` (original and fixed). |
| `jasper/` | JasperGold Tcl scripts. One script for one experiment. |
| `sim/` | Random simulation testbench and its run script. |
| `results/` | Reports written by the scripts. Empty until the scripts are run. |

## Parameters of arb.sv

| Parameter | Meaning |
|---|---|
| `FIX_RR` | 0 is the original design. 1 is the design with the pointer fix. |
| `ASSUME_ENV` | 1 enables the environment assumptions. |
| `SVA_ON` | 0 hides the inline properties (used inside the wrappers). |
| `EXTRA` | 1 adds the assertions that were written after the mutant experiment. |
| `LIVE` | 1 adds one liveness assertion for each channel. |
| `FAIR` | Fairness assumption used with `LIVE`. 0 is none, 4 is the strongest. |
| `MUT` | 0 is no injected bug. 1 to 13 select one injected bug. |

With all parameters at their default value the logic is the same as the earlier arbiter design that this project starts from. See Sources.

## Verification flow

Every property walks the same steps. The script names follow the steps.

| Step | Question | Scripts |
|---|---|---|
| 1 Cover | Can it happen? | `t1_B_no_assume.tcl` |
| 2 Assert | Does it always hold? | `t1_B_no_assume.tcl` |
| 3 Assume or fix | Whose fault is the failure? | `t1_E_with_assume.tcl`, `t1_I_fixed.tcl` |
| 4 Equivalence | What did the fix change? | `t2_A_self_equiv.tcl`, `t2_B_orig_vs_fixed.tcl`, `t2_C_overconstrain.tcl` |
| 5 Liveness | Does it happen in the end? | `t3_live.tcl`, `t3_live_all.tcl`, `t3_depth.tcl` |
| 6 Mutant | Does the property catch its own bug? | `t4_mutants_base.tcl`, `t4_one_mutant.tcl` |
| 7 Claim | What does the proof rest on? | read from the results of steps 1 to 6 |
| 8 Whole set | Does any bug escape all properties? | `t4_mutants_extra.tcl`, `t4_mutants_ref.tcl`, `t5_extra_props.tcl`, `t6_ref_equiv.tcl` |

## How to run the formal scripts

Go to the `jasper` folder. Start one script like this.

```
cd jasper
jg -fpv t1_B_no_assume.tcl -proj jgproject_t1_B
```

Inside an open JasperGold session a script can also be started from the console.

```
source t1_E_with_assume.tcl
```

Every script writes its result table to `results/<name>.rpt` and `results/<name>.csv`. The loop scripts also write one short text file.

| Script | Design | Extra output |
|---|---|---|
| `t1_B_no_assume.tcl` | original, no assumptions | |
| `t1_E_with_assume.tcl` | original, with assumptions | |
| `t1_I_fixed.tcl` | fixed, with assumptions | |
| `t2_A_self_equiv.tcl` | original against original | |
| `t2_B_orig_vs_fixed.tcl` | original against fixed | |
| `t2_C_overconstrain.tcl` | original against fixed, with a too strong assumption | |
| `t3_live.tcl` | one choice of `FIX` and `FAIR`, edit the first lines | |
| `t3_live_all.tcl` | both designs, five fairness levels | `results/t3_live_all.txt` |
| `t3_depth.tcl` | timeout with a fixed threshold, edit `THR` | |
| `t4_mutants_base.tcl` | 13 mutants against the 13 first assertions | `results/t4_mutants_base.txt` |
| `t4_mutants_extra.tcl` | 13 mutants against the extended assertion set | `results/t4_mutants_extra.txt` |
| `t4_mutants_ref.tcl` | 13 mutants against the reference model | `results/t4_mutants_ref.txt` |
| `t4_one_mutant.tcl` | one mutant, to look at its waveform, edit `MUT` | |
| `t5_extra_props.tcl` | extended assertion set on one design, edit `FIX` | |
| `t6_ref_equiv.tcl` | one design against the reference model, edit `FIX` | |

Some scripts have a choice such as `FIX`, `FAIR`, `THR`, `OVER`, `MUT` or `MUT_LIST`. The default is written at the top of the script. Another value can be given in the console before the script is started. The choice is used once and then forgotten.

```
set THR 1024
source t3_depth.tcl
```

`jg_common.tcl` and `mut_loop.tcl` are helper files. They are not run directly.

## How to run the simulation

```
cd sim
bash run_sim.sh
```

The script looks for `xrun`, `irun`, `vcs`, `vsim` or `iverilog`. It writes one line for each run to `results/sim_summary.txt` and the full logs to `results/sim/`. The testbench `arb_tb.sv` holds the same checks as the assertions in procedural form, and it also compares the design with the reference model.

## Injected bugs

| MUT | Change | Aimed at |
|---|---|---|
| 1 | channel 0 does not block the round-robin grant | P1 |
| 2 | channel 1 is checked before channel 0 | P2 |
| 3 | clear does not reset the round-robin pointer | P3 |
| 4 | the counter also counts while channel 3 is granted | P4 |
| 5 | the saturation compare is off by one | P4 |
| 6 | the pointer is reset to 000 | P5 |
| 7 | the original design (pointer follows the registered grant) | P6 |
| 8 | stall masks only its own channel | P8 |
| 9 | channel 4 is granted when nobody requests | no property |
| 10 | after channel 3 the order is 2 before 4 | no property |
| 11 | timeout is raised only while channel 4 holds the grant | no property |
| 12 | the pointer is not updated after a grant to channel 4 | no property |
| 13 | after channel 2, with channel 3 idle, the order is 2 before 4 | no property |

## Status

| Item | Status |
|---|---|
| `t1_B_no_assume.tcl` | Run in JasperGold on 2026-11-29 with the earlier copy of `arb.sv`. 43 properties, 35 as expected and 8 failures that are discussed in the report. To be run again with this folder. |
| All other formal scripts | Written. Not yet run in JasperGold. |
| Simulation | Written. Not yet run on the course server. |

This table will be replaced by the real results.

## Sources

The arbiter logic in `rtl/arb.sv` comes from an earlier arbiter design (`arb.v`). The original files of that design are not part of this repository.

The origin of the earlier design, the sources of the properties and scripts, and the use of generative AI tools will be stated here and in the final report before submission.

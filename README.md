# Formal verification of a 5-channel arbiter

CSEE E6863 Formal Verification of Hardware and Software Systems, final project.

Team members are Yunyang Lu, Yubo Wang and Junze Jiang.

This folder holds the source code and the scripts of the project. The design is a 5-channel arbiter. Channels 0 and 1 have strict priority. Channels 2, 3 and 4 share the bus in round-robin order. A counter raises a timeout flag when channel 4 holds the bus for too long. The tool is Cadence JasperGold (FPV app). A small random simulation is used as a control group.

## Design

<img src="docs/arbiter_block.png" alt="Structure of the arbiter" width="760">

The figure is taken from the project proposal. It shows the arbiter core together with the CSR block and the top level of the earlier design. This repository verifies the arbiter core. The CSR block and the top level are shown for context only.

## Folder layout

| Path | Content |
|---|---|
| `rtl/arb.sv` | The arbiter with inline assertions, covers and assumptions. Parameters select the design variant and the property set. |
| `rtl/arb_ref.sv` | Reference model written from the specification text. |
| `rtl/ref_wrapper.sv` | Compares `arb.sv` with the reference model in every cycle. |
| `rtl/two_arb_wrapper.sv` | Compares two copies of `arb.sv` (original and fixed). |
| `jasper/` | JasperGold Tcl scripts. One script for one experiment. |
| `sim/` | Random simulation testbench and its run script. |
| `results/` | Reports written by the scripts. |
| `docs/` | Figures used in this file. |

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

`TO_W` is the width of the timeout counter and of the threshold. It is 14 in every script and in the testbench. `N` is the number of channels. It stays 5.

With all parameters at their default value the logic is the same as the earlier arbiter design that this project starts from. See Sources.

## Verification flow

<img src="docs/method_flow.png" alt="Verification flow" width="560">

Step 0 lists what is in the design and asks a fixed question for each item. The answers are the properties. Then every property walks steps 1 to 7. Step 3 runs only after a failure. Step 4 runs only after an RTL change. Step 5 runs only when the property has a side that must happen in the end. Step 8 is done once for the whole set. The script names follow the steps.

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

## Results

<img src="docs/property_results.png" alt="Result of each property in each step" width="1000">

Each row is one property and each column is one step of the flow. P7 is the equivalence check of the original and the fixed design. It is step 4 of P6, and its own row shows what that check gave.

The formal scripts were run on 2026-12-13 with JasperGold 2024.06p002. The simulation was run with ModelSim DE 2024.2. The reports are in `results/`.

The table below gives the result of each script.

| Script | Result |
|---|---|
| `t1_B_no_assume.tcl` | 43 properties. 11 of 13 assertions are proven. `a_cntr_le_thresh` and `a_rr_ch3_after_ch2` fail at bound 3. 24 of 30 covers are covered and 6 are unreachable as intended. |
| `t1_E_with_assume.tcl` | 65 properties with 12 assumptions. 12 of 13 assertions are proven. `a_rr_ch3_after_ch2` still fails at bound 3. |
| `t1_I_fixed.tcl` | 13 of 13 assertions are proven. |
| `t2_B_orig_vs_fixed.tcl` | The two designs differ. `a_eq_gnt` fails at bound 3. `a_eq_timeout` and `a_eq_cntr` fail at bound 4. |
| `t2_C_overconstrain.tcl` with OVER 1 | The three `a_eq_` assertions are proven and the cover `c_rr_contend` is unreachable. This shows the trap of an assumption that is too strong. |
| `t3_live_all.tcl` | The result is the same for the original and the fixed design. See the table below. |
| `t3_depth.tcl` with THR 64 and 1024 | `c_timeout` is covered. With THR 1024 the bound is 1026 and the run takes 50 s. With THR 64 it takes less than 0.1 s. |
| `t4_mutants_base.tcl` | The first 13 assertions kill 8 of 13 mutants (1 to 8). |
| `t4_mutants_extra.tcl` | The 21 assertions kill 12 of 13 mutants. Mutant 13 survives. |
| `t4_mutants_ref.tcl` | The reference model kills 13 of 13 mutants. |
| `t5_extra_props.tcl` with FIX 1 | 21 of 21 assertions are proven. |
| `t6_ref_equiv.tcl` with FIX 1 | The fixed design equals the reference model. The three `a_ref_` assertions are proven. |
| `t6_ref_equiv.tcl` with FIX 0 | The original design differs from the reference model. `a_ref_gnt` fails at bound 3. `a_ref_timeout` and `a_ref_cntr` fail at bound 4. |
| `sim/run_sim.sh A` | 18 runs of the original design. The numbers are in `results/sim_summary.txt` and `results/sim_scenarios.txt`. |

Liveness of `req[i] |-> s_eventually gnt[i]` for each fairness level.

| FAIR | ch0 | ch1 | ch2 | ch3 | ch4 |
|---|---|---|---|---|---|
| 0 | cex | cex | cex | cex | cex |
| 1 | proven | cex | cex | cex | cex |
| 2 | proven | proven | cex | cex | cex |
| 3 | proven | proven | proven | cex | cex |
| 4 | proven | proven | proven | proven | proven |

Not run in this round are `t2_A_self_equiv.tcl`, `t2_C_overconstrain.tcl` with OVER 2, `t3_depth.tcl` with THR 8195, `t4_one_mutant.tcl`, `t5_extra_props.tcl` with FIX 0, and parts B and C of the simulation.

## An idea from this project, the flow as a protocol for an AI agent

<img src="docs/agent_compare.png" alt="One prompt against the flow used as a protocol" width="1000">

This section is an idea that the project gave us. It is a proposal and not a result. We have not built this loop and we have not measured it.

Panel (a) shows the direct way. One prompt asks an AI agent to verify the design, and the answer is a list of proven properties. Four things cannot be seen in that answer. Each of them was met in this project, and each was found by one step of the flow. The two ways were not run side by side, so panel (a) is a list of risks and not a measured result.

Panel (b) shows our proposal. The flow of this project can serve as a protocol. Every step is one question. The question is given to the agent as a prompt, together with the design and the results so far. The agent writes the properties and the scripts. The formal tool gives the status and the trace. If the result is not what the step expects, the trace goes back to the agent.

In this project an AI agent wrote drafts of the properties, the scripts and the reference model, and we ran the scripts by hand in JasperGold. A closed loop in which the agent starts the formal tool itself is future work.

Every step leaves evidence that can be read later, such as a cover table, a trace or a kill table. The last column of the table shows who judges each step. The tool judges five of the nine steps. In these steps the output of the agent is checked by the tool and is not taken on trust. The engineer judges the steps where the tool has no answer.

Step 8 of this project gives one example of why the tool must be the judge. The first reference model from the agent was wrong. Random simulation did not show the error. JasperGold gave a counterexample of 2 cycles on the design with no injected bug. For this reason the baseline is checked before the mutants.

## Sources

The arbiter logic in `rtl/arb.sv` comes from an earlier arbiter design (`arb.v`). The original files of that design are not part of this repository.

The use of an AI agent is described in the section above. The origin of the earlier design and the sources of the properties and scripts will be stated here and in the final report before submission.

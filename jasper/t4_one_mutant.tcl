# ----------------------------------------------------------------------------
# t4_one_mutant.tcl
# Steps 6 and 8. One mutant only, to look at the counterexample.
#
# Run from this directory (jasper):
#   jg -fpv t4_one_mutant.tcl -proj jgproject_t4_one_mutant
# or, inside an open Jasper session, type in the console:
#   source t4_one_mutant.tcl
#
# Edit MUT and EXTRA below. Mutant 7 is the original design, use
# t1_E_with_assume.tcl for it.
# ----------------------------------------------------------------------------
# The default can be replaced without editing this file. Type in the
# console, before the source command:
#   set MUT <value> ; set EXTRA <value>
if {![info exists MUT]} { set MUT 1 }
if {![info exists EXTRA]} { set EXTRA 0 }
puts "t4_one_mutant: MUT = $MUT EXTRA = $EXTRA"

clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv

elaborate -top arb -parameter TO_W 14 -parameter ASSUME_ENV 1 -parameter FIX_RR 1 -parameter MUT $MUT -parameter EXTRA $EXTRA

clock clk
reset rst

get_design_info
set_prove_time_limit 3m
prove -all
report
save_report t4_one_mutant_m${MUT}_extra${EXTRA}

# the choice is not kept for the next script
unset MUT EXTRA

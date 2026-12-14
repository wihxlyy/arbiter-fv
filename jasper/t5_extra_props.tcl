# ----------------------------------------------------------------------------
# t5_extra_props.tcl
# Step 8. The assertions that were added after the mutant experiment,
# checked on a design with no injected bug.
#
# Run from this directory (jasper):
#   jg -fpv t5_extra_props.tcl -proj jgproject_t5_extra_props
# or, inside an open Jasper session, type in the console:
#   source t5_extra_props.tcl
#
# Edit FIX below. 1 = fixed design, 0 = original design.
# ----------------------------------------------------------------------------
# The default can be replaced without editing this file. Type in the
# console, before the source command:
#   set FIX <value>
if {![info exists FIX]} { set FIX 1 }
puts "t5_extra_props: FIX = $FIX"

clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv

elaborate -top arb -parameter TO_W 14 -parameter ASSUME_ENV 1 -parameter FIX_RR $FIX -parameter EXTRA 1

clock clk
reset rst

get_design_info
set_prove_time_limit 3m
prove -all
report
save_report t5_extra_props_fix$FIX

# the choice is not kept for the next script
unset FIX

# ----------------------------------------------------------------------------
# t6_ref_equiv.tcl
# Step 8. The arbiter against the reference model, all outputs compared
# in every cycle. No assumption is used.
#
# Run from this directory (jasper):
#   jg -fpv t6_ref_equiv.tcl -proj jgproject_t6_ref_equiv
# or, inside an open Jasper session, type in the console:
#   source t6_ref_equiv.tcl
#
# Edit FIX below. 1 = fixed design, 0 = original design.
# ----------------------------------------------------------------------------
# The default can be replaced without editing this file. Type in the
# console, before the source command:
#   set FIX <value>
if {![info exists FIX]} { set FIX 1 }
puts "t6_ref_equiv: FIX = $FIX"

clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv ../rtl/arb_ref.sv ../rtl/ref_wrapper.sv

elaborate -top REFWRAPPER -parameter TO_W 14 -parameter FIX $FIX -parameter MUT 0

clock clk
reset rst

get_design_info
set_prove_time_limit 5m
prove -all
report
save_report t6_ref_equiv_fix$FIX

# the choice is not kept for the next script
unset FIX

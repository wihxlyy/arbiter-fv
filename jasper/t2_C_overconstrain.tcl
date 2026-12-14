# ----------------------------------------------------------------------------
# t2_C_overconstrain.tcl
# Step 4. Original against fixed design with an assumption that is too
# strong. The two designs are different but the proof passes.
#
# Run from this directory (jasper):
#   jg -fpv t2_C_overconstrain.tcl -proj jgproject_t2_C_overconstrain
# or, inside an open Jasper session, type in the console:
#   source t2_C_overconstrain.tcl
#
# Edit OVER below.
#   1 = at most one round-robin channel requests
#   2 = channel 0 always requests
# ----------------------------------------------------------------------------
# The default can be replaced without editing this file. Type in the
# console, before the source command:
#   set OVER <value>
if {![info exists OVER]} { set OVER 1 }
puts "t2_C_overconstrain: OVER = $OVER"

clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv ../rtl/two_arb_wrapper.sv

elaborate -top TWOARBWRAPPER -parameter TO_W 14 -parameter FIX1 0 -parameter FIX2 1 -parameter OVERCONSTRAIN $OVER

clock clk
reset rst

get_design_info
set_prove_time_limit 5m
prove -all
report
save_report t2_C_overconstrain_$OVER

# the choice is not kept for the next script
unset OVER

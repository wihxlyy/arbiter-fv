# ----------------------------------------------------------------------------
# t3_depth.tcl
# Step 5 for the counter. How long is the shortest trace that raises
# timeout when the threshold is a fixed number.
#
# Run from this directory (jasper):
#   jg -fpv t3_depth.tcl -proj jgproject_t3_depth
# or, inside an open Jasper session, type in the console:
#   source t3_depth.tcl
#
# Edit THR below (4, 64, 1024, 8195) and run again. Write down the status,
# the trace length and the time of arb.sva.c_timeout.
# ----------------------------------------------------------------------------
# The default can be replaced without editing this file. Type in the
# console, before the source command:
#   set THR <value>
if {![info exists THR]} { set THR 64 }
puts "t3_depth: THR = $THR"

clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv

elaborate -top arb -parameter TO_W 14 -parameter ASSUME_ENV 0 -parameter FIX_RR 0

clock clk
reset rst

assume -name m_thr_fixed "timeout_thresh == $THR"

get_design_info
set_prove_time_limit 10m
prove -all
report
save_report t3_depth_thr$THR

# the choice is not kept for the next script
unset THR

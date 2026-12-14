# ----------------------------------------------------------------------------
# t3_live.tcl
# Step 5. One liveness assertion for each channel, with a choice of
# fairness assumption. The environment assumptions are on, because a
# request that may be dropped can never be shown to be served.
#
# Run from this directory (jasper):
#   jg -fpv t3_live.tcl -proj jgproject_t3_live
# or, inside an open Jasper session, type in the console:
#   source t3_live.tcl
#
# Edit FIX and FAIR below.
#   FIX   0 = original design, 1 = fixed design
#   FAIR  0 = no fairness
#         1 = infinitely often nothing blocks the arbiter
#         2 = same, and channel 0 does not request in that cycle
#         3 = same, and channels 0 and 1 do not request in that cycle
#         4 = same as 3, and clear is never used
# ----------------------------------------------------------------------------
# The default can be replaced without editing this file. Type in the
# console, before the source command:
#   set FIX <value> ; set FAIR <value>
if {![info exists FIX]} { set FIX 1 }
if {![info exists FAIR]} { set FAIR 0 }
puts "t3_live: FIX = $FIX FAIR = $FAIR"

clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv

elaborate -top arb -parameter TO_W 14 -parameter ASSUME_ENV 1 -parameter FIX_RR $FIX -parameter LIVE 1 -parameter FAIR $FAIR

clock clk
reset rst

get_design_info
set_prove_time_limit 5m
prove -all
report
save_report t3_live_fix${FIX}_fair${FAIR}

# the choice is not kept for the next script
unset FIX FAIR

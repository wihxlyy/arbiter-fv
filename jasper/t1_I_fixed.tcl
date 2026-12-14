# ----------------------------------------------------------------------------
# t1_I_fixed.tcl
# Step 4. Fixed design with the environment assumptions.
#
# Run from this directory (jasper):
#   jg -fpv t1_I_fixed.tcl -proj jgproject_t1_I_fixed
# or, inside an open Jasper session, type in the console:
#   source t1_I_fixed.tcl
# ----------------------------------------------------------------------------
clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv

elaborate -top arb -parameter TO_W 14 -parameter ASSUME_ENV 1 -parameter FIX_RR 1

clock clk
reset rst

get_design_info
set_prove_time_limit 2m
prove -all
report
save_report t1_I_fixed

# ----------------------------------------------------------------------------
# t2_B_orig_vs_fixed.tcl
# Step 4. Original design against fixed design, outputs compared.
#
# Run from this directory (jasper):
#   jg -fpv t2_B_orig_vs_fixed.tcl -proj jgproject_t2_B_orig_vs_fixed
# or, inside an open Jasper session, type in the console:
#   source t2_B_orig_vs_fixed.tcl
# ----------------------------------------------------------------------------
clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv ../rtl/two_arb_wrapper.sv

elaborate -top TWOARBWRAPPER -parameter TO_W 14 -parameter FIX1 0 -parameter FIX2 1 -parameter OVERCONSTRAIN 0

clock clk
reset rst

get_design_info
set_prove_time_limit 2m
prove -all
report
save_report t2_B_orig_vs_fixed

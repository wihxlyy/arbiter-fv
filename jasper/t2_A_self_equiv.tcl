# ----------------------------------------------------------------------------
# t2_A_self_equiv.tcl
# Step 4. Two copies of the original design, outputs compared.
#
# Run from this directory (jasper):
#   jg -fpv t2_A_self_equiv.tcl -proj jgproject_t2_A_self_equiv
# or, inside an open Jasper session, type in the console:
#   source t2_A_self_equiv.tcl
# ----------------------------------------------------------------------------
clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv ../rtl/two_arb_wrapper.sv

elaborate -top TWOARBWRAPPER -parameter TO_W 14 -parameter FIX1 0 -parameter FIX2 0 -parameter OVERCONSTRAIN 0

clock clk
reset rst

get_design_info
set_prove_time_limit 2m
prove -all
report
save_report t2_A_self_equiv

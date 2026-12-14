# ----------------------------------------------------------------------------
# t1_B_no_assume.tcl
# Steps 1 and 2. Original design, no assumptions.
#
# Run from this directory (jasper):
#   jg -fpv t1_B_no_assume.tcl -proj jgproject_t1_B_no_assume
# or, inside an open Jasper session, type in the console:
#   source t1_B_no_assume.tcl
# ----------------------------------------------------------------------------
clear -all
source jg_common.tcl

analyze -sv12 ../rtl/arb.sv

elaborate -top arb -parameter TO_W 14 -parameter ASSUME_ENV 0 -parameter FIX_RR 0

clock clk
reset rst

get_design_info
set_prove_time_limit 2m
prove -all
report
save_report t1_B_no_assume

# ----------------------------------------------------------------------------
# t4_mutants_extra.tcl
# Steps 6 and 8. Inject every mutant in turn and check it with
# the 13 assertions plus the assertions of block sva_x.
#
# Run from this directory (jasper):
#   jg -fpv t4_mutants_extra.tcl -proj jgproject_t4_mutants_extra
# or, inside an open Jasper session, type in the console:
#   source t4_mutants_extra.tcl
#
# The summary is written to ../results/t4_mutants_extra.txt
# ----------------------------------------------------------------------------
set MUT_MODE extra
# To run only some mutants type in the console, before the source command:
#   set MUT_LIST {13}
if {![info exists MUT_LIST]} { set MUT_LIST {1 2 3 4 5 6 7 8 9 10 11 12 13} }
source mut_loop.tcl

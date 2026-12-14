# ----------------------------------------------------------------------------
# t4_mutants_base.tcl
# Steps 6 and 8. Inject every mutant in turn and check it with
# the 13 assertions of block sva.
#
# Run from this directory (jasper):
#   jg -fpv t4_mutants_base.tcl -proj jgproject_t4_mutants_base
# or, inside an open Jasper session, type in the console:
#   source t4_mutants_base.tcl
#
# The summary is written to ../results/t4_mutants_base.txt
# ----------------------------------------------------------------------------
set MUT_MODE base
# To run only some mutants type in the console, before the source command:
#   set MUT_LIST {13}
if {![info exists MUT_LIST]} { set MUT_LIST {1 2 3 4 5 6 7 8 9 10 11 12 13} }
source mut_loop.tcl

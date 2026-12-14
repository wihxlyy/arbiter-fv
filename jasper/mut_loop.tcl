# ----------------------------------------------------------------------------
# mut_loop.tcl
# Body of the mutant experiment. Do not run it directly. It is sourced by
# t4_mutants_base.tcl, t4_mutants_extra.tcl and t4_mutants_ref.tcl, which set
# MUT_MODE first.
#
#   MUT_MODE base   the 13 assertions of block sva
#   MUT_MODE extra  the same plus the assertions of block sva_x
#   MUT_MODE ref    comparison with the reference model
#
# Every mutant is injected into the FIXED design, where all assertions are
# proven. An assertion that turns to cex has killed the mutant. Mutant 7 is
# the original design itself (FIX_RR = 0).
#
# One line for each mutant is written to ../results/t4_mutants_<mode>.txt and
# the full result table of each run to ../results/t4_mutants_<mode>_m<n>.rpt
# ----------------------------------------------------------------------------
if {![info exists MUT_MODE]} { set MUT_MODE base }
if {![info exists MUT_LIST]} { set MUT_LIST {1 2 3 4 5 6 7 8 9 10 11 12 13} }

set BASE_NAMES {
    arb.sva.a_gnt_onehot0
    arb.sva.a_pri0
    arb.sva.a_pri1
    arb.sva.a_no_gnt_after_stall
    arb.sva.a_no_gnt_after_disable
    arb.sva.a_clear_resets_state
    arb.sva.a_cntr_le_thresh
    arb.sva.a_cntr_clr_on_gnt0
    arb.sva.a_cntr_inc_on_gnt4
    arb.sva.a_cntr_saturates
    arb.sva.a_cntr_hold
    arb.sva.a_rr_onehot
    arb.sva.a_rr_ch3_after_ch2
}
set EXTRA_NAMES {
    arb.sva_x.a_rr_ch4_after_ch3
    arb.sva_x.a_rr_ch2_after_ch4
    arb.sva_x.a_timeout_def
}
foreach k {0 1 2 3 4} {
    lappend EXTRA_NAMES "arb.sva_x.g_ch\[$k\].a_gnt_implies_req"
}
set REF_NAMES {
    REFWRAPPER.a_ref_gnt
    REFWRAPPER.a_ref_timeout
    REFWRAPPER.a_ref_cntr
}

file mkdir ../results
# a run with only some of the mutants does not overwrite the full summary
set MUT_TAG $MUT_MODE
if {[llength $MUT_LIST] != 13} { set MUT_TAG ${MUT_MODE}_partial }
set MUT_OUT [open ../results/t4_mutants_$MUT_TAG.txt w]
puts $MUT_OUT "mode $MUT_MODE"

foreach m $MUT_LIST {
    clear -all
    source jg_common.tcl

    # mutant 7 is the original design
    if {$m == 7} { set fix 0 ; set mut 0 } else { set fix 1 ; set mut $m }

    if {$MUT_MODE eq "ref"} {
        analyze -sv12 ../rtl/arb.sv ../rtl/arb_ref.sv ../rtl/ref_wrapper.sv
        elaborate -top REFWRAPPER -parameter TO_W 14 -parameter FIX $fix -parameter MUT $mut
        set names $REF_NAMES
    } elseif {$MUT_MODE eq "extra"} {
        analyze -sv12 ../rtl/arb.sv
        elaborate -top arb -parameter TO_W 14 -parameter ASSUME_ENV 1 -parameter FIX_RR $fix -parameter MUT $mut -parameter EXTRA 1
        set names [concat $BASE_NAMES $EXTRA_NAMES]
    } else {
        analyze -sv12 ../rtl/arb.sv
        elaborate -top arb -parameter TO_W 14 -parameter ASSUME_ENV 1 -parameter FIX_RR $fix -parameter MUT $mut -parameter EXTRA 0
        set names $BASE_NAMES
    }

    clock clk
    reset rst
    set_prove_time_limit 3m
    prove -all
    report
    set rpt [save_report t4_mutants_${MUT_MODE}_m$m]
    set from_rpt [read_report_status $rpt]

    set killers {}
    set open_ones {}
    set n_unknown 0
    foreach n $names {
        set st [prop_status $n $from_rpt]
        if {$st eq "cex"} {
            lappend killers $n
        } elseif {$st eq "unknown"} {
            incr n_unknown
        } elseif {$st ne "proven"} {
            lappend open_ones "$n=$st"
        }
    }
    if {[llength $killers] > 0} {
        set line "MUT $m  KILLED by [join $killers { }]"
    } elseif {$n_unknown > 0} {
        # the script could not read the status of the assertions, so it
        # makes no statement. Read the report file by hand.
        set line "MUT $m  NOT READ, see $rpt"
    } else {
        set line "MUT $m  SURVIVED"
    }
    if {[llength $open_ones] > 0} {
        append line "  (not proven and not cex: [join $open_ones { }])"
    }
    puts $MUT_OUT $line
    flush $MUT_OUT
    puts "mut_loop: $line"
}
close $MUT_OUT
puts "mut_loop: wrote ../results/t4_mutants_$MUT_TAG.txt"

# the choice is not kept for the next script
unset MUT_LIST MUT_MODE

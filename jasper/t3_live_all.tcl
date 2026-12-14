# ----------------------------------------------------------------------------
# t3_live_all.tcl
# Step 5, batch form. Runs t3_live for both designs and all five fairness
# levels and writes one line for each channel to
# ../results/t3_live_all.txt. Use t3_live.tcl to look at a waveform.
#
# Run from this directory (jasper):
#   jg -fpv t3_live_all.tcl -proj jgproject_t3_live_all
# or, inside an open Jasper session, type in the console:
#   source t3_live_all.tcl
# ----------------------------------------------------------------------------
file mkdir ../results
set LIVE_OUT [open ../results/t3_live_all.txt w]
puts $LIVE_OUT "FIX FAIR  ch0 ch1 ch2 ch3 ch4"

foreach FIX {0 1} {
    foreach FAIR {0 1 2 3 4} {
        clear -all
        source jg_common.tcl
        analyze -sv12 ../rtl/arb.sv
        elaborate -top arb -parameter TO_W 14 -parameter ASSUME_ENV 1 -parameter FIX_RR $FIX -parameter LIVE 1 -parameter FAIR $FAIR
        clock clk
        reset rst
        set_prove_time_limit 5m
        prove -all
        report
        set rpt [save_report t3_live_fix${FIX}_fair${FAIR}]
        set from_rpt [read_report_status $rpt]
        set line "$FIX   $FAIR    "
        foreach k {0 1 2 3 4} {
            append line " [prop_status "arb.live.g_ch\[$k\].a_live" $from_rpt]"
        }
        puts $LIVE_OUT $line
        flush $LIVE_OUT
        puts "t3_live_all: $line"
    }
}
close $LIVE_OUT
puts "t3_live_all: wrote ../results/t3_live_all.txt"

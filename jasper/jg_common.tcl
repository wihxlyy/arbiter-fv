# ----------------------------------------------------------------------------
# jg_common.tcl
# Helper procedures shared by the scripts in this directory.
# Every script sources this file after "clear -all".
# ----------------------------------------------------------------------------

# Save the result table of the current run as text and as csv in ../results.
proc save_report {name} {
    file mkdir ../results
    set f ../results/$name.rpt
    if {[catch {report -summary -results -detailed -file $f -force} msg]} {
        puts "save_report: the detailed report was refused ($msg)"
        puts "save_report: writing the plain report"
        catch {report -file $f -force}
    }
    catch {report -csv -results -file ../results/$name.csv -force}
    puts "save_report: wrote $f"
    return $f
}

# Read a saved report and return a list "name status name status ...".
# A result line of the report looks like
#   [12]  arb.sva.a_pri0        proven      Hp   Infinite   0.012 s
proc read_report_status {file} {
    set res {}
    if {[catch {open $file r} fh]} { return $res }
    while {[gets $fh line] >= 0} {
        if {[regexp {^\s*\[\d+\]\s+(\S+)\s+(\S+)} $line -> n st]} {
            lappend res $n $st
        }
    }
    close $fh
    return $res
}

# Status of one property (proven, cex, covered, unreachable, ...).
# First the tool is asked. If the tool does not know the name, the status is
# taken from the list given in "fallback" (see read_report_status).
# Returns "unknown" when the name is found nowhere.
proc prop_status {name {fallback {}}} {
    foreach n [list $name "<embedded>::$name"] {
        if {![catch {get_property_info -list status $n} st]} {
            return [lindex $st 0]
        }
    }
    foreach {n st} $fallback {
        if {$n eq $name || $n eq "<embedded>::$name"} { return $st }
    }
    return unknown
}

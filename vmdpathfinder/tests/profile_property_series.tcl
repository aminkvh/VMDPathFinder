# _profile_property_series - the property column of the Pore Profile CSV.
#
# Loads the REAL proc out of vmdpathfinder.tcl and stubs what it calls, so this
# runs under plain tclsh. Two assertions, one per way the column went wrong:
#
#   1. the Fill's scheme must reach compute_hydro_profile's scheme_override slot
#      (and the same averaging the figure uses), not facing_override - passed
#      there, "kd" made the facing test throw "expected boolean value";
#   2. a calculator that THROWS must give no column. `catch {...} tr` leaves the
#      error message in tr, which has >= 2 words, so it passed the length check
#      and its words went to the export as coordinates.
#
# Usage: tclsh profile_property_series.tcl path/to/vmdpathfinder.tcl
# Prints PASS/FAIL lines and BAD=<n>; exit status is the failure count.

set src [lindex $argv 0]
set fh [open $src r]; set text [read $fh]; close $fh

proc extract_proc {text name} {
    set start [string first "proc $name " $text]
    if {$start < 0} { error "proc $name not found" }
    set chunk ""
    foreach line [split [string range $text $start end] "\n"] {
        append chunk $line "\n"
        if {[info complete $chunk]} { return $chunk }
    }
    error "proc $name never completes"
}

namespace eval ::VMDPathFinder {
    variable state
    variable results
    array set state {profile_color 1 profile_color_scheme kd hydro_scheme kd}
    set results [dict create 7 [dict create sph_file [info script] draw_molid 3]]
    variable calls {}
    variable fail_mode 0
}
eval [extract_proc $text ::VMDPathFinder::_profile_property_series]

# Same signature as the real proc; facing_override is used as a boolean there.
proc ::VMDPathFinder::compute_hydro_profile {molid frame sph_file {facing_override ""} {avg_override ""} {scheme_override ""}} {
    variable calls
    variable fail_mode
    lappend calls [list $facing_override $avg_override $scheme_override]
    if {$fail_mode} { error "calculator failed for this frame" }
    if {$facing_override ne "" && ![string is boolean -strict $facing_override]} {
        error "expected boolean value but got \"$facing_override\""
    }
    return {{-1.0 2.0 0.5} {0.0 2.5 -0.25} {1.0 3.0 1.5}}
}
foreach p {esp_profile gz_profile pfdens_profile dens_profile} {
    proc ::VMDPathFinder::$p {args} { error "calculator failed for this frame" }
}
proc ::VMDPathFinder::resolve_molid {} { return 3 }

set bad 0
proc check {cond msg} {
    upvar bad bad
    if {[uplevel 1 [list expr $cond]]} { puts "PASS $msg" } else { puts "FAIL $msg"; incr bad }
}

# ---- 1. scheme reaches scheme_override, averaging matches the figure ----
foreach {sch avg} {kd residue kr atom ww residue} {
    set ::VMDPathFinder::calls {}
    set ::VMDPathFinder::state(profile_color_scheme) $sch
    set r [::VMDPathFinder::_profile_property_series 7]
    lassign [lindex $::VMDPathFinder::calls 0] fo ao so
    check {$fo eq "" && $ao eq $avg && $so eq $sch} \
        "$sch: called with facing='$fo' avg='$ao' scheme='$so' (want '' $avg $sch)"
    check {[lindex $r 0] eq {-1.0 0.0 1.0} && [lindex $r 1] eq {0.5 -0.25 1.5} && [lindex $r 2] eq $sch} \
        "$sch: series is the calculator's coords/values: $r"
}

# ---- 2. a throwing calculator yields no column, for every branch ----
set ::VMDPathFinder::fail_mode 1
foreach sch {kd esp gz pfdens dens} {
    set ::VMDPathFinder::state(profile_color_scheme) $sch
    set r [::VMDPathFinder::_profile_property_series 7]
    check {$r eq {}} "$sch: calculator error gives no column (got '$r')"
}

puts "BAD=$bad"
exit $bad

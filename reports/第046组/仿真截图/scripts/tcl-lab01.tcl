set ::errlog [open "E:/vhdl/tmp/tcl-log-lab01.txt" w]
proc try_add {lst} {
  foreach s $lst {
    if {[catch {gtkwave::addSignalsFromList [list $s]} e]} {
      puts $::errlog "FAIL $s : $e"
    } else {
      puts $::errlog "OK $s"
    }
  }
}
try_add [list clk done direct_n switches rows release_rows columns enables pl pr rl rr]
try_add [list press_dut.active_key press_dut.row press_dut.frame]
catch {gtkwave::/Time/Zoom/Zoom_Full} e
puts $::errlog "zoom: $e"
close $::errlog

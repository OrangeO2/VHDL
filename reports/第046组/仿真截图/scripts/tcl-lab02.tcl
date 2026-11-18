set sigs [list clk done keys led_n]
gtkwave::addSignalsFromList $sigs
gtkwave::addSignalsFromList [list dut.speed dut.brightness dut.paused dut.falling dut.step_timer dut.envelope dut.duty dut.carrier]
gtkwave::/Time/Zoom/Zoom_Full

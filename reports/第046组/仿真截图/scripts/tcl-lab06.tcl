set sigs [list clk done keys dq slave mode_leds sck rck ser]
gtkwave::addSignalsFromList $sigs
gtkwave::addSignalsFromList [list dut.fahrenheit dut.valid dut.new_sample dut.raw dut.selected dut.high_raw dut.low_raw]
catch {gtkwave::setZoomRangeTimes 0 2000000000000}

set sigs [list clk sw1 done keys leds pm_n sck rck ser]
gtkwave::addSignalsFromList $sigs
gtkwave::addSignalsFromList [list dut.hours dut.minutes dut.seconds dut.divider dut.twelve_hour]
gtkwave::/Time/Zoom/Zoom_Full

set sigs [list clk reset_n switches main side left_seg right_seg left_en_n right_en_n]
gtkwave::addSignalsFromList $sigs
gtkwave::addSignalsFromList [list dut.remaining dut.subsecond dut.active_mode]
gtkwave::/Time/Zoom/Zoom_Full

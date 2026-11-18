set sigs [list clk reset_n done passed led_n]
gtkwave::addSignalsFromList $sigs
gtkwave::addSignalsFromList [list board.akku board.cpu.pc board.cpu.adreg board.cpu.mem_data board.cpu.ready board.cpu.running board.memory.addr board.memory.we_n]
gtkwave::/Time/Zoom/Zoom_Full

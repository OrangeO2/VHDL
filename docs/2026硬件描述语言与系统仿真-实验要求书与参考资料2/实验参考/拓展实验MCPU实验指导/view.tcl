set names [list]
lappend names "top.testbench.sys.cpu.clk"
lappend names "top.testbench.sys.cpu.rst"
lappend names "top.testbench.sys.cpu.oe"
lappend names "top.testbench.sys.cpu.we"
lappend names "top.testbench.sys.cpu.data"
lappend names "top.testbench.sys.cpu.adress"
lappend names "top.testbench.sys.cpu.states"
lappend names "top.testbench.sys.akku_o"

set num_added [ gtkwave::addSignalsFromList $names ]

gtkwave::/Time/Zoom/Zoom_Full

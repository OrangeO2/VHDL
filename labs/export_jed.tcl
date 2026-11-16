# pnmainc labs/export_jed.tcl labs/lab01-keypad/project/keypad.ldf
prj_project open [lindex $argv 0]
prj_run Export -impl impl1 -task Jedecgen -forceAll
prj_project close

@echo off
cd /d E:\vhdl\build\ghdl
echo ^> ghdl -r --std=93 tb_keypad --assert-level=error --vcd=tb_keypad.vcd
C:\ghdl\bin\ghdl.exe -r --std=93 tb_keypad --assert-level=error --vcd=tb_keypad.vcd
echo [exit code: %ERRORLEVEL%]

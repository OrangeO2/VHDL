@echo off
cd /d E:\vhdl\build\ghdl
echo ^> ghdl -r --std=93 tb_digital_clock --assert-level=error --vcd=tb_digital_clock.vcd
C:\ghdl\bin\ghdl.exe -r --std=93 tb_digital_clock --assert-level=error --vcd=tb_digital_clock.vcd
echo [exit code: %ERRORLEVEL%]

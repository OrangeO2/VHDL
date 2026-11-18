@echo off
cd /d E:\vhdl\build\ghdl
echo ^> ghdl -r --std=93 tb_thermometer --assert-level=error --vcd=tb_thermometer.vcd
C:\ghdl\bin\ghdl.exe -r --std=93 tb_thermometer --assert-level=error --vcd=tb_thermometer.vcd
echo [exit code: %ERRORLEVEL%]

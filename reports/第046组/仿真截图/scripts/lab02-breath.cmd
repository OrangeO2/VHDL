@echo off
cd /d E:\vhdl\build\ghdl
echo ^> ghdl -r --std=93 tb_breath_led --assert-level=error --vcd=tb_breath_led.vcd
C:\ghdl\bin\ghdl.exe -r --std=93 tb_breath_led --assert-level=error --vcd=tb_breath_led.vcd
echo [exit code: %ERRORLEVEL%]

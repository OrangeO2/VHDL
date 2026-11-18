@echo off
cd /d E:\vhdl\build\ghdl
echo ^> ghdl -r --std=93 tb_traffic_light --assert-level=error --vcd=tb_traffic_light.vcd
C:\ghdl\bin\ghdl.exe -r --std=93 tb_traffic_light --assert-level=error --vcd=tb_traffic_light.vcd
echo [exit code: %ERRORLEVEL%]

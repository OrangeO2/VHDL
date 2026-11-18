@echo off
cd /d E:\vhdl\build\ghdl
echo ^> ghdl -r --std=93 tb_mcpu --assert-level=error --vcd=tb_mcpu.vcd
C:\ghdl\bin\ghdl.exe -r --std=93 tb_mcpu --assert-level=error --vcd=tb_mcpu.vcd
echo [exit code: %ERRORLEVEL%]

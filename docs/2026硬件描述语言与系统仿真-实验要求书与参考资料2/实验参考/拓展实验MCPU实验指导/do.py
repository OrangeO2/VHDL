#!/usr/bin/env python
#coding=utf-8

import sys
import os
import math

####################
# 对象名/文件名/配置信息
####################

# 仿真运行时间
stop_time='20us'

# 源代码
src=['sram64kx8.vhd'    , 'cpu2system.vhd', 'tb02cpu2.vhd', 'testbench.vhd']

# 顶层设计
top='testbench'

# 输出波形文件名
ghw=r'.\wave\wav.ghw'
vcd=''

# 仿真波形查看脚本
tcl='view.tcl'

# 仿真波形查看工具路径
gtkwave=r'E:\assist\GTK_WAVE\bin\gtkwave.exe'

# GHDL工具路径和通用选项
ghdl=r'E:\assist\GHDL\bin\ghdl.exe '

# 命令配置
ghdl_a=ghdl+r'-a --workdir=work --std=93 -fexplicit --ieee=synopsys '
ghdl_e=ghdl+r'-e --workdir=work --std=93 -fexplicit --ieee=synopsys '
ghdl_r=ghdl+r'-r --workdir=work '

ghdl_clean=r'E:\assist\GHDL\bin\ghdl.exe --clean --workdir=work'

####################
# 本地函数
####################

def exe(s):
    print(s)
    os.system(s)

####################
# 全局命令
####################
#exe('ghdl -i --workdir=work *.vhdl')
exe(ghdl_clean)
exe(r'del /Q '+ghw)

####################
# 编译
####################
print('======== Analysis VHDL files ========');
for f in src:
    exe(ghdl_a+f)

print('======== Elaboration ========');
exe(ghdl_e+top)

####################
# 仿真
####################
print('======== Simulation ========');
cmd=ghdl_r+top
if vcd:
    cmd=cmd+' --vcd='+vcd
if ghw:
    cmd=cmd+' --wave='+ghw
if stop_time:
    cmd=cmd+' --stop-time='+stop_time
exe(cmd)

####################
# 查看波形
####################
if ghw or vcd:
    if gtkwave:
        print('======== GTKWave ========');
        cmd=gtkwave
        if ghw:
            cmd=cmd+' '+ghw
        if vcd:
            cmd=cmd+' '+vcd
        if tcl:
            cmd=cmd+' -S '+tcl

        exe(cmd)




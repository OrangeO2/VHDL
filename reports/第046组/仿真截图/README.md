# 第 046 组仿真运行截图

> 对应 Issue [#4 补充 GHDL/GTKWave 实际运行截图](https://github.com/OrangeO2/VHDL/issues/4)。
> 本目录保存六个实验在**本机真实运行**得到的 GHDL 仿真终端输出与 GTKWave 波形窗口截图，不是用脚本绘制的示意图。

## 一、截图清单

每个实验两张：`*-ghdl-pass.png` 为 GHDL 跑完 Testbench 并打印 `PASS` 的终端窗口，`*-gtkwave.png` 为同一份波形在 GTKWave 中打开后的窗口。

| 实验 | GHDL 终端（PASS 证据） | GTKWave 波形 | Testbench | 仿真结束时刻 |
| --- | --- | --- | --- | --- |
| 实验一 按键消抖与键入系统 | [lab01-keypad-ghdl-pass.png](lab01-keypad-ghdl-pass.png) | [lab01-keypad-gtkwave.png](lab01-keypad-gtkwave.png) | `labs/lab01-keypad/tb/tb_keypad.vhd` | 182 720 ns |
| 实验二 呼吸灯与 PWM 包络 | [lab02-breath-ghdl-pass.png](lab02-breath-ghdl-pass.png) | [lab02-breath-gtkwave.png](lab02-breath-gtkwave.png) | `labs/lab02-breath/tb/tb_breath_led.vhd` | 1 263 780 ns |
| 实验三 交通灯状态机 | [lab03-traffic-ghdl-pass.png](lab03-traffic-ghdl-pass.png) | [lab03-traffic-gtkwave.png](lab03-traffic-gtkwave.png) | `labs/lab03-traffic/tb/tb_traffic_light.vhd` | 9 410 ns |
| 实验四 数字钟与 595 驱动 | [lab04-clock-ghdl-pass.png](lab04-clock-ghdl-pass.png) | [lab04-clock-gtkwave.png](lab04-clock-gtkwave.png) | `labs/lab04-clock/tb/tb_digital_clock.vhd` | 79 135 ns |
| 实验六 DS18B20 温度计 | [lab06-temperature-ghdl-pass.png](lab06-temperature-ghdl-pass.png) | [lab06-temperature-gtkwave.png](lab06-temperature-gtkwave.png) | `labs/lab06-temperature/tb/tb_thermometer.vhd` | 10 252 735 ns |
| 实验九 MCPU 最小 CPU | [lab09-mcpu-ghdl-pass.png](lab09-mcpu-ghdl-pass.png) | [lab09-mcpu-gtkwave.png](lab09-mcpu-gtkwave.png) | `labs/lab09-mcpu/tb/tb_mcpu.vhd` | 180 815 ns |

### 逐实验预览

**实验一 按键消抖与键入系统**

![实验一 GHDL PASS](lab01-keypad-ghdl-pass.png)

![实验一 GTKWave 波形](lab01-keypad-gtkwave.png)

**实验二 呼吸灯与 PWM 包络**

![实验二 GHDL PASS](lab02-breath-ghdl-pass.png)

![实验二 GTKWave 波形](lab02-breath-gtkwave.png)

**实验三 交通灯状态机**

![实验三 GHDL PASS](lab03-traffic-ghdl-pass.png)

![实验三 GTKWave 波形](lab03-traffic-gtkwave.png)

**实验四 数字钟与 595 驱动**

![实验四 GHDL PASS](lab04-clock-ghdl-pass.png)

![实验四 GTKWave 波形](lab04-clock-gtkwave.png)

**实验六 DS18B20 温度计**

![实验六 GHDL PASS](lab06-temperature-ghdl-pass.png)

![实验六 GTKWave 波形](lab06-temperature-gtkwave.png)

**实验九 MCPU 最小 CPU**

![实验九 GHDL PASS](lab09-mcpu-ghdl-pass.png)

![实验九 GTKWave 波形](lab09-mcpu-gtkwave.png)

## 二、GHDL 终端截图里的自检结论

每张终端截图都包含三行内容：执行的命令行、Testbench 打印的 `PASS` 报告、`[exit code: 0]`。`PASS` 行由 Testbench 内的 `report ... severity note` 产生，只有全部断言通过才会执行到该语句，因此它同时是功能证据和退出码证据。

| 实验 | 截图中的 PASS 文本 |
| --- | --- |
| 实验一 | `PASS keypad: 20 keys, press/release, bounce, hold and scan` |
| 实验二 | `PASS breath: four periods, PWM ramp, four peak levels, bounce, pause and reset` |
| 实验三 | `PASS traffic: 8/8 and 8/4, amber, both displays, flash, all-red, reset and restart` |
| 实验四 | `PASS clock: 595 frames, decimal points, debounce, adjust, midnight, AM/PM, reset` |
| 实验六 | `PASS thermometer: commands, CRC, disconnect/reconnect, signed C/F, limits, extrema, reset` |
| 实验九 | `PASS MCPU: original stores, changed operand, 16-bit LCM, zero inputs, reset replay and LEDs` |

## 三、GTKWave 波形截图里的观察点

六张波形图左侧 SST 保留了 `top`/`dut` 层次，中间是信号名与当前值，右侧是波形，顶部 `From / To` 显示该次仿真的完整时间范围。各图重点观察：

- **实验一**：`rows`/`columns` 扫描与 `press_dut.active_key` 的对应关系，`pl`/`pr`/`rl`/`rr` 在按下、松开、抖动、长按四种情况下的差异。
- **实验二**：`dut.speed`、`dut.brightness` 随按键切换，`dut.duty` 阶梯上升与 `dut.carrier` 高频载波共同形成呼吸效果，`dut.paused` 期间的冻结。
- **实验三**：`switches` 切换 `main`/`side` 两路相位，`left_seg`/`right_seg` 数码管倒计时，黄灯与全红窗口，`dut.active_mode` 的状态跳转。
- **实验四**：`dut.hours`/`dut.minutes`/`dut.seconds` 的进位与 23→00 回绕，`pm_n` 的 AM/PM 翻转，`sck`/`rck`/`ser` 的 595 串行帧。
- **实验六**：`dq` 单总线上的复位脉冲、`0xCC`/`0x44`/`0xBE` 命令与读回数据，`dut.raw`/`dut.selected` 的原始码与换算结果，`dut.high_raw`/`dut.low_raw` 的极值锁存。
- **实验九**：`board.cpu.pc` 的取指地址推进、`board.cpu.mem_data` 读出的指令字节、`board.akku` 的累加结果、`board.memory.we_n` 的写使能窗口、`passed[0:7]` 的用例通过位图。

## 四、复现步骤

### 1. 环境

| 工具 | 本机版本 | 路径 |
| --- | --- | --- |
| GHDL | 0.31 (20140108) mcode 后端 | `C:\ghdl\bin\ghdl.exe` |
| GTKWave | 3.3.100 | `C:\gtkwave\bin\gtkwave.exe` |

GHDL 用 mcode 后端，因此分析、细化、运行是三步；波形以 VCD 输出，原因是本机 GTKWave 3.3.100 无法读取 GHDL 0.31 生成的 GHW（会报 `ghw_read_type: unknown type 36` / `ghw_read_base: error in section TYP`），VCD 则可以正常加载。

### 2. 生成波形

在仓库根目录执行（以实验三为例，其余实验把顶层名换成下表对应值即可）：

```bash
cd build/ghdl
ghdl -a --std=93 ../../labs/common/tb/hc595_monitor.vhd
ghdl -a --std=93 ../../labs/lab03-traffic/rtl/traffic_light.vhd
ghdl -a --std=93 ../../labs/lab03-traffic/tb/tb_traffic_light.vhd
ghdl -e --std=93 tb_traffic_light
ghdl -r --std=93 tb_traffic_light --assert-level=error --vcd=tb_traffic_light.vcd
```

仓库自带的 [`labs/simulate.ps1`](../../../labs/simulate.ps1) 会自动完成前四步（它默认输出 `--wave=` GHW，如需本目录这种 VCD 请把最后一步的参数改成 `--vcd=`）。六个实验的顶层名：

| 实验 | GHDL 顶层 | VCD 文件 |
| --- | --- | --- |
| 实验一 | `tb_keypad` | `tb_keypad.vcd` |
| 实验二 | `tb_breath_led` | `tb_breath_led.vcd` |
| 实验三 | `tb_traffic_light` | `tb_traffic_light.vcd` |
| 实验四 | `tb_digital_clock` | `tb_digital_clock.vcd` |
| 实验六 | `tb_thermometer` | `tb_thermometer.vcd` |
| 实验九 | `tb_mcpu` | `tb_mcpu.vcd` |

### 3. 打开波形

```bash
"C:\gtkwave\bin\gtkwave.exe" build\ghdl\tb_traffic_light.vcd
```

本目录截图里预置的信号组合（可直接在 GTKWave 的 `File > Read Save File` 复现）：

| 实验 | 加入观察的信号 |
| --- | --- |
| 实验一 | `clk done direct_n switches rows release_rows columns enables pl pr rl rr press_dut.active_key press_dut.row press_dut.frame` |
| 实验二 | `clk done keys led_n dut.speed dut.brightness dut.paused dut.falling dut.step_timer dut.envelope dut.duty dut.carrier` |
| 实验三 | `clk reset_n switches main side left_seg right_seg left_en_n right_en_n dut.remaining dut.subsecond dut.active_mode` |
| 实验四 | `clk sw1 done keys leds pm_n sck rck ser dut.hours dut.minutes dut.seconds dut.divider dut.twelve_hour` |
| 实验六 | `clk done keys dq slave mode_leds sck rck ser dut.fahrenheit dut.valid dut.new_sample dut.raw dut.selected dut.high_raw dut.low_raw` |
| 实验九 | `clk reset_n done passed led_n board.akku board.cpu.pc board.cpu.adreg board.cpu.mem_data board.cpu.ready board.cpu.running board.memory.addr board.memory.we_n` |

实验六的 VCD 覆盖 10.25 ms、实验二的覆盖 1.26 ms，全时间轴打开后细节会被压缩，截图里分别用 `setZoomRangeTimes` 收窄到前 2 ms 与前 1.26 ms 观察单总线时序和包络台阶；复现时可用 `Time > Zoom > Zoom Range` 指定同样的区间。

### 4. 截图方式

终端截图用 mintty（Git for Windows 自带）承载批处理窗口，窗口宽度设成远超屏幕的列数，保证 176 字符的 `PASS` 行不被折行或裁切，再用 `PrintWindow` 抓窗口位图；GTKWave 截图由 `-S` 启动脚本在加载波形后自动加入信号、设置时间范围，再抓窗口位图。两者都是对真实程序窗口的截图，没有重绘或合成。

本目录 `scripts/` 子目录保存了当时的驱动脚本，可直接复跑：

- `lab0X-*.cmd`：每个实验的 GHDL 运行批处理，内容是 `cd /d build\ghdl` 后执行 `ghdl -r --std=93 <顶层> --assert-level=error --vcd=<顶层>.vcd`，再打印 `[exit code: %ERRORLEVEL%]`。**注意不要在这些批处理里加 `title` 行**，它会覆盖承载窗口的标题导致截图脚本找不到窗口。
- `tcl-lab0X.tcl`：GTKWave 启动脚本，用 `gtkwave::addSignalsFromList` 加入该实验要观察的信号，再用 `gtkwave::/Time/Zoom/Zoom_Full`（实验六用 `setZoomRangeTimes 0 2000000000000`）设置时间范围。

## 五、与旧图的关系

`reports/lab01-keypad/waveform.png` 等旧图是用 Python + matplotlib 从 VCD 数据重绘的示意图，适合排版，但不属于"工具实际运行截图"。本目录的图片与它们并存：旧图用于报告正文的注释波形，本目录用于证明"仿真确实跑过、GTKWave 确实打开过"。

## 六、局限

- 本目录只覆盖仿真的软件侧证据，不含板级实测照片或示波器截图；板级部分见报告正文的测试步骤与实验记录。
- GTKWave 3.3.100 与 GHDL 0.31 的 GHW 格式不兼容，因此波形统一用 VCD；VCD 不含枚举类型名（例如 `phase_t` 的状态名），实验三的状态只能通过 `dut.active_mode` 的编码值判读。
- 截图为 96 DPI 下的原始像素，未做缩放；在高分屏上查看时请按 100% 比例阅读，避免文字重采样后变糊。

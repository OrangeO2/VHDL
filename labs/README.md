# 实验工程

## 选题记录

本组选题为实验一、实验二、实验三和实验九，另补充完成实验四和实验六。两次检测都在周三 18:00–21:00、4-103：2026-12-02（第 12 周）交实验一和实验二，2026-12-16（第 14 周）交实验三和实验九。时间批次见[评分与验收](../docs/评分与验收.md#检测安排)。

| 类别 | 当前选题 | 检测场次 |
| --- | --- | --- |
| 基础实验 | [实验一，键入系统](lab01-keypad/README.md) | 第一次（2026-12-02） |
| 实验二至四中的两项 | [实验二，PWM 呼吸灯](lab02-breath/README.md) | 第一次（2026-12-02） |
| 实验二至四中的两项 | [实验三，交通指示系统](lab03-traffic/README.md) | 第二次（2026-12-16） |
| 实验五至九中的一项 | [实验九，简易 CPU](lab09-mcpu/README.md) | 第二次（2026-12-16） |
| 补充完成 | [实验四，数字时钟](lab04-clock/README.md)和[实验六，温度计](lab06-temperature/README.md) | 不单独送检 |

## 工程组织

选定实验后，按以下方式存放工程；目录名中的 `NN` 使用课程实验编号。此结构是本仓库的组织约定。

```text
labs/
  labNN-name/
    README.md       功能、顶层实体、工具版本、引脚、复现与演示方法
    rtl/            可综合 VHDL 源文件
    tb/             Testbench、仿真输入数据和运行脚本
    constraints/    引脚及时序约束，例如 .lpf、.sdc
    project/        Diamond 工程文件，例如 .ldf
```

运行仿真后记录输入条件、预期行为和波形分析；上板后记录操作步骤、实际结果、资源用量和现场修改过程。生成的日志、波形和综合输出由 `.gitignore` 排除，报告需要的波形截图和资源统计整理到 `reports/`。

课程 MCPU 例程保留在[原始参考资料](../docs/资料索引.md#实验九)中。可综合版本、最小公倍数程序、原例与上板版的波形分析见[实验九](lab09-mcpu/README.md)。

## GHDL 仿真

在仓库根目录的 PowerShell 中运行 `.\labs\simulate.ps1`。脚本使用 PATH 中的 GHDL 编译六个设计，分别运行自检 Testbench，断言失败时返回错误。波形保存在 `build/ghdl/` 下的 `tb_keypad.ghw`、`tb_breath_led.ghw`、`tb_traffic_light.ghw`、`tb_digital_clock.ghw`、`tb_thermometer.ghw` 和 `tb_mcpu.ghw`。例如用本机 GTKWave 查看实验一：

```powershell
& 'C:\gtkwave\bin\gtkwave.exe' '.\build\ghdl\tb_keypad.ghw'
```

注意：本机 GTKWave 3.3.100 无法读取 GHDL 0.31 生成的 GHW（报 `ghw_read_type: unknown type 36`），查看波形请改用 VCD 输出，例如运行 `ghdl -r --std=93 tb_keypad --assert-level=error --vcd=tb_keypad.vcd` 后打开 `build/ghdl/tb_keypad.vcd`。六个实验的真实运行截图与完整复现步骤见[仿真运行截图](../reports/第046组/仿真截图/README.md)。

## Diamond 下载

1. 在 Diamond 3.12 打开对应实验的 `project/*.ldf`，确认器件为 `LCMXO2-4000HC-4MG132C`。Process 视图选 Export Files 下的 JEDEC File 并运行，完成综合、映射、布局布线和导出。本机已用 12 MHz 正式参数生成了六个工程的 JEDEC。要重新导出，可在仓库根目录运行：

   ```powershell
   $diamond = 'C:\lscc\diamond\3.12\bin\nt64\pnmainc.exe'
   # 本机用户设置中已有许可证，新终端通常自动继承
   if (!$env:LM_LICENSE_FILE) { $env:LM_LICENSE_FILE = [Environment]::GetEnvironmentVariable('LM_LICENSE_FILE', 'User') }
   & $diamond labs/export_jed.tcl labs/lab01-keypad/project/keypad.ldf
   & $diamond labs/export_jed.tcl labs/lab02-breath/project/breath_led.ldf
   & $diamond labs/export_jed.tcl labs/lab03-traffic/project/traffic_light.ldf
   & $diamond labs/export_jed.tcl labs/lab04-clock/project/digital_clock.ldf
   & $diamond labs/export_jed.tcl labs/lab06-temperature/project/thermometer.ldf
   & $diamond labs/export_jed.tcl labs/lab09-mcpu/project/mcpu_board.ldf
   ```

2. 将可传数据的 Micro-USB 线接到**核心板**。在 Tools → Programmer 中选择扫描 JTAG 链，检测到 USB2 下载线（通常为 FTUSB-0）后扫描器件，应出现 LCMXO2-4000HC。若仅见 CP2102 串口，请检查是否接到了底板的 USB 转串口接口。若下载线列表为空，重新检查核心板数据线、USB 端口和 FTDI 驱动，再扫描。
3. 双击检测到的器件，选择内部 Flash 的 `FLASH Erase,Program,Verify`，加载本次要测的 `.jed`，执行 Program。此操作会替换板上的原配置；Programmer 报 PASS 后按相应实验说明逐项操作。
4. 建议先下载实验二验证 LED8 和时钟，再下载实验一验证矩阵键。每次记录文件名、Programmer 结果、操作和观察到的现象。现场修改源文件后重新导出并下载。

| 实验 | GHDL 自检 | Diamond 输出（相对各自工程目录） | 寄存器 / LUT4 | 布线后 12 MHz 时序 |
| --- | --- | --- | --- | --- |
| 一 | 20 键、两种更新时机、消抖和保持通过 | `impl1/keypad_impl1.jed` | 219 / 342 | setup、hold 均 0 错误 |
| 二 | 四档周期、PWM 导通拍数、四档峰值、暂停及复位通过 | `impl1/breath_led_impl1.jed` | 82 / 188 | setup、hold 均 0 错误 |
| 三 | 两种配时、独立倒计时、红黄绿切换、双黄闪、全红和复位通过 | `impl1/traffic_light_impl1.jed` | 39 / 119 | setup、hold 均 0 错误 |
| 四 | 六位串行扫描、时分秒调节、跨午夜、12／24 小时显示及复位通过 | `impl1/digital_clock_impl1.jed` | 167 / 407 | setup、hold 均 0 错误 |
| 六 | 1-Wire、CRC、正负温 C/F、极值、单位切换及断线恢复通过 | `impl1/thermometer_impl1.jed` | 313 / 781 | setup、hold 均 0 错误 |
| 九 | 原例写回序列、修改输入、16 位最小公倍数、复位重跑及 LED 输出通过 | `impl1/mcpu_board_impl1.jed` | 54 / 93 | setup、hold 均 0 错误 |

六个工程的 DRC 均为 0 错误、0 警告。资源统计见 `impl1/*_impl1.mrp`，实现后的时序见 `impl1/*_impl1.twr`，最终引脚见 `impl1/*_impl1.pad`。LSE 读取顶层时报告替换同名网表，随后正常生成顶层。综合阶段提示没有单独的 SDC，时钟约束来自 LPF。布局布线提示板载晶振脚 C1 经普通布线进入主时钟网，六个工程在该实际引脚上均满足 12 MHz 时序约束。

## Limitations

实物测试进度见[实验一键入系统](lab01-keypad/README.md#本机上板记录)、[实验二呼吸灯](lab02-breath/README.md#本机上板记录)、[实验三交通指示系统](lab03-traffic/README.md#构建下载与现场修改)、[实验四数字时钟](lab04-clock/README.md)、[实验六温度计](lab06-temperature/README.md)与[实验九简易 CPU](lab09-mcpu/README.md#工程仿真与实物记录)。

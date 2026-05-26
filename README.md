<div align="center">

# RISCV-Pipeline

2025 WHU 计算机系统综合设计项目：基于 RISC-V 的五级流水线 CPU，附带汇编/COE 工具链和轻量仿真平台。

[快速开始](#快速开始) · [使用方式](#使用方式) · [汇编与 COE 工具](#汇编与-coe-工具) · [代码地图](#代码地图) · [CPU 与仿真结构](#cpu-与仿真结构)

</div>

## 项目简介

RISCV-Pipeline 是一个面向计算机系统综合设计课程的 RISC-V 实验仓库。仓库包含单周期 CPU、五级流水线 CPU、Vivado COE 初始化文件、iVerilog/GTKWave 仿真流程，以及课程板级 SoC 顶层文件。

这个项目的核心目标很直接：写汇编程序，转换成可加载的 COE，指定一个 CPU 实现运行仿真，再通过结果日志和波形检查 CPU 行为。

适用场景：

- 阅读 RV32I CPU 的数据通路、控制器、流水线寄存器、冒险处理和基础异常/中断通路。
- 将 `.S` / `.asm` 汇编程序转换成 `.coe`，用于仿真或 Vivado ROM 初始化。
- 将已有 `.coe` 反汇编成 `.S`，辅助分析测例行为。
- 通过根目录 Makefile 指定 CPU、指令 COE、数据 COE，完成仿真和波形查看。

## 功能特性

| 能力 | 说明 |
| --- | --- |
| RV32I 实验 CPU | 包含单周期 CPU 与五级流水线 CPU 两套实现 |
| 流水线联调 | 支持 IF、ID、EX、MEM、WB 五级流水线观察 |
| 冒险处理 | 包含前递、load-use stall、跳转/分支 flush 等课程核心逻辑 |
| 指令/数据 COE | 仿真时可分别加载指令存储器 COE 与数据存储器 COE |
| 汇编工具 | `.S` / `.asm` 与 Vivado `.coe` 双向转换 |
| 波形查看 | Makefile 自动编译、运行、生成 VCD，并可打开 GTKWave |
| 板级框架 | 保留 CPU、ROM、RAM、MIO、LED、数码管、计数器等连接关系 |

## 快速开始

Debian/Ubuntu 上可以这样安装基础仿真工具：

```bash
sudo apt install iverilog gtkwave
```

先运行一次默认仿真。默认 CPU 是 `CPU/pipeline_cpu`，默认程序是 `asmcoe/out/testac.coe`：

```bash
make run
```

如果只想检查 Verilog 是否能通过编译：

```bash
make lint
```

如果要打开 GTKWave 看波形：

```bash
make wave
```

直接运行 `make` 等价于 `make wave`，会编译、仿真并尝试打开 GTKWave。无桌面环境或不想自动打开窗口时，可以使用：

```bash
make wave OPEN_WAVE=0
```

查看当前 Makefile 会使用的 CPU、COE、停止周期等配置：

```bash
make info
```

## 使用方式

根目录 `Makefile` 是统一仿真入口。命令行传参优先级高于 Makefile 里的默认配置，因此既可以直接改 Makefile，也可以在命令后临时覆盖参数。

常用目标：

| 命令 | 作用 |
| --- | --- |
| `make run` | 编译并运行仿真 |
| `make wave` | 编译、运行仿真，并按配置打开 GTKWave |
| `make lint` | 只做 Verilog 编译检查 |
| `make info` | 显示本次仿真会使用的参数 |
| `make list-coe` | 列出可用 COE 示例 |
| `make clean` | 清理本地仿真产物 |

常用参数：

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `CPU_DIR` | `CPU/pipeline_cpu` | 要加载的 CPU 目录，可用相对路径或绝对路径 |
| `CPU` | 空 | 简写入口，支持 `single`、`pipeline` 或自定义 CPU 目录 |
| `COE` | `asmcoe/out/testac.coe` | 指令存储器初始化文件 |
| `DM_COE` | 空 | 数据存储器初始化文件，不指定时数据内存清零 |
| `STOP_INSTR` | `200` | 仿真停止前等待的时钟计数 |
| `OPEN_WAVE` | `1` | `make wave` 时是否自动打开 GTKWave |

运行单周期 CPU：

```bash
make run CPU=single COE=asmcoe/out/testac.coe STOP_INSTR=20
```

运行五级流水线 CPU：

```bash
make run CPU=pipeline COE=asmcoe/out/testac.coe STOP_INSTR=200
```

运行带数据内存初始化的程序：

```bash
make run \
  CPU_DIR=CPU/pipeline_cpu \
  COE=asmcoe/out/I_pipemem37.coe \
  DM_COE=asmcoe/out/D_snakeDEMO.coe \
  STOP_INSTR=500
```

使用绝对路径加载外部 CPU 或程序也可以：

```bash
make run \
  CPU_DIR=/abs/path/to/cpu_dir \
  COE=/abs/path/to/program.coe
```

仿真底层通过 Verilog plusarg 接收文件路径。一般不需要手写这些参数，Makefile 会自动传给 `vvp`；调试时看到的真实格式如下：

```text
+COE=<instruction.coe>
+DM_COE=<data.coe>
+VCD=<wave.vcd>
+RESULTS=<result.txt>
```

## 汇编与 COE 工具

`asmcoe` 是汇编程序与 COE 文件的转换工具。输入文件后缀决定转换方向：

- 输入 `.S` 或 `.asm`：汇编并生成 Vivado 可读的 `.coe`。
- 输入 `.coe`：反汇编并生成统一后缀的 `.S`。

安装反汇编工具环境:

```bash
sudo apt install gcc-riscv64-unknown-elf
```

如果你的系统提供的是其他前缀的 RISC-V 工具链，只要包含 `as`、`ld`、`objcopy`、`objdump` 这四个命令即可；运行时用 `RISCV_PREFIX` 覆盖默认前缀。

进入工具目录：

```bash
cd asmcoe
```

汇编转 COE：

```bash
make ../path/to/program.S
```

COE 反汇编：

```bash
make ../path/to/program.coe
```

也可以显式指定输入文件：

```bash
make FILE=../path/to/program.S
make FILE=../path/to/program.coe
```

默认工具链前缀是 `riscv64-unknown-elf-`。如本机工具链前缀不同，可以覆盖：

```bash
make FILE=../path/to/program.S RISCV_PREFIX=riscv64-elf-
```

最终产物统一放在 `asmcoe/out/`，只保留 `.S` 与 `.coe`。

## 代码地图

```text
.
├── CPU/
│   ├── single_cpu/        # 单周期 CPU
│   └── pipeline_cpu/      # 五级流水线 CPU
├── asmcoe/
│   ├── src/               # 汇编/COE 转换脚本与链接脚本
│   ├── out/               # 示例程序与可直接加载的 COE
│   └── Makefile           # 转换工具入口
├── docs/
│   └── schematic.pdf      # 顶层连接示意图
├── edfile/                # 板级顶层与外设 RTL
├── sim/                   # iVerilog 仿真顶层、IM/DM 模型、testbench
├── Makefile               # 根目录统一仿真入口
├── LICENSE
└── README.md
```

## CPU 与仿真结构

`CPU/single_cpu` 是单周期 CPU 基线实现，适合用来理解 PC、NPC、寄存器堆、立即数扩展、ALU、控制器和数据存储器之间的基本组合关系。

`CPU/pipeline_cpu` 是本项目的核心实现，采用典型五级流水线：

```text
IF -> ID -> EX -> MEM -> WB
```

主要模块：

| 模块 | 作用 |
| --- | --- |
| `SCPU.v` | CPU 顶层，提供统一外部接口 |
| `GRE_array.v` | 流水级间寄存器 |
| `ctrl.v` | 指令译码与控制信号生成 |
| `alu.v` | 算术逻辑运算 |
| `RF.v` | 32 个通用寄存器 |
| `EXT.v` | RISC-V 立即数扩展 |
| `NPC.v` | 下一条 PC 选择 |
| `forwarding.v` | EX 阶段数据前递 |
| `hazard.v` | load-use、跳转、异常相关停顿与清除 |
| `ExceptionCtrl.v` | 基础异常/中断控制路径 |

`sim/sccomp.v` 是轻量 SoC 仿真顶层：

- `im.v` 通过 `+COE=...` 加载指令 COE。
- `dm.v` 通过 `+DM_COE=...` 加载数据 COE；不指定时数据内存清零。
- `sccomp_tb.v` 负责时钟、复位、VCD 记录和最终结果打印。
- `sccomp.v` 按统一 `SCPU` 接口例化 CPU，因此可以通过 `CPU_DIR` 切换不同 CPU 实现。

统一后的 `SCPU` 接口如下。新的 CPU 实现只要遵守这组端口，就可以被根目录 Makefile 和 `sim/sccomp.v` 直接加载：

```verilog
module SCPU (
    input         clk,
    input         reset,
    input         MIO_ready,
    input  [31:0] inst_in,
    input  [31:0] Data_in,
    output        mem_w,
    output [31:0] PC_out,
    output [ 2:0] dm_ctrl,
    output [31:0] Addr_out,
    output [31:0] Data_out,
    output        CPU_MIO,
    input         INT
);
```

推荐联调顺序：

1. 先用 `make lint` 排除语法和端口连接问题。
2. 再用 `make run` 看结果日志。
3. 最后用 `make wave` 打开关键波形，观察 `PC`、`instr`、`MemWrite`、`dm_addr`、`dm_din`、`dm_dout` 和 `dm_ctrl`。

## 板级 SoC

`edfile/top.v` 保留了课程板级工程的顶层连接方式。完整连接图见 [docs/schematic.pdf](docs/schematic.pdf)。

关键部件：

| 模块 | 说明 |
| --- | --- |
| `ROM_D` | 指令 ROM，通常由 Vivado IP 和 COE 初始化 |
| `RAM_B` | 数据 RAM，通常由 Vivado IP 生成 |
| `dm_controller` | 根据 `dm_ctrl` 完成字、半字、字节读写整理 |
| `MIO_BUS` | 区分 RAM 与外设地址空间 |
| `SPIO` | LED 与简单 GPIO 输出 |
| `Multi_8CH32` | 多路 32 位数据显示选择 |
| `SSeg7` | 八位七段数码管显示 |
| `Counter_x` | 计数器与中断源 |
| `Enter` | 按钮和拨码输入整理 |
| `clk_div` | 分频产生课程框架中的 CPU/IO 时钟 |

## License

MIT License. See [here](LICENSE) for details.

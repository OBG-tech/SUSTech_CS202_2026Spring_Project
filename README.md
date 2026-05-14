
# CPU Debug & Verification Project

本项目是一个面向 FPGA 的 RISC-V CPU 调试与自动化验证工程。项目目标不是只实现一个普通 CPU，而是让 CPU 支持通过 UART 进行程序加载、运行控制、单步执行、寄存器/PC 查看、指令存储器读写和数据存储器读写，从而配合上位机 CLI 或自动化脚本完成验证。

---

## 1. 项目总体结构

整体结构如下：

```text
PC / Host / CLI / Verification Script
        |
        | UART
        v
+-----------------------------+
| UART Debug Module           |
| - UartRx                    |
| - UartTx                    |
| - DebugController           |
+-----------------------------+
        |
        | Debug Control Signals
        v
+-----------------------------+
| TopDebug                    |
| - Clock Divider             |
| - UART Debug Module         |
| - CPU Top                   |
+-----------------------------+
        |
        v
+------------------------------------------------+
| CPU Top                                        |
|                                                |
|  +------------------+                          |
|  | IFetch           |                          |
|  | - PC             |                          |
|  | - IMem           | <--- Debug 读写指令存储器 |
|  +------------------+                          |
|                                                |
|  +------------------+                          |
|  | Decoder          | <--- Debug 读取寄存器     |
|  | - Control Logic  |                          |
|  | - Register File  |                          |
|  | - Imm Decode     |                          |
|  +------------------+                          |
|                                                |
|  +------------------+                          |
|  | Execute / ALU    |                          |
|  +------------------+                          |
|                                                |
|  +------------------+                          |
|  | DataMemory       | <--- Debug 读写数据存储器 |
|  | - DMem           |                          |
|  +------------------+                          |
|                                                |
|  +------------------+                          |
|  | WriteBack        |                          |
|  +------------------+                          |
+------------------------------------------------+
```

### 1.1 完整 CPU 架构与关键连接

完整架构中，CPU 不是孤立运行的计算核心，而是由 UART debug 通路驱动和观测的可验证 CPU。`TopDebug`
是 FPGA 对外的顶层封装，内部需要同时实例化 `UartRx`、`UartTx`、`DebugController`、`Clock Divider`
和 `CPU Top`。其中 `DebugController` 是 UART debug 通路的控制核心：它接收 `UartRx` 输出的命令字节，
产生 CPU 运行控制、寄存器读取、IMem/DMem debug 访问等信号，并通过 `UartTx` 返回 ACK、PONG 或读出的数据。

数据流、控制流和 debug 流应按下面的方式连接：

```text
PC / CLI / Verification Script
    |
    | FPGA pins: clk, rst_n, rx_pin, tx_pin
    v
+--------------------------------------------------------------------------------+
| TopDebug                                                                       |
|                                                                                |
| External inputs : clk, rst_n, rx_pin                                           |
| External output : tx_pin                                                       |
| Internal modules: UartRx, UartTx, DebugController, Clock Divider, CPU Top      |
|                                                                                |
|  clk,rst_n,rx_pin                                                              |
|        |                                                                       |
|        v                                                                       |
|  +-------------+   rx_data/rx_valid    +-----------------+   tx_data/start     |
|  | UartRx      | --------------------> | DebugController | ----------------+   |
|  +-------------+                       +--------+--------+                 |   |
|                                            ^     |                         v   |
|                                            |     | tx_busy       +--------+    |
|                                            |     +------------> | UartTx |     |
|                                            |                  +----+---+       |
|                                            |                       |           |
|                                            +-----------------------+           |
|                                                               tx_pin           |
|                                                                                |
|  +----------------+                                                            |
|  | Clock Divider  |  clk -> cpu_clk                                            |
|  +--------+-------+                                                            |
|           |                                                                    |
|           v                                                                    |
|  +-------------------------------------------------------------------------+   |
|  | CPU Top                                                                 |   |
|  |                                                                         |   |
|  | DebugController -> CPU:                                                 |   |
|  |   cpu_halt, cpu_step, cpu_reset                                         |   |
|  |   dbg_reg_addr              <- dbg_reg_data                             |   |
|  |   inst_dbg_en, inst_wr_en, inst_dbg_addr, inst_wr_data <- inst_rd_data  |   |
|  |   dmem_dbg_en, dmem_wr_en, dmem_dbg_addr, dmem_wr_data <- dmem_rd_data  |   |
|  |   dbg_pc -> DebugController                                             |   |
|  |                                                                         |   |
|  | +---------+  instruction  +---------+  reg/imm/ctrl  +---------------+  |   |
|  | | IFetch  | ------------> | Decoder | -------------> | Execute / ALU |  |   |
|  | | PC/IMem |               | RegFile |                +-------+-------+  |   |
|  | +----+----+               +----+----+                        |          |   |
|  |      ^                         ^                             v          |   |
|  |      | inst debug              | reg debug             +---------------+|   |
|  |      |                         |                       | DataMemory    ||   |
|  |      |                         |                       | DMem          ||   |
|  |      |                         |                       +-------+-------+|   |
|  |      |                         |                               |        |   |
|  |      |                         | mem_read_data                 v        |   |
|  |      |                         |                       +---------------+|   |
|  |      |                         +---------------------- | WriteBack     ||   |
|  |      |                                                 +-------+-------+|   |
|  |      |                                                         |        |   |
|  |      +------------------------- write_data / rd / RegWrite ----+        |   |
|  +-------------------------------------------------------------------------+   |
+--------------------------------------------------------------------------------+
```

关键连接如下：

| 连接位置 | 输入 | 输出 | 作用 |
|---|---|---|---|
| Host/CLI -> TopDebug | `clk`, `rst_n`, `rx_pin` | `tx_pin` | FPGA 顶层对外连接时钟、复位和 UART 引脚 |
| TopDebug 内部 | `UartRx`, `UartTx`, `DebugController`, `Clock Divider`, `CPU Top` | UART 字节流、debug/control 信号、CPU 返回数据 | 顶层必须例化这些模块并完成互连 |
| TopDebug -> UartRx | `clk`, `rst_n`, `rx_pin` | `rx_data[7:0]`, `rx_valid` | 把串口 bit 流恢复为命令字节 |
| TopDebug -> UartTx | `clk`, `rst_n`, `tx_data[7:0]`, `tx_start` | `tx_pin`, `tx_busy` | 把返回字节重新编码为串口 bit 流 |
| TopDebug -> CPU Top | `cpu_clk`, `rst_n`, `cpu_halt`, `cpu_step`, `cpu_reset`, IMem/DMem/Register debug 信号 | `dbg_pc`, `dbg_reg_data`, `inst_rd_data`, `dmem_rd_data` | 把 `DebugController` 产生的控制/debug 信号连接到 CPU 内部 debug 接口 |
| DebugController -> UartTx | `tx_busy` | `tx_data[7:0]`, `tx_start` | 将 ACK、PONG 或 32-bit 数据返回上位机 |
| DebugController -> CPU 控制 | UART 命令 `reset/run/halt/step` | `cpu_halt`, `cpu_step`, `cpu_reset` | 控制 CPU 暂停、运行、单步和软复位 |
| DebugController -> Register File | `dbg_reg_addr[4:0]` | `dbg_reg_data[31:0]` | 读取指定通用寄存器，通常由 Decoder/Register File 暴露 |
| DebugController -> IFetch/IMem | `inst_dbg_en`, `inst_wr_en`, `inst_dbg_addr[31:0]`, `inst_wr_data[31:0]` | `inst_rd_data[31:0]` | 通过 debug 地址读写指令存储器，用于加载和检查程序 |
| DebugController -> DataMemory/DMem | `dmem_dbg_en`, `dmem_wr_en`, `dmem_dbg_addr[31:0]`, `dmem_wr_data[31:0]` | `dmem_rd_data[31:0]` | 通过 debug 地址读写数据存储器，用于检查程序结果 |
| IFetch -> DebugController | `pc` 内部寄存器 | `dbg_pc[31:0]` | 返回当前 PC |
| IFetch -> Decoder | `pc`, `branch`, `zero`, `imm`, `cpu_halt` | `instruction[31:0]`, `dbg_pc` | 正常运行时按 PC 取指；暂停时保持 PC |
| Decoder -> Execute | `instruction[31:0]`, `write_data`, `RegWrite` | `reg_out1`, `reg_out2`, `imm`, `ALUOp`, `ALUSrc`, `MemRead`, `MemWrite`, `MemtoReg`, `Branch` | 指令译码、寄存器读取、立即数生成和控制信号生成 |
| Execute -> DataMemory | `reg_out1`, `reg_out2/imm`, `ALUOp` | `alu_result`, `zero`, `branch_target` | 执行 ALU 运算、访存地址计算和分支条件判断 |
| DataMemory -> WriteBack | `alu_result`, `reg_out2`, `MemRead`, `MemWrite`, debug DMem 信号 | `mem_read_data`, `dmem_rd_data` | 正常 load/store 或 debug DMem 读写 |
| WriteBack -> Register File | `alu_result`, `mem_read_data`, `MemtoReg`, `rd`, `RegWrite` | `write_data` | 选择 ALU 或内存结果写回寄存器 |

因此完整 CPU 顶层建议至少暴露下面这些接口，用于被 `TopDebug` 连接：

```verilog
module cpu_top (
    input         clk,           // CPU 工作时钟
    input         rst_n,         // CPU 低电平有效复位信号

    // CPU control from DebugController
    input         cpu_halt,      // 暂停 CPU 执行，保持 PC 和内部状态
    input         cpu_step,      // 单步执行使能，用于让 CPU 前进一步
    input         cpu_reset,     // DebugController 触发的 CPU 内部复位信号

    // Register debug read
    input  [4:0]  dbg_reg_addr,  // debug 读取的寄存器地址
    output [31:0] dbg_reg_data,  // debug 读出的寄存器数据

    // Instruction memory debug access
    input         inst_dbg_en,   // 指令存储器 debug 访问使能
    input         inst_wr_en,    // 指令存储器 debug 写使能
    input  [31:0] inst_dbg_addr, // 指令存储器 debug 访问地址
    input  [31:0] inst_wr_data,  // 写入指令存储器的 debug 数据
    output [31:0] inst_rd_data,  // 从指令存储器读出的 debug 数据

    // Data memory debug access
    input         dmem_dbg_en,   // 数据存储器 debug 访问使能
    input         dmem_wr_en,    // 数据存储器 debug 写使能
    input  [31:0] dmem_dbg_addr, // 数据存储器 debug 访问地址
    input  [31:0] dmem_wr_data,  // 写入数据存储器的 debug 数据
    output [31:0] dmem_rd_data,  // 从数据存储器读出的 debug 数据

    // PC debug read
    output [31:0] dbg_pc         // debug 读出的当前 PC 值
);
```

在 CPU 内部，`cpu_step` 应作为 CPU 时钟使能或流水/PC 更新使能参与控制：连续运行时保持有效；暂停时无效；单步时只在足够覆盖一个 CPU 时钟周期的窗口内有效。`cpu_halt` 主要用于保持 PC 和流水状态，`cpu_reset` 用于让 debug 命令触发 CPU 内部状态复位。

---

## 2. 分层说明

本项目可以分为四层：

| 层级 | 组成 | 作用 |
|---|---|---|
| 上位机层 | CLI / Python Verification Script | 发送 UART 命令、加载程序、控制 CPU、读取结果 |
| UART Debug 层 | UartRx / UartTx / DebugController | 解析 UART 命令，生成 CPU debug 信号 |
| FPGA 顶层层 | TopDebug / Clock Divider / CPU Top | 连接外部引脚、时钟、UART 和 CPU |
| CPU 内部层 | IFetch / Decoder / Execute / DataMemory / WriteBack | 执行 RISC-V 程序，并提供 debug 访问接口 |

---

## 3. TopDebug 顶层模块

`TopDebug` 是 FPGA 工程的顶层模块，负责连接：

- FPGA 时钟和复位；
- UART RX/TX；
- Clock Divider；
- UART Debug Module；
- CPU Top。

CPU 顶层需要连接 CPU 控制、寄存器读取、IMem debug、DMem debug 和 PC debug 等接口，例如：

```verilog
// CPU control
.cpu_halt   (cpu_halt),
.cpu_step   (cpu_step),
.cpu_reset  (cpu_reset),

// Register read
.dbg_reg_addr (dbg_reg_addr),
.dbg_reg_data (dbg_reg_data),

// Instruction memory debug
.inst_dbg_en   (inst_dbg_en),
.inst_wr_en    (inst_wr_en),
.inst_dbg_addr (inst_dbg_addr),
.inst_wr_data  (inst_wr_data),
.inst_rd_data  (dbg_inst_data),

// Data memory debug
.dmem_dbg_en   (dmem_dbg_en),
.dmem_wr_en    (dmem_wr_en),
.dmem_dbg_addr (dmem_dbg_addr),
.dmem_wr_data  (dmem_wr_data),
.dmem_rd_data  (dmem_rd_data),

// PC
.dbg_pc (dbg_pc)
```

这些接口用于让 DebugController 控制 CPU、读写指令/数据存储器、读取寄存器和 PC [1]。

---

## 4. UART Debug Module

UART Debug Module 负责把上位机发送的 UART 命令转换为 CPU 可识别的 debug 控制信号。

一般包含：

```text
UART Debug Module
├── UartRx
├── UartTx
└── DebugController
```

### 4.1 UartRx

负责接收串口字节流。

### 4.2 UartTx

负责把 CPU 返回的数据通过 UART 发回上位机。

### 4.3 DebugController

负责解析命令并产生 debug 信号。

例如，上位机发送：

```text
wi 0x00000000 0x00100093
```

DebugController 应解析为：

```verilog
inst_dbg_en   = 1'b1;
inst_wr_en    = 1'b1;
inst_dbg_addr = 32'h00000000;
inst_wr_data  = 32'h00100093;
```

随后 IMem 在写使能有效时写入该机器码。

---

## 5. CPU Top 模块

`CPU Top` 是 CPU 的顶层模块，需要在传统 CPU 接口基础上增加 debug 接口。

推荐接口包括：

```verilog
input         clk;
input         rst;

// CPU control
input         cpu_halt;
input         cpu_step;
input         cpu_dbg_reset;

// Register debug read
input  [4:0]  dbg_reg_addr;
output [31:0] dbg_reg_data;

// Instruction memory debug
input         inst_dbg_en;
input         inst_wr_en;
input  [31:0] inst_dbg_addr;
input  [31:0] inst_wr_data;
output [31:0] inst_rd_data;

// Data memory debug
input         dmem_dbg_en;
input         dmem_wr_en;
input  [31:0] dmem_dbg_addr;
input  [31:0] dmem_wr_data;
output [31:0] dmem_rd_data;

// PC debug
output [31:0] dbg_pc;
```

其中 `cpu_halt` 用于暂停 CPU，`cpu_dbg_reset` 用于 Debug 软复位，`dbg_reg_addr/dbg_reg_data` 用于寄存器读取 [1]。

---

## 6. IFetch 模块

`IFetch` 负责：

1. 维护 PC；
2. 根据 PC 从 IMem 取指；
3. 处理分支或跳转后的 PC 更新；
4. 在 `cpu_halt` 有效时暂停 PC；
5. 将 IMem debug 接口连接到 IMem。

### 6.1 普通取指路径

```text
PC -> IMem -> instruction
```

### 6.2 Debug 访问路径

```text
UART -> DebugController -> inst_dbg_* -> IFetch -> IMem
```

### 6.3 关键 debug 信号

| 信号 | 作用 |
|---|---|
| `cpu_halt` | 暂停 CPU/PC 更新 |
| `inst_dbg_en` | 使用 debug 地址访问 IMem |
| `inst_wr_en` | IMem 写使能 |
| `inst_dbg_addr` | debug 访问 IMem 的地址 |
| `inst_wr_data` | 写入 IMem 的 32-bit 数据 |
| `inst_rd_data` | 从 IMem 读出的数据 |

IMem 写入的有效条件应为：

```verilog
inst_dbg_en && inst_wr_en
```

也就是说，`inst_wr_en` 是写使能，但它应只在 `inst_dbg_en` 有效时参与写入。

---

## 7. IMem 指令存储器

IMem 是指令存储器，应支持两种访问方式。

### 7.1 CPU 正常访问

CPU 正常运行时：

```text
pc_addr -> IMem -> inst
```

### 7.2 Debug 访问

调试器通过 UART 写入或读取 IMem：

```verilog
inst_dbg_addr;
inst_wr_data;
inst_dbg_en;
inst_wr_en;
inst_rd_data;
```

推荐逻辑：

```verilog
always @(posedge clk) begin
    if (inst_dbg_en) begin
        if (inst_wr_en) begin
            mem[inst_dbg_addr[31:2]] <= inst_wr_data;
        end

        inst_rd_data <= mem[inst_dbg_addr[31:2]];
    end else begin
        inst <= mem[pc_addr[31:2]];
    end
end
```

验证流程中，需要通过 UART 发送汇编后的 RISC-V machine code hex 文件，将指令加载到 CPU memory 中；CLI 也支持 `wi/ri` 命令直接读写 instruction memory [2]。

---

## 8. Decoder 模块

Decoder 的普通功能包括：

1. 解析 instruction；
2. 拆分 opcode、rd、funct3、rs1、rs2、funct7；
3. 产生控制信号；
4. 读取寄存器堆；
5. 生成立即数；
6. 提供写回寄存器地址；
7. 根据项目结构，可能包含 Control、Register File 和 ImmGen。

在 Debug 设计中，Decoder 需要增加寄存器 debug 读取逻辑，即新增：

```verilog
input  [4:0]  dbg_reg_addr;
output [31:0] dbg_reg_data;
```

参考逻辑：

```verilog
assign dbg_reg_data = (dbg_reg_addr == 5'd0) ? 32'b0 :
                      regFile[dbg_reg_addr];
```

该接口允许外部 DebugController 读取指定寄存器的值 [1]。

---

## 9. Execute / ALU 模块

Execute / ALU 负责执行算术逻辑运算和地址计算。

常见功能包括：

- ADD；
- SUB；
- AND；
- OR；
- XOR；
- SLT；
- SLTU；
- SLL；
- SRL；
- SRA；
- load/store 地址计算；
- branch 条件判断。

随机测试示例覆盖了 R-Type ALU、U-Type、I-Type ALU 和 Load 指令等，例如 ADD、SUB、AND、OR、XOR、SLT、SLTU、SLL、SRL、SRA、LUI、ADDI、LW 等 [2]。

---

## 10. DataMemory 模块

`DataMemory` 负责 CPU 的 load/store 访问，同时也要支持 debug 读写 DMem。

### 10.1 CPU 正常访问

```text
ALU result -> DMem address
store data -> DMem write data
DMem read data -> WriteBack
```

### 10.2 Debug 访问

DebugController 可以通过 UART 访问数据存储器：

```verilog
dmem_dbg_en;
dmem_wr_en;
dmem_dbg_addr;
dmem_wr_data;
dmem_rd_data;
```

Debug 访问时，需要在 CPU 正常访存地址和 Debug 地址之间进行选择。例如：

```verilog
wire [31:0] uram_addr_mux = dmem_dbg_en_sync ? dmem_dbg_addr_sync : addr;

wire uram_wea = dmem_dbg_en_sync ? 
                dmem_wr_en_sync : 
                (MemWrite && !isIOAccess);

wire [31:0] uram_din = dmem_dbg_en_sync ? 
                       dmem_wr_data_sync : 
                       writeData;

assign dmem_rd_data = memReadData;
```

这表示当 `dmem_dbg_en_sync` 有效时，DMem 的地址、写使能和写数据来自 Debug 通道；否则来自 CPU 正常执行路径 [1]。

CLI 支持 `wd/rd` 命令直接读写 data memory [2]。

---

## 11. DMem 数据存储器

DMem 是数据存储器，和 IMem 类似，推荐实现为 BRAM，并支持：

- CPU load/store；
- Debug 读写；
- 同步读；
- 地址按 word 对齐访问。

---

## 12. Clock Divider 与时钟域

项目中可能存在多个时钟频率。例如 DebugController 运行在较高频率，而 CPU/BRAM 可能运行在较低频率。

因此，debug 信号进入 CPU 或 BRAM 访问路径前，建议同步，例如：

```verilog
reg        inst_dbg_en_sync;
reg        inst_wr_en_sync;
reg [31:0] inst_dbg_addr_sync;
reg [31:0] inst_wr_data_sync;
```

DMem debug 信号也建议同步：

```verilog
reg        dmem_dbg_en_sync;
reg        dmem_wr_en_sync;
reg [31:0] dmem_dbg_addr_sync;
reg [31:0] dmem_wr_data_sync;
```

---

## 13. CLI 与自动化验证流程

CLI 可以通过 UART 直接和 FPGA CPU 通信，支持以下命令 [2]：

| 命令 | 功能 |
|---|---|
| `ping` | 检查 UART 连接 |
| `reset` | 复位 CPU |
| `run` | 让 CPU 连续运行 |
| `halt` | 暂停 CPU |
| `step` | 单步执行一条指令 |
| `reg` | 查看寄存器 |
| `pc` | 查看 PC |
| `wi` | 写 instruction memory |
| `ri` | 读 instruction memory |
| `wd` | 写 data memory |
| `rd` | 读 data memory |

典型测试流程：

1. 烧录 FPGA bitstream；
2. 准备 RISC-V machine code hex 文件；
3. 通过 UART 把 hex 指令加载到 CPU memory；
4. 通过 `reset/run/halt/step` 控制 CPU；
5. 通过 `reg/pc/rd` 查看 CPU 状态或输出结果；
6. 将硬件计算结果与期望值进行比较。

---

## 14. Debug 信号汇总

### 14.1 CPU 控制信号

| 信号 | 方向 | 说明 |
|---|---|---|
| `cpu_halt` | input | 暂停 CPU |
| `cpu_step` | input | 单步执行 |
| `cpu_dbg_reset` / `cpu_reset` | input | Debug 软复位 |

其中 `cpu_step` 用于单步执行，通常在 `cpu_halt=1` 时有效 [1]。

### 14.2 Register Debug

| 信号 | 方向 | 说明 |
|---|---|---|
| `dbg_reg_addr` | input | 要读取的寄存器编号 |
| `dbg_reg_data` | output | 返回的寄存器数据 |

### 14.3 Instruction Memory Debug

| 信号 | 方向 | 说明 |
|---|---|---|
| `inst_dbg_en` | input | 启用 IMem debug 访问 |
| `inst_wr_en` | input | IMem debug 写使能 |
| `inst_dbg_addr` | input | IMem debug 地址 |
| `inst_wr_data` | input | IMem debug 写数据 |
| `inst_rd_data` | output | IMem debug 读数据 |

### 14.4 Data Memory Debug

| 信号 | 方向 | 说明 |
|---|---|---|
| `dmem_dbg_en` | input | 启用 DMem debug 访问 |
| `dmem_wr_en` | input | DMem debug 写使能 |
| `dmem_dbg_addr` | input | DMem debug 地址 |
| `dmem_wr_data` | input | DMem debug 写数据 |
| `dmem_rd_data` | output | DMem debug 读数据 |

### 14.5 PC Debug

| 信号 | 方向 | 说明 |
|---|---|---|
| `dbg_pc` | output | 当前 PC 值 |

---

## 15. 推荐目录结构

推荐项目目录结构如下：

```text
project/
├── README.md
├── rtl/
│   ├── TopDebug.v
│   ├── ClockDivider.v
│   ├── uart/
│   │   ├── UartRx.v
│   │   ├── UartTx.v
│   │   └── DebugController.v
│   ├── cpu/
│   │   ├── CPUTop.v
│   │   ├── IFetch.v
│   │   ├── Decoder.v
│   │   ├── Execute.v
│   │   ├── DataMemory.v
│   │   └── WriteBack.v
│   └── memory/
│       ├── imem.v
│       └── dmem.v
├── sim/
│   └── testbench/
├── programs/
│   ├── asm/
│   └── hex/
├── scripts/
│   ├── cli.py
│   └── verify.py
└── constraints/
    └── board.xdc
```

---

## 16. 开发建议

1. 先完成普通 CPU 数据通路；
2. 再给 CPU Top 增加 debug 接口；
3. 修改 IFetch，使 IMem 支持 debug 读写；
4. 修改 DataMemory，使 DMem 支持 debug 读写；
5. 修改 Decoder，使寄存器堆支持 debug 读取；
6. 添加 TopDebug，连接 UART Debug Module 和 CPU；
7. 使用 CLI 的 `wi/ri/wd/rd/reg/pc/run/halt/step` 测试；
8. 最后接入自动化验证脚本。

---

## 17. 一句话总结

本项目的核心结构是：

```text
上位机 CLI / Verification Script
    -> UART
    -> DebugController
    -> CPU Debug Interface
    -> IFetch / IMem / Decoder / DMem / PC
    -> 自动化验证结果
```

它通过 UART Debug 通路把普通 CPU 扩展为可加载程序、可暂停、可单步、可读写内存、可查看寄存器和 PC 的可调试 CPU。

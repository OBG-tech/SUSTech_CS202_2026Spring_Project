# Pipeline 架构优化修改计划

## 1. 目标

根据项目要求，在现有 CPU 工程中完成以下目标：

1. 保留并完善单周期 CPU。
2. 实现并完善流水线 CPU。
3. 将单周期 CPU 和流水线 CPU 整合到同一个 `TopDebug` 顶层模块中。
4. 支持通过开关切换当前运行的 CPU 模式。
5. 支持 debug 模式下暂停、运行和按 CPU 时钟周期单步前进。
6. 能够实时观察寄存器值和流水线 hazard 处理情况。
7. 使用同一测试用例展示流水线 CPU 相比单周期 CPU 的性能提升。
8. 提供包含 data hazard 和 control hazard 的测试汇编代码，并验证通过。

## 2. 当前代码基础

当前工程已经具备以下基础：

1. `cpu_top.sv`：单周期 CPU 顶层。
2. `cpu_top_pipeline.sv`：流水线 CPU 顶层。
3. `TopDebug.sv`：已经实例化单周期 CPU 和流水线 CPU。
4. `big_switch[1]`：当前用于选择 CPU 模式。
   - `0`：单周期 CPU。
   - `1`：流水线 CPU。
5. `DebugController.v`：支持 UART debug 命令，包括 `reset`、`run`、`halt`、`step`、寄存器读取、PC 读取、指令/数据存储器读写。
6. `cpu_top_pipeline.sv` 中已经包含部分 hazard 处理逻辑：
   - forwarding。
   - load-use stall。
   - branch/jump flush。
   - 同步 DataMem 读等待。

因此本次修改不需要重写 CPU，而是在现有结构上进行整理、补强和测试。

## 3. 设计取舍

### 3.1 debug step 语义

项目要求强调：

> 需能够通过 debug 模式暂停、控制时钟周期行进，以便实时观察寄存器值和 hazard 解决情况。

因此本项目中建议将 debug `step` 明确定义为：

```text
step = 推进一个 CPU 时钟周期
```

而不是：

```text
step = 执行一条完整 RISC-V 指令
```

原因：流水线 CPU 中一条指令会经历 IF、ID、EX、MEM、WB 多个阶段。如果一次 `step` 直接执行完整指令，就无法逐拍观察 forwarding、stall 和 flush，不利于展示 hazard 解决过程。

### 3.2 关于 jal 单步 PC 延迟现象

当前 IMEM 是同步读，debug 观察到的 PC 是硬件周期状态，不是 ISA 提交状态。因此在 `jal`、branch、load 附近，单步观察 PC 时可能出现一拍或多拍延迟。

该现象在 cycle-level debug 视角下可以接受，但需要在报告和演示中明确说明：

```text
debug step 展示的是硬件流水线逐周期状态，而不是 difftest 风格的一条指令提交状态。
```

如果后续官方 difftest 明确要求 instruction-level step，可以再额外增加 commit 级 debug step，但不建议与本项目的 cycle-level step 混用。

## 4. 修改方案

## 4.1 整理 TopDebug 中的双 CPU 切换

保持当前模式选择方式：

```text
big_switch[1] = 0：选择单周期 CPU
big_switch[1] = 1：选择流水线 CPU
```

需要确认和整理以下行为：

1. 非选中的 CPU 保持 reset 或 halt，避免两个 CPU 同时运行。
2. UART 写指令存储器时，只写入当前选中的 CPU。
3. UART 写数据存储器时，只写入当前选中的 CPU。
4. UART 读取寄存器、PC、DMEM 时，只读取当前选中的 CPU。
5. `cycle_count` 显示当前选中 CPU 的周期计数。

## 4.2 修正 step 跨时钟域逻辑

当前 UART debug 控制器运行在 100MHz，CPU 运行在分频后的 25MHz。当前 `step` 通过拉高若干个 100MHz 周期来覆盖一个 CPU 周期，存在不够精确的问题。

建议增加 CPU 时钟域的一拍 step pulse 逻辑：

目标行为：

```text
run 模式：CPU 每个 cpu_clk 周期运行。
halt 模式：CPU 停止。
step 命令：只在 cpu_clk 域产生 1 个周期的 enable。
```

这样可以保证每次 CLI `step` 精确推进一个 CPU 时钟周期，便于观察流水线阶段变化。

## 4.3 暴露流水线 hazard 调试信号

在 `cpu_top_pipeline.sv` 中增加 debug 输出端口，至少包括：

```verilog
output wire        dbg_stall,
output wire        dbg_flush,
output wire        dbg_mem_stall,
output wire [1:0]  dbg_forward_a,
output wire [1:0]  dbg_forward_b,
output wire [31:0] dbg_if_pc,
output wire [31:0] dbg_id_pc,
output wire [31:0] dbg_ex_pc,
output wire [31:0] dbg_mem_pc,
output wire [31:0] dbg_wb_pc
```

其中：

1. `dbg_stall`：load-use hazard 或其他流水线停顿。
2. `dbg_flush`：branch/jump 导致的流水线冲刷。
3. `dbg_mem_stall`：同步 DataMem 读等待。
4. `dbg_forward_a` / `dbg_forward_b`：ALU 输入 forwarding 来源。
5. `dbg_if_pc` / `dbg_id_pc` / `dbg_ex_pc` / `dbg_mem_pc` / `dbg_wb_pc`：各流水线阶段对应 PC。

## 4.4 增加 hazard 状态显示方式

建议采用两级显示：

### 方式一：LED 快速显示

将关键 hazard 信号接到 LED：

```text
LED 显示建议：
big_led[1] = stall
big_led[2] = flush
big_led[3] = mem_stall
big_led[5:4] = forward_a
big_led[7:6] = forward_b
```

这样可以在 FPGA 板上直接观察 hazard 状态。

### 方式二：UART debug 状态读取

可选增加一个 UART 命令，用于一次性读取流水线调试状态，例如：

```text
IF_PC, ID_PC, EX_PC, MEM_PC, WB_PC, stall, flush, forward_a, forward_b
```

如果时间有限，优先完成 LED 显示；UART 扩展作为增强项。

## 4.5 调整 IMEM 和 DMEM 容量

项目允许将 IMEM 和 DMEM 调整到 16KB 或 32KB。

当前 `DEPTH` 是 word 数量，不是 byte 数量：

```text
512 words  = 2KB
4096 words = 16KB
8192 words = 32KB
```

建议统一使用 16KB：

```verilog
parameter DEPTH = 4096
```

需要修改：

1. `imem.sv`
2. `DataMem.sv`

选择 16KB 的原因：

1. 足够容纳课程测试程序。
2. 资源占用小于 32KB。
3. 比当前 2KB 更符合项目要求。

## 4.6 保持同步 IMEM / DMEM 设计

建议保留当前同步存储器风格，原因：

1. 更容易推断为 FPGA BRAM。
2. 更符合真实 FPGA 存储器时序。
3. 有利于展示 load-use stall 和同步存储器等待。

但需要在报告中说明：

```text
由于 IMEM / DMEM 均采用同步读，debug 单步观察的是每个硬件周期的中间状态，因此 PC 和寄存器更新与 ISA 级单步存在时序差异。
```

## 5. 测试用汇编代码计划

## 5.1 Data hazard + forwarding 测试

目标：验证 EX/MEM forwarding 和 MEM/WB forwarding。

```asm
.text
.globl main

main:
    addi x1, x0, 1
    addi x2, x1, 2      # x2 = 3, depends on x1
    addi x3, x2, 3      # x3 = 6, depends on x2
    add  x4, x3, x2     # x4 = 9, depends on x3 and x2
    sw   x4, 0(x0)

done:
    jal x0, done
```

期望结果：

```text
x1 = 1
x2 = 3
x3 = 6
x4 = 9
DMEM[0] = 9
```

展示点：

```text
相邻依赖指令执行时，forward_a / forward_b 应出现非零值。
```

## 5.2 Load-use hazard 测试

目标：验证 `lw` 后紧跟使用加载结果时，流水线会插入 stall。

```asm
.text
.globl main

main:
    addi x1, x0, 42
    sw   x1, 0(x0)
    lw   x2, 0(x0)
    addi x3, x2, 1      # load-use hazard, x3 should be 43
    sw   x3, 4(x0)

done:
    jal x0, done
```

期望结果：

```text
x2 = 42
x3 = 43
DMEM[1] = 43
```

展示点：

```text
lw 后紧跟 addi 使用 x2 时，stall 或 mem_stall 应拉高。
```

## 5.3 Control hazard + flush + jal 测试

目标：验证 branch taken 和 jal 会触发 flush，错误路径指令不会生效。

```asm
.text
.globl main

main:
    addi x1, x0, 5
    addi x2, x0, 5

    beq  x1, x2, target
    addi x6, x0, 99     # should be flushed/skipped

target:
    addi x6, x0, 7
    jal  x5, end
    addi x7, x0, 99     # should be skipped

end:
    addi x8, x0, 8

done:
    jal x0, done
```

期望结果：

```text
x6 = 7
x7 = 0
x8 = 8
x5 = jal 返回地址
```

展示点：

```text
beq taken 时 flush 拉高。
jal 时 flush 拉高。
被跳过的 addi 指令不应写回寄存器。
```

## 5.4 性能对比测试

使用同一循环程序分别运行在单周期 CPU 和流水线 CPU 上。

建议使用求和循环：

```asm
.text
.globl main

main:
    addi x1, x0, 101    # loop bound = 101
    addi x2, x0, 0      # sum = 0
    addi x3, x0, 1      # i = 1

loop:
    add  x2, x2, x3
    addi x3, x3, 1
    blt  x3, x1, loop

    sw   x2, 0(x0)

done:
    jal x0, done
```

期望结果：

```text
x2 = 5050
DMEM[0] = 5050
```

性能展示建议：

1. 记录单周期 CPU 完成程序所需周期数。
2. 记录流水线 CPU 完成程序所需周期数。
3. 结合 Vivado timing 报告中的最高频率，计算执行时间：

```text
execution_time = cycle_count / Fmax
```

说明：如果两种 CPU 使用同一个 25MHz 时钟，单纯比较 cycle count 不一定能体现 pipeline 优势。流水线 CPU 的主要优势应体现在更高 Fmax 或更短 critical path。

## 6. 仿真测试计划

建议新增或整理以下 testbench：

1. `CPU_data_hazard_tb.sv`
   - 测试 forwarding。
   - 检查最终寄存器和 DMEM 结果。

2. `CPU_load_use_hazard_tb.sv`
   - 测试 load-use stall。
   - 检查 `stall` 或 `mem_stall` 是否出现。
   - 检查最终结果。

3. `CPU_control_hazard_tb.sv`
   - 测试 branch / jal flush。
   - 检查错误路径寄存器没有被写入。

4. `CPU_perf_compare_tb.sv`
   - 使用同一循环程序分别运行单周期 CPU 和流水线 CPU。
   - 输出周期数和结果。

## 7. 实施顺序

建议按以下顺序修改：

1. 整理 `TopDebug.sv` 中双 CPU 切换逻辑。
2. 修正 debug `step` 跨时钟域，保证一次 step 精确推进一个 CPU 时钟周期。
3. 在 `cpu_top_pipeline.sv` 中增加 hazard debug 输出。
4. 在 `TopDebug.sv` 中将 hazard debug 信号接到 LED 或 UART 状态读取命令。
5. 将 IMEM / DMEM 容量调整为 16KB。
6. 编写 data hazard、load-use hazard、control hazard 测试程序。
7. 编写或修复对应 testbench。
8. 运行仿真并记录结果。
9. 在报告中说明 cycle-level debug step 与 ISA-level difftest step 的区别。
10. 使用性能测试程序展示单周期 CPU 和流水线 CPU 的对比。

## 8. 风险与注意事项

1. 不建议当前阶段将 `step` 改成 instruction-level step，否则会削弱逐周期观察 pipeline hazard 的能力。
2. 如果后续 difftest 强制要求一条指令提交级 step，应另增 `commit_valid` / `commit_pc` / `commit-step`，不要替换现有 cycle-level debug step。
3. 同步 IMEM 会导致首次 step 或跳转附近 PC 观察存在延迟，需要在报告中解释。
4. 性能对比时不要只看 cycle count，还应结合 Fmax 或 critical path。
5. 流水线测试必须覆盖：
   - forwarding data hazard。
   - load-use stall。
   - branch taken flush。
   - jal flush。

## 9. 预期最终成果

完成后项目应能够展示：

1. 单周期 CPU 和流水线 CPU 可在同一 Top 模块中切换。
2. 两种 CPU 可运行同一 RISC-V 测试程序。
3. 流水线 CPU 能正确处理 data hazard 和 control hazard。
4. debug 模式可以暂停、运行和逐 CPU 时钟周期单步。
5. 单步时可观察寄存器、PC、stall、flush、forwarding 状态。
6. 使用同一循环测试展示流水线设计的性能优势。

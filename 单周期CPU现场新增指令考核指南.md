# 单周期 CPU 现场新增指令考核指南

本文针对现场考核场景编写：断网环境下使用学生机 Vivado，根据教师现场给出的指令格式、opcode 和 32 位机器码，修改 CPU 硬件设计并将指令写入指令内存测试。本文只面向本项目的**单周期 CPU**，不要求适配 VGA，不要求适配流水线 CPU。

## 1. 现场优先级结论

最稳妥的新增指令类型是：

1. R 型 ALU 指令：`rd = f(rs1, rs2)`。
2. I 型 ALU 指令：`rd = f(rs1, imm)`。
3. 简单 U 型写回指令：`rd = f(imm)`。

尽量避免现场主动设计以下类型：

1. 新 load/store 指令。
2. 新 branch/jump 指令。
3. 多周期乘除法类指令。
4. 同时写多个寄存器或同时写寄存器和内存的指令。
5. 需要异常、中断、CSR 的指令。

原因：当前单周期 CPU 已经有成熟的 ALU 写回路径，新增 ALU 类指令只需要改 3 到 4 个文件；而内存、跳转、多周期指令会牵扯 PC、数据存储器、等待状态和写回时序，现场风险明显更高。

## 2. 本项目单周期 CPU 的关键文件

本项目单周期 CPU 的核心文件在：

```text
CPU_Project/CPU_Project.srcs/sources_1/new/
```

重点文件如下：

| 文件 | 是否常改 | 作用 |
|---|---:|---|
| `CPU_top.sv` | 偶尔 | 单周期 CPU 顶层，连接控制器、寄存器、ALU、取指、数据存储器和写回多路选择器 |
| `Controller.sv` | 必改 | 根据 `opcode` 产生主控制信号，例如 `RegWrite`、`ALUSrc`、`MemWrite`、`Branch`、`WBSel`、`ALUOp` |
| `ALUControl.sv` | 必改 | 根据 `ALUOp`、`funct3`、`funct7` 生成具体 `alu_ctrl` |
| `ALU.sv` | 必改 | 根据 `alu_ctrl` 实现具体算术逻辑运算 |
| `ImmGen.sv` | I/S/B/U/J 型时改 | 根据指令格式生成立即数 |
| `IFetch.v` | 尽量不改 | PC 更新和指令存储器连接 |
| `imem.sv` | 通常不改 | 指令存储器，支持 `$readmemh("inst.txt", mem)` 和 debug 写入 |
| `DataMem.sv` | 尽量不改 | 数据存储器，load/store 类指令才可能需要改 |
| `CPU_top_pipeline.sv` | 不改 | 流水线 CPU，本次不适配 |
| VGA/键盘/UART 相关文件 | 不改 | 本次不适配 VGA |

现场新增普通 ALU 指令时，优先只改：

```text
Controller.sv
ALUControl.sv
ALU.sv
ImmGen.sv       // 只有 I 型或其他立即数格式才需要
```

## 3. 现场拿到题目后的判断流程

拿到教师给出的指令后，先在纸上或注释里整理以下信息：

```text
1. opcode 是多少？
2. 指令格式是 R / I / S / B / U / J / 自定义？
3. 是否写 rd？
4. 是否读 rs1？
5. 是否读 rs2？
6. 是否使用立即数 imm？立即数如何拼接、是否符号扩展？
7. 是否访问数据内存？
8. 是否修改 PC？
9. 结果写回来源是 ALU、内存、PC+4、立即数，还是新的来源？
```

然后按照下面的分类选择修改方案。

### 3.1 R 型 ALU 指令

形式：

```text
new rd, rs1, rs2
rd = f(rs1, rs2)
```

需要改：

```text
Controller.sv
ALUControl.sv
ALU.sv
```

通常不用改：

```text
ImmGen.sv
CPU_top.sv
IFetch.v
DataMem.sv
```

控制信号建议：

```verilog
RegWrite = 1;
ALUSrc   = 0;      // 第二个 ALU 输入来自 rs2
ALUOp    = 2'b11;  // 使用空闲的 ALUOp 作为 custom 指令入口
WBSel    = 2'b00;  // 默认值就是 ALU 结果写回
```

### 3.2 I 型 ALU 指令

形式：

```text
newi rd, rs1, imm
rd = f(rs1, imm)
```

需要改：

```text
Controller.sv
ALUControl.sv
ALU.sv
ImmGen.sv
```

控制信号建议：

```verilog
RegWrite = 1;
ALUSrc   = 1;      // 第二个 ALU 输入来自立即数
ALUOp    = 2'b11;
WBSel    = 2'b00;
```

### 3.3 U 型立即数写回指令

形式：

```text
newu rd, imm20
rd = imm20 << 12
```

可以复用 LUI 的写回路径。

需要改：

```text
Controller.sv
ImmGen.sv
```

如果语义只是 `rd = imm`，甚至可以不改 ALU。

控制信号建议：

```verilog
RegWrite = 1;
WBSel    = 2'b11;  // 写回 imm_out
```

### 3.4 Branch/Jump 类指令

不推荐现场主动选择。若教师强制给这种题，才修改。

可能要改：

```text
Controller.sv
ImmGen.sv
CPU_top.sv
IFetch.v       // 只有特殊跳转目标才需要
```

当前 `CPU_top.sv` 中 PC 选择逻辑大致是：

```verilog
assign pc_sel = Jump                     ? 2'b01 :
                JumpReg                  ? 2'b10 :
                (Branch && branch_taken)  ? 2'b01 :
                2'b00;
```

普通 B 型分支可以复用 `Branch` 和 `branch_taken`，但是如果跳转目标不是 `PC + imm` 或 `rs1 + imm`，就会复杂很多。

## 4. 通用修改模板：新增一个 custom ALU 控制码

建议使用：

```verilog
localparam CTRL_CUSTOM = 4'b1100;
```

不要使用：

```verilog
4'b1010
4'b1011
```

因为当前项目中：

```verilog
4'b1010 = MUL
4'b1011 = DIV
```

而 `CPU_top.sv` 会把这两个控制码识别成长周期乘除法：

```verilog
assign is_mul_div = (alu_ctrl == 4'b1010) || (alu_ctrl == 4'b1011);
```

如果误用 `1010` 或 `1011`，CPU 会进入乘除法等待逻辑，现场很容易出错。

## 5. 文件级详细修改方法

下面以自定义 opcode `7'b0001011` 为例。实际考试时把 opcode、funct3、funct7 换成教师给的值。

### 5.1 修改 `Controller.sv`

位置：

```text
CPU_Project/CPU_Project.srcs/sources_1/new/Controller.sv
```

在 `case (opcode)` 中新增 custom opcode 分支。

#### R 型 custom 指令

```verilog
7'b0001011: begin // CUSTOM R-type ALU
    RegWrite = 1;
    ALUSrc   = 0;
    ALUOp    = 2'b11;
end
```

#### I 型 custom 指令

```verilog
7'b0001011: begin // CUSTOM I-type ALU
    RegWrite = 1;
    ALUSrc   = 1;
    ALUOp    = 2'b11;
end
```

#### U 型 custom 指令

如果结果直接写立即数：

```verilog
7'b0001011: begin // CUSTOM U-type immediate write-back
    RegWrite = 1;
    WBSel    = 2'b11;
end
```

### 5.2 修改 `ALUControl.sv`

位置：

```text
CPU_Project/CPU_Project.srcs/sources_1/new/ALUControl.sv
```

先在 localparam 区域新增控制码：

```verilog
localparam CTRL_CUSTOM = 4'b1100;
```

然后在 `case(alu_op)` 中新增：

```verilog
2'b11: begin
    alu_ctrl = CTRL_CUSTOM;
end
```

如果同一个 custom opcode 下还要根据 `funct3` 区分多个新指令，可以写成：

```verilog
2'b11: begin
    case (funct3)
        3'b000: alu_ctrl = CTRL_CUSTOM;
        3'b001: alu_ctrl = CTRL_CUSTOM2;
        default: alu_ctrl = CTRL_ADD;
    endcase
end
```

如果还要区分 `funct7`：

```verilog
2'b11: begin
    if (funct3 == 3'b000 && funct7 == 7'b0000000)
        alu_ctrl = CTRL_CUSTOM;
    else
        alu_ctrl = CTRL_ADD;
end
```

### 5.3 修改 `ALU.sv`

位置：

```text
CPU_Project/CPU_Project.srcs/sources_1/new/ALU.sv
```

先新增控制码：

```verilog
localparam CTRL_CUSTOM = 4'b1100;
```

然后在 `comb_result` 选择链中加入自定义运算。

例 1：NAND 指令：

```verilog
(alu_ctrl == CTRL_CUSTOM) ? ~(a & b) :
```

例 2：XNOR 指令：

```verilog
(alu_ctrl == CTRL_CUSTOM) ? ~(a ^ b) :
```

例 3：SHADD 指令，`rd = rs1 + (rs2 << 1)`：

```verilog
(alu_ctrl == CTRL_CUSTOM) ? (a + (b << 1)) :
```

例 4：有符号最大值：

```verilog
(alu_ctrl == CTRL_CUSTOM) ? (($signed(a) > $signed(b)) ? a : b) :
```

例 5：绝对值，使用 `rs1`，忽略 `rs2`：

```verilog
(alu_ctrl == CTRL_CUSTOM) ? (a[31] ? (~a + 32'd1) : a) :
```

### 5.4 修改 `ImmGen.sv`

位置：

```text
CPU_Project/CPU_Project.srcs/sources_1/new/ImmGen.sv
```

只有使用立即数时才改。

#### I 型立即数

把新 opcode 加入 I 型列表：

```verilog
7'b0010011, 7'b0000011, 7'b1100111, 7'b0001011:
    imm = {{20{inst[31]}}, inst[31:20]};
```

#### S 型立即数

如果是 store 类：

```verilog
7'b0100011, 7'b0001011:
    imm = {{20{inst[31]}}, inst[31:25], inst[11:7]};
```

#### B 型立即数

如果是 branch 类：

```verilog
7'b1100011, 7'b0001011:
    imm = {{19{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};
```

#### U 型立即数

如果是 U 型：

```verilog
7'b0110111, 7'b0010111, 7'b0001011:
    imm = {inst[31:12], 12'b0};
```

#### J 型立即数

如果是 J 型：

```verilog
7'b1101111, 7'b0001011:
    imm = {{11{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21], 1'b0};
```

### 5.5 尽量不修改 `CPU_top.sv`

普通 ALU 指令不需要改 `CPU_top.sv`。

当前数据通路已经支持：

```text
rs1 -> ALU 输入 a
rs2 或 imm -> ALU 输入 b
ALU result -> write_data -> rd
```

对应代码逻辑是：

```verilog
wire [31:0] alu_in1 = ALUSrc1 ? pc_out : reg_out1;
wire [31:0] alu_in2 = ALUSrc ? imm_out : reg_out2;

assign write_data = load_pending   ? mem_read_data :
                    (WBSel == 2'b00) ? alu_result    :
                    (WBSel == 2'b01) ? mem_read_data :
                    (WBSel == 2'b10) ? pc_plus4      :
                    imm_out;
```

因此，只要 `Controller.sv` 中保持：

```verilog
WBSel = 2'b00;
```

就会把 ALU 结果写回 `rd`。

只有以下情况才考虑改 `CPU_top.sv`：

1. 新指令写回来源不是 ALU、Mem、PC+4、Imm。
2. 新指令需要特殊 PC 跳转。
3. 新指令需要特殊分支条件。
4. 新指令要访问数据内存。

## 6. 指令机器码拼接方法

### 6.1 R 型

格式：

```text
[31:25] funct7
[24:20] rs2
[19:15] rs1
[14:12] funct3
[11:7]  rd
[6:0]   opcode
```

拼接：

```verilog
{funct7, rs2, rs1, funct3, rd, opcode}
```

例如：

```text
opcode = 0001011
funct3 = 000
funct7 = 0000000
rd     = x3  = 00011
rs1    = x1  = 00001
rs2    = x2  = 00010
```

二进制：

```text
0000000 00010 00001 000 00011 0001011
```

### 6.2 I 型

格式：

```text
[31:20] imm[11:0]
[19:15] rs1
[14:12] funct3
[11:7]  rd
[6:0]   opcode
```

拼接：

```verilog
{imm[11:0], rs1, funct3, rd, opcode}
```

负立即数用 12 位补码。例如：

```text
-1  = 12'hFFF
-2  = 12'hFFE
-8  = 12'hFF8
```

### 6.3 S 型

格式：

```text
[31:25] imm[11:5]
[24:20] rs2
[19:15] rs1
[14:12] funct3
[11:7]  imm[4:0]
[6:0]   opcode
```

### 6.4 B 型

格式：

```text
[31]    imm[12]
[30:25] imm[10:5]
[24:20] rs2
[19:15] rs1
[14:12] funct3
[11:8]  imm[4:1]
[7]     imm[11]
[6:0]   opcode
```

注意：B 型分支偏移最低位固定为 0，`ImmGen.sv` 中已经在末尾补了 `1'b0`。

### 6.5 U 型

格式：

```text
[31:12] imm[31:12]
[11:7]  rd
[6:0]   opcode
```

### 6.6 J 型

格式：

```text
[31]    imm[20]
[30:21] imm[10:1]
[20]    imm[11]
[19:12] imm[19:12]
[11:7]  rd
[6:0]   opcode
```

## 7. 指令写入和测试方法

### 7.1 使用 testbench 的 debug 写入方式

本项目已有类似写法，例如 `CPU_step.sv` 中的：

```verilog
task load_inst;
    input [31:0] idx;
    input [31:0] data;
    begin
        @(negedge clk);
        inst_dbg_en   = 1;
        inst_wr_en    = 1;
        inst_dbg_addr = idx * 4; 
        inst_wr_data  = data;
        @(negedge clk);
        inst_dbg_en   = 0;
        inst_wr_en    = 0;
    end
endtask
```

现场仿真时可以写：

```verilog
load_inst(0, 32'h00500093);  // addi x1, x0, 5
load_inst(1, 32'h00300113);  // addi x2, x0, 3
load_inst(2, 32'hXXXXXXXX);  // custom x3, x1, x2
load_inst(3, 32'h0000006F);  // jal x0, 0
```

然后检查 `x3`。

### 7.2 使用 `inst.txt`

`imem.sv` 默认：

```verilog
parameter INIT_FILE = "inst.txt"
```

并使用：

```verilog
$readmemh(INIT_FILE, mem);
```

因此可以新建 `inst.txt`，一行一个 32 位十六进制 word：

```text
00500093
00300113
XXXXXXXX
0000006F
```

注意：

1. 不要写 `0x` 前缀。
2. 不要把字节序反过来。
3. 每行是一条完整 32 位指令。
4. 如果 Vivado 找不到 `inst.txt`，需要把文件加入仿真/工程目录，或放到仿真运行目录能找到的位置。

### 7.3 推荐测试程序模板

R 型 custom：

```assembly
addi x1, x0, A
addi x2, x0, B
custom x3, x1, x2
jal x0, 0
```

I 型 custom：

```assembly
addi x1, x0, A
customi x3, x1, IMM
jal x0, 0
```

U 型 custom：

```assembly
customu x3, IMM20
jal x0, 0
```

检查方式：

```text
x1 是否等于 A
x2 是否等于 B
x3 是否等于预期结果
PC 是否停在 jal x0, 0 的死循环处
```

## 8. 预测题目与修改方案

以下预测题是按“和 RV32I 同等难度的简单指令”设计的。真实考试时，主要替换 opcode、funct3、funct7 和语义即可。

---

## 题目预测 1：R 型 NAND 指令

### 题目形式

```text
指令：nand rd, rs1, rs2
格式：R 型
语义：rd = ~(rs1 & rs2)
opcode：教师给出，例如 0001011
funct3：教师给出，例如 000
funct7：教师给出，例如 0000000
```

### 修改 `Controller.sv`

```verilog
7'b0001011: begin // nand
    RegWrite = 1;
    ALUSrc   = 0;
    ALUOp    = 2'b11;
end
```

### 修改 `ALUControl.sv`

新增：

```verilog
localparam CTRL_NAND = 4'b1100;
```

新增 `ALUOp` 分支：

```verilog
2'b11: begin
    alu_ctrl = CTRL_NAND;
end
```

如果需要严格检查 `funct3/funct7`：

```verilog
2'b11: begin
    if (funct3 == 3'b000 && funct7 == 7'b0000000)
        alu_ctrl = CTRL_NAND;
    else
        alu_ctrl = CTRL_ADD;
end
```

### 修改 `ALU.sv`

新增：

```verilog
localparam CTRL_NAND = 4'b1100;
```

在 `comb_result` 中加入：

```verilog
(alu_ctrl == CTRL_NAND) ? ~(a & b) :
```

### 测试程序

```assembly
addi x1, x0, 12      # x1 = 0x0000000C
addi x2, x0, 10      # x2 = 0x0000000A
nand x3, x1, x2      # 12 & 10 = 8, ~8 = 0xFFFFFFF7
jal x0, 0
```

预期：

```text
x3 = 32'hFFFF_FFF7
```

---

## 题目预测 2：R 型 SHADD 指令

### 题目形式

```text
指令：shadd rd, rs1, rs2
格式：R 型
语义：rd = rs1 + (rs2 << 1)
opcode：教师给出，例如 0001011
funct3：教师给出，例如 001
funct7：教师给出，例如 0000000
```

### 修改 `Controller.sv`

```verilog
7'b0001011: begin // shadd
    RegWrite = 1;
    ALUSrc   = 0;
    ALUOp    = 2'b11;
end
```

### 修改 `ALUControl.sv`

新增：

```verilog
localparam CTRL_SHADD = 4'b1100;
```

新增：

```verilog
2'b11: begin
    alu_ctrl = CTRL_SHADD;
end
```

如果同一个 custom opcode 还可能有别的功能，使用 `funct3` 判断：

```verilog
2'b11: begin
    case (funct3)
        3'b001: alu_ctrl = CTRL_SHADD;
        default: alu_ctrl = CTRL_ADD;
    endcase
end
```

### 修改 `ALU.sv`

新增：

```verilog
localparam CTRL_SHADD = 4'b1100;
```

在 `comb_result` 中加入：

```verilog
(alu_ctrl == CTRL_SHADD) ? (a + (b << 1)) :
```

### 测试程序

```assembly
addi x1, x0, 5
addi x2, x0, 3
shadd x3, x1, x2     # x3 = 5 + (3 << 1) = 11
jal x0, 0
```

预期：

```text
x3 = 32'd11
```

---

## 题目预测 3：R 型有符号 MAX 指令

### 题目形式

```text
指令：max rd, rs1, rs2
格式：R 型
语义：rd = signed(rs1) > signed(rs2) ? rs1 : rs2
opcode：教师给出，例如 0001011
funct3：教师给出，例如 010
funct7：教师给出，例如 0000000
```

### 修改 `Controller.sv`

```verilog
7'b0001011: begin // max
    RegWrite = 1;
    ALUSrc   = 0;
    ALUOp    = 2'b11;
end
```

### 修改 `ALUControl.sv`

新增：

```verilog
localparam CTRL_MAX = 4'b1100;
```

新增：

```verilog
2'b11: begin
    alu_ctrl = CTRL_MAX;
end
```

### 修改 `ALU.sv`

新增：

```verilog
localparam CTRL_MAX = 4'b1100;
```

在 `comb_result` 中加入：

```verilog
(alu_ctrl == CTRL_MAX) ? (($signed(a) > $signed(b)) ? a : b) :
```

### 测试程序

```assembly
addi x1, x0, -2
addi x2, x0, 5
max x3, x1, x2       # max(-2, 5) = 5
jal x0, 0
```

预期：

```text
x3 = 32'd5
```

再测一组：

```assembly
addi x1, x0, -2
addi x2, x0, -7
max x3, x1, x2       # max(-2, -7) = -2
jal x0, 0
```

预期：

```text
x3 = 32'hFFFF_FFFE
```

---

## 题目预测 4：I 型 ADDX 指令

### 题目形式

```text
指令：addx rd, rs1, imm
格式：I 型
语义：rd = rs1 + (imm << 1)
opcode：教师给出，例如 0001011
funct3：教师给出，例如 000
```

### 修改 `Controller.sv`

```verilog
7'b0001011: begin // addx
    RegWrite = 1;
    ALUSrc   = 1;
    ALUOp    = 2'b11;
end
```

### 修改 `ImmGen.sv`

把 custom opcode 加入 I 型立即数列表：

```verilog
7'b0010011, 7'b0000011, 7'b1100111, 7'b0001011:
    imm = {{20{inst[31]}}, inst[31:20]};
```

### 修改 `ALUControl.sv`

新增：

```verilog
localparam CTRL_ADDX = 4'b1100;
```

新增：

```verilog
2'b11: begin
    alu_ctrl = CTRL_ADDX;
end
```

### 修改 `ALU.sv`

新增：

```verilog
localparam CTRL_ADDX = 4'b1100;
```

在 `comb_result` 中加入：

```verilog
(alu_ctrl == CTRL_ADDX) ? (a + (b << 1)) :
```

### 测试程序

```assembly
addi x1, x0, 5
addx x3, x1, 4       # x3 = 5 + (4 << 1) = 13
jal x0, 0
```

预期：

```text
x3 = 32'd13
```

---

## 题目预测 5：I 型 NOTI/XORI 类指令

### 题目形式

```text
指令：xori2 rd, rs1, imm
格式：I 型
语义：rd = ~(rs1 ^ imm)
opcode：教师给出，例如 0001011
funct3：教师给出，例如 100
```

### 修改 `Controller.sv`

```verilog
7'b0001011: begin // xori2
    RegWrite = 1;
    ALUSrc   = 1;
    ALUOp    = 2'b11;
end
```

### 修改 `ImmGen.sv`

```verilog
7'b0010011, 7'b0000011, 7'b1100111, 7'b0001011:
    imm = {{20{inst[31]}}, inst[31:20]};
```

### 修改 `ALUControl.sv`

新增：

```verilog
localparam CTRL_XNOR = 4'b1100;
```

新增：

```verilog
2'b11: begin
    alu_ctrl = CTRL_XNOR;
end
```

### 修改 `ALU.sv`

新增：

```verilog
localparam CTRL_XNOR = 4'b1100;
```

在 `comb_result` 中加入：

```verilog
(alu_ctrl == CTRL_XNOR) ? ~(a ^ b) :
```

### 测试程序

```assembly
addi  x1, x0, 10     # 0x0000000A
xori2 x3, x1, 15     # ~(0xA ^ 0xF) = ~0x5 = 0xFFFFFFFA
jal x0, 0
```

预期：

```text
x3 = 32'hFFFF_FFFA
```

---

## 题目预测 6：R 型 ABS 指令

### 题目形式

```text
指令：abs rd, rs1
格式：R 型或 I 型变体
语义：rd = rs1 < 0 ? -rs1 : rs1
opcode：教师给出，例如 0001011
```

如果教师仍然给 R 型格式，可以忽略 `rs2`。

### 修改 `Controller.sv`

R 型版本：

```verilog
7'b0001011: begin // abs
    RegWrite = 1;
    ALUSrc   = 0;
    ALUOp    = 2'b11;
end
```

I 型版本：

```verilog
7'b0001011: begin // abs
    RegWrite = 1;
    ALUSrc   = 1;
    ALUOp    = 2'b11;
end
```

其实 `ALUSrc` 对 abs 不重要，因为只用 `a = rs1`。

### 修改 `ALUControl.sv`

新增：

```verilog
localparam CTRL_ABS = 4'b1100;
```

新增：

```verilog
2'b11: begin
    alu_ctrl = CTRL_ABS;
end
```

### 修改 `ALU.sv`

新增：

```verilog
localparam CTRL_ABS = 4'b1100;
```

在 `comb_result` 中加入：

```verilog
(alu_ctrl == CTRL_ABS) ? (a[31] ? (~a + 32'd1) : a) :
```

### 测试程序

```assembly
addi x1, x0, -7
abs  x3, x1          # x3 = 7
jal x0, 0
```

预期：

```text
x3 = 32'd7
```

注意：`0x80000000` 的绝对值在 32 位补码中仍是 `0x80000000`，现场不要用这个边界值当主测试。

---

## 题目预测 7：U 型 LUI 变体

### 题目形式

```text
指令：lui2 rd, imm20
格式：U 型
语义：rd = imm20 << 12
opcode：教师给出，例如 0001011
```

这类最简单，可以复用 LUI。

### 修改 `Controller.sv`

```verilog
7'b0001011: begin // lui2
    RegWrite = 1;
    WBSel    = 2'b11;
end
```

### 修改 `ImmGen.sv`

把 custom opcode 加入 U 型列表：

```verilog
7'b0110111, 7'b0010111, 7'b0001011:
    imm = {inst[31:12], 12'b0};
```

### 不需要修改

```text
ALUControl.sv
ALU.sv
CPU_top.sv
```

### 测试程序

```assembly
lui2 x3, 0x12345     # x3 = 0x12345000
jal x0, 0
```

预期：

```text
x3 = 32'h1234_5000
```

---

## 题目预测 8：B 型 BLTZ 指令

### 题目形式

```text
指令：bltz rs1, imm
格式：B 型或类似 B 型
语义：if signed(rs1) < 0 then PC = PC + imm
opcode：教师给出，例如 0001011
```

这类比 ALU 指令复杂，不推荐主动选。如果教师强制给，可以这样改。

### 修改 `Controller.sv`

```verilog
7'b0001011: begin // bltz
    Branch = 1;
    ALUOp  = 2'b01;
end
```

### 修改 `ImmGen.sv`

加入 B 型立即数：

```verilog
7'b1100011, 7'b0001011:
    imm = {{19{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};
```

### 修改 `CPU_top.sv`

当前 `branch_taken` 只根据 `funct3` 判断普通 RV32I 分支。可以增加对 custom opcode 的判断。

示例：

```verilog
always @(*) begin
    if (opcode == 7'b0001011) begin
        branch_taken = $signed(reg_out1) < 0;
    end else begin
        case (funct3)
            3'b000:  branch_taken = (reg_out1 == reg_out2);
            3'b001:  branch_taken = (reg_out1 != reg_out2);
            3'b100:  branch_taken = ($signed(reg_out1) < $signed(reg_out2));
            3'b101:  branch_taken = ($signed(reg_out1) >= $signed(reg_out2));
            3'b110:  branch_taken = (reg_out1 < reg_out2);
            3'b111:  branch_taken = (reg_out1 >= reg_out2);
            default: branch_taken = 1'b0;
        endcase
    end
end
```

### 测试程序

```assembly
addi x1, x0, -1
bltz x1, +8
addi x3, x0, 99      # 应该被跳过
addi x3, x0, 1
jal x0, 0
```

预期：

```text
x3 = 32'd1
```

风险提示：B 型机器码比 R/I 型更容易手工拼错，现场如果能选择，优先选 ALU 类。

---

## 题目预测 9：JAL 变体

### 题目形式

```text
指令：jal2 rd, imm
格式：J 型
语义：rd = PC + 4; PC = PC + imm
opcode：教师给出，例如 0001011
```

这类可以复用 JAL 路径，但要小心立即数。

### 修改 `Controller.sv`

```verilog
7'b0001011: begin // jal2
    RegWrite = 1;
    Jump     = 1;
    WBSel    = 2'b10;
end
```

### 修改 `ImmGen.sv`

```verilog
7'b1101111, 7'b0001011:
    imm = {{11{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21], 1'b0};
```

### 不需要修改

```text
ALUControl.sv
ALU.sv
```

### 测试程序

```assembly
jal2 x5, +8
addi x3, x0, 99      # 应该被跳过
addi x3, x0, 1
jal x0, 0
```

预期：

```text
x3 = 32'd1
x5 = 原 PC + 4
```

风险提示：如果现场只要求证明新指令能执行，J 型不是首选，因为机器码立即数字段分散，容易手工拼错。

## 9. 如果教师给出固定 32 位机器码怎么办

如果教师直接给：

```text
32 位机器码 = 0xXXXXXXXX
```

现场不要反推汇编太久，优先做这几件事：

1. 取 `opcode = inst[6:0]`。
2. 看 `rd = inst[11:7]`。
3. 看 `funct3 = inst[14:12]`。
4. 看 `rs1 = inst[19:15]`。
5. 看 `rs2 = inst[24:20]`。
6. 看 `funct7 = inst[31:25]`。
7. 根据教师说明确定格式和语义。

如果机器码字段和教师给的格式冲突，以教师说明为准。

如果只是要求“支持这条机器码”，可以在 `ALUControl.sv` 中按 `funct3/funct7` 识别；如果全班 opcode 唯一，也可以只按 opcode 识别，减少现场出错。

## 10. 现场检查清单

修改完后按这个顺序检查：

```text
1. Controller.sv 中 custom opcode 是否加到 case 里？
2. RegWrite 是否正确？需要写 rd 就必须为 1。
3. ALUSrc 是否正确？R 型为 0，I 型为 1。
4. ALUOp 是否设置为 2'b11？
5. ALUControl.sv 是否处理了 2'b11？
6. ALU.sv 是否定义了同名 CTRL，并实现了运算？
7. 是否误用了 4'b1010 或 4'b1011？如果是，马上换成 4'b1100。
8. I 型或其他立即数格式是否修改了 ImmGen.sv？
9. 测试程序是否初始化了 rs1、rs2？
10. 测试结果是否检查了目标 rd？
11. 程序末尾是否有 `jal x0, 0` 防止继续跑飞？
12. 是否只改了单周期 CPU，没有改流水线和 VGA？
```

## 11. 现场推荐答题策略

如果允许小组自行选择指令语义，建议选择：

```text
nand  rd, rs1, rs2
shadd rd, rs1, rs2
xnor  rd, rs1, rs2
max   rd, rs1, rs2
addx  rd, rs1, imm
```

其中最推荐：

```text
nand rd, rs1, rs2
```

原因：

1. R 型格式简单。
2. 不需要改 `ImmGen.sv`。
3. 不需要改 `CPU_top.sv`。
4. 运算表达式只有 `~(a & b)`。
5. 测试结果容易算。

## 12. 最短路径总结

### R 型 ALU 指令最短路径

```text
Controller.sv:
    custom opcode -> RegWrite=1, ALUSrc=0, ALUOp=2'b11

ALUControl.sv:
    新增 CTRL_CUSTOM=4'b1100
    ALUOp=2'b11 -> CTRL_CUSTOM

ALU.sv:
    新增 CTRL_CUSTOM=4'b1100
    comb_result 中实现新运算

测试:
    addi 初始化 x1/x2
    执行 custom x3,x1,x2
    jal x0,0
    检查 x3
```

### I 型 ALU 指令最短路径

```text
Controller.sv:
    custom opcode -> RegWrite=1, ALUSrc=1, ALUOp=2'b11

ImmGen.sv:
    custom opcode 加入 I 型立即数生成

ALUControl.sv:
    新增 CTRL_CUSTOM=4'b1100
    ALUOp=2'b11 -> CTRL_CUSTOM

ALU.sv:
    新增 CTRL_CUSTOM=4'b1100
    comb_result 中实现新运算

测试:
    addi 初始化 x1
    执行 customi x3,x1,imm
    jal x0,0
    检查 x3
```

最终记住一句话：

```text
现场优先把新指令做成 ALU 结果写回 rd 的指令，复用现有数据通路，只新增 opcode 识别、alu_ctrl 和 ALU 运算。
```

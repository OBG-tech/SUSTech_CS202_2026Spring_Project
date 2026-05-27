# 修改记录

## 2026/05/14

- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.v`：补全 `DebugController` 在顶层中的实例化，连接 UART 接收/发送信号、CPU 控制信号、寄存器 debug 读取信号、指令存储器 debug 信号、数据存储器 debug 信号和 PC debug 信号；同时将 `DebugController` 输出的 `cpu_step` 转换为对 `cpu_halt` 的临时释放，使现有 `cpu_top` 接口能够接收单步控制效果。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/UartRx.v`：为 `clk`、`rst_n`、`rx_pin`、`rx_data`、`rx_valid` 等 IO 端口添加中文注释，说明 UART 接收模块各端口作用。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/UartTx.v`：为 `clk`、`rst_n`、`tx_data`、`tx_start`、`tx_busy`、`tx_pin` 等 IO 端口添加中文注释，说明 UART 发送模块各端口作用。

## 2026/05/15

- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/char_font_rom.sv`：提供 8×16 字符点阵输出，根据 ASCII 码和字符内部行号输出对应像素行。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`：将 PS/2 键盘扫描码转换为 ASCII 字符，并忽略按键释放码。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`：移除原彩色竖条显示逻辑，改为根据 `char_ascii_code` 查字符点阵并输出白字黑底字符。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：连接键盘扫描码、ASCII 转换模块和 VGA 字符输入，使键盘输入的字符可显示到 VGA 左上角；同时将顶层复位端口对齐为约束文件中的 `rst_n_bottom`。
- 修改 `CPU_Project/CPU_Project.xpr`：将 `TopDebug.sv`、`vga_640x480.sv`、`char_font_rom.sv` 和 `scan_to_ascii.sv` 加入 Vivado 工程源文件列表，并将综合和仿真的顶层模块设置为 `TopDebug`。

## 2026/05/21

- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：将 VGA 测试字符串长度连接为 `char_length = 3`，使当前测试内容只输出 `ABC` 三个字符。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`：将字符数组端口改为从 0 开始的升序索引，避免顶层连接后显示顺序反转；同时根据 `char_length` 决定字符显示范围，超出长度的位置输出空格。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`：增加 Enter 扫描码输出的 `enter_pulse`，使回车只触发提交输入而不进入普通 ASCII 字符流。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/char_buffer.sv`：保存 VGA 字符缓冲区，支持键盘输入、结果回显和回车换行，并输出当前显示长度。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/decimal_parser.sv`：在回车后解析当前输入行的 `n A B` 三个十进制数，作为本地测试输入。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`：实现键盘/VGA模式下的本地测试状态机，写入 Base+0/4/8，运行 CPU，检测完成 PC 后读取 Base+C 结果。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/bcd_serializer.sv`：将 32 位结果转换为十进制 ASCII 字符串并回写到 VGA 字符缓冲区。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：使用 `big_switch[0]` 在 UART 差分测试模式和键盘/VGA本地模式间切换，UART 模式保持指令烧写通路，本地模式接入键盘解析、runner、结果显示和 VGA 字符源 mux。
- 修改 `CPU_Project/CPU_Project.xpr`：将 `char_buffer.sv`、`decimal_parser.sv`、`local_diff_runner.sv` 和 `bcd_serializer.sv` 加入 Vivado 工程源文件列表。

## 2026/05/22

- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：将 VGA 字符容量按 640×480 下 8×16 字符点阵设置为 80 列 × 30 行共 2400 个字符；移除固定 `ABC` 测试输出，改为将 PS/2 键盘转换出的有效字符按顺序写入 VGA 字符缓冲区。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：当 VGA 字符缓冲区写满时，丢弃第一行 80 个字符，将剩余内容整体上移一行，并把新输入字符写到最后一行开头，后续字符继续顺序显示。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：将整屏字符搬移改为环形行缓冲，通过 `top_row` 映射显示行，避免每次滚屏复制 2400 个字符导致 LUT 超量。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`：将 VGA 字符读取改为输出当前字符行列索引、输入单个字符 ASCII，配合顶层环形缓冲按需读取字符。
- 修改 `CPU_Project/CPU_Project.xpr`：移除已不存在的 `bcd_serializer.sv`、`char_buffer.sv`、`decimal_parser.sv`、`local_diff_runner.sv` 文件引用，避免打开工程时报找不到文件。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/ps2_keyboard.v`：为 PS/2 时钟和数据线增加稳定滤波，并修正扫描码数据位提取范围为数据位 `shift_reg[9:2]`，避免接收到的扫描码整体错位。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`：根据 PS/2 Scan Code Set 2 常用键表补全并修正字符映射，同时增加按键按下状态记录，忽略长按重复 make code，直到收到 break code 后才允许再次输出同一按键。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`：将 Enter 扫描码 `5A` 转换为换行控制字符 `0x0A`，使顶层可以区分普通字符和回车换行。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：取消对空格字符的过滤，空格会占用一个 VGA 字符位置但显示为空白。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：新增每行有效长度记录，Enter 会将写入位置移动到下一行行首；在最后一行回车或自动换行时通过环形行缓冲滚动到下一行。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/scan_to_ascii.sv`：将 Backspace 扫描码 `66` 转换为退格控制字符 `0x08`。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：增加退格处理逻辑，普通位置退格会减少当前行有效长度并回退一列，行首退格会回到上一行末尾并删除上一行最后一个字符。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/line_decimal_parser.sv`：在键盘回车后逐字符解析当前输入行的 `n A B` 三个十进制数，输出给本地 CPU runner 使用。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`：实现键盘触发的 CPU 运行控制状态机，负责复位 CPU、写入 DMem 输入、读取汇编程序写入的 `x4/tp` 中 done 地址、等待程序完成并读取 Base+C 结果。
- 新增 `CPU_Project/CPU_Project.srcs/sources_1/new/bcd_serializer.sv`：将本地 runner 读取到的 32 位结果转换为十进制 ASCII，并回写到 VGA 显示缓冲区。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：保留 UART 对指令存储器的烧写通路，但 CPU 运行控制、寄存器读取和数据存储器 debug 访问改为由键盘触发的本地 runner 驱动；输入行按回车解析并在 VGA 上显示结果。
- 修改 `CPU_Project/CPU_Project.xpr`：加入 `line_decimal_parser.sv`、`local_diff_runner.sv` 和 `bcd_serializer.sv` 到 Vivado 工程源文件列表。
- 重命名并修改 `CPU_Project/CPU_Project.srcs/sources_1/new/line_hex_parser.sv`：将键盘输入行从十进制解析改为十六进制解析，输入格式仍为 `n A B` 三段空格分隔字段，每段最多 8 个十六进制字符，通过移位拼接生成 32 位参数，避免十进制乘 10 逻辑导致综合复杂。
- 重命名并修改 `CPU_Project/CPU_Project.srcs/sources_1/new/hex_serializer.sv`：将本地 runner 结果从十进制 BCD 回显改为十六进制 ASCII 回显，输出格式为 ` = 0x...`，通过 nibble 选择生成字符，避免除以 10 和取模逻辑。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：把当前行解析模块实例从 `line_decimal_parser` 改为 `line_hex_parser`，把结果回显模块从 `bcd_serializer` 改为 `hex_serializer`，使键盘本地测试流程统一使用十六进制输入和十六进制输出。
- 修改 `CPU_Project/CPU_Project.xpr`：将工程源文件引用从 `line_decimal_parser.sv`、`bcd_serializer.sv` 替换为 `line_hex_parser.sv`、`hex_serializer.sv`，并移除旧文件的自动禁用引用。
- 修改 `plan.md`：将键盘/VGA 本地测试计划更新为十六进制输入版本，明确输入格式、结果显示格式和不再使用十进制乘除硬件逻辑。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：为外部复位增加 100MHz 主时钟域同步释放逻辑，按下复位时仍异步拉低，释放时避免不同模块在不同时刻脱离复位导致 VGA 状态不稳定。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：VGA 控制器改接 100MHz 主时钟，不再使用逻辑分频得到的 `cpu_clk` 作为 VGA 时钟；同时为 VGA 字符读取增加地址寄存和字符寄存，降低字符缓冲到像素输出的组合路径长度。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/vga_640x480.sv`：在模块内部用 2 位计数器产生 25MHz 像素使能，水平/垂直计数器只在像素使能时前进，并将 `vga_hsync`、`vga_vsync` 和 RGB 颜色信号改为寄存输出，减少板上 VGA 同步信号毛刺。
- 修改 `CPU_Project/CPU_Project.srcs/constrs_1/TopDebug.xdc`：为 `clk` 增加 100MHz `create_clock` 约束，使 Vivado 按真实主时钟优化 VGA 和顶层时序路径。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/char_font_rom.sv`：补充 ASCII `=` 的点阵字形，避免 `hex_serializer` 输出结果前缀中的等号落入默认字形而在 VGA 上显示成问号。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：使用 `big_switch[0]` 作为模式选择输入，经 100MHz 主时钟双触发同步后，在 UART 差分测试模式和键盘/VGA 本地模式之间切换 CPU 运行控制、寄存器 debug 地址和数据存储器 debug 访问通路。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：保留指令存储器 debug 烧写通路始终由 UART 驱动；本地 runner 的启动条件增加 `local_mode` 门控，避免 UART 模式下键盘回车抢占 CPU debug 控制。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：将 `big_led[3]` 改为模式指示灯，低电平表示 UART 差分测试模式，高电平表示键盘/VGA 本地模式，同时保留 `small_led[7:0]` 显示键盘扫描码，并移除原 `scan_seen` 调试寄存器。
- 修改 `CPU_Project/CPU_Project.srcs/constrs_1/TopDebug.xdc`：移除旧的独立 `mode_switch` 约束，改为使用已有 `big_switch[0]` 管脚作为模式选择输入。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：将 2400×8 的 VGA 字符缓冲 `vga_chars` 从强制 distributed RAM 改为 block RAM，减少 Slice LUT 占用。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：新增当前键盘输入行的小缓冲 `input_line_chars`，回车时用该缓冲触发 `line_hex_parser`，避免解析器再组合读取整屏 VGA 字符缓冲，使大缓冲可以推断为 BRAM。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv`：在 UART 差分测试模式下，VGA 不再读取键盘字符缓冲，而是在第一行固定输出 `UART MODE`，其余位置显示空格。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/IFetch.v`：将 debug PC 输出从预取阶段的 `fetch_pc` 改为当前执行指令对应的 `inst_pc`，避免串口差分测试工具或本地 runner 在分支/跳转预取经过 done 地址时过早判断程序完成。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`：由于 `dbg_pc` 已改为执行 PC，本地 runner 不再给 `x4/tp` 中的 done 地址额外加 4，同时把 done 后稳定等待从 16 个 100MHz 周期增加到 64 个周期，确保 Base+C 结果写入后再读取。
- 修改 `CPU_Project/CPU_Project.srcs/sources_1/new/local_diff_runner.sv`：在写完真实 `n/A/B` 后增加第二次 CPU reset，再释放 CPU 从 init 重新读取真实 `n`，避免 CPU 被 halt 在 wait_loop 分支后的错误位置时继续使用旧 sentinel，导致 case=1 落到默认 done 输出 0。

## 2026/05/27

- �޸� CPU_Project/CPU_Project.srcs/sources_1/new/TopDebug.sv���������� cpu_sel ��˫���ſأ�δѡ�е� CPU ǿ�� halt/reset �ҹر�ָ��/���ݴ洢�� debug ���ʣ����ñ�ѡ�е� CPU ��������������������������� CPU ͬʱ���

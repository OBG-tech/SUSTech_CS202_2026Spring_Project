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

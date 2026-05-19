# TopDebug constraint file for Vivado
# Maps the top-level TopDebug ports to FPGA pins.
# Adjust PACKAGE_PIN values if your board wiring is different.

set_property IOSTANDARD LVCMOS33 [get_ports clk]
set_property PACKAGE_PIN P17 [get_ports clk]

set_property IOSTANDARD LVCMOS33 [get_ports rst_n_bottom]
set_property PACKAGE_PIN P15 [get_ports rst_n_bottom]

set_property IOSTANDARD LVCMOS33 [get_ports uart_rx]
set_property PACKAGE_PIN N5 [get_ports uart_rx]

set_property IOSTANDARD LVCMOS33 [get_ports uart_tx]
set_property PACKAGE_PIN T4 [get_ports uart_tx]

set_property IOSTANDARD LVCMOS33 [get_ports ps2_clk]
set_property PACKAGE_PIN K5 [get_ports ps2_clk]

set_property IOSTANDARD LVCMOS33 [get_ports ps2_data]
set_property PACKAGE_PIN L4 [get_ports ps2_data]

set_property IOSTANDARD LVCMOS33 [get_ports vga_red[0]]
set_property PACKAGE_PIN F5 [get_ports vga_red[0]]
set_property IOSTANDARD LVCMOS33 [get_ports vga_red[1]]
set_property PACKAGE_PIN C6 [get_ports vga_red[1]]
set_property IOSTANDARD LVCMOS33 [get_ports vga_red[2]]
set_property PACKAGE_PIN C5 [get_ports vga_red[2]]
set_property IOSTANDARD LVCMOS33 [get_ports vga_red[3]]
set_property PACKAGE_PIN B7 [get_ports vga_red[3]]

set_property IOSTANDARD LVCMOS33 [get_ports vga_green[0]]
set_property PACKAGE_PIN B6 [get_ports vga_green[0]]
set_property IOSTANDARD LVCMOS33 [get_ports vga_green[1]]
set_property PACKAGE_PIN A6 [get_ports vga_green[1]]
set_property IOSTANDARD LVCMOS33 [get_ports vga_green[2]]
set_property PACKAGE_PIN A5 [get_ports vga_green[2]]
set_property IOSTANDARD LVCMOS33 [get_ports vga_green[3]]
set_property PACKAGE_PIN D8 [get_ports vga_green[3]]

set_property IOSTANDARD LVCMOS33 [get_ports vga_blue[0]]
set_property PACKAGE_PIN C7 [get_ports vga_blue[0]]
set_property IOSTANDARD LVCMOS33 [get_ports vga_blue[1]]
set_property PACKAGE_PIN E6 [get_ports vga_blue[1]]
set_property IOSTANDARD LVCMOS33 [get_ports vga_blue[2]]
set_property PACKAGE_PIN E5 [get_ports vga_blue[2]]
set_property IOSTANDARD LVCMOS33 [get_ports vga_blue[3]]
set_property PACKAGE_PIN E7 [get_ports vga_blue[3]]

set_property IOSTANDARD LVCMOS33 [get_ports vga_hsync]
set_property PACKAGE_PIN D7 [get_ports vga_hsync]

set_property IOSTANDARD LVCMOS33 [get_ports vga_vsync]
set_property PACKAGE_PIN C4 [get_ports vga_vsync]

set_property -dict {PACKAGE_PIN M19 IOSTANDARD LVCMOS33} [get_ports i_sys_clk]
set_property -dict {PACKAGE_PIN V5 IOSTANDARD LVCMOS33} [get_ports i_sys_rst]
create_clock -add -name sys_clk_pin -period 10.00 [get_ports { i_sys_clk }];
set_property -dict { PACKAGE_PIN A16   IOSTANDARD LVCMOS33 } [get_ports { i_uart_rxd}];
set_property -dict { PACKAGE_PIN A17   IOSTANDARD LVCMOS33 } [get_ports { o_uart_txd }];
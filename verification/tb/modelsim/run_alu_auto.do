# 自动生成的 ModelSim 仿真脚本
# 模块: ALU (算术逻辑单元)
# 时间: 2026-04-12 18:33:45

# 设置工作库
vlib work

# 编译参数文件
vlog -work work "xpl_xparams.v"

# 编译 DUT
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_ex_alu.v"

# 编译 TestBench
vlog -work work "tb_alu_modelsim.v"

# 启动仿真 (命令行模式)
vsim -c work.tb_alu_modelsim

# 运行仿真
run -all

# 退出
quit -f

# 自动生成的 ModelSim 仿真脚本
# 模块: BPU (分支预测单元)
# 时间: 2026-04-12 18:33:49

# 设置工作库
vlib work

# 编译参数文件
vlog -work work "xpl_xparams.v"

# 编译 DUT
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_if_bpu.v"

# 编译 TestBench
vlog -work work "tb_bpu_modelsim.v"

# 启动仿真 (命令行模式)
vsim -c work.tb_bpu_modelsim

# 运行仿真
run -all

# 退出
quit -f

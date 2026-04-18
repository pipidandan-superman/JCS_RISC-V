#=============================================================
# ModelSim Simulation Script for ALU Module Verification
#=============================================================

# Create work library
vlib work

# Compile parameters (local copy for ModelSim compatibility)
vlog -work work "xpl_xparams.v"

# Compile DUT
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_ex_alu.v"

# Compile TestBench
vlog -work work "tb_alu_modelsim.v"

# Start simulation
vsim -voptargs="+acc" work.tb_alu_modelsim

# Add waves
add wave -divider "ALU Inputs"
add wave -format logic /tb_alu_modelsim/i_of_alu_req
add wave -format logic /tb_alu_modelsim/i_of_op_add
add wave -format logic /tb_alu_modelsim/i_of_op_sub
add wave -format logic /tb_alu_modelsim/i_of_op_sll
add wave -format logic /tb_alu_modelsim/i_of_op_slt
add wave -format logic /tb_alu_modelsim/i_of_op_sltu
add wave -format logic /tb_alu_modelsim/i_of_op_xor
add wave -format logic /tb_alu_modelsim/i_of_op_srl
add wave -format logic /tb_alu_modelsim/i_of_op_sra
add wave -format logic /tb_alu_modelsim/i_of_op_or
add wave -format logic /tb_alu_modelsim/i_of_op_and

add wave -divider "Operands"
add wave -format hexadecimal /tb_alu_modelsim/i_disp_op1
add wave -format hexadecimal /tb_alu_modelsim/i_disp_op2
add wave -format hexadecimal /tb_alu_modelsim/i_disp_op3
add wave -format hexadecimal /tb_alu_modelsim/i_disp_op4
add wave -format hexadecimal /tb_alu_modelsim/i_disp_op5
add wave -format hexadecimal /tb_alu_modelsim/i_disp_op6

add wave -divider "ALU Outputs"
add wave -format hexadecimal /tb_alu_modelsim/o_alu_res
add wave -format hexadecimal /tb_alu_modelsim/o_alu_res2
add wave -format logic /tb_alu_modelsim/o_alu_cmp_res

add wave -divider "Statistics"
add wave -format literal /tb_alu_modelsim/total_tests
add wave -format literal /tb_alu_modelsim/passed_tests
add wave -format literal /tb_alu_modelsim/failed_tests

# Run simulation
run -all

# Zoom full
wave zoom full

# Print completion message
echo "=========================================="
echo "ALU Simulation Complete!"
echo "Check the Wave window for results"
echo "=========================================="

#=============================================================
# ModelSim Simulation Script for BPU Module Verification
#=============================================================

# Create work library
vlib work

# Compile parameters (local copy for ModelSim compatibility)
vlog -work work "xpl_xparams.v"

# Compile DUT
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_if_bpu.v"

# Compile TestBench
vlog -work work "tb_bpu_modelsim.v"

# Start simulation
vsim -voptargs="+acc" work.tb_bpu_modelsim

# Add waves - Inputs
add wave -divider "Clock and Reset"
add wave -format logic /tb_bpu_modelsim/clk
add wave -format logic /tb_bpu_modelsim/rst

add wave -divider "BPU Inputs"
add wave -format hexadecimal /tb_bpu_modelsim/i_pref_instr_pc
add wave -format logic /tb_bpu_modelsim/i_if_stall
add wave -format logic /tb_bpu_modelsim/i_if_flush_pc
add wave -format logic /tb_bpu_modelsim/i_mdec_b
add wave -format logic /tb_bpu_modelsim/i_mdec_jal
add wave -format logic /tb_bpu_modelsim/i_mdec_jalr
add wave -format hexadecimal /tb_bpu_modelsim/i_mdec_b_ofs
add wave -format hexadecimal /tb_bpu_modelsim/i_mdec_jal_ofs
add wave -format logic /tb_bpu_modelsim/i_bjp_commit

# Add waves - Outputs
add wave -divider "BPU Outputs"
add wave -format logic /tb_bpu_modelsim/o_bpu_taken
add wave -format logic /tb_bpu_modelsim/o_bpu_stall_req
add wave -format hexadecimal /tb_bpu_modelsim/o_bpu_target

# Add waves - Internal
add wave -divider "Internal Signals"
add wave -format logic /tb_bpu_modelsim/dut/bjp_en
add wave -format logic /tb_bpu_modelsim/dut/too_many_bjp
add wave -format hexadecimal /tb_bpu_modelsim/dut/bjp_tgt

# Add waves - Statistics
add wave -divider "Statistics"
add wave -format literal /tb_bpu_modelsim/total_tests
add wave -format literal /tb_bpu_modelsim/passed_tests
add wave -format literal /tb_bpu_modelsim/failed_tests

# Run simulation
run -all

# Zoom full
wave zoom full

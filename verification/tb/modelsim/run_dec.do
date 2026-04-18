#=============================================================
# ModelSim Simulation Script for Decoder Module Verification
#=============================================================

# Create work library
vlib work

# Compile parameters (local copy for ModelSim compatibility)
vlog -work work "xpl_xparams.v"

# Compile DUT
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_id_dec.v"

# Compile TestBench
vlog -work work "tb_dec_modelsim.v"

# Start simulation
vsim -voptargs="+acc" work.tb_dec_modelsim

# Add waves - Instruction fields
add wave -divider "Instruction Input"
add wave -format hexadecimal /tb_dec_modelsim/i_if_instr
add wave -format hexadecimal /tb_dec_modelsim/i_if_instr_pc
add wave -format logic /tb_dec_modelsim/i_if_instr_vld

# Add waves - Instruction decode
add wave -divider "Instruction Fields"
add wave -format literal /tb_dec_modelsim/dut/opcode
add wave -format literal /tb_dec_modelsim/dut/funct3
add wave -format literal /tb_dec_modelsim/dut/funct7
add wave -format literal /tb_dec_modelsim/dut/rd
add wave -format literal /tb_dec_modelsim/dut/rs1
add wave -format literal /tb_dec_modelsim/dut/rs2

# Add waves - Register addresses
add wave -divider "Register Interface"
add wave -format literal /tb_dec_modelsim/o_id_rd_addr
add wave -format literal /tb_dec_modelsim/o_id_rs1_addr
add wave -format literal /tb_dec_modelsim/o_id_rs2_addr
add wave -format logic /tb_dec_modelsim/o_dec_rd_wen
add wave -format logic /tb_dec_modelsim/o_dec_rs1_ren
add wave -format logic /tb_dec_modelsim/o_dec_rs2_ren

# Add waves - ALU control
add wave -divider "ALU Control"
add wave -format logic /tb_dec_modelsim/o_id_alu_req
add wave -format logic /tb_dec_modelsim/o_id_add_req
add wave -format logic /tb_dec_modelsim/o_id_sub_req
add wave -format logic /tb_dec_modelsim/o_id_sll_req
add wave -format logic /tb_dec_modelsim/o_id_slt_req
add wave -format logic /tb_dec_modelsim/o_id_sltu_req
add wave -format logic /tb_dec_modelsim/o_id_xor_req
add wave -format logic /tb_dec_modelsim/o_id_srl_req
add wave -format logic /tb_dec_modelsim/o_id_sra_req
add wave -format logic /tb_dec_modelsim/o_id_or_req
add wave -format logic /tb_dec_modelsim/o_id_and_req

# Add waves - Branch/Jump control
add wave -divider "Branch/Jump Control"
add wave -format logic /tb_dec_modelsim/o_id_bjp_req
add wave -format logic /tb_dec_modelsim/o_id_beq_req
add wave -format logic /tb_dec_modelsim/o_id_bne_req
add wave -format logic /tb_dec_modelsim/o_id_blt_req
add wave -format logic /tb_dec_modelsim/o_id_bge_req

# Add waves - LSU control
add wave -divider "LSU Control"
add wave -format logic /tb_dec_modelsim/o_id_lsu_req
add wave -format logic /tb_dec_modelsim/o_id_lb_req
add wave -format logic /tb_dec_modelsim/o_id_lh_req
add wave -format logic /tb_dec_modelsim/o_id_lw_req
add wave -format logic /tb_dec_modelsim/o_id_sb_req
add wave -format logic /tb_dec_modelsim/o_id_sh_req
add wave -format logic /tb_dec_modelsim/o_id_sw_req

# Add waves - Immediate
add wave -divider "Immediate"
add wave -format hexadecimal /tb_dec_modelsim/o_id_imm
add wave -format logic /tb_dec_modelsim/o_id_imm_req

# Add waves - Statistics
add wave -divider "Statistics"
add wave -format literal /tb_dec_modelsim/total_tests
add wave -format literal /tb_dec_modelsim/passed_tests
add wave -format literal /tb_dec_modelsim/failed_tests

# Run simulation
run -all

# Zoom full
wave zoom full

#=============================================================
# ModelSim Simulation Script for Register File Module Verification
#=============================================================

# Create work library
vlib work

# Compile parameters (local copy for ModelSim compatibility)
vlog -work work "xpl_xparams.v"

# Compile DUT
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_of_regf.v"
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/general/limber_gnrl_dfflr.v"

# Compile TestBench
vlog -work work "tb_regf_modelsim.v"

# Start simulation
vsim -voptargs="+acc" work.tb_regf_modelsim

# Add waves - Clock and Reset
add wave -divider "Clock and Reset"
add wave -format logic /tb_regf_modelsim/clk
add wave -format logic /tb_regf_modelsim/rst

# Add waves - Write Interface
add wave -divider "Write Interface"
add wave -format logic /tb_regf_modelsim/i_wrbk_we
add wave -format literal /tb_regf_modelsim/i_wrbk_wa
add wave -format hexadecimal /tb_regf_modelsim/i_wrbk_wd

# Add waves - Read Interface
add wave -divider "Read Interface"
add wave -format literal /tb_regf_modelsim/i_dec_ra0
add wave -format hexadecimal /tb_regf_modelsim/o_regf_rd0
add wave -format literal /tb_regf_modelsim/i_dec_ra1
add wave -format hexadecimal /tb_regf_modelsim/o_regf_rd1

# Add waves - DUT Internal (optional)
add wave -divider "DUT Internal"
add wave -format hexadecimal /tb_regf_modelsim/dut/gpr_r[0]
add wave -format hexadecimal /tb_regf_modelsim/dut/gpr_r[1]
add wave -format hexadecimal /tb_regf_modelsim/dut/gpr_r[2]
add wave -format hexadecimal /tb_regf_modelsim/dut/gpr_r[31]

# Add waves - Statistics
add wave -divider "Statistics"
add wave -format literal /tb_regf_modelsim/total_tests
add wave -format literal /tb_regf_modelsim/passed_tests
add wave -format literal /tb_regf_modelsim/failed_tests
add wave -format literal /tb_regf_modelsim/x0_pass
add wave -format literal /tb_regf_modelsim/rw_pass
add wave -format literal /tb_regf_modelsim/dual_pass
add wave -format literal /tb_regf_modelsim/bypass_pass
add wave -format literal /tb_regf_modelsim/boundary_pass

# Run simulation
run -all

# Zoom full
wave zoom full

#=============================================================
# ModelSim Master Verification Script
#=============================================================
# This script runs all module-level tests and generates reports
#
# Usage: In ModelSim, execute:
#   do run_all.do
#=============================================================

# Set transcript file
transcript file verification_transcript.log

# Clear console
echo "============================================================"
echo "    RISC-V CPU Core Module-Level Verification"
echo "    ModelSim Simulation Environment"
echo "============================================================"
echo ""

# Create results directory
file mkdir reports
file mkdir reports/waveforms
file mkdir reports/logs

# Initialize counters
set total_passed 0
set total_failed 0
set modules_tested 0

#=============================================================
# Test 1: ALU Module
#=============================================================
echo "\n--- Running ALU Module Test ---"

vlib work
vlog -work work "xpl_xparams.v"
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_ex_alu.v"
vlog -work work "tb_alu_modelsim.v"

vsim -c -do "run -all; quit" work.tb_alu_modelsim
set alu_status [catch {vsim -c -do "run -all; quit" work.tb_alu_modelsim}]

if {$alu_status == 0} {
    echo "ALU Test: PASSED"
    incr total_passed
} else {
    echo "ALU Test: FAILED"
    incr total_failed
}
incr modules_tested

#=============================================================
# Test 2: Register File Module
#=============================================================
echo "\n--- Running Register File Module Test ---"

vlib work
vlog -work work "xpl_xparams.v"
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_of_regf.v"
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/general/limber_gnrl_dfflr.v"
vlog -work work "tb_regf_modelsim.v"

vsim -c -do "run -all; quit" work.tb_regf_modelsim
set regf_status [catch {vsim -c -do "run -all; quit" work.tb_regf_modelsim}]

if {$regf_status == 0} {
    echo "Register File Test: PASSED"
    incr total_passed
} else {
    echo "Register File Test: FAILED"
    incr total_failed
}
incr modules_tested

#=============================================================
# Test 3: Decoder Module
#=============================================================
echo "\n--- Running Decoder Module Test ---"

vlib work
vlog -work work "xpl_xparams.v"
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_id_dec.v"
vlog -work work "tb_dec_modelsim.v"

vsim -c -do "run -all; quit" work.tb_dec_modelsim
set dec_status [catch {vsim -c -do "run -all; quit" work.tb_dec_modelsim}]

if {$dec_status == 0} {
    echo "Decoder Test: PASSED"
    incr total_passed
} else {
    echo "Decoder Test: FAILED"
    incr total_failed
}
incr modules_tested

#=============================================================
# Test 4: Branch Prediction Unit
#=============================================================
echo "\n--- Running BPU Module Test ---"

vlib work
vlog -work work "xpl_xparams.v"
vlog -work work "C:/Users/Administrator/Desktop/RISC_V_design/2026-CPU-contest-main/2026-CPU-contest-main/rtl/core/xpl_if_bpu.v"
vlog -work work "tb_bpu_modelsim.v"

vsim -c -do "run -all; quit" work.tb_bpu_modelsim
set bpu_status [catch {vsim -c -do "run -all; quit" work.tb_bpu_modelsim}]

if {$bpu_status == 0} {
    echo "BPU Test: PASSED"
    incr total_passed
} else {
    echo "BPU Test: FAILED"
    incr total_failed
}
incr modules_tested

#=============================================================
# Summary
#=============================================================
echo "\n============================================================"
echo "    Verification Summary"
echo "============================================================"
echo "Modules Tested: $modules_tested"
echo "Passed:         $total_passed"
echo "Failed:         $total_failed"
echo "============================================================"

if {$total_failed == 0} {
    echo "STATUS: ALL MODULE TESTS PASSED"
} else {
    echo "STATUS: SOME MODULE TESTS FAILED"
}
echo "============================================================"

# Close transcript
transcript off

# Open waveform for visual inspection (optional)
# vsim view

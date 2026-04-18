///////////////////////////////////////////////////////////////////////////////
//
// RISC-V CPU Module-Level TestBench - Branch Prediction Unit (ModelSim Version)
// Module: xpl_if_bpu
// Description: Comprehensive test covering static branch prediction
//
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

`include "xpl_xparams.v"

module tb_bpu_modelsim;

    // Clock and Reset
    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;  // 100MHz

    // BPU Inputs
    reg [`xWidth] i_pref_instr_pc = 0;
    reg i_if_stall = 0;
    reg i_if_flush_pc = 0;
    reg i_mdec_b = 0;
    reg i_mdec_jal = 0;
    reg i_mdec_jalr = 0;
    reg [`xWidth] i_mdec_b_ofs = 0;
    reg [`xWidth] i_mdec_jal_ofs = 0;
    reg i_bjp_commit = 0;

    // BPU Outputs
    wire o_bpu_taken;
    wire o_bpu_stall_req;
    wire [`xWidth] o_bpu_target;

    // Test Statistics
    integer total_tests = 0;
    integer passed_tests = 0;
    integer failed_tests = 0;

    // Category tracking
    integer jal_pass = 0, jal_fail = 0;
    integer b_back_pass = 0, b_back_fail = 0;
    integer b_fwd_pass = 0, b_fwd_fail = 0;
    integer jalr_pass = 0, jalr_fail = 0;
    integer flush_pass = 0, flush_fail = 0;
    integer stall_pass = 0, stall_fail = 0;
    integer target_pass = 0, target_fail = 0;

    // Instantiate DUT
    xpl_if_bpu dut (
        .i_sys_clk(clk),
        .i_sys_rst(rst),
        .i_pref_instr_pc(i_pref_instr_pc),
        .i_if_stall(i_if_stall),
        .i_if_flush_pc(i_if_flush_pc),
        .i_mdec_b(i_mdec_b),
        .i_mdec_jal(i_mdec_jal),
        .i_mdec_jalr(i_mdec_jalr),
        .i_mdec_b_ofs(i_mdec_b_ofs),
        .i_mdec_jal_ofs(i_mdec_jal_ofs),
        .i_bjp_commit(i_bjp_commit),
        .o_bpu_taken(o_bpu_taken),
        .o_bpu_stall_req(o_bpu_stall_req),
        .o_bpu_target(o_bpu_target)
    );

    // Check task
    task automatic check_result;
        input [255:0] test_name;
        input expected;
        input actual;
        input [31:0] category;
        begin
            total_tests = total_tests + 1;
            if (expected === actual) begin
                passed_tests = passed_tests + 1;
                case (category)
                    0: jal_pass = jal_pass + 1;
                    1: b_back_pass = b_back_pass + 1;
                    2: b_fwd_pass = b_fwd_pass + 1;
                    3: jalr_pass = jalr_pass + 1;
                    4: flush_pass = flush_pass + 1;
                    5: stall_pass = stall_pass + 1;
                    6: target_pass = target_pass + 1;
                    default: ;
                endcase
                $display("[PASS] %0s", test_name);
            end else begin
                failed_tests = failed_tests + 1;
                case (category)
                    0: jal_fail = jal_fail + 1;
                    1: b_back_fail = b_back_fail + 1;
                    2: b_fwd_fail = b_fwd_fail + 1;
                    3: jalr_fail = jalr_fail + 1;
                    4: flush_fail = flush_fail + 1;
                    5: stall_fail = stall_fail + 1;
                    6: target_fail = target_fail + 1;
                    default: ;
                endcase
                $display("[FAIL] %0s - Expected %b, Got %b", test_name, expected, actual);
            end
        end
    endtask

    // Check target address
    task automatic check_target;
        input [255:0] test_name;
        input [`xWidth] expected;
        input [31:0] category;
        begin
            total_tests = total_tests + 1;
            if (expected === o_bpu_target) begin
                passed_tests = passed_tests + 1;
                case (category)
                    0: target_pass = target_pass + 1;
                    1: target_pass = target_pass + 1;
                    2: target_pass = target_pass + 1;
                    default: target_pass = target_pass + 1;
                endcase
                $display("[PASS] %0s - Target=0x%h", test_name, o_bpu_target);
            end else begin
                failed_tests = failed_tests + 1;
                target_fail = target_fail + 1;
                $display("[FAIL] %0s - Expected Target=0x%h, Got 0x%h", test_name, expected, o_bpu_target);
            end
        end
    endtask

    // Reset task
    task automatic reset_bpu;
        begin
            i_mdec_b = 0;
            i_mdec_jal = 0;
            i_mdec_jalr = 0;
            i_mdec_b_ofs = 0;
            i_mdec_jal_ofs = 0;
            i_if_stall = 0;
            i_if_flush_pc = 0;
            i_bjp_commit = 0;
        end
    endtask

    // Main test sequence
    initial begin
        $display("============================================================");
        $display("    BPU Module Verification TestBench (ModelSim)");
        $display("============================================================");
        $display("");

        // Reset sequence
        reset_bpu();
        #20;
        rst = 0;
        #20;

        //================================================================
        // JAL (Jump and Link) - Always Taken
        //================================================================
        $display("\n--- JAL Instructions (Always Taken) ---");

        i_pref_instr_pc = 32'h00001000;
        i_mdec_jal = 1;
        i_mdec_jal_ofs = 32'h00000100;  // Forward jump 256 bytes
        #1;
        check_result("JAL: taken should be 1", 1'b1, o_bpu_taken, 0);
        check_target("JAL: target = PC + offset", 32'h00001100, 0);

        // JAL backward
        i_mdec_jal_ofs = 32'hFFFFFF00;  // Backward (negative offset)
        #1;
        check_result("JAL backward: taken=1", 1'b1, o_bpu_taken, 0);

        i_mdec_jal = 0;
        #10;

        //================================================================
        // B-type Branch - Backward Taken, Forward Not Taken
        //================================================================
        $display("\n--- B-type Branch Instructions ---");

        // Branch backward (negative offset) - should be TAKEN
        i_pref_instr_pc = 32'h00002000;
        i_mdec_b = 1;
        i_mdec_b_ofs = 32'hFFFFFF00;  // Negative = backward jump
        #1;
        check_result("Branch backward: taken=1", 1'b1, o_bpu_taken, 1);
        check_target("Branch backward: target", 32'h00001F00, 1);

        i_mdec_b = 0;
        @(posedge clk);

        // Branch forward (positive offset) - should be NOT TAKEN
        i_pref_instr_pc = 32'h00003000;
        i_mdec_b = 1;
        i_mdec_b_ofs = 32'h00000100;  // Positive = forward jump
        #1;
        check_result("Branch forward: taken=0", 1'b0, o_bpu_taken, 2);

        i_mdec_b = 0;
        @(posedge clk);

        //================================================================
        // JALR - Not Taken (needs register value)
        //================================================================
        $display("\n--- JALR Instructions ---");

        // JALR should NOT be predicted taken (need register value)
        i_pref_instr_pc = 32'h00004000;
        i_mdec_jalr = 1;
        #1;
        check_result("JALR: taken=0", 1'b0, o_bpu_taken, 3);

        i_mdec_jalr = 0;
        #10;

        //================================================================
        // Stall Test
        //================================================================
        $display("\n--- Stall Test ---");

        // Apply stall during branch
        i_pref_instr_pc = 32'h00005000;
        i_mdec_jal = 1;
        i_mdec_jal_ofs = 32'h00000200;
        i_if_stall = 1;
        #1;
        // Prediction should still occur
        check_result("JAL during stall: taken=1", 1'b1, o_bpu_taken, 0);

        i_mdec_jal = 0;
        i_if_stall = 0;
        @(posedge clk);

        //================================================================
        // Flush Test
        //================================================================
        $display("\n--- Flush Test ---");

        // Apply flush
        i_mdec_jal = 1;
        i_mdec_jal_ofs = 32'h00000300;
        i_if_flush_pc = 1;
        #1;
        // Flush should not prevent prediction but resets too_many_bjp
        $display("[INFO] Flush active - checking prediction behavior");

        i_mdec_jal = 0;
        i_if_flush_pc = 0;
        @(posedge clk);

        //================================================================
        // Consecutive Branch Test (too_many_bjp)
        //================================================================
        $display("\n--- Consecutive Branch Test ---");

        // First branch - should be taken
        i_pref_instr_pc = 32'h00006000;
        i_mdec_b = 1;
        i_mdec_b_ofs = 32'hFFFFFFF0;  // Backward
        i_if_stall = 0;
        i_if_flush_pc = 0;
        #1;
        check_result("First branch: taken=1", 1'b1, o_bpu_taken, 1);

        // Second consecutive branch without flush - should be NOT taken (too_many_bjp)
        @(posedge clk);
        i_mdec_b = 1;
        #1;
        check_result("Second consecutive branch: taken=0 (too_many_bjp)", 1'b0, o_bpu_taken, 1);

        // Clear by flush
        @(posedge clk);
        i_if_flush_pc = 1;
        #1;
        @(posedge clk);
        i_if_flush_pc = 0;
        i_mdec_b = 0;

        // Now branch should work again
        @(posedge clk);
        i_mdec_b = 1;
        i_mdec_b_ofs = 32'hFFFFFFE0;
        #1;
        check_result("Branch after flush: taken=1", 1'b1, o_bpu_taken, 1);

        i_mdec_b = 0;
        #10;

        //================================================================
        // Target Calculation Test
        //================================================================
        $display("\n--- Target Calculation Test ---");

        // Various PC and offset combinations
        i_mdec_jal = 1;

        i_pref_instr_pc = 32'h00000000;
        i_mdec_jal_ofs = 32'h00000010;
        #1;
        check_target("Target: PC=0x0000, offset=0x10", 32'h00000010, 0);

        i_pref_instr_pc = 32'h10000000;
        i_mdec_jal_ofs = 32'h00001000;
        #1;
        check_target("Target: PC=0x10000000, offset=0x1000", 32'h10001000, 0);

        i_pref_instr_pc = 32'h80000000;
        i_mdec_jal_ofs = 32'h00000004;
        #1;
        check_target("Target: PC=0x80000000, offset=0x4", 32'h80000004, 0);

        i_mdec_jal = 0;
        #10;

        //================================================================
        // Reset Test
        //================================================================
        $display("\n--- Reset Test ---");

        // Set some state
        i_pref_instr_pc = 32'h00007000;
        i_mdec_jal = 1;
        i_mdec_jal_ofs = 32'h00000100;
        #1;
        check_result("Before reset: taken=1", 1'b1, o_bpu_taken, 0);

        // Apply reset
        rst = 1;
        #20;
        rst = 0;
        #20;

        // State should be cleared
        check_result("After reset: too_many_bjp cleared", 1'b0, dut.too_many_bjp, 4);

        i_mdec_jal = 0;
        #10;

        //================================================================
        // Mixed Branch/Jump Test
        //================================================================
        $display("\n--- Mixed Branch/Jump Test ---");

        // JAL with large offset
        i_pref_instr_pc = 32'h00008000;
        i_mdec_jal = 1;
        i_mdec_jal_ofs = 32'h00100000;  // Large forward jump
        #1;
        check_result("JAL large offset: taken=1", 1'b1, o_bpu_taken, 0);
        check_target("JAL large offset target", 32'h00108000, 0);

        i_mdec_jal = 0;
        @(posedge clk);
        i_if_flush_pc = 1;
        @(posedge clk);
        i_if_flush_pc = 0;

        // Branch with zero offset (rare case)
        i_mdec_b = 1;
        i_mdec_b_ofs = 32'h00000000;  // Zero offset (forward, not taken)
        #1;
        check_result("Branch zero offset: taken=0", 1'b0, o_bpu_taken, 2);

        i_mdec_b = 0;
        #10;

        //================================================================
        // Test Summary
        //================================================================
        #100;
        $display("\n============================================================");
        $display("    BPU Verification Summary");
        $display("============================================================");
        $display("");
        $display("  Category          |  Pass  |  Fail");
        $display("  ------------------|--------|------");
        $display("  JAL               |  %4d  |  %4d", jal_pass, jal_fail);
        $display("  Branch Backward   |  %4d  |  %4d", b_back_pass, b_back_fail);
        $display("  Branch Forward    |  %4d  |  %4d", b_fwd_pass, b_fwd_fail);
        $display("  JALR              |  %4d  |  %4d", jalr_pass, jalr_fail);
        $display("  Flush             |  %4d  |  %4d", flush_pass, flush_fail);
        $display("  Stall             |  %4d  |  %4d", stall_pass, stall_fail);
        $display("  Target Calc       |  %4d  |  %4d", target_pass, target_fail);
        $display("  ------------------|--------|------");
        $display("  TOTAL             |  %4d  |  %4d", passed_tests, failed_tests);
        $display("============================================================");
        $display("");

        if (failed_tests == 0) begin
            $display("  STATUS: ALL TESTS PASSED");
            $display("============================================================");
        end else begin
            $display("  STATUS: SOME TESTS FAILED");
            $display("============================================================");
        end

        #100;
        $finish;
    end

    // Timeout
    initial begin
        #500000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

    // Waveform dump
    initial begin
        $dumpfile("tb_bpu.vcd");
        $dumpvars(0, tb_bpu_modelsim);
    end

endmodule

///////////////////////////////////////////////////////////////////////////////
//
// RISC-V CPU Module-Level TestBench - ALU
// Module: xpl_ex_alu
// Description: Test all ALU operations with boundary conditions
//
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns / 1ps
`include "../../../rtl/include/xpl_xparams.v"

module tb_alu;

    // Clock and Reset
    reg clk = 0;
    reg rst = 1;

    // ALU Inputs
    reg i_of_alu_req;
    reg i_of_op_add;
    reg i_of_op_sub;
    reg i_of_op_sll;
    reg i_of_op_slt;
    reg i_of_op_sltu;
    reg i_of_op_xor;
    reg i_of_op_srl;
    reg i_of_op_sra;
    reg i_of_op_or;
    reg i_of_op_and;
    reg [31:0] i_disp_op1;
    reg [31:0] i_disp_op2;
    reg [31:0] i_disp_op3;
    reg [31:0] i_disp_op4;
    reg [31:0] i_disp_op5;
    reg [31:0] i_disp_op6;

    // ALU Outputs
    wire [31:0] o_alu_res;
    wire [31:0] o_alu_res2;
    wire o_alu_cmp_res;

    // Test counters
    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;
    integer i;

    // Instantiate ALU
    xpl_ex_alu uut (
        .i_of_alu_req(i_of_alu_req),
        .i_of_op_add(i_of_op_add),
        .i_of_op_sub(i_of_op_sub),
        .i_of_op_sll(i_of_op_sll),
        .i_of_op_slt(i_of_op_slt),
        .i_of_op_sltu(i_of_op_sltu),
        .i_of_op_xor(i_of_op_xor),
        .i_of_op_srl(i_of_op_srl),
        .i_of_op_sra(i_of_op_sra),
        .i_of_op_or(i_of_op_or),
        .i_of_op_and(i_of_op_and),
        .i_disp_op1(i_disp_op1),
        .i_disp_op2(i_disp_op2),
        .i_disp_op3(i_disp_op3),
        .i_disp_op4(i_disp_op4),
        .i_disp_op5(i_disp_op5),
        .i_disp_op6(i_disp_op6),
        .o_alu_res(o_alu_res),
        .o_alu_res2(o_alu_res2),
        .o_alu_cmp_res(o_alu_cmp_res)
    );

    // Task to check result
    task check_result;
        input [31:0] expected;
        input [31:0] actual;
        input [255:0] test_name;
        begin
            test_count = test_count + 1;
            if (expected === actual) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0s", test_name);
            end else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0s: Expected 0x%h, Got 0x%h", test_name, expected, actual);
            end
        end
    endtask

    // Task to check comparison result
    task check_cmp;
        input expected;
        input actual;
        input [255:0] test_name;
        begin
            test_count = test_count + 1;
            if (expected === actual) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0s", test_name);
            end else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0s: Expected %b, Got %b", test_name, expected, actual);
            end
        end
    endtask

    // Reset task
    task reset_alu;
        begin
            i_of_alu_req = 0;
            i_of_op_add = 0;
            i_of_op_sub = 0;
            i_of_op_sll = 0;
            i_of_op_slt = 0;
            i_of_op_sltu = 0;
            i_of_op_xor = 0;
            i_of_op_srl = 0;
            i_of_op_sra = 0;
            i_of_op_or = 0;
            i_of_op_and = 0;
            i_disp_op1 = 0;
            i_disp_op2 = 0;
            i_disp_op3 = 0;
            i_disp_op4 = 0;
            i_disp_op5 = 0;
            i_disp_op6 = 0;
        end
    endtask

    // Main test sequence
    initial begin
        $display("========================================================");
        $display("    ALU Module-Level Verification TestBench");
        $display("========================================================");
        $display("");

        // Initialize
        reset_alu();
        #10;
        rst = 0;
        #10;

        //-----------------------------------------------
        // Test 1: ADD Operations
        //-----------------------------------------------
        $display("\n--- ADD Operations ---");

        // Normal addition
        i_of_alu_req = 1; i_of_op_add = 1;
        i_disp_op1 = 32'h0000_1000; i_disp_op2 = 32'h0000_2000;
        #1;
        check_result(32'h0000_3000, o_alu_res, "ADD: 0x1000 + 0x2000");

        // Zero addition
        i_disp_op1 = 32'h0000_0000; i_disp_op2 = 32'h0000_0000;
        #1;
        check_result(32'h0000_0000, o_alu_res, "ADD: 0 + 0");

        // Max value
        i_disp_op1 = 32'hFFFF_FFFF; i_disp_op2 = 32'h0000_0001;
        #1;
        check_result(32'h0000_0000, o_alu_res, "ADD: 0xFFFFFFFF + 1 (overflow)");

        // Boundary: carry
        i_disp_op1 = 32'h7FFF_FFFF; i_disp_op2 = 32'h0000_0001;
        #1;
        check_result(32'h8000_0000, o_alu_res, "ADD: 0x7FFFFFFF + 1");

        //-----------------------------------------------
        // Test 2: SUB Operations
        //-----------------------------------------------
        $display("\n--- SUB Operations ---");

        i_of_op_add = 1; i_of_op_sub = 1;
        i_disp_op1 = 32'h0000_3000; i_disp_op2 = 32'h0000_1000;
        #1;
        check_result(32'h0000_2000, o_alu_res, "SUB: 0x3000 - 0x1000");

        // Underflow
        i_disp_op1 = 32'h0000_0001; i_disp_op2 = 32'h0000_0002;
        #1;
        check_result(32'hFFFF_FFFF, o_alu_res, "SUB: 1 - 2 (underflow)");

        // Same value
        i_disp_op1 = 32'h1234_5678; i_disp_op2 = 32'h1234_5678;
        #1;
        check_result(32'h0000_0000, o_alu_res, "SUB: same value");

        //-----------------------------------------------
        // Test 3: XOR Operations
        //-----------------------------------------------
        $display("\n--- XOR Operations ---");

        i_of_op_add = 0; i_of_op_sub = 0;
        i_of_alu_req = 0; i_of_op_xor = 1;
        i_disp_op3 = 32'hFFFF_0000; i_disp_op4 = 32'h00FF_FF00;
        #1;
        check_result(32'hFF00_FF00, o_alu_res, "XOR: 0xFFFF0000 ^ 0x00FFFF00");

        // XOR with zero
        i_disp_op3 = 32'h1234_5678; i_disp_op4 = 32'h0000_0000;
        #1;
        check_result(32'h1234_5678, o_alu_res, "XOR: value ^ 0");

        // XOR with all ones
        i_disp_op3 = 32'h1234_5678; i_disp_op4 = 32'hFFFF_FFFF;
        #1;
        check_result(32'hEDCB_A987, o_alu_res, "XOR: value ^ 0xFFFFFFFF");

        //-----------------------------------------------
        // Test 4: OR Operations
        //-----------------------------------------------
        $display("\n--- OR Operations ---");

        i_of_op_xor = 0; i_of_op_or = 1;
        i_disp_op5 = 32'hF0F0_F0F0; i_disp_op6 = 32'h0F0F_0F0F;
        #1;
        check_result(32'hFFFF_FFFF, o_alu_res, "OR: 0xF0F0F0F0 | 0x0F0F0F0F");

        // OR with zero
        i_disp_op5 = 32'hABCD_EF01; i_disp_op6 = 32'h0000_0000;
        #1;
        check_result(32'hABCD_EF01, o_alu_res, "OR: value | 0");

        //-----------------------------------------------
        // Test 5: AND Operations
        //-----------------------------------------------
        $display("\n--- AND Operations ---");

        i_of_op_or = 0; i_of_op_and = 1;
        i_disp_op5 = 32'hFFFF_FFFF; i_disp_op6 = 32'h0F0F_0F0F;
        #1;
        check_result(32'h0F0F_0F0F, o_alu_res, "AND: 0xFFFFFFFF & 0x0F0F0F0F");

        // AND with zero
        i_disp_op5 = 32'h1234_5678; i_disp_op6 = 32'h0000_0000;
        #1;
        check_result(32'h0000_0000, o_alu_res, "AND: value & 0");

        //-----------------------------------------------
        // Test 6: SLL (Left Shift)
        //-----------------------------------------------
        $display("\n--- SLL Operations ---");

        i_of_op_and = 0; i_of_op_sll = 1;
        i_disp_op3 = 32'h0000_0001; i_disp_op2 = 5'd4;
        #1;
        check_result(32'h0000_0010, o_alu_res2, "SLL: 1 << 4");

        // Shift by 0
        i_disp_op3 = 32'h1234_5678; i_disp_op2 = 5'd0;
        #1;
        check_result(32'h1234_5678, o_alu_res2, "SLL: value << 0");

        // Shift by 31
        i_disp_op3 = 32'h0000_0001; i_disp_op2 = 5'd31;
        #1;
        check_result(32'h8000_0000, o_alu_res2, "SLL: 1 << 31");

        //-----------------------------------------------
        // Test 7: SRL (Right Shift Logical)
        //-----------------------------------------------
        $display("\n--- SRL Operations ---");

        i_of_op_sll = 0; i_of_op_srl = 1; i_of_op_sra = 0;
        i_disp_op3 = 32'h8000_0000; i_disp_op2 = 5'd4;
        #1;
        check_result(32'h0800_0000, o_alu_res2, "SRL: 0x80000000 >> 4");

        // Shift by 31
        i_disp_op3 = 32'hFFFF_FFFF; i_disp_op2 = 5'd31;
        #1;
        check_result(32'h0000_0001, o_alu_res2, "SRL: 0xFFFFFFFF >> 31");

        //-----------------------------------------------
        // Test 8: SRA (Right Shift Arithmetic)
        //-----------------------------------------------
        $display("\n--- SRA Operations ---");

        i_of_op_srl = 1; i_of_op_sra = 1;
        i_disp_op3 = 32'h8000_0000; i_disp_op2 = 5'd4;
        #1;
        check_result(32'hF800_0000, o_alu_res2, "SRA: 0x80000000 >> 4 (sign extend)");

        // Positive number
        i_disp_op3 = 32'h7000_0000; i_disp_op2 = 5'd4;
        #1;
        check_result(32'h0700_0000, o_alu_res2, "SRA: 0x70000000 >> 4 (no sign extend)");

        //-----------------------------------------------
        // Test 9: SLT (Set Less Than - Signed)
        //-----------------------------------------------
        $display("\n--- SLT Operations ---");

        i_of_op_srl = 0; i_of_op_sra = 0;
        i_of_op_slt = 1; i_of_op_sltu = 0;
        i_disp_op3 = 32'h0000_0005; i_disp_op4 = 32'h0000_000A;
        #1;
        check_cmp(1'b1, o_alu_cmp_res, "SLT: 5 < 10");

        // Negative < Positive
        i_disp_op3 = 32'hFFFF_FFFF; i_disp_op4 = 32'h0000_0001;
        #1;
        check_cmp(1'b1, o_alu_cmp_res, "SLT: -1 < 1 (signed)");

        // Positive < Negative
        i_disp_op3 = 32'h0000_0001; i_disp_op4 = 32'hFFFF_FFFF;
        #1;
        check_cmp(1'b0, o_alu_cmp_res, "SLT: 1 < -1 (signed) - should be false");

        //-----------------------------------------------
        // Test 10: SLTU (Set Less Than Unsigned)
        //-----------------------------------------------
        $display("\n--- SLTU Operations ---");

        i_of_op_sltu = 1;
        i_disp_op3 = 32'h0000_0005; i_disp_op4 = 32'h0000_000A;
        #1;
        check_cmp(1'b1, o_alu_cmp_res, "SLTU: 5 < 10");

        // Large unsigned comparison
        i_disp_op3 = 32'hFFFF_FFFF; i_disp_op4 = 32'h0000_0001;
        #1;
        check_cmp(1'b0, o_alu_cmp_res, "SLTU: 0xFFFFFFFF < 1 - should be false");

        //-----------------------------------------------
        // Test Summary
        //-----------------------------------------------
        $display("\n========================================================");
        $display("    ALU Test Summary");
        $display("========================================================");
        $display("Total Tests: %0d", test_count);
        $display("Passed:      %0d", pass_count);
        $display("Failed:      %0d", fail_count);
        $display("Pass Rate:   %0.2f%%", (pass_count * 100.0) / test_count);
        $display("========================================================");

        if (fail_count == 0)
            $display("STATUS: ALL TESTS PASSED");
        else
            $display("STATUS: SOME TESTS FAILED");

        $finish;
    end

    // Timeout
    initial begin
        #10000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

    // Generate VCD for waveform
    initial begin
        $dumpfile("tb_alu.vcd");
        $dumpvars(0, tb_alu);
    end

endmodule

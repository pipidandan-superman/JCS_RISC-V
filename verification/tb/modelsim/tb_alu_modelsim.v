///////////////////////////////////////////////////////////////////////////////
//
// RISC-V CPU Module-Level TestBench - ALU (ModelSim Version)
// Module: xpl_ex_alu
// Description: Comprehensive test covering all operations and boundary cases
//
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

`include "xpl_xparams.v"

module tb_alu_modelsim;

    // Clock
    reg clk = 0;
    always #5 clk = ~clk;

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

    // Test Statistics
    integer total_tests = 0;
    integer passed_tests = 0;
    integer failed_tests = 0;
    integer i;

    // Test Categories
    integer add_pass = 0, add_fail = 0;
    integer sub_pass = 0, sub_fail = 0;
    integer xor_pass = 0, xor_fail = 0;
    integer or_pass = 0, or_fail = 0;
    integer and_pass = 0, and_fail = 0;
    integer sll_pass = 0, sll_fail = 0;
    integer srl_pass = 0, srl_fail = 0;
    integer sra_pass = 0, sra_fail = 0;
    integer slt_pass = 0, slt_fail = 0;

    // Instantiate DUT
    xpl_ex_alu dut (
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

    // Check task with category tracking
    task automatic check_result;
        input [31:0] expected;
        input [31:0] actual;
        input [255:0] test_name;
        input [31:0] category;
        begin
            total_tests = total_tests + 1;
            if (expected === actual) begin
                passed_tests = passed_tests + 1;
                case (category)
                    0: add_pass = add_pass + 1;
                    1: sub_pass = sub_pass + 1;
                    2: xor_pass = xor_pass + 1;
                    3: or_pass = or_pass + 1;
                    4: and_pass = and_pass + 1;
                    5: sll_pass = sll_pass + 1;
                    6: srl_pass = srl_pass + 1;
                    7: sra_pass = sra_pass + 1;
                    default: ;
                endcase
                $display("[%0t] PASS: %0s", $time, test_name);
            end else begin
                failed_tests = failed_tests + 1;
                case (category)
                    0: add_fail = add_fail + 1;
                    1: sub_fail = sub_fail + 1;
                    2: xor_fail = xor_fail + 1;
                    3: or_fail = or_fail + 1;
                    4: and_fail = and_fail + 1;
                    5: sll_fail = sll_fail + 1;
                    6: srl_fail = srl_fail + 1;
                    7: sra_fail = sra_fail + 1;
                    default: ;
                endcase
                $display("[%0t] FAIL: %0s - Expected 0x%h, Got 0x%h", $time, test_name, expected, actual);
            end
        end
    endtask

    // Check comparison result
    task automatic check_cmp;
        input expected;
        input actual;
        input [255:0] test_name;
        begin
            total_tests = total_tests + 1;
            if (expected === actual) begin
                passed_tests = passed_tests + 1;
                slt_pass = slt_pass + 1;
                $display("[%0t] PASS: %0s", $time, test_name);
            end else begin
                failed_tests = failed_tests + 1;
                slt_fail = slt_fail + 1;
                $display("[%0t] FAIL: %0s - Expected %b, Got %b", $time, test_name, expected, actual);
            end
        end
    endtask

    // Reset task
    task automatic reset_inputs;
        begin
            i_of_alu_req = 0;
            i_of_op_add = 0; i_of_op_sub = 0;
            i_of_op_sll = 0; i_of_op_slt = 0;
            i_of_op_sltu = 0; i_of_op_xor = 0;
            i_of_op_srl = 0; i_of_op_sra = 0;
            i_of_op_or = 0; i_of_op_and = 0;
            i_disp_op1 = 0; i_disp_op2 = 0;
            i_disp_op3 = 0; i_disp_op4 = 0;
            i_disp_op5 = 0; i_disp_op6 = 0;
        end
    endtask

    // Main test sequence
    initial begin
        $display("============================================================");
        $display("    ALU Module Verification TestBench (ModelSim)");
        $display("============================================================");
        $display("");

        reset_inputs();
        #10;

        //================================================================
        // ADD Operation Tests
        //================================================================
        $display("\n--- ADD Operations ---");
        i_of_alu_req = 1; i_of_op_add = 1;

        // Normal additions
        i_disp_op1 = 32'h00001000; i_disp_op2 = 32'h00002000;
        #1 check_result(32'h00003000, o_alu_res, "ADD: 0x1000 + 0x2000", 0);

        i_disp_op1 = 32'h00000000; i_disp_op2 = 32'h00000000;
        #1 check_result(32'h00000000, o_alu_res, "ADD: 0 + 0", 0);

        // Overflow boundary
        i_disp_op1 = 32'hFFFFFFFF; i_disp_op2 = 32'h00000001;
        #1 check_result(32'h00000000, o_alu_res, "ADD: 0xFFFFFFFF + 1 (overflow)", 0);

        i_disp_op1 = 32'h7FFFFFFF; i_disp_op2 = 32'h00000001;
        #1 check_result(32'h80000000, o_alu_res, "ADD: 0x7FFFFFFF + 1", 0);

        // Random values
        i_disp_op1 = 32'h12345678; i_disp_op2 = 32'h87654321;
        #1 check_result(32'h99999999, o_alu_res, "ADD: Random values", 0);

        // Boundary: max positive
        i_disp_op1 = 32'h7FFFFFFF; i_disp_op2 = 32'h7FFFFFFF;
        #1 check_result(32'hFFFFFFFE, o_alu_res, "ADD: max positive + max positive", 0);

        //================================================================
        // SUB Operation Tests
        //================================================================
        $display("\n--- SUB Operations ---");
        i_of_op_sub = 1;

        i_disp_op1 = 32'h00003000; i_disp_op2 = 32'h00001000;
        #1 check_result(32'h00002000, o_alu_res, "SUB: 0x3000 - 0x1000", 1);

        // Underflow
        i_disp_op1 = 32'h00000001; i_disp_op2 = 32'h00000002;
        #1 check_result(32'hFFFFFFFF, o_alu_res, "SUB: 1 - 2 (underflow)", 1);

        // Same value
        i_disp_op1 = 32'hDEADBEEF; i_disp_op2 = 32'hDEADBEEF;
        #1 check_result(32'h00000000, o_alu_res, "SUB: same value", 1);

        // Zero minus value
        i_disp_op1 = 32'h00000000; i_disp_op2 = 32'h00000001;
        #1 check_result(32'hFFFFFFFF, o_alu_res, "SUB: 0 - 1", 1);

        //================================================================
        // XOR Operation Tests
        //================================================================
        $display("\n--- XOR Operations ---");
        i_of_op_add = 0; i_of_op_sub = 0;
        i_of_alu_req = 0; i_of_op_xor = 1;

        i_disp_op3 = 32'hFFFF0000; i_disp_op4 = 32'h00FFFF00;
        #1 check_result(32'hFF00FF00, o_alu_res, "XOR: Pattern test", 2);

        // XOR with zero
        i_disp_op3 = 32'h12345678; i_disp_op4 = 32'h00000000;
        #1 check_result(32'h12345678, o_alu_res, "XOR: value ^ 0", 2);

        // XOR with all ones (NOT operation)
        i_disp_op3 = 32'h12345678; i_disp_op4 = 32'hFFFFFFFF;
        #1 check_result(32'hEDCBA987, o_alu_res, "XOR: value ^ 0xFFFFFFFF (NOT)", 2);

        // XOR same value
        i_disp_op3 = 32'hAAAAAAAA; i_disp_op4 = 32'hAAAAAAAA;
        #1 check_result(32'h00000000, o_alu_res, "XOR: same value", 2);

        //================================================================
        // OR Operation Tests
        //================================================================
        $display("\n--- OR Operations ---");
        i_of_op_xor = 0; i_of_op_or = 1;

        i_disp_op5 = 32'hF0F0F0F0; i_disp_op6 = 32'h0F0F0F0F;
        #1 check_result(32'hFFFFFFFF, o_alu_res, "OR: Complementary patterns", 3);

        // OR with zero
        i_disp_op5 = 32'hABCD1234; i_disp_op6 = 32'h00000000;
        #1 check_result(32'hABCD1234, o_alu_res, "OR: value | 0", 3);

        // OR with all ones
        i_disp_op5 = 32'h12345678; i_disp_op6 = 32'hFFFFFFFF;
        #1 check_result(32'hFFFFFFFF, o_alu_res, "OR: value | 0xFFFFFFFF", 3);

        //================================================================
        // AND Operation Tests
        //================================================================
        $display("\n--- AND Operations ---");
        i_of_op_or = 0; i_of_op_and = 1;

        i_disp_op5 = 32'hFFFFFFFF; i_disp_op6 = 32'h0F0F0F0F;
        #1 check_result(32'h0F0F0F0F, o_alu_res, "AND: Mask operation", 4);

        // AND with zero
        i_disp_op5 = 32'hDEADBEEF; i_disp_op6 = 32'h00000000;
        #1 check_result(32'h00000000, o_alu_res, "AND: value & 0", 4);

        // AND with all ones
        i_disp_op5 = 32'hCAFEBABE; i_disp_op6 = 32'hFFFFFFFF;
        #1 check_result(32'hCAFEBABE, o_alu_res, "AND: value & 0xFFFFFFFF", 4);

        //================================================================
        // SLL Operation Tests
        //================================================================
        $display("\n--- SLL Operations ---");
        i_of_op_and = 0; i_of_op_sll = 1;

        // Normal shift
        i_disp_op3 = 32'h00000001; i_disp_op2 = 5'd4;
        #1 check_result(32'h00000010, o_alu_res2, "SLL: 1 << 4", 5);

        // Shift by 0
        i_disp_op3 = 32'h12345678; i_disp_op2 = 5'd0;
        #1 check_result(32'h12345678, o_alu_res2, "SLL: value << 0", 5);

        // Shift by 31
        i_disp_op3 = 32'h00000001; i_disp_op2 = 5'd31;
        #1 check_result(32'h80000000, o_alu_res2, "SLL: 1 << 31", 5);

        // Shift by 16
        i_disp_op3 = 32'h0000FFFF; i_disp_op2 = 5'd16;
        #1 check_result(32'hFFFF0000, o_alu_res2, "SLL: 0xFFFF << 16", 5);

        //================================================================
        // SRL Operation Tests
        //================================================================
        $display("\n--- SRL Operations ---");
        i_of_op_sll = 0; i_of_op_srl = 1; i_of_op_sra = 0;

        // Normal shift
        i_disp_op3 = 32'h80000000; i_disp_op2 = 5'd4;
        #1 check_result(32'h08000000, o_alu_res2, "SRL: 0x80000000 >> 4", 6);

        // Shift by 31
        i_disp_op3 = 32'hFFFFFFFF; i_disp_op2 = 5'd31;
        #1 check_result(32'h00000001, o_alu_res2, "SRL: 0xFFFFFFFF >> 31", 6);

        // Shift by 0
        i_disp_op3 = 32'hDEADBEEF; i_disp_op2 = 5'd0;
        #1 check_result(32'hDEADBEEF, o_alu_res2, "SRL: value >> 0", 6);

        //================================================================
        // SRA Operation Tests
        //================================================================
        $display("\n--- SRA Operations ---");
        i_of_op_srl = 1; i_of_op_sra = 1;

        // Negative number (sign extension)
        i_disp_op3 = 32'h80000000; i_disp_op2 = 5'd4;
        #1 check_result(32'hF8000000, o_alu_res2, "SRA: 0x80000000 >> 4 (sign extend)", 7);

        // Positive number (no sign extension)
        i_disp_op3 = 32'h70000000; i_disp_op2 = 5'd4;
        #1 check_result(32'h07000000, o_alu_res2, "SRA: 0x70000000 >> 4", 7);

        // Shift by 31
        i_disp_op3 = 32'h80000000; i_disp_op2 = 5'd31;
        #1 check_result(32'hFFFFFFFF, o_alu_res2, "SRA: 0x80000000 >> 31", 7);

        //================================================================
        // SLT/SLTU Operation Tests
        //================================================================
        $display("\n--- SLT/SLTU Operations ---");
        i_of_op_srl = 0; i_of_op_sra = 0;
        i_of_op_slt = 1; i_of_op_sltu = 0;

        // Signed comparison
        i_disp_op3 = 32'h00000005; i_disp_op4 = 32'h0000000A;
        #1 check_cmp(1'b1, o_alu_cmp_res, "SLT: 5 < 10");

        // Negative < Positive
        i_disp_op3 = 32'hFFFFFFFF; i_disp_op4 = 32'h00000001;
        #1 check_cmp(1'b1, o_alu_cmp_res, "SLT: -1 < 1 (signed)");

        // Positive < Negative
        i_disp_op3 = 32'h00000001; i_disp_op4 = 32'hFFFFFFFF;
        #1 check_cmp(1'b0, o_alu_cmp_res, "SLT: 1 < -1 (signed) - should be false");

        // SLTU - Unsigned comparison
        i_of_op_sltu = 1;
        i_disp_op3 = 32'h00000005; i_disp_op4 = 32'h0000000A;
        #1 check_cmp(1'b1, o_alu_cmp_res, "SLTU: 5 < 10");

        // Large unsigned comparison
        i_disp_op3 = 32'hFFFFFFFF; i_disp_op4 = 32'h00000001;
        #1 check_cmp(1'b0, o_alu_cmp_res, "SLTU: 0xFFFFFFFF < 1 - should be false");

        //================================================================
        // Test Summary
        //================================================================
        #100;
        $display("\n============================================================");
        $display("    ALU Verification Summary");
        $display("============================================================");
        $display("");
        $display("  Operation    |  Pass  |  Fail");
        $display("  -------------|--------|------");
        $display("  ADD          |  %4d  |  %4d", add_pass, add_fail);
        $display("  SUB          |  %4d  |  %4d", sub_pass, sub_fail);
        $display("  XOR          |  %4d  |  %4d", xor_pass, xor_fail);
        $display("  OR           |  %4d  |  %4d", or_pass, or_fail);
        $display("  AND          |  %4d  |  %4d", and_pass, and_fail);
        $display("  SLL          |  %4d  |  %4d", sll_pass, sll_fail);
        $display("  SRL          |  %4d  |  %4d", srl_pass, srl_fail);
        $display("  SRA          |  %4d  |  %4d", sra_pass, sra_fail);
        $display("  SLT/SLTU     |  %4d  |  %4d", slt_pass, slt_fail);
        $display("  -------------|--------|------");
        $display("  TOTAL        |  %4d  |  %4d", passed_tests, failed_tests);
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
        #100000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

    // Waveform dump
    initial begin
        $dumpfile("tb_alu.vcd");
        $dumpvars(0, tb_alu_modelsim);
    end

endmodule

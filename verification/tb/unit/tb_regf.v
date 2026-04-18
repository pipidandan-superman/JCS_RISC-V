///////////////////////////////////////////////////////////////////////////////
//
// RISC-V CPU Module-Level TestBench - Register File
// Module: xpl_of_regf
// Description: Test register read/write and bypass
//
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns / 1ps
`include "../../../rtl/include/xpl_xparams.v"

module tb_regf;

    // Clock and Reset
    reg clk = 0;
    reg rst = 1;

    // Register File Interface
    reg i_wrbk_we;
    reg [4:0] i_wrbk_wa;
    reg [31:0] i_wrbk_wd;
    reg [4:0] i_dec_ra0;
    reg [4:0] i_dec_ra1;
    wire [31:0] o_regf_rd0;
    wire [31:0] o_regf_rd1;

    // Test counters
    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;
    integer i;

    // Instantiate Register File
    xpl_of_regf uut (
        .i_sys_clk(clk),
        .i_sys_rst(rst),
        .i_wrbk_we(i_wrbk_we),
        .i_wrbk_wa(i_wrbk_wa),
        .i_wrbk_wd(i_wrbk_wd),
        .i_dec_ra0(i_dec_ra0),
        .o_regf_rd0(o_regf_rd0),
        .i_dec_ra1(i_dec_ra1),
        .o_regf_rd1(o_regf_rd1)
    );

    // Clock generation
    always #5 clk = ~clk;  // 100MHz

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

    // Task to write register
    task write_reg;
        input [4:0] addr;
        input [31:0] data;
        begin
            @(posedge clk);
            i_wrbk_we = 1;
            i_wrbk_wa = addr;
            i_wrbk_wd = data;
            @(posedge clk);
            i_wrbk_we = 0;
        end
    endtask

    // Task to read register
    task read_reg;
        input [4:0] addr0;
        input [4:0] addr1;
        begin
            i_dec_ra0 = addr0;
            i_dec_ra1 = addr1;
            #1;  // Small delay for combinational logic
        end
    endtask

    // Initialize
    task reset_all;
        begin
            i_wrbk_we = 0;
            i_wrbk_wa = 0;
            i_wrbk_wd = 0;
            i_dec_ra0 = 0;
            i_dec_ra1 = 0;
        end
    endtask

    // Main test sequence
    initial begin
        $display("========================================================");
        $display("    Register File Module-Level Verification TestBench");
        $display("========================================================");
        $display("");

        // Initialize
        reset_all();
        #10;
        rst = 0;
        #20;

        //-----------------------------------------------
        // Test 1: x0 is always zero
        //-----------------------------------------------
        $display("\n--- Test x0 (zero register) ---");

        // Try to write to x0
        write_reg(5'd0, 32'hDEAD_BEEF);
        read_reg(5'd0, 5'd0);
        check_result(32'h0000_0000, o_regf_rd0, "x0 should always be 0 after write");

        //-----------------------------------------------
        // Test 2: Basic write and read
        //-----------------------------------------------
        $display("\n--- Test Basic Write/Read ---");

        // Write to x1
        write_reg(5'd1, 32'h1234_5678);
        read_reg(5'd1, 5'd0);
        check_result(32'h1234_5678, o_regf_rd0, "Read x1 after write");

        // Write to x31
        write_reg(5'd31, 32'hABCD_EF01);
        read_reg(5'd31, 5'd0);
        check_result(32'hABCD_EF01, o_regf_rd0, "Read x31 after write");

        //-----------------------------------------------
        // Test 3: Dual read ports
        //-----------------------------------------------
        $display("\n--- Test Dual Read Ports ---");

        // Write different values
        write_reg(5'd5, 32'h0000_1111);
        write_reg(5'd10, 32'h0000_2222);

        // Read both ports
        read_reg(5'd5, 5'd10);
        check_result(32'h0000_1111, o_regf_rd0, "Read port 0: x5");
        check_result(32'h0000_2222, o_regf_rd1, "Read port 1: x10");

        //-----------------------------------------------
        // Test 4: Read same register on both ports
        //-----------------------------------------------
        $display("\n--- Test Same Register on Both Ports ---");

        write_reg(5'd15, 32'hFFFF_0000);
        read_reg(5'd15, 5'd15);
        check_result(32'hFFFF_0000, o_regf_rd0, "Read x15 on port 0");
        check_result(32'hFFFF_0000, o_regf_rd1, "Read x15 on port 1");

        //-----------------------------------------------
        // Test 5: Overwrite register
        //-----------------------------------------------
        $display("\n--- Test Overwrite ---");

        write_reg(5'd8, 32'h1111_1111);
        read_reg(5'd8, 5'd0);
        check_result(32'h1111_1111, o_regf_rd0, "x8 initial value");

        write_reg(5'd8, 32'h2222_2222);
        read_reg(5'd8, 5'd0);
        check_result(32'h2222_2222, o_regf_rd0, "x8 after overwrite");

        //-----------------------------------------------
        // Test 6: All registers
        //-----------------------------------------------
        $display("\n--- Test All Registers ---");

        // Write pattern to all registers
        for (i = 1; i < 32; i = i + 1) begin
            write_reg(i, {i, i, i, i} * 4);  // Unique pattern
        end

        // Read and verify each register
        for (i = 1; i < 32; i = i + 1) begin
            read_reg(i, 5'd0);
            #1;
            if (o_regf_rd0 !== ({i, i, i, i} * 4)) begin
                test_count = test_count + 1;
                fail_count = fail_count + 1;
                $display("[FAIL] x%0d verification failed", i);
            end else begin
                test_count = test_count + 1;
                pass_count = pass_count + 1;
                $display("[PASS] x%0d = 0x%h", i, o_regf_rd0);
            end
        end

        //-----------------------------------------------
        // Test 7: Boundary values
        //-----------------------------------------------
        $display("\n--- Test Boundary Values ---");

        // All zeros
        write_reg(5'd20, 32'h0000_0000);
        read_reg(5'd20, 5'd0);
        check_result(32'h0000_0000, o_regf_rd0, "Write/read all zeros");

        // All ones
        write_reg(5'd21, 32'hFFFF_FFFF);
        read_reg(5'd21, 5'd0);
        check_result(32'hFFFF_FFFF, o_regf_rd0, "Write/read all ones");

        // Single bit set (each position)
        write_reg(5'd22, 32'h0000_0001);
        read_reg(5'd22, 5'd0);
        check_result(32'h0000_0001, o_regf_rd0, "Bit 0 set");

        write_reg(5'd23, 32'h8000_0000);
        read_reg(5'd23, 5'd0);
        check_result(32'h8000_0000, o_regf_rd0, "Bit 31 set");

        //-----------------------------------------------
        // Test 8: Reset behavior
        //-----------------------------------------------
        $display("\n--- Test Reset Behavior ---");

        // Write some values
        write_reg(5'd1, 32'hAAAA_AAAA);
        write_reg(5'd2, 32'hBBBB_BBBB);

        // Assert reset
        rst = 1;
        #20;
        rst = 0;
        #20;

        // Check if registers are cleared or retained
        // (Depends on design - usually registers retain value or are cleared)
        read_reg(5'd1, 5'd2);
        $display("[INFO] After reset: x1 = 0x%h, x2 = 0x%h", o_regf_rd0, o_regf_rd1);

        //-----------------------------------------------
        // Test Summary
        //-----------------------------------------------
        $display("\n========================================================");
        $display("    Register File Test Summary");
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
        #50000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

    // Generate VCD
    initial begin
        $dumpfile("tb_regf.vcd");
        $dumpvars(0, tb_regf);
    end

endmodule

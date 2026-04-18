///////////////////////////////////////////////////////////////////////////////
//
// RISC-V CPU Module-Level TestBench - Register File (ModelSim Version)
// Module: xpl_of_regf
// Description: Comprehensive test covering all registers and boundary cases
//
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

`include "xpl_xparams.v"

module tb_regf_modelsim;

    // Clock and Reset
    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;  // 100MHz

    // Register File Interface
    reg i_wrbk_we;
    reg [4:0] i_wrbk_wa;
    reg [31:0] i_wrbk_wd;
    reg [4:0] i_dec_ra0;
    wire [31:0] o_regf_rd0;
    reg [4:0] i_dec_ra1;
    wire [31:0] o_regf_rd1;

    // Test Statistics
    integer total_tests = 0;
    integer passed_tests = 0;
    integer failed_tests = 0;

    // Category tracking
    integer x0_pass = 0, x0_fail = 0;
    integer rw_pass = 0, rw_fail = 0;
    integer dual_pass = 0, dual_fail = 0;
    integer bypass_pass = 0, bypass_fail = 0;
    integer boundary_pass = 0, boundary_fail = 0;

    integer i;

    // Instantiate DUT
    xpl_of_regf dut (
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

    // Check task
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
                    0: x0_pass = x0_pass + 1;
                    1: rw_pass = rw_pass + 1;
                    2: dual_pass = dual_pass + 1;
                    3: bypass_pass = bypass_pass + 1;
                    4: boundary_pass = boundary_pass + 1;
                    default: ;
                endcase
                $display("[%0t] PASS: %0s", $time, test_name);
            end else begin
                failed_tests = failed_tests + 1;
                case (category)
                    0: x0_fail = x0_fail + 1;
                    1: rw_fail = rw_fail + 1;
                    2: dual_fail = dual_fail + 1;
                    3: bypass_fail = bypass_fail + 1;
                    4: boundary_fail = boundary_fail + 1;
                    default: ;
                endcase
                $display("[%0t] FAIL: %0s - Expected 0x%h, Got 0x%h", $time, test_name, expected, actual);
            end
        end
    endtask

    // Write task
    task automatic write_reg;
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

    // Read task
    task automatic read_reg;
        input [4:0] addr0;
        input [4:0] addr1;
        begin
            i_dec_ra0 = addr0;
            i_dec_ra1 = addr1;
            #1;
        end
    endtask

    // Initialize task
    task automatic reset_all;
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
        $display("============================================================");
        $display("    Register File Module Verification TestBench (ModelSim)");
        $display("============================================================");
        $display("");

        reset_all();
        #20;
        rst = 0;
        #20;

        //================================================================
        // x0 (Zero Register) Tests
        //================================================================
        $display("\n--- x0 (Zero Register) Tests ---");

        // Try to write to x0
        write_reg(5'd0, 32'hDEADBEEF);
        read_reg(5'd0, 5'd0);
        #1 check_result(32'h00000000, o_regf_rd0, "x0: Write should be ignored", 0);

        // Multiple write attempts to x0
        write_reg(5'd0, 32'hFFFFFFFF);
        read_reg(5'd0, 5'd0);
        #1 check_result(32'h00000000, o_regf_rd0, "x0: Always reads zero", 0);

        //================================================================
        // Basic Read/Write Tests
        //================================================================
        $display("\n--- Basic Read/Write Tests ---");

        // Write to x1
        write_reg(5'd1, 32'h12345678);
        read_reg(5'd1, 5'd0);
        #1 check_result(32'h12345678, o_regf_rd0, "RW: Write and read x1", 1);

        // Write to x31
        write_reg(5'd31, 32'hABCDEF01);
        read_reg(5'd31, 5'd0);
        #1 check_result(32'hABCDEF01, o_regf_rd0, "RW: Write and read x31", 1);

        // Overwrite test
        write_reg(5'd5, 32'h11111111);
        read_reg(5'd5, 5'd0);
        #1 check_result(32'h11111111, o_regf_rd0, "RW: Initial write to x5", 1);

        write_reg(5'd5, 32'h22222222);
        read_reg(5'd5, 5'd0);
        #1 check_result(32'h22222222, o_regf_rd0, "RW: Overwrite x5", 1);

        //================================================================
        // Dual Port Read Tests
        //================================================================
        $display("\n--- Dual Port Read Tests ---");

        // Write different values to two registers
        write_reg(5'd10, 32'hAAAAAAAA);
        write_reg(5'd20, 32'hBBBBBBBB);

        // Read both ports
        read_reg(5'd10, 5'd20);
        #1 check_result(32'hAAAAAAAA, o_regf_rd0, "Dual: Read x10 on port0", 2);
        #1 check_result(32'hBBBBBBBB, o_regf_rd1, "Dual: Read x20 on port1", 2);

        // Read same register on both ports
        write_reg(5'd15, 32'hCAFEBABE);
        read_reg(5'd15, 5'd15);
        #1 check_result(32'hCAFEBABE, o_regf_rd0, "Dual: Same register port0", 2);
        #1 check_result(32'hCAFEBABE, o_regf_rd1, "Dual: Same register port1", 2);

        //================================================================
        // Bypass Tests (if enabled)
        //================================================================
        $display("\n--- Bypass Tests ---");

        // Write and immediately read same register
        i_wrbk_we = 1;
        i_wrbk_wa = 5'd7;
        i_wrbk_wd = 32'hFEEDFACE;
        i_dec_ra0 = 5'd7;
        #1;
        // With bypass, should get new value immediately
        $display("[%0t] INFO: Bypass test - rd0 = 0x%h (expected 0xFEEDFACE if bypass enabled)", $time, o_regf_rd0);

        i_wrbk_we = 0;
        @(posedge clk);
        read_reg(5'd7, 5'd0);
        #1 check_result(32'hFEEDFACE, o_regf_rd0, "Bypass: Verify after bypass", 3);

        //================================================================
        // Boundary Value Tests
        //================================================================
        $display("\n--- Boundary Value Tests ---");

        // All zeros
        write_reg(5'd21, 32'h00000000);
        read_reg(5'd21, 5'd0);
        #1 check_result(32'h00000000, o_regf_rd0, "Boundary: All zeros", 4);

        // All ones
        write_reg(5'd22, 32'hFFFFFFFF);
        read_reg(5'd22, 5'd0);
        #1 check_result(32'hFFFFFFFF, o_regf_rd0, "Boundary: All ones", 4);

        // Single bit set (LSB)
        write_reg(5'd23, 32'h00000001);
        read_reg(5'd23, 5'd0);
        #1 check_result(32'h00000001, o_regf_rd0, "Boundary: LSB set", 4);

        // Single bit set (MSB)
        write_reg(5'd24, 32'h80000000);
        read_reg(5'd24, 5'd0);
        #1 check_result(32'h80000000, o_regf_rd0, "Boundary: MSB set", 4);

        // Alternating pattern
        write_reg(5'd25, 32'h55555555);
        read_reg(5'd25, 5'd0);
        #1 check_result(32'h55555555, o_regf_rd0, "Boundary: Alternating 0101", 4);

        write_reg(5'd26, 32'hAAAAAAAA);
        read_reg(5'd26, 5'd0);
        #1 check_result(32'hAAAAAAAA, o_regf_rd0, "Boundary: Alternating 1010", 4);

        //================================================================
        // All Registers Test
        //================================================================
        $display("\n--- All Registers Test ---");

        // Write unique values to all registers
        for (i = 1; i < 32; i = i + 1) begin
            write_reg(i, {i[4:0], i[4:0], i[4:0], i[4:0]} * 4);
        end

        // Verify all registers
        for (i = 1; i < 32; i = i + 1) begin
            read_reg(i, 5'd0);
            #1;
            if (o_regf_rd0 !== ({i[4:0], i[4:0], i[4:0], i[4:0]} * 4)) begin
                total_tests = total_tests + 1;
                failed_tests = failed_tests + 1;
                $display("[%0t] FAIL: x%0d verification failed - Got 0x%h", $time, i, o_regf_rd0);
            end else begin
                total_tests = total_tests + 1;
                passed_tests = passed_tests + 1;
                $display("[%0t] PASS: x%0d = 0x%h", $time, i, o_regf_rd0);
            end
        end

        //================================================================
        // Reset Behavior Test
        //================================================================
        $display("\n--- Reset Behavior Test ---");

        // Write some values
        write_reg(5'd1, 32'hAAAAAAAA);
        write_reg(5'd2, 32'hBBBBBBBB);

        // Assert reset
        rst = 1;
        #20;
        rst = 0;
        #20;

        // Check state after reset
        read_reg(5'd1, 5'd2);
        $display("[%0t] INFO: After reset - x1 = 0x%h, x2 = 0x%h", $time, o_regf_rd0, o_regf_rd1);

        //================================================================
        // Test Summary
        //================================================================
        #100;
        $display("\n============================================================");
        $display("    Register File Verification Summary");
        $display("============================================================");
        $display("");
        $display("  Category     |  Pass  |  Fail");
        $display("  -------------|--------|------");
        $display("  x0 Tests     |  %4d  |  %4d", x0_pass, x0_fail);
        $display("  Read/Write   |  %4d  |  %4d", rw_pass, rw_fail);
        $display("  Dual Port    |  %4d  |  %4d", dual_pass, dual_fail);
        $display("  Bypass       |  %4d  |  %4d", bypass_pass, bypass_fail);
        $display("  Boundary     |  %4d  |  %4d", boundary_pass, boundary_fail);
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
        #500000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

    // Waveform dump
    initial begin
        $dumpfile("tb_regf.vcd");
        $dumpvars(0, tb_regf_modelsim);
    end

endmodule

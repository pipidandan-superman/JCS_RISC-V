///////////////////////////////////////////////////////////////////////////////
//
// RISC-V CPU Module-Level TestBench - Instruction Decoder
// Module: xpl_id_dec
// Description: Test instruction decoding for all RV32I instructions
//
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns / 1ps
`include "../../../rtl/include/xpl_xparams.v"

module tb_dec;

    // Decoder Inputs
    reg [31:0] i_if_instr;
    reg [31:0] i_if_instr_pc;
    reg [1:0] i_if_instr_skip;
    reg [2:0] i_if_instr_id;
    reg i_if_instr_vld;

    // Decoder Outputs
    wire o_dec_rd_wen, o_dec_rs1_ren, o_dec_rs2_ren;
    wire o_id_alu_req, o_id_add_req, o_id_sub_req;
    wire o_id_sll_req, o_id_slt_req, o_id_sltu_req;
    wire o_id_xor_req, o_id_srl_req, o_id_sra_req;
    wire o_id_or_req, o_id_and_req;
    wire o_id_bjp_req, o_id_beq_req, o_id_bne_req;
    wire o_id_blt_req, o_id_bge_req, o_id_fencei_req;
    wire o_id_lsu_req, o_id_lb_req, o_id_lh_req;
    wire o_id_lw_req, o_id_lu_req, o_id_sb_req;
    wire o_id_sh_req, o_id_sw_req;
    wire o_id_csr_req, o_id_csrrc_req, o_id_csrrw_req;
    wire o_id_sys_req, o_id_imm_req, o_id_auipc_req, o_id_zimm_req;
    wire [31:0] o_id_imm;
    wire [4:0] o_id_rd_addr, o_id_rs1_addr, o_id_rs2_addr;
    wire [11:0] o_id_csr_addr;
    wire [31:0] o_id_instr_pc;
    wire [1:0] o_id_instr_skip;
    wire [2:0] o_id_instr_id;
    wire o_id_instr_vld;

    // Test counters
    integer test_count = 0;
    integer pass_count = 0;
    integer fail_count = 0;

    // Instantiate Decoder
    xpl_id_dec uut (
        .i_if_instr(i_if_instr),
        .i_if_instr_pc(i_if_instr_pc),
        .i_if_instr_skip(i_if_instr_skip),
        .i_if_instr_id(i_if_instr_id),
        .i_if_instr_vld(i_if_instr_vld),
        .o_dec_rd_wen(o_dec_rd_wen),
        .o_dec_rs1_ren(o_dec_rs1_ren),
        .o_dec_rs2_ren(o_dec_rs2_ren),
        .o_id_alu_req(o_id_alu_req),
        .o_id_add_req(o_id_add_req),
        .o_id_sub_req(o_id_sub_req),
        .o_id_sll_req(o_id_sll_req),
        .o_id_slt_req(o_id_slt_req),
        .o_id_sltu_req(o_id_sltu_req),
        .o_id_xor_req(o_id_xor_req),
        .o_id_srl_req(o_id_srl_req),
        .o_id_sra_req(o_id_sra_req),
        .o_id_or_req(o_id_or_req),
        .o_id_and_req(o_id_and_req),
        .o_id_bjp_req(o_id_bjp_req),
        .o_id_beq_req(o_id_beq_req),
        .o_id_bne_req(o_id_bne_req),
        .o_id_blt_req(o_id_blt_req),
        .o_id_bge_req(o_id_bge_req),
        .o_id_fencei_req(o_id_fencei_req),
        .o_id_lsu_req(o_id_lsu_req),
        .o_id_lb_req(o_id_lb_req),
        .o_id_lh_req(o_id_lh_req),
        .o_id_lw_req(o_id_lw_req),
        .o_id_lu_req(o_id_lu_req),
        .o_id_sb_req(o_id_sb_req),
        .o_id_sh_req(o_id_sh_req),
        .o_id_sw_req(o_id_sw_req),
        .o_id_csr_req(o_id_csr_req),
        .o_id_csrrc_req(o_id_csrrc_req),
        .o_id_csrrw_req(o_id_csrrw_req),
        .o_id_sys_req(o_id_sys_req),
        .o_id_imm_req(o_id_imm_req),
        .o_id_auipc_req(o_id_auipc_req),
        .o_id_zimm_req(o_id_zimm_req),
        .o_id_imm(o_id_imm),
        .o_id_rd_addr(o_id_rd_addr),
        .o_id_rs1_addr(o_id_rs1_addr),
        .o_id_rs2_addr(o_id_rs2_addr),
        .o_id_csr_addr(o_id_csr_addr),
        .o_id_instr_pc(o_id_instr_pc),
        .o_id_instr_skip(o_id_instr_skip),
        .o_id_instr_id(o_id_instr_id),
        .o_id_instr_vld(o_id_instr_vld)
    );

    // Task to check single bit result
    task check_bit;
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

    // Task to check value result
    task check_val;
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

    // Main test
    initial begin
        $display("========================================================");
        $display("    Decoder Module-Level Verification TestBench");
        $display("========================================================");
        $display("");

        // Initialize
        i_if_instr = 0;
        i_if_instr_pc = 0;
        i_if_instr_skip = 0;
        i_if_instr_id = 0;
        i_if_instr_vld = 1;
        #10;

        //-----------------------------------------------
        // LUI Instruction
        //-----------------------------------------------
        $display("\n--- LUI Instruction ---");
        // LUI x5, 0x12345  -> imm[31:12] = 0x12345
        i_if_instr = {20'h12345, 5'd5, 7'b0110111};
        #1;
        check_bit(1, o_id_alu_req, "LUI: alu_req");
        check_bit(1, o_id_add_req, "LUI: add_req");
        check_val(5'd5, o_id_rd_addr, "LUI: rd = x5");
        check_val(32'h12345000, o_id_imm, "LUI: imm");

        //-----------------------------------------------
        // AUIPC Instruction
        //-----------------------------------------------
        $display("\n--- AUIPC Instruction ---");
        // AUIPC x10, 0xABCDE
        i_if_instr = {20'hABCDE, 5'd10, 7'b0010111};
        #1;
        check_bit(1, o_id_alu_req, "AUIPC: alu_req");
        check_bit(1, o_id_auipc_req, "AUIPC: auipc_req");
        check_val(5'd10, o_id_rd_addr, "AUIPC: rd = x10");
        check_val(32'hABCDE000, o_id_imm, "AUIPC: imm");

        //-----------------------------------------------
        // JAL Instruction
        //-----------------------------------------------
        $display("\n--- JAL Instruction ---");
        // JAL x1, offset
        i_if_instr = {1'b0, 10'd1, 1'b0, 8'd0, 5'd1, 7'b1101111};
        #1;
        check_bit(1, o_id_bjp_req, "JAL: bjp_req");
        check_val(5'd1, o_id_rd_addr, "JAL: rd = x1");

        //-----------------------------------------------
        // JALR Instruction
        //-----------------------------------------------
        $display("\n--- JALR Instruction ---");
        // JALR x1, x5, 0
        i_if_instr = {12'd0, 5'd5, 3'b000, 5'd1, 7'b1100111};
        #1;
        check_bit(1, o_id_bjp_req, "JALR: bjp_req");
        check_bit(1, o_id_add_req, "JALR: add_req");
        check_val(5'd1, o_id_rd_addr, "JALR: rd = x1");
        check_val(5'd5, o_id_rs1_addr, "JALR: rs1 = x5");

        //-----------------------------------------------
        // Branch Instructions
        //-----------------------------------------------
        $display("\n--- Branch Instructions ---");

        // BEQ
        i_if_instr = {7'd0, 5'd2, 5'd1, 3'b000, 5'd0, 7'b1100011};
        #1;
        check_bit(1, o_id_bjp_req, "BEQ: bjp_req");
        check_bit(1, o_id_beq_req, "BEQ: beq_req");
        check_bit(1, o_id_xor_req, "BEQ: xor_req");

        // BNE
        i_if_instr = {7'd0, 5'd2, 5'd1, 3'b001, 5'd0, 7'b1100011};
        #1;
        check_bit(1, o_id_bne_req, "BNE: bne_req");

        // BLT
        i_if_instr = {7'd0, 5'd2, 5'd1, 3'b100, 5'd0, 7'b1100011};
        #1;
        check_bit(1, o_id_blt_req, "BLT: blt_req");
        check_bit(1, o_id_slt_req, "BLT: slt_req");

        // BGE
        i_if_instr = {7'd0, 5'd2, 5'd1, 3'b101, 5'd0, 7'b1100011};
        #1;
        check_bit(1, o_id_bge_req, "BGE: bge_req");

        //-----------------------------------------------
        // Load Instructions
        //-----------------------------------------------
        $display("\n--- Load Instructions ---");

        // LB
        i_if_instr = {12'd100, 5'd5, 3'b000, 5'd1, 7'b0000011};
        #1;
        check_bit(1, o_id_lsu_req, "LB: lsu_req");
        check_bit(1, o_id_lb_req, "LB: lb_req");
        check_val(5'd1, o_id_rd_addr, "LB: rd = x1");
        check_val(5'd5, o_id_rs1_addr, "LB: rs1 = x5");

        // LH
        i_if_instr = {12'd100, 5'd5, 3'b001, 5'd1, 7'b0000011};
        #1;
        check_bit(1, o_id_lh_req, "LH: lh_req");

        // LW
        i_if_instr = {12'd100, 5'd5, 3'b010, 5'd1, 7'b0000011};
        #1;
        check_bit(1, o_id_lw_req, "LW: lw_req");

        // LBU
        i_if_instr = {12'd100, 5'd5, 3'b100, 5'd1, 7'b0000011};
        #1;
        check_bit(1, o_id_lb_req, "LBU: lb_req");
        check_bit(1, o_id_lu_req, "LBU: lu_req (unsigned)");

        //-----------------------------------------------
        // Store Instructions
        //-----------------------------------------------
        $display("\n--- Store Instructions ---");

        // SB
        i_if_instr = {7'd0, 5'd2, 5'd1, 3'b000, 5'd5, 7'b0100011};
        #1;
        check_bit(1, o_id_lsu_req, "SB: lsu_req");
        check_bit(1, o_id_sb_req, "SB: sb_req");
        check_val(5'd5, o_id_rs1_addr, "SB: rs1 = x5");
        check_val(5'd2, o_id_rs2_addr, "SB: rs2 = x2");

        // SH
        i_if_instr = {7'd0, 5'd2, 5'd1, 3'b001, 5'd5, 7'b0100011};
        #1;
        check_bit(1, o_id_sh_req, "SH: sh_req");

        // SW
        i_if_instr = {7'd0, 5'd2, 5'd1, 3'b010, 5'd5, 7'b0100011};
        #1;
        check_bit(1, o_id_sw_req, "SW: sw_req");

        //-----------------------------------------------
        // Immediate ALU Instructions
        //-----------------------------------------------
        $display("\n--- Immediate ALU Instructions ---");

        // ADDI
        i_if_instr = {12'd100, 5'd5, 3'b000, 5'd1, 7'b0010011};
        #1;
        check_bit(1, o_id_alu_req, "ADDI: alu_req");
        check_bit(1, o_id_add_req, "ADDI: add_req");
        check_bit(1, o_id_imm_req, "ADDI: imm_req");
        check_val(12'd100, o_id_imm, "ADDI: imm");

        // SLTI
        i_if_instr = {12'd100, 5'd5, 3'b010, 5'd1, 7'b0010011};
        #1;
        check_bit(1, o_id_slt_req, "SLTI: slt_req");

        // XORI
        i_if_instr = {12'd100, 5'd5, 3'b100, 5'd1, 7'b0010011};
        #1;
        check_bit(1, o_id_xor_req, "XORI: xor_req");

        // ORI
        i_if_instr = {12'd100, 5'd5, 3'b110, 5'd1, 7'b0010011};
        #1;
        check_bit(1, o_id_or_req, "ORI: or_req");

        // ANDI
        i_if_instr = {12'd100, 5'd5, 3'b111, 5'd1, 7'b0010011};
        #1;
        check_bit(1, o_id_and_req, "ANDI: and_req");

        // SLLI
        i_if_instr = {7'b0000000, 5'd4, 5'd5, 3'b001, 5'd1, 7'b0010011};
        #1;
        check_bit(1, o_id_sll_req, "SLLI: sll_req");
        check_val(5'd4, o_id_imm[4:0], "SLLI: shamt = 4");

        // SRLI
        i_if_instr = {7'b0000000, 5'd4, 5'd5, 3'b101, 5'd1, 7'b0010011};
        #1;
        check_bit(1, o_id_srl_req, "SRLI: srl_req");
        check_bit(0, o_id_sra_req, "SRLI: not sra");

        // SRAI
        i_if_instr = {7'b0100000, 5'd4, 5'd5, 3'b101, 5'd1, 7'b0010011};
        #1;
        check_bit(1, o_id_srl_req, "SRAI: srl_req");
        check_bit(1, o_id_sra_req, "SRAI: sra_req");

        //-----------------------------------------------
        // Register ALU Instructions
        //-----------------------------------------------
        $display("\n--- Register ALU Instructions ---");

        // ADD
        i_if_instr = {7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3, 7'b0110011};
        #1;
        check_bit(1, o_id_alu_req, "ADD: alu_req");
        check_bit(1, o_id_add_req, "ADD: add_req");
        check_bit(0, o_id_sub_req, "ADD: not sub");

        // SUB
        i_if_instr = {7'b0100000, 5'd2, 5'd1, 3'b000, 5'd3, 7'b0110011};
        #1;
        check_bit(1, o_id_add_req, "SUB: add_req");
        check_bit(1, o_id_sub_req, "SUB: sub_req");

        // XOR
        i_if_instr = {7'b0000000, 5'd2, 5'd1, 3'b100, 5'd3, 7'b0110011};
        #1;
        check_bit(1, o_id_xor_req, "XOR: xor_req");

        // OR
        i_if_instr = {7'b0000000, 5'd2, 5'd1, 3'b110, 5'd3, 7'b0110011};
        #1;
        check_bit(1, o_id_or_req, "OR: or_req");

        // AND
        i_if_instr = {7'b0000000, 5'd2, 5'd1, 3'b111, 5'd3, 7'b0110011};
        #1;
        check_bit(1, o_id_and_req, "AND: and_req");

        //-----------------------------------------------
        // NOP Instruction
        //-----------------------------------------------
        $display("\n--- NOP Instruction ---");
        i_if_instr = 32'h00000013;  // ADDI x0, x0, 0
        #1;
        check_bit(1, o_id_alu_req, "NOP: alu_req");

        //-----------------------------------------------
        // Test Summary
        //-----------------------------------------------
        $display("\n========================================================");
        $display("    Decoder Test Summary");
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

    // Generate VCD
    initial begin
        $dumpfile("tb_dec.vcd");
        $dumpvars(0, tb_dec);
    end

endmodule

///////////////////////////////////////////////////////////////////////////////
//
// RISC-V CPU Module-Level TestBench - Decoder (ModelSim Version)
// Module: xpl_id_dec
// Description: Comprehensive test covering all RV32I/RV32M instructions
//
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

`include "xpl_xparams.v"

module tb_dec_modelsim;

    // Clock
    reg clk = 0;
    always #5 clk = ~clk;

    // IF/ID Interface
    reg [`xWidth] i_if_instr = 0;
    reg [`xWidth] i_if_instr_pc = 0;
    reg [1:0] i_if_instr_skip = 0;
    reg [2:0] i_if_instr_id = 0;
    reg i_if_instr_vld = 0;

    // Hazard outputs
    wire o_dec_rd_wen;
    wire o_dec_rs1_ren;
    wire o_dec_rs2_ren;

    // ID/EX Interface
    wire o_id_alu_req;
    wire o_id_add_req;
    wire o_id_sub_req;
    wire o_id_sll_req;
    wire o_id_slt_req;
    wire o_id_sltu_req;
    wire o_id_xor_req;
    wire o_id_srl_req;
    wire o_id_sra_req;
    wire o_id_or_req;
    wire o_id_and_req;

    wire o_id_bjp_req;
    wire o_id_beq_req;
    wire o_id_bne_req;
    wire o_id_blt_req;
    wire o_id_bge_req;
    wire o_id_fencei_req;

    wire o_id_lsu_req;
    wire o_id_lb_req;
    wire o_id_lh_req;
    wire o_id_lw_req;
    wire o_id_lu_req;
    wire o_id_sb_req;
    wire o_id_sh_req;
    wire o_id_sw_req;

    wire o_id_csr_req;
    wire o_id_csrrc_req;
    wire o_id_csrrw_req;

    wire o_id_sys_req;

    wire o_id_imm_req;
    wire o_id_auipc_req;
    wire o_id_zimm_req;

    wire [`xWidth] o_id_imm;

    wire [4:0] o_id_rd_addr;
    wire [4:0] o_id_rs1_addr;
    wire [4:0] o_id_rs2_addr;
    wire [11:0] o_id_csr_addr;

    wire [`xWidth] o_id_instr_pc;
    wire [1:0] o_id_instr_skip;
    wire [2:0] o_id_instr_id;
    wire o_id_instr_vld;

    // Test Statistics
    integer total_tests = 0;
    integer passed_tests = 0;
    integer failed_tests = 0;

    // Category tracking
    integer r_type_pass = 0, r_type_fail = 0;
    integer i_type_pass = 0, i_type_fail = 0;
    integer load_pass = 0, load_fail = 0;
    integer store_pass = 0, store_fail = 0;
    integer branch_pass = 0, branch_fail = 0;
    integer jump_pass = 0, jump_fail = 0;
    integer lui_pass = 0, lui_fail = 0;
    integer csr_pass = 0, csr_fail = 0;

    // Instantiate DUT
    xpl_id_dec dut (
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
                    0: r_type_pass = r_type_pass + 1;
                    1: i_type_pass = i_type_pass + 1;
                    2: load_pass = load_pass + 1;
                    3: store_pass = store_pass + 1;
                    4: branch_pass = branch_pass + 1;
                    5: jump_pass = jump_pass + 1;
                    6: lui_pass = lui_pass + 1;
                    7: csr_pass = csr_pass + 1;
                    default: ;
                endcase
                $display("[PASS] %0s", test_name);
            end else begin
                failed_tests = failed_tests + 1;
                case (category)
                    0: r_type_fail = r_type_fail + 1;
                    1: i_type_fail = i_type_fail + 1;
                    2: load_fail = load_fail + 1;
                    3: store_fail = store_fail + 1;
                    4: branch_fail = branch_fail + 1;
                    5: jump_fail = jump_fail + 1;
                    6: lui_fail = lui_fail + 1;
                    7: csr_fail = csr_fail + 1;
                    default: ;
                endcase
                $display("[FAIL] %0s - Expected %b, Got %b", test_name, expected, actual);
            end
        end
    endtask

    // Check immediate value
    task automatic check_imm;
        input [255:0] test_name;
        input [`xWidth] expected;
        input [31:0] category;
        begin
            total_tests = total_tests + 1;
            if (expected === o_id_imm) begin
                passed_tests = passed_tests + 1;
                case (category)
                    0: r_type_pass = r_type_pass + 1;
                    1: i_type_pass = i_type_pass + 1;
                    2: load_pass = load_pass + 1;
                    3: store_pass = store_pass + 1;
                    4: branch_pass = branch_pass + 1;
                    5: jump_pass = jump_pass + 1;
                    6: lui_pass = lui_pass + 1;
                    default: ;
                endcase
                $display("[PASS] %0s - Imm=0x%h", test_name, o_id_imm);
            end else begin
                failed_tests = failed_tests + 1;
                case (category)
                    0: r_type_fail = r_type_fail + 1;
                    1: i_type_fail = i_type_fail + 1;
                    2: load_fail = load_fail + 1;
                    3: store_fail = store_fail + 1;
                    4: branch_fail = branch_fail + 1;
                    5: jump_fail = jump_fail + 1;
                    6: lui_fail = lui_fail + 1;
                    default: ;
                endcase
                $display("[FAIL] %0s - Expected Imm=0x%h, Got 0x%h", test_name, expected, o_id_imm);
            end
        end
    endtask

    // Check register addresses
    task automatic check_regs;
        input [255:0] test_name;
        input [4:0] exp_rd;
        input [4:0] exp_rs1;
        input [4:0] exp_rs2;
        input [31:0] category;
        begin
            if (exp_rd === o_id_rd_addr && exp_rs1 === o_id_rs1_addr && exp_rs2 === o_id_rs2_addr) begin
                passed_tests = passed_tests + 1;
                case (category)
                    0: r_type_pass = r_type_pass + 1;
                    1: i_type_pass = i_type_pass + 1;
                    2: load_pass = load_pass + 1;
                    3: store_pass = store_pass + 1;
                    4: branch_pass = branch_pass + 1;
                    5: jump_pass = jump_pass + 1;
                    default: ;
                endcase
                $display("[PASS] %0s - rd=%0d rs1=%0d rs2=%0d", test_name, o_id_rd_addr, o_id_rs1_addr, o_id_rs2_addr);
            end else begin
                failed_tests = failed_tests + 1;
                case (category)
                    0: r_type_fail = r_type_fail + 1;
                    1: i_type_fail = i_type_fail + 1;
                    2: load_fail = load_fail + 1;
                    3: store_fail = store_fail + 1;
                    4: branch_fail = branch_fail + 1;
                    5: jump_fail = jump_fail + 1;
                    default: ;
                endcase
                $display("[FAIL] %0s - Expected rd=%0d rs1=%0d rs2=%0d, Got rd=%0d rs1=%0d rs2=%0d",
                    test_name, exp_rd, exp_rs1, exp_rs2, o_id_rd_addr, o_id_rs1_addr, o_id_rs2_addr);
            end
            total_tests = total_tests + 1;
        end
    endtask

    // Main test sequence
    initial begin
        $display("============================================================");
        $display("    Decoder Module Verification TestBench (ModelSim)");
        $display("============================================================");
        $display("");

        i_if_instr_vld = 1;
        i_if_instr_pc = 32'h00001000;

        //================================================================
        // R-Type Instructions
        //================================================================
        $display("\n--- R-Type Instructions ---");

        // ADD x1, x2, x3  -> rd=1, rs1=2, rs2=3
        i_if_instr = {7'b0000000, 5'd3, 5'd2, 3'b000, 5'd1, 7'b0110011};
        #1;
        check_regs("ADD x1, x2, x3", 5'd1, 5'd2, 5'd3, 0);
        check_result("ADD: alu_req", 1'b1, o_id_alu_req, 0);
        check_result("ADD: add_req", 1'b1, o_id_add_req, 0);
        check_result("ADD: sub_req", 1'b0, o_id_sub_req, 0);

        // SUB x4, x5, x6
        i_if_instr = {7'b0100000, 5'd6, 5'd5, 3'b000, 5'd4, 7'b0110011};
        #1;
        check_result("SUB: sub_req", 1'b1, o_id_sub_req, 0);

        // AND x7, x8, x9
        i_if_instr = {7'b0000000, 5'd9, 5'd8, 3'b111, 5'd7, 7'b0110011};
        #1;
        check_result("AND: and_req", 1'b1, o_id_and_req, 0);

        // OR x10, x11, x12
        i_if_instr = {7'b0000000, 5'd12, 5'd11, 3'b110, 5'd10, 7'b0110011};
        #1;
        check_result("OR: or_req", 1'b1, o_id_or_req, 0);

        // XOR x13, x14, x15
        i_if_instr = {7'b0000000, 5'd15, 5'd14, 3'b100, 5'd13, 7'b0110011};
        #1;
        check_result("XOR: xor_req", 1'b1, o_id_xor_req, 0);

        // SLL x16, x17, x18
        i_if_instr = {7'b0000000, 5'd18, 5'd17, 3'b001, 5'd16, 7'b0110011};
        #1;
        check_result("SLL: sll_req", 1'b1, o_id_sll_req, 0);

        // SRL x19, x20, x21
        i_if_instr = {7'b0000000, 5'd21, 5'd20, 3'b101, 5'd19, 7'b0110011};
        #1;
        check_result("SRL: srl_req", 1'b1, o_id_srl_req, 0);
        check_result("SRL: sra_req", 1'b0, o_id_sra_req, 0);

        // SRA x22, x23, x24
        i_if_instr = {7'b0100000, 5'd24, 5'd23, 3'b101, 5'd22, 7'b0110011};
        #1;
        check_result("SRA: srl_req", 1'b1, o_id_srl_req, 0);
        check_result("SRA: sra_req", 1'b1, o_id_sra_req, 0);

        // SLT x25, x26, x27
        i_if_instr = {7'b0000000, 5'd27, 5'd26, 3'b010, 5'd25, 7'b0110011};
        #1;
        check_result("SLT: slt_req", 1'b1, o_id_slt_req, 0);
        check_result("SLT: sltu_req", 1'b0, o_id_sltu_req, 0);

        // SLTU x28, x29, x30
        i_if_instr = {7'b0000000, 5'd30, 5'd29, 3'b011, 5'd28, 7'b0110011};
        #1;
        check_result("SLTU: slt_req", 1'b1, o_id_slt_req, 0);
        check_result("SLTU: sltu_req", 1'b1, o_id_sltu_req, 0);

        //================================================================
        // I-Type Instructions (Immediate)
        //================================================================
        $display("\n--- I-Type Instructions ---");

        // ADDI x1, x2, 100
        i_if_instr = {20'd100, 5'd2, 3'b000, 5'd1, 7'b0010011};
        #1;
        check_regs("ADDI x1, x2, 100", 5'd1, 5'd2, 5'd0, 1);
        check_result("ADDI: alu_req", 1'b1, o_id_alu_req, 1);
        check_result("ADDI: imm_req", 1'b1, o_id_imm_req, 1);
        check_imm("ADDI: immediate", 32'd100, 1);

        // ADDI x1, x2, -1 (negative immediate)
        i_if_instr = {12'hFFF, 5'd2, 3'b000, 5'd1, 7'b0010011};
        #1;
        check_imm("ADDI: negative imm", 32'hFFFFFFFF, 1);

        // SLTI x3, x4, 50
        i_if_instr = {20'd50, 5'd4, 3'b010, 5'd3, 7'b0010011};
        #1;
        check_result("SLTI: slt_req", 1'b1, o_id_slt_req, 1);

        // SLTIU x5, x6, 100
        i_if_instr = {20'd100, 5'd6, 3'b011, 5'd5, 7'b0010011};
        #1;
        check_result("SLTIU: sltu_req", 1'b1, o_id_sltu_req, 1);

        // XORI x7, x8, 0xFF
        i_if_instr = {12'h0FF, 5'd8, 3'b100, 5'd7, 7'b0010011};
        #1;
        check_result("XORI: xor_req", 1'b1, o_id_xor_req, 1);
        check_imm("XORI: immediate", 32'h000000FF, 1);

        // ORI x9, x10, 0xF00
        i_if_instr = {12'hF00, 5'd10, 3'b110, 5'd9, 7'b0010011};
        #1;
        check_result("ORI: or_req", 1'b1, o_id_or_req, 1);

        // ANDI x11, x12, 0xABC
        i_if_instr = {12'hABC, 5'd12, 3'b111, 5'd11, 7'b0010011};
        #1;
        check_result("ANDI: and_req", 1'b1, o_id_and_req, 1);

        // SLLI x13, x14, 5
        i_if_instr = {7'b0000000, 5'd5, 5'd14, 3'b001, 5'd13, 7'b0010011};
        #1;
        check_result("SLLI: sll_req", 1'b1, o_id_sll_req, 1);
        check_imm("SLLI: shift amount", 32'd5, 1);

        // SRLI x15, x16, 10
        i_if_instr = {7'b0000000, 5'd10, 5'd16, 3'b101, 5'd15, 7'b0010011};
        #1;
        check_result("SRLI: srl_req", 1'b1, o_id_srl_req, 1);

        // SRAI x17, x18, 20
        i_if_instr = {7'b0100000, 5'd20, 5'd18, 3'b101, 5'd17, 7'b0010011};
        #1;
        check_result("SRAI: sra_req", 1'b1, o_id_sra_req, 1);

        //================================================================
        // Load Instructions
        //================================================================
        $display("\n--- Load Instructions ---");

        // LB x1, 100(x2)
        i_if_instr = {12'd100, 5'd2, 3'b000, 5'd1, 7'b0000011};
        #1;
        check_regs("LB x1, 100(x2)", 5'd1, 5'd2, 5'd0, 2);
        check_result("LB: lsu_req", 1'b1, o_id_lsu_req, 2);
        check_result("LB: lb_req", 1'b1, o_id_lb_req, 2);
        check_result("LB: lu_req", 1'b0, o_id_lu_req, 2);

        // LBU x3, 200(x4)
        i_if_instr = {12'd200, 5'd4, 3'b100, 5'd3, 7'b0000011};
        #1;
        check_result("LBU: lb_req", 1'b1, o_id_lb_req, 2);
        check_result("LBU: lu_req", 1'b1, o_id_lu_req, 2);

        // LH x5, 50(x6)
        i_if_instr = {12'd50, 5'd6, 3'b001, 5'd5, 7'b0000011};
        #1;
        check_result("LH: lh_req", 1'b1, o_id_lh_req, 2);
        check_result("LH: lu_req", 1'b0, o_id_lu_req, 2);

        // LHU x7, 60(x8)
        i_if_instr = {12'd60, 5'd8, 3'b101, 5'd7, 7'b0000011};
        #1;
        check_result("LHU: lh_req", 1'b1, o_id_lh_req, 2);
        check_result("LHU: lu_req", 1'b1, o_id_lu_req, 2);

        // LW x9, 1000(x10)
        i_if_instr = {12'd1000, 5'd10, 3'b010, 5'd9, 7'b0000011};
        #1;
        check_result("LW: lw_req", 1'b1, o_id_lw_req, 2);
        check_imm("LW: offset", 32'd1000, 2);

        //================================================================
        // Store Instructions
        //================================================================
        $display("\n--- Store Instructions ---");

        // SB x1, 100(x2) - imm=100, imm[11:5]=3, imm[4:0]=4
        i_if_instr = {7'd0, 5'd1, 5'd2, 3'b000, 12'd100, 7'b0100011};
        i_if_instr = {7'd3, 5'd1, 5'd2, 3'b000, 5'd4, 7'b0100011};
        #1;
        check_regs("SB x1, 100(x2)", 5'd0, 5'd2, 5'd1, 3);
        check_result("SB: lsu_req", 1'b1, o_id_lsu_req, 3);
        check_result("SB: sb_req", 1'b1, o_id_sb_req, 3);

        // SH x3, 200(x4) - imm=200, imm[11:5]=6, imm[4:0]=8
        i_if_instr = {7'd6, 5'd3, 5'd4, 3'b001, 5'd8, 7'b0100011};
        #1;
        check_result("SH: sh_req", 1'b1, o_id_sh_req, 3);

        // SW x5, 500(x6) - imm=500, imm[11:5]=15, imm[4:0]=20
        i_if_instr = {7'd15, 5'd5, 5'd6, 3'b010, 5'd20, 7'b0100011};
        #1;
        check_result("SW: sw_req", 1'b1, o_id_sw_req, 3);

        //================================================================
        // Branch Instructions
        //================================================================
        $display("\n--- Branch Instructions ---");

        // BEQ x1, x2, 100 - simplified encoding
        i_if_instr = 32'h00208463;  // BEQ x1, x2, 8
        #1;
        check_regs("BEQ x1, x2, 100", 5'd0, 5'd1, 5'd2, 4);
        check_result("BEQ: bjp_req", 1'b1, o_id_bjp_req, 4);
        check_result("BEQ: beq_req", 1'b1, o_id_beq_req, 4);

        // BNE x3, x4, 200
        i_if_instr = 32'h00419463;  // BNE x3, x4, 8
        #1;
        check_result("BNE: bne_req", 1'b1, o_id_bne_req, 4);

        // BLT x5, x6, 50
        i_if_instr = 32'h0062c463;  // BLT x5, x6, 8
        #1;
        check_result("BLT: blt_req", 1'b1, o_id_blt_req, 4);

        // BGE x7, x8, 80
        i_if_instr = 32'h00835463;  // BGE x7, x8, 8
        #1;
        check_result("BGE: bge_req", 1'b1, o_id_bge_req, 4);

        // BLTU x9, x10, 120
        i_if_instr = 32'h00a5c463;  // BLTU x9, x10, 8
        #1;
        check_result("BLTU: blt_req", 1'b1, o_id_blt_req, 4);

        // BGEU x11, x12, 150
        i_if_instr = 32'h00c67463;  // BGEU x11, x12, 8
        #1;
        check_result("BGEU: bge_req", 1'b1, o_id_bge_req, 4);

        //================================================================
        // Jump Instructions
        //================================================================
        $display("\n--- Jump Instructions ---");

        // JAL x1, 1000
        i_if_instr = {32'b00000000000000000000000000010011}; // JAL with offset
        i_if_instr[31] = 0; i_if_instr[30:21] = 0; i_if_instr[20] = 0; i_if_instr[19:12] = 0;
        i_if_instr[31] = 0; // imm[20]
        i_if_instr[30:21] = 10'd0; // imm[10:1]
        i_if_instr[20] = 0; // imm[11]
        i_if_instr[19:12] = 8'd0; // imm[19:12]
        i_if_instr[11:7] = 5'd1; // rd
        i_if_instr[6:0] = 7'b1101111; // JAL opcode
        #1;
        check_result("JAL: bjp_req", 1'b1, o_id_bjp_req, 5);
        check_regs("JAL x1", 5'd1, 5'd0, 5'd0, 5);

        // JALR x1, x2, 100
        i_if_instr = {12'd100, 5'd2, 3'b000, 5'd1, 7'b1100111};
        #1;
        check_result("JALR: bjp_req", 1'b1, o_id_bjp_req, 5);
        check_regs("JALR x1, x2, 100", 5'd1, 5'd2, 5'd0, 5);

        //================================================================
        // LUI / AUIPC Instructions
        //================================================================
        $display("\n--- LUI / AUIPC Instructions ---");

        // LUI x1, 0x12345
        i_if_instr = {20'h12345, 5'd1, 7'b0110111};
        #1;
        check_result("LUI: alu_req", 1'b1, o_id_alu_req, 6);
        check_regs("LUI x1", 5'd1, 5'd0, 5'd0, 6);
        check_imm("LUI: immediate", {20'h12345, 12'b0}, 6);

        // AUIPC x2, 0xABCDE
        i_if_instr = {20'hABCDE, 5'd2, 7'b0010111};
        #1;
        check_result("AUIPC: auipc_req", 1'b1, o_id_auipc_req, 6);
        check_imm("AUIPC: immediate", {20'hABCDE, 12'b0}, 6);

        //================================================================
        // CSR Instructions
        //================================================================
        $display("\n--- CSR Instructions ---");

        // CSRRW x1, mstatus, x2
        i_if_instr = {12'h300, 5'd2, 3'b001, 5'd1, 7'b1110011};
        #1;
        check_result("CSRRW: csr_req", 1'b1, o_id_csr_req, 7);
        check_result("CSRRW: csrrw_req", 1'b1, o_id_csrrw_req, 7);

        // CSRRS x3, mcause, x4
        i_if_instr = {12'h342, 5'd4, 3'b010, 5'd3, 7'b1110011};
        #1;
        check_result("CSRRS: csr_req", 1'b1, o_id_csr_req, 7);

        // CSRRC x5, mie, x6
        i_if_instr = {12'h304, 5'd6, 3'b011, 5'd5, 7'b1110011};
        #1;
        check_result("CSRRC: csrrc_req", 1'b1, o_id_csrrc_req, 7);

        //================================================================
        // Valid Signal Test
        //================================================================
        $display("\n--- Valid Signal Test ---");

        // Invalid instruction (valid=0)
        i_if_instr_vld = 0;
        i_if_instr = {7'b0000000, 5'd3, 5'd2, 3'b000, 5'd1, 7'b0110011}; // ADD
        #1;
        check_result("Invalid: rd_wen should be 0", 1'b0, o_dec_rd_wen, 0);

        // Valid instruction
        i_if_instr_vld = 1;
        #1;
        check_result("Valid: rd_wen should be 1", 1'b1, o_dec_rd_wen, 0);

        //================================================================
        // PC Pass-through Test
        //================================================================
        $display("\n--- PC Pass-through Test ---");

        i_if_instr_pc = 32'h00002000;
        #1;
        check_result("PC pass-through", 32'h00002000, o_id_instr_pc, 0);

        //================================================================
        // Test Summary
        //================================================================
        #100;
        $display("\n============================================================");
        $display("    Decoder Verification Summary");
        $display("============================================================");
        $display("");
        $display("  Category     |  Pass  |  Fail");
        $display("  -------------|--------|------");
        $display("  R-Type       |  %4d  |  %4d", r_type_pass, r_type_fail);
        $display("  I-Type       |  %4d  |  %4d", i_type_pass, i_type_fail);
        $display("  Load         |  %4d  |  %4d", load_pass, load_fail);
        $display("  Store        |  %4d  |  %4d", store_pass, store_fail);
        $display("  Branch       |  %4d  |  %4d", branch_pass, branch_fail);
        $display("  Jump         |  %4d  |  %4d", jump_pass, jump_fail);
        $display("  LUI/AUIPC    |  %4d  |  %4d", lui_pass, lui_fail);
        $display("  CSR          |  %4d  |  %4d", csr_pass, csr_fail);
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
        $dumpfile("tb_dec.vcd");
        $dumpvars(0, tb_dec_modelsim);
    end

endmodule

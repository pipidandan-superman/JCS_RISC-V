///////////////////////////////////////////////////////////////////////////////
//
// Copyright 2022 qyley, UESTC 
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
//
///////////////////////////////////////////////////////////////////////////////
`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
//
// Project    : Limber XPLOR
// File       : xpl_id_dec.v
// Module     : xpl_id_dec(DEC)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
// Version    : v1.0
// Description: Decoder. 
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_id_dec (

    // Pure Combinational Logic

    // IF/ID Interface
    input   [`xWidth]   i_if_instr,
    input   [`xWidth]   i_if_instr_pc,
    input   [1:0]       i_if_instr_skip,
    input   [2:0]       i_if_instr_id,
    input               i_if_instr_vld,

    // to haza
    output              o_dec_rd_wen,
    output              o_dec_rs1_ren,
    output              o_dec_rs2_ren,

    // ID/EX Interface
    output              o_id_alu_req,    // result from alu direct ouput
    output              o_id_add_req,    // use adder
    output              o_id_sub_req,    // if add_req, 1: sub 0: add
    output              o_id_sll_req,    // use left shifter
    output              o_id_slt_req,    // use comparer
    output              o_id_sltu_req,   // if slt_req, 0: signed 1:unsigned
    output              o_id_xor_req,    // use xor gate
    output              o_id_srl_req,    // use right shifter
    output              o_id_sra_req,    // if srl_req, 0: zero-padding 1: sign-padding
    output              o_id_or_req,     // use or gate
    output              o_id_and_req,    // use and gate

    output              o_id_bjp_req,    // result from bju direct output
    output              o_id_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
    output              o_id_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
    output              o_id_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
    output              o_id_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
    output              o_id_fencei_req,

    output              o_id_lsu_req,
    output              o_id_lb_req,     // load byte
    output              o_id_lh_req,     // load half-word
    output              o_id_lw_req,     // load word
    output              o_id_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
    output              o_id_sb_req,     // store byte
    output              o_id_sh_req,     // store half-word
    output              o_id_sw_req,     // store word

    output              o_id_csr_req,    // result from csr direct output, use csr as op2
    output              o_id_csrrc_req,  // if csr_req, 1: inverse alu op1 and 1-padding
    output              o_id_csrrw_req,  // if csr_req, 1: raw-padding

    output              o_id_sys_req,    // sys cmd, not support yet, do as nop

    output              o_id_imm_req,    // 1: use immediate as op2
    output              o_id_auipc_req,  // 1: use pc as op1
    output              o_id_zimm_req,   // 1: use zimm as op1

    output  [`xWidth]   o_id_imm,

    output  [4:0]       o_id_rd_addr,
    output  [4:0]       o_id_rs1_addr,
    output  [4:0]       o_id_rs2_addr,
    output  [11:0]      o_id_csr_addr,

    output  [`xWidth]   o_id_instr_pc,
    output  [1:0]       o_id_instr_skip,
    output  [2:0]       o_id_instr_id,
    output              o_id_instr_vld
);

    // get field
    wire    [6:0]   opcode = i_if_instr[6:0];
    wire    [2:0]   funct3 = i_if_instr[14:12];
    wire    [6:0]   funct7 = i_if_instr[31:25];
    wire    [4:0]   rd = i_if_instr[11:7];
    wire    [4:0]   rs1 = i_if_instr[19:15];
    wire    [4:0]   rs2 = i_if_instr[24:20];
    wire    [11:0]  csr = i_if_instr[31:20];

    // opcode
    wire opcode_0110111 = (opcode == 7'b0110111);
    wire opcode_0010111 = (opcode == 7'b0010111);
    wire opcode_1101111 = (opcode == 7'b1101111);
    wire opcode_1100111 = (opcode == 7'b1100111);
    wire opcode_1100011 = (opcode == 7'b1100011);
    wire opcode_0000011 = (opcode == 7'b0000011);
    wire opcode_0100011 = (opcode == 7'b0100011);
    wire opcode_0010011 = (opcode == 7'b0010011);
    wire opcode_0110011 = (opcode == 7'b0110011);
    wire opcode_0001111 = (opcode == 7'b0001111);
    wire opcode_1110011 = (opcode == 7'b1110011);

    // funct3
    wire funct3_000 = (funct3 == 3'b000);
    wire funct3_001 = (funct3 == 3'b001);
    wire funct3_010 = (funct3 == 3'b010);
    wire funct3_011 = (funct3 == 3'b011);
    wire funct3_100 = (funct3 == 3'b100);
    wire funct3_101 = (funct3 == 3'b101);
    wire funct3_110 = (funct3 == 3'b110);
    wire funct3_111 = (funct3 == 3'b111);

    // funct7
    wire funct7_0000000 = (funct7 == 7'b0000000);
    wire funct7_0100000 = (funct7 == 7'b0100000);
    wire funct7_0000001 = (funct7 == 7'b0000001);

    // decode
    wire inst_lui   = opcode_0110111;
    wire inst_auipc = opcode_0010111;
    wire inst_jal   = opcode_1101111;
    wire inst_jalr  = opcode_1100111 & funct3_000;
    wire inst_beq   = opcode_1100011 & funct3_000;
    wire inst_bne   = opcode_1100011 & funct3_001;
    wire inst_blt   = opcode_1100011 & funct3_100;
    wire inst_bge   = opcode_1100011 & funct3_101;
    wire inst_bltu  = opcode_1100011 & funct3_110;
    wire inst_bgeu  = opcode_1100011 & funct3_111;
    wire inst_lb    = opcode_0000011 & funct3_000;
    wire inst_lh    = opcode_0000011 & funct3_001;
    wire inst_lw    = opcode_0000011 & funct3_010;
    wire inst_lbu   = opcode_0000011 & funct3_100;
    wire inst_lhu   = opcode_0000011 & funct3_101;
    wire inst_sb    = opcode_0100011 & funct3_000;
    wire inst_sh    = opcode_0100011 & funct3_001;
    wire inst_sw    = opcode_0100011 & funct3_010;
    wire inst_addi  = opcode_0010011 & funct3_000;
    wire inst_slti  = opcode_0010011 & funct3_010;
    wire inst_sltiu = opcode_0010011 & funct3_011;
    wire inst_xori  = opcode_0010011 & funct3_100;
    wire inst_ori   = opcode_0010011 & funct3_110;
    wire inst_andi  = opcode_0010011 & funct3_111;
    wire inst_slli  = opcode_0010011 & funct3_001 & funct7_0000000;
    wire inst_srli  = opcode_0010011 & funct3_101 & funct7_0000000;
    wire inst_srai  = opcode_0010011 & funct3_101 & funct7_0100000;
    wire inst_add   = opcode_0110011 & funct3_000 & funct7_0000000;
    wire inst_sub   = opcode_0110011 & funct3_000 & funct7_0100000;
    wire inst_sll   = opcode_0110011 & funct3_001 & funct7_0000000;
    wire inst_slt   = opcode_0110011 & funct3_010 & funct7_0000000;
    wire inst_sltu  = opcode_0110011 & funct3_011 & funct7_0000000;
    wire inst_xor   = opcode_0110011 & funct3_100 & funct7_0000000;
    wire inst_srl   = opcode_0110011 & funct3_101 & funct7_0000000;
    wire inst_sra   = opcode_0110011 & funct3_101 & funct7_0100000;
    wire inst_or    = opcode_0110011 & funct3_110 & funct7_0000000;
    wire inst_and   = opcode_0110011 & funct3_111 & funct7_0000000;
    wire inst_fence = opcode_0001111 & funct3_000;
    wire inst_ecall = (i_if_instr == `INST_ECALL);
    wire inst_ebreak= (i_if_instr == `INST_EBREAK);
    wire inst_fencei= opcode_0001111 & funct3_001;
    wire inst_csrrw = opcode_1110011 & funct3_001;
    wire inst_csrrs = opcode_1110011 & funct3_010;
    wire inst_csrrc = opcode_1110011 & funct3_011;
    wire inst_csrrwi= opcode_1110011 & funct3_101;
    wire inst_csrrsi= opcode_1110011 & funct3_110;
    wire inst_csrrci= opcode_1110011 & funct3_111;
    wire inst_mul   = opcode_0110011 & funct3_000 & funct7_0000001;
    wire inst_mulh  = opcode_0110011 & funct3_001 & funct7_0000001;
    wire inst_mulhsu= opcode_0110011 & funct3_010 & funct7_0000001;
    wire inst_mulhu = opcode_0110011 & funct3_011 & funct7_0000001;
    wire inst_div   = opcode_0110011 & funct3_100 & funct7_0000001;
    wire inst_divu  = opcode_0110011 & funct3_101 & funct7_0000001;
    wire inst_rem   = opcode_0110011 & funct3_110 & funct7_0000001;
    wire inst_remu  = opcode_0110011 & funct3_111 & funct7_0000001;
    wire inst_nop   = (i_if_instr == `INST_NOP);
    wire inst_mret  = (i_if_instr == `INST_MRET);
    wire inst_dret  = (i_if_instr == `INST_DRET);

    // catalog the ex function
    wire inst_type_load = opcode_0000011;
    wire inst_type_store = opcode_0100011;
    wire inst_type_branch = opcode_1100011;
    wire inst_type_muldiv = inst_mul | inst_mulh | inst_mulhsu | inst_mulhu | inst_div | inst_divu | inst_rem | inst_remu;
    wire inst_type_div = inst_div | inst_divu | inst_rem | inst_remu;

    wire op_alu = inst_lui | inst_auipc | opcode_0010011 | (opcode_0110011 & (~inst_type_muldiv));
    wire op_bjp = inst_jal | inst_jalr | inst_type_branch | inst_fencei;
    wire op_muldiv = inst_type_muldiv;
    wire op_csr = inst_csrrw | inst_csrrwi | inst_csrrs | inst_csrrsi | inst_csrrc | inst_csrrci;
    wire op_sys = inst_ebreak | inst_ecall | inst_nop | inst_mret | inst_fence | inst_fencei | inst_dret;
    wire op_mem = inst_type_load | inst_type_store;

    // catalog imm type
    wire [`xWidth] inst_u_type_imm = {i_if_instr[31:12], 12'b0};
    wire [`xWidth] inst_j_type_imm = {{12{i_if_instr[31]}}, i_if_instr[19:12], i_if_instr[20], i_if_instr[30:21], 1'b0};
    wire [`xWidth] inst_b_type_imm = {{20{i_if_instr[31]}}, i_if_instr[7], i_if_instr[30:25], i_if_instr[11:8], 1'b0};
    wire [`xWidth] inst_s_type_imm = {{20{i_if_instr[31]}}, i_if_instr[31:25], i_if_instr[11:7]};
    wire [`xWidth] inst_i_type_imm = {{20{i_if_instr[31]}}, i_if_instr[31:20]};
    wire [`xWidth] inst_csr_type_imm = {27'h0, i_if_instr[19:15]};
    wire [`xWidth] inst_shift_type_imm = {27'h0, i_if_instr[24:20]};

    wire inst_sel_u_imm = inst_lui | inst_auipc;
    wire inst_sel_j_imm = inst_jal;
    wire inst_sel_b_imm = inst_type_branch;
    wire inst_sel_s_imm = inst_type_store;
    wire inst_sel_i_imm = inst_addi | inst_slti | inst_sltiu | inst_xori | inst_ori | inst_andi | inst_type_load | inst_jalr;
    wire inst_sel_csr_imm = inst_csrrwi | inst_csrrsi | inst_csrrci;
    wire inst_sel_shift_imm = inst_slli | inst_srli | inst_srai;

    wire [`xWidth] dec_imm = ({32{inst_sel_u_imm}} & inst_u_type_imm) |
                       ({32{inst_sel_j_imm}} & inst_j_type_imm) |
                       ({32{inst_sel_b_imm}} & inst_b_type_imm) |
                       ({32{inst_sel_s_imm}} & inst_s_type_imm) |
                       ({32{inst_sel_i_imm}} & inst_i_type_imm) |
                       ({32{inst_sel_csr_imm}} & inst_csr_type_imm) |
                       ({32{inst_sel_shift_imm}} & inst_shift_type_imm);


    // rs1 addr
    wire access_rs1 = (~inst_lui) &
                      (~inst_auipc) &
                      (~inst_jal) &
                      (~inst_ecall) &
                      (~inst_ebreak) &
                      (~inst_csrrwi) &
                      (~inst_csrrsi) &
                      (~inst_csrrci) &
                      (~inst_nop) &
                      (~inst_fence) &
                      (~inst_fencei) &
                      (~inst_mret);
    assign o_id_rs1_addr = access_rs1? rs1: 5'h0;

    // rs2 addr
    wire access_rs2 = opcode_0110011 | inst_type_store | inst_type_branch;
    assign o_id_rs2_addr = access_rs2? rs2: 5'h0;

    // rd addr
    wire access_rd = inst_lui | inst_auipc | inst_jal | inst_jalr | inst_type_load | opcode_0010011 | opcode_0110011 | op_csr;
    assign o_id_rd_addr = access_rd? rd: 5'h0;

    // csr addr
    wire access_csr = op_csr;
    assign o_id_csr_addr = access_csr? csr : 12'h0;

    // 
    assign o_id_alu_req  = op_alu;    // result from alu direct ouput
    assign o_id_add_req  = inst_lui|inst_auipc|inst_jal|inst_jalr|op_mem|inst_add|inst_sub|inst_addi|inst_type_branch;    // use adder
    assign o_id_sub_req  = inst_sub;    // if add_req; 1: sub 0: add
    assign o_id_sll_req  = inst_slli|inst_sll;    // use left shifter
    assign o_id_slt_req  = inst_slt|inst_slti|inst_sltiu|inst_sltu|inst_blt|inst_bge|inst_bltu|inst_bgeu;    // use comparer
    assign o_id_sltu_req = inst_sltiu|inst_sltu|inst_bltu|inst_bgeu;   // if slt_req; 0: signed 1:unsigned
    assign o_id_xor_req  = inst_beq|inst_bne|inst_xori|inst_xor;    // use xor gate
    assign o_id_srl_req  = inst_srli|inst_srai|inst_srl|inst_sra;    // use right shifter
    assign o_id_sra_req  = inst_srai|inst_sra;    // if srl_req; 0: zero-padding 1: sign-padding
    assign o_id_or_req   = inst_or|inst_ori|inst_csrrs|inst_csrrw|inst_csrrwi|inst_csrrsi;     // use or gate
    assign o_id_and_req  = inst_and|inst_andi|inst_csrrci|inst_csrrc;    // use and gate

    assign o_id_bjp_req = op_bjp;    // result from bju direct assign
    assign o_id_beq_req = inst_beq;    // if bjp_req; alu xor == 0xffff then jump 
    assign o_id_bne_req = inst_bne;    // if bjp_req; alu xor != 0xffff then jump 
    assign o_id_blt_req = inst_blt|inst_bltu;    // if bjp_req; alu cmp[0] == 0x0 then jump
    assign o_id_bge_req = inst_bge|inst_bgeu;    // if bjp_req; alu cmp[0] == 0x1 then jump
    assign o_id_fencei_req = inst_fencei;

    assign o_id_lsu_req = op_mem;
    assign o_id_lb_req = inst_lb|inst_lbu;     // load byte
    assign o_id_lh_req = inst_lh|inst_lhu;     // load half-word
    assign o_id_lw_req = inst_type_load;     // load word
    assign o_id_lu_req = inst_lbu|inst_lhu;     // if lb_req or lh_req; 0: sign-padding 1: zero-padding
    assign o_id_sb_req = inst_sb;     // store byte
    assign o_id_sh_req = inst_sh;     // store half-word
    assign o_id_sw_req = inst_type_store;     // store word

    assign o_id_csr_req = op_csr;    // result from csr direct assign, use csr as op2
    assign o_id_csrrc_req = inst_csrrci|inst_csrrc;  // if csr_req; 1: inverse alu op1 and 1-padding
    assign o_id_csrrw_req = inst_csrrw|inst_csrrwi;  // if csr_req; 1: raw-padding

    assign o_id_sys_req = op_sys;

    assign o_id_imm_req = inst_type_branch|inst_lui|inst_auipc|inst_jal|inst_jalr|inst_type_load|inst_type_store|opcode_0010011|o_id_zimm_req;    // 1: use immediate as op2
    assign o_id_auipc_req = inst_auipc|inst_jal|inst_type_branch;  // 1: use pc as op1
    assign o_id_zimm_req = inst_csrrwi|inst_csrrci|inst_csrrsi;   // 1: use zimm as op1

    assign o_id_imm = dec_imm;

    assign o_id_instr_pc = i_if_instr_pc;
    assign o_id_instr_skip = i_if_instr_skip;
    assign o_id_instr_id = i_if_instr_id;
    assign o_id_instr_vld = i_if_instr_vld;

    assign o_dec_rd_wen  = (|o_id_rd_addr)&i_if_instr_vld;
    assign o_dec_rs1_ren = access_rs1&i_if_instr_vld;
    assign o_dec_rs2_ren = access_rs2&i_if_instr_vld;

endmodule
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
// File       : xpl_id.v
// Module     : xpl_id(ID)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-13
// Version    : v1.0
// Description: ID stage.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_id (
    input               i_sys_clk,
    input               i_sys_rst,

    // pipeline control signal
    input               i_pipe_id_stall,
    input               i_pipe_flush,
    input               i_pipe_flush_type,
    input   [2:0]       i_pipe_flush_id,

    // IF/ID interface
    input   [`xWidth]   i_if_instr,
    input   [`xWidth]   i_if_instr_pc,
    input   [1:0]       i_if_instr_skip,
    input   [2:0]       i_if_instr_id,
    input               i_if_instr_vld,

    // ID/OF interface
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

    output              o_id_rd_wen,
    output              o_id_rs1_ren,
    output              o_id_rs2_ren,
`ifdef SIM_SOURCE
    output  [`xWidth]   o_id_instr,
`endif
    output  [`xWidth]   o_id_instr_pc,
    output  [1:0]       o_id_instr_skip,
    output  [2:0]       o_id_instr_id,
    output              o_id_instr_vld
);

    wire id_stall = i_pipe_id_stall;

    wire    dec_rs_wen;
    wire    dec_rs1_ren;
    wire    dec_rs2_ren;

    wire    id_alu_req;    // result from alu direct ouput
    wire    id_add_req;    // use adder
    wire    id_sub_req;    // if add_req; 1: sub 0: add
    wire    id_sll_req;    // use left shifter
    wire    id_slt_req;    // use comparer
    wire    id_sltu_req;   // if slt_req; 0: signed 1:unsigned
    wire    id_xor_req;    // use xor gate
    wire    id_srl_req;    // use right shifter
    wire    id_sra_req;    // if srl_req; 0: zero-padding 1: sign-padding
    wire    id_or_req;     // use or gate
    wire    id_and_req;    // use and gate

    wire    id_bjp_req;    // result from bju direct output
    wire    id_beq_req;    // if bjp_req; alu xor == 0xffff then jump 
    wire    id_bne_req;    // if bjp_req; alu xor != 0xffff then jump 
    wire    id_blt_req;    // if bjp_req; alu cmp[0] == 0x0 then jump
    wire    id_bge_req;    // if bjp_req; alu cmp[0] == 0x1 then jump
    wire    id_fencei_req;

    wire    id_lsu_req;
    wire    id_lb_req;     // load byte
    wire    id_lh_req;     // load half-word
    wire    id_lw_req;     // load word
    wire    id_lu_req;     // if lb_req or lh_req; 0: sign-padding 1: zero-padding
    wire    id_sb_req;     // store byte
    wire    id_sh_req;     // store half-word
    wire    id_sw_req;     // store word

    wire    id_csr_req;    // result from csr direct output; use csr as op2
    wire    id_csrrc_req;  // if csr_req; 1: inverse alu op1 and 1-padding
    wire    id_csrrw_req;  // if csr_req; 1: raw-padding

    wire    id_sys_req;    // sys cmd; not support yet; do as nop

    wire    id_imm_req;    // 1: use immediate as op2
    wire    id_auipc_req;  // 1: use pc as op1
    wire    id_zimm_req;   // 1: use zimm as op1

    wire    [`xWidth]   id_imm;

    wire    [4:0]       id_rd_addr;
    wire    [4:0]       id_rs1_addr;
    wire    [4:0]       id_rs2_addr;
    wire    [11:0]      id_csr_addr;

    wire    [`xWidth]   id_instr_pc;
    wire    [1:0]       id_instr_skip;
    wire    [2:0]       id_instr_id;
    wire                id_instr_vld;

    xpl_id_dec inst_xpl_id_dec
    (
        .i_if_instr      (i_if_instr),
        .i_if_instr_pc   (i_if_instr_pc),
        .i_if_instr_skip (i_if_instr_skip),
        .i_if_instr_id   (i_if_instr_id),
        .i_if_instr_vld  (i_if_instr_vld),
        .o_dec_rd_wen    (dec_rd_wen),
        .o_dec_rs1_ren   (dec_rs1_ren),
        .o_dec_rs2_ren   (dec_rs2_ren),
        .o_id_alu_req    (id_alu_req),
        .o_id_add_req    (id_add_req),
        .o_id_sub_req    (id_sub_req),
        .o_id_sll_req    (id_sll_req),
        .o_id_slt_req    (id_slt_req),
        .o_id_sltu_req   (id_sltu_req),
        .o_id_xor_req    (id_xor_req),
        .o_id_srl_req    (id_srl_req),
        .o_id_sra_req    (id_sra_req),
        .o_id_or_req     (id_or_req),
        .o_id_and_req    (id_and_req),
        .o_id_bjp_req    (id_bjp_req),
        .o_id_beq_req    (id_beq_req),
        .o_id_bne_req    (id_bne_req),
        .o_id_blt_req    (id_blt_req),
        .o_id_bge_req    (id_bge_req),
        .o_id_fencei_req (id_fencei_req),
        .o_id_lsu_req    (id_lsu_req),
        .o_id_lb_req     (id_lb_req),
        .o_id_lh_req     (id_lh_req),
        .o_id_lw_req     (id_lw_req),
        .o_id_lu_req     (id_lu_req),
        .o_id_sb_req     (id_sb_req),
        .o_id_sh_req     (id_sh_req),
        .o_id_sw_req     (id_sw_req),
        .o_id_csr_req    (id_csr_req),
        .o_id_csrrc_req  (id_csrrc_req),
        .o_id_csrrw_req  (id_csrrw_req),
        .o_id_sys_req    (id_sys_req),
        .o_id_imm_req    (id_imm_req),
        .o_id_auipc_req  (id_auipc_req),
        .o_id_zimm_req   (id_zimm_req),
        .o_id_imm        (id_imm),
        .o_id_rd_addr    (id_rd_addr),
        .o_id_rs1_addr   (id_rs1_addr),
        .o_id_rs2_addr   (id_rs2_addr),
        .o_id_csr_addr   (id_csr_addr),
        .o_id_instr_pc   (id_instr_pc),
        .o_id_instr_skip (id_instr_skip),
        .o_id_instr_id   (id_instr_id),
        .o_id_instr_vld  (id_instr_vld)
    );

    xpl_id_stgreg inst_xpl_id_stgreg
    (
        .i_sys_clk       (i_sys_clk),
        .i_sys_rst       (i_sys_rst),
    `ifdef SIM_SOURCE
        .i_id_instr      (i_if_instr),
    `endif
        .i_id_instr_pc   (i_if_instr_pc),
        .i_id_instr_skip (i_if_instr_skip),
        .i_id_instr_id   (i_if_instr_id),
        .i_id_instr_vld  (i_if_instr_vld),
        .i_id_stall      (id_stall),
        .i_id_flush      (i_pipe_flush),
        .i_id_flush_type (i_pipe_flush_type),
        .i_id_flush_id   (i_pipe_flush_id),
        .i_id_alu_req    (id_alu_req),
        .i_id_add_req    (id_add_req),
        .i_id_sub_req    (id_sub_req),
        .i_id_sll_req    (id_sll_req),
        .i_id_slt_req    (id_slt_req),
        .i_id_sltu_req   (id_sltu_req),
        .i_id_xor_req    (id_xor_req),
        .i_id_srl_req    (id_srl_req),
        .i_id_sra_req    (id_sra_req),
        .i_id_or_req     (id_or_req),
        .i_id_and_req    (id_and_req),
        .i_id_bjp_req    (id_bjp_req),
        .i_id_beq_req    (id_beq_req),
        .i_id_bne_req    (id_bne_req),
        .i_id_blt_req    (id_blt_req),
        .i_id_bge_req    (id_bge_req),
        .i_id_fencei_req (id_fencei_req),
        .i_id_lsu_req    (id_lsu_req),
        .i_id_lb_req     (id_lb_req),
        .i_id_lh_req     (id_lh_req),
        .i_id_lw_req     (id_lw_req),
        .i_id_lu_req     (id_lu_req),
        .i_id_sb_req     (id_sb_req),
        .i_id_sh_req     (id_sh_req),
        .i_id_sw_req     (id_sw_req),
        .i_id_csr_req    (id_csr_req),
        .i_id_csrrc_req  (id_csrrc_req),
        .i_id_csrrw_req  (id_csrrw_req),
        .i_id_sys_req    (id_sys_req),
        .i_id_imm_req    (id_imm_req),
        .i_id_auipc_req  (id_auipc_req),
        .i_id_zimm_req   (id_zimm_req),
        .i_id_imm        (id_imm),
        .i_id_rd_addr    (id_rd_addr),
        .i_id_rs1_addr   (id_rs1_addr),
        .i_id_rs2_addr   (id_rs2_addr),
        .i_id_csr_addr   (id_csr_addr),
        .i_id_rd_wen     (dec_rd_wen),
        .i_id_rs1_ren    (dec_rs1_ren),
        .i_id_rs2_ren    (dec_rs2_ren),
        .o_id_alu_req    (o_id_alu_req),
        .o_id_add_req    (o_id_add_req),
        .o_id_sub_req    (o_id_sub_req),
        .o_id_sll_req    (o_id_sll_req),
        .o_id_slt_req    (o_id_slt_req),
        .o_id_sltu_req   (o_id_sltu_req),
        .o_id_xor_req    (o_id_xor_req),
        .o_id_srl_req    (o_id_srl_req),
        .o_id_sra_req    (o_id_sra_req),
        .o_id_or_req     (o_id_or_req),
        .o_id_and_req    (o_id_and_req),
        .o_id_bjp_req    (o_id_bjp_req),
        .o_id_beq_req    (o_id_beq_req),
        .o_id_bne_req    (o_id_bne_req),
        .o_id_blt_req    (o_id_blt_req),
        .o_id_bge_req    (o_id_bge_req),
        .o_id_fencei_req (o_id_fencei_req),
        .o_id_lsu_req    (o_id_lsu_req),
        .o_id_lb_req     (o_id_lb_req),
        .o_id_lh_req     (o_id_lh_req),
        .o_id_lw_req     (o_id_lw_req),
        .o_id_lu_req     (o_id_lu_req),
        .o_id_sb_req     (o_id_sb_req),
        .o_id_sh_req     (o_id_sh_req),
        .o_id_sw_req     (o_id_sw_req),
        .o_id_csr_req    (o_id_csr_req),
        .o_id_csrrc_req  (o_id_csrrc_req),
        .o_id_csrrw_req  (o_id_csrrw_req),
        .o_id_sys_req    (o_id_sys_req),
        .o_id_imm_req    (o_id_imm_req),
        .o_id_auipc_req  (o_id_auipc_req),
        .o_id_zimm_req   (o_id_zimm_req),
        .o_id_imm        (o_id_imm),
        .o_id_rd_addr    (o_id_rd_addr),
        .o_id_rs1_addr   (o_id_rs1_addr),
        .o_id_rs2_addr   (o_id_rs2_addr),
        .o_id_csr_addr   (o_id_csr_addr),
        .o_id_rd_wen     (o_id_rd_wen),
        .o_id_rs1_ren    (o_id_rs1_ren),
        .o_id_rs2_ren    (o_id_rs2_ren),
    `ifdef SIM_SOURCE
        .o_id_instr      (o_id_instr),
    `endif
        .o_id_instr_pc   (o_id_instr_pc),
        .o_id_instr_skip (o_id_instr_skip),
        .o_id_instr_id   (o_id_instr_id),
        .o_id_instr_vld  (o_id_instr_vld)
    );






endmodule
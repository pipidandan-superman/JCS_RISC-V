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
// File       : xpl_ex.v
// Module     : xpl_ex(EX)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-22
// Version    : v1.0
// Description: Excucte Stage.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl_ex (
    input               i_sys_clk,
    input               i_sys_rst,

    // pipeline control signal
    input               i_pipe_ex_stall,
    input               i_pipe_flush,
    input               i_pipe_flush_type,
    input   [2:0]       i_pipe_flush_id,

    // OF/EX interface
    input               i_of_alu_req,    // result from alu direct ouput
    input               i_of_add_req,    // use adder
    input               i_of_sub_req,    // if add_req, 1: sub 0: add
    input               i_of_sll_req,    // use left shifter
    input               i_of_slt_req,    // use comparer
    input               i_of_sltu_req,   // if slt_req, 0: signed 1:unsigned
    input               i_of_xor_req,    // use xor gate
    input               i_of_srl_req,    // use right shifter
    input               i_of_sra_req,    // if srl_req, 0: zero-padding 1: sign-padding
    input               i_of_or_req,     // use or gate
    input               i_of_and_req,    // use and gate

    input               i_of_bjp_req,    // result from bju direct output
    input               i_of_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
    input               i_of_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
    input               i_of_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
    input               i_of_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
    input               i_of_fencei_req,

    input               i_of_lsu_req,
    input               i_of_lb_req,     // load byte
    input               i_of_lh_req,     // load half-word
    input               i_of_lw_req,     // load word
    input               i_of_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
    input               i_of_sb_req,     // store byte
    input               i_of_sh_req,     // store half-word
    input               i_of_sw_req,     // store word

    input               i_of_csr_req,    // result from csr direct output, use csr as op2
    input               i_of_csrrc_req,  // if csr_req, 1: inverse alu op1 and 1-padding
    input               i_of_csrrw_req,  // if csr_req, 1: raw-padding

    input               i_of_sys_req,    // sys cmd, not support yet, do as nop

    input               i_of_imm_req,    // 1: use immediate as op2
    input               i_of_auipc_req,  // 1: use pc as op1
    input               i_of_zimm_req,   // 1: use zimm as op1

    input   [`xWidth]   i_of_imm,
    input   [`xWidth]   i_of_rs1,
    input   [`xWidth]   i_of_rs2,
    input   [`xWidth]   i_of_csr,

    input   [4:0]       i_of_rd_addr,
    input   [11:0]      i_of_csr_addr,

    input   [`xWidth]   i_of_instr_pc,
`ifdef SIM_SOURCE
    input   [`xWidth]   i_of_instr,
`endif
    input   [1:0]       i_of_instr_skip,
    input   [2:0]       i_of_instr_id,
    input               i_of_instr_vld,

    // EX/WB interface
    output  [`xWidth]   o_ex_instr_pc,
`ifdef SIM_SOURCE
    output  [`xWidth]   o_ex_instr,
    output  [`xWidth]   o_ex_rs1,
    output  [`xWidth]   o_ex_imm,
`endif
    output  [1:0]       o_ex_instr_skip, 
    output  [2:0]       o_ex_instr_id,
    output              o_ex_instr_vld,

    output              o_ex_alu_req,
    output              o_ex_bjp_req,
    output              o_ex_lsu_req,
    output              o_ex_csr_req,
    output              o_ex_csrrw_req,
    output              o_ex_sys_req,
    output              o_ex_lb_req,     // load byte
    output              o_ex_lh_req,     // load half-word
    output              o_ex_lw_req,     // load word
    output              o_ex_lu_req,     // if lb_req or lh_req, 0: sign-padding 1: zero-padding
    output              o_ex_sb_req,     // store byte
    output              o_ex_sh_req,     // store half-word
    output              o_ex_sw_req,     // store word
    output              o_ex_beq_req,    // if bjp_req, alu xor == 0xffff then jump 
    output              o_ex_bne_req,    // if bjp_req, alu xor != 0xffff then jump 
    output              o_ex_blt_req,    // if bjp_req, alu cmp[0] == 0x0 then jump
    output              o_ex_bge_req,    // if bjp_req, alu cmp[0] == 0x1 then jump
    output              o_ex_fencei_req,

    output  [`xWidth]   o_ex_csr,
    output  [`xWidth]   o_ex_rs2,
    output  [`xWidth]   o_ex_csrrw_d,
    output  [`xWidth]   o_ex_alu_res,
    output  [`xWidth]   o_ex_alu_res2,
    output              o_ex_alu_cmp_res,
    output  [11:0]      o_ex_csr_addr,
    output  [4:0]       o_ex_rd_addr
    );


    wire [`xWidth]  disp_op1;
    wire [`xWidth]  disp_op2;
    wire [`xWidth]  disp_op3;
    wire [`xWidth]  disp_op4;
    wire [`xWidth]  disp_op5;
    wire [`xWidth]  disp_op6;
    wire [`xWidth]  disp_csrrw_d;

    wire [`xWidth]  alu_res;
    wire [`xWidth]  alu_res2;
    wire            alu_cmp_res;

    xpl_ex_disp inst_xpl_ex_disp
    (
        .i_of_bjp_req   (i_of_bjp_req),
        .i_of_csr_req   (i_of_csr_req),
        .i_of_csrrc_req (i_of_csrrc_req),
        .i_of_imm_req   (i_of_imm_req),
        .i_of_auipc_req (i_of_auipc_req),
        .i_of_zimm_req  (i_of_zimm_req),
        .i_of_rs1       (i_of_rs1),
        .i_of_rs2       (i_of_rs2),
        .i_of_imm       (i_of_imm),
        .i_of_csr       (i_of_csr),
        .i_of_instr_pc  (i_of_instr_pc),
        .o_disp_op1     (disp_op1),
        .o_disp_op2     (disp_op2),
        .o_disp_op3     (disp_op3),
        .o_disp_op4     (disp_op4),
        .o_disp_op5     (disp_op5),
        .o_disp_op6     (disp_op6),
        .o_disp_csrrw_d (disp_csrrw_d)
    );

    xpl_ex_alu inst_xpl_ex_alu
    (
        .i_of_alu_req  (i_of_alu_req),
        .i_of_op_add   (i_of_add_req),
        .i_of_op_sub   (i_of_sub_req),
        .i_of_op_sll   (i_of_sll_req),
        .i_of_op_slt   (i_of_slt_req),
        .i_of_op_sltu  (i_of_sltu_req),
        .i_of_op_xor   (i_of_xor_req),
        .i_of_op_srl   (i_of_srl_req),
        .i_of_op_sra   (i_of_sra_req),
        .i_of_op_or    (i_of_or_req),
        .i_of_op_and   (i_of_and_req),
        .i_disp_op1    (disp_op1),
        .i_disp_op2    (disp_op2),
        .i_disp_op3    (disp_op3),
        .i_disp_op4    (disp_op4),
        .i_disp_op5    (disp_op5),
        .i_disp_op6    (disp_op6),
        .o_alu_res     (alu_res),
        .o_alu_res2    (alu_res2),
        .o_alu_cmp_res (alu_cmp_res)
    );


    xpl_ex_stgreg inst_xpl_ex_stgreg
    (
        .i_sys_clk        (i_sys_clk),
        .i_sys_rst        (i_sys_rst),
        .i_ex_stall       (i_pipe_ex_stall),
        .i_ex_flush       (i_pipe_flush),
        .i_ex_flush_type  (i_pipe_flush_type),
        .i_ex_flush_id    (i_pipe_flush_id),
        .i_of_instr_pc    (i_of_instr_pc),
    `ifdef SIM_SOURCE
        .i_of_instr       (i_of_instr),
        .i_of_rs1         (i_of_rs1),
        .i_of_imm         (i_of_imm),
    `endif
        .i_of_instr_skip  (i_of_instr_skip),
        .i_of_instr_id    (i_of_instr_id),
        .i_of_instr_vld   (i_of_instr_vld),
        .i_ex_alu_req     (i_of_alu_req),
        .i_ex_bjp_req     (i_of_bjp_req),
        .i_ex_lsu_req     (i_of_lsu_req),
        .i_ex_csr_req     (i_of_csr_req),
        .i_ex_csrrw_req   (i_of_csrrw_req),
        .i_ex_sys_req     (i_of_sys_req),
        .i_ex_lb_req      (i_of_lb_req),
        .i_ex_lh_req      (i_of_lh_req),
        .i_ex_lw_req      (i_of_lw_req),
        .i_ex_lu_req      (i_of_lu_req),
        .i_ex_sb_req      (i_of_sb_req),
        .i_ex_sh_req      (i_of_sh_req),
        .i_ex_sw_req      (i_of_sw_req),
        .i_ex_beq_req     (i_of_beq_req),
        .i_ex_bge_req     (i_of_bge_req),
        .i_ex_blt_req     (i_of_blt_req),
        .i_ex_bne_req     (i_of_bne_req),
        .i_ex_fencei_req  (i_of_fencei_req),
        .i_ex_csr         (i_of_csr),
        .i_ex_rs2         (i_of_rs2),
        .i_ex_csrrw_d     (disp_csrrw_d),
        .i_ex_alu_res     (alu_res),
        .i_ex_alu_res2    (alu_res2),
        .i_ex_alu_cmp_res (alu_cmp_res),
        .i_ex_csr_addr    (i_of_csr_addr),
        .i_ex_rd_addr     (i_of_rd_addr),
        .o_ex_instr_pc    (o_ex_instr_pc),
    `ifdef SIM_SOURCE
        .o_ex_instr       (o_ex_instr),
        .o_ex_rs1         (o_ex_rs1),
        .o_ex_imm         (o_ex_imm),
    `endif
        .o_ex_instr_skip  (o_ex_instr_skip),
        .o_ex_instr_id    (o_ex_instr_id),
        .o_ex_instr_vld   (o_ex_instr_vld),
        .o_ex_alu_req     (o_ex_alu_req),
        .o_ex_bjp_req     (o_ex_bjp_req),
        .o_ex_lsu_req     (o_ex_lsu_req),
        .o_ex_csr_req     (o_ex_csr_req),
        .o_ex_csrrw_req   (o_ex_csrrw_req),
        .o_ex_sys_req     (o_ex_sys_req),
        .o_ex_lb_req      (o_ex_lb_req),
        .o_ex_lh_req      (o_ex_lh_req),
        .o_ex_lw_req      (o_ex_lw_req),
        .o_ex_lu_req      (o_ex_lu_req),
        .o_ex_sb_req      (o_ex_sb_req),
        .o_ex_sh_req      (o_ex_sh_req),
        .o_ex_sw_req      (o_ex_sw_req),
        .o_ex_beq_req     (o_ex_beq_req),
        .o_ex_bne_req     (o_ex_bne_req),
        .o_ex_blt_req     (o_ex_blt_req),
        .o_ex_bge_req     (o_ex_bge_req),
        .o_ex_fencei_req  (o_ex_fencei_req),
        .o_ex_csr         (o_ex_csr),
        .o_ex_rs2         (o_ex_rs2),
        .o_ex_csrrw_d     (o_ex_csrrw_d),
        .o_ex_alu_res     (o_ex_alu_res),
        .o_ex_alu_res2    (o_ex_alu_res2),
        .o_ex_alu_cmp_res (o_ex_alu_cmp_res),
        .o_ex_csr_addr    (o_ex_csr_addr),
        .o_ex_rd_addr     (o_ex_rd_addr)
    );



endmodule
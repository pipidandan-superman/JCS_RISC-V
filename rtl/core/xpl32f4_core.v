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
// File       : xpl32f4_core.v
// Module     : xpl32f4_core(XPL32F4)
// Dependancy : 
// Software   : vivado2018.3
// Author     : qyley (qyley@foxmail.com)
// Date       : 2022-6-22
// Version    : v1.0
// Description: Limber XPLOR 32bit Format-4 core.
//              
// ----------------------------------------------------------------------------
//   Revise
// / When       / Who     / What
// / 2022.6.28    qyl       first release.
//
//-----------------------------------------------------------------------------
`include "xpl_xparams.v"
module xpl32f4_core (
    input               i_sys_clk,
    input               i_sys_rst,

    // instruction fetch interface
    output  [`xWidth]   o_fetch_addr,
    output              o_fetch_req,
    input               i_fetch_grt,
    input   [`xWidth]   i_fetch_data,
    input               i_fetch_vld,

    // master request channel
    output  [32-1:0]    o_lhb_req_taddr,
    output  [`xLen-1:0] o_lhb_req_wdata,
    output  [3-1:0]     o_lhb_req_tsize,
    output              o_lhb_req_write,
    output              o_lhb_req_valid,
    input               i_lhb_req_ready,
    // master response channel
    input   [`xLen-1:0] i_lhb_rsp_rdata,
    input               i_lhb_rsp_error,
    input               i_lhb_rsp_valid,
    output              o_lhb_rsp_ready
    );

    wire if_stall_req;
    wire of_stall_req;
    wire wb_stall_req;

    wire pipe_if_stall;
    wire pipe_id_stall;
    wire pipe_of_stall;
    wire pipe_ex_stall;
    wire pipe_wb_stall;
    wire pipe_flush;
    wire pipe_flush_pc;
    wire pipe_flush_type;
    wire [2:0] pipe_flush_id;
    wire [`xWidth] pipe_flush_target;

    // IF Interface
    wire [`xWidth] if_instr;
    wire [`xWidth] if_instr_pc;
    wire [1:0] if_instr_skip;
    wire [2:0] if_instr_id;
    wire if_instr_vld;

    // ID/EX Interface
    wire id_alu_req;    // result from alu direct ouput
    wire id_add_req;    // use adder
    wire id_sub_req;    // if add_req; 1: sub 0: add
    wire id_sll_req;    // use left shifter
    wire id_slt_req;    // use comparer
    wire id_sltu_req;   // if slt_req; 0: signed 1:unsigned
    wire id_xor_req;    // use xor gate
    wire id_srl_req;    // use right shifter
    wire id_sra_req;    // if srl_req; 0: zero-padding 1: sign-padding
    wire id_or_req;     // use or gate
    wire id_and_req;    // use and gate
    wire id_bjp_req;    // result from bju direct output
    wire id_beq_req;    // if bjp_req; alu xor == 0xffff then jump 
    wire id_bne_req;    // if bjp_req; alu xor != 0xffff then jump 
    wire id_blt_req;    // if bjp_req; alu cmp[0] == 0x0 then jump
    wire id_bge_req;    // if bjp_req; alu cmp[0] == 0x1 then jump
    wire id_fencei_req;
    wire id_lsu_req;
    wire id_lb_req;     // load byte
    wire id_lh_req;     // load half-word
    wire id_lw_req;     // load word
    wire id_lu_req;     // if lb_req or lh_req; 0: sign-padding 1: zero-padding
    wire id_sb_req;     // store byte
    wire id_sh_req;     // store half-word
    wire id_sw_req;     // store word
    wire id_csr_req;    // result from csr direct output; use csr as op2
    wire id_csrrc_req;  // if csr_req; 1: inverse alu op1 and 1-padding
    wire id_csrrw_req;  // if csr_req; 1: raw-padding
    wire id_sys_req;    // sys cmd; not support yet; do as nop
    wire id_imm_req;    // 1: use immediate as op2
    wire id_auipc_req;  // 1: use pc as op1
    wire id_zimm_req;   // 1: use zimm as op1
    wire [`xWidth] id_imm;
    wire [4:0] id_rd_addr;
    wire [4:0] id_rs1_addr;
    wire [4:0] id_rs2_addr;
    wire [11:0] id_csr_addr;
    wire id_rd_wen;
    wire id_rs1_ren;
    wire id_rs2_ren;
    wire [`xWidth] id_instr_pc;
    wire [1:0] id_instr_skip;
    wire [2:0] id_instr_id;
    wire id_instr_vld;


    // OF/EX Interface
    wire of_alu_req;    // result from alu direct ouput
    wire of_add_req;    // use adder
    wire of_sub_req;    // if add_req; 1: sub 0: add
    wire of_sll_req;    // use left shifter
    wire of_slt_req;    // use comparer
    wire of_sltu_req;   // if slt_req; 0: signed 1:unsigned
    wire of_xor_req;    // use xor gate
    wire of_srl_req;    // use right shifter
    wire of_sra_req;    // if srl_req; 0: zero-padding 1: sign-padding
    wire of_or_req;     // use or gate
    wire of_and_req;    // use and gate
    wire of_bjp_req;    // result from bju direct output
    wire of_beq_req;    // if bjp_req; alu xor == 0xffff then jump 
    wire of_bne_req;    // if bjp_req; alu xor != 0xffff then jump 
    wire of_blt_req;    // if bjp_req; alu cmp[0] == 0x0 then jump
    wire of_bge_req;    // if bjp_req; alu cmp[0] == 0x1 then jump
    wire of_fencei_req;
    wire of_lsu_req;
    wire of_lb_req;     // load byte
    wire of_lh_req;     // load half-word
    wire of_lw_req;     // load word
    wire of_lu_req;     // if lb_req or lh_req; 0: sign-padding 1: zero-padding
    wire of_sb_req;     // store byte
    wire of_sh_req;     // store half-word
    wire of_sw_req;     // store word
    wire of_csr_req;    // result from csr direct output; use csr as op2
    wire of_csrrc_req;  // if csr_req; 1: inverse alu op1 and 1-padding
    wire of_csrrw_req;  // if csr_req; 1: raw-padding
    wire of_sys_req;    // sys cmd; not support yet; do as nop
    wire of_imm_req;    // 1: use immediate as op2
    wire of_auipc_req;  // 1: use pc as op1
    wire of_zimm_req;   // 1: use zimm as op1
    wire [`xWidth] of_imm;
    wire [`xWidth] of_rs1;
    wire [`xWidth] of_rs2;
    wire [`xWidth] of_csr;
    wire [4:0] of_rd_addr;
    wire [11:0] of_csr_addr;
    wire [`xWidth] of_instr_pc;
    wire [1:0] of_instr_skip;
    wire [2:0] of_instr_id;
    wire of_instr_vld;

    // EX/WB interface
    wire  [`xWidth]   ex_instr_pc;
    wire  [1:0]       ex_instr_skip; 
    wire  [2:0]       ex_instr_id;
    wire              ex_instr_vld;
    wire              ex_alu_req;
    wire              ex_bjp_req;
    wire              ex_lsu_req;
    wire              ex_csr_req;
    wire              ex_csrrw_req;
    wire              ex_sys_req;
    wire              ex_lb_req;     // load byte
    wire              ex_lh_req;     // load half-word
    wire              ex_lw_req;     // load word
    wire              ex_lu_req;     // if lb_req or lh_req; 0: sign-padding 1: zero-padding
    wire              ex_sb_req;     // store byte
    wire              ex_sh_req;     // store half-word
    wire              ex_sw_req;     // store word
    wire              ex_beq_req;    // if bjp_req; alu xor == 0xffff then jump 
    wire              ex_bne_req;    // if bjp_req; alu xor != 0xffff then jump 
    wire              ex_blt_req;    // if bjp_req; alu cmp[0] == 0x0 then jump
    wire              ex_bge_req;    // if bjp_req; alu cmp[0] == 0x1 then jump
    wire              ex_fencei_req;
    wire  [`xWidth]   ex_csr;
    wire  [`xWidth]   ex_rs2;
    wire  [`xWidth]   ex_csrrw_d;
    wire  [`xWidth]   ex_alu_res;
    wire  [`xWidth]   ex_alu_res2;
    wire              ex_alu_cmp_res;
    wire  [11:0]      ex_csr_addr;
    wire  [4:0]       ex_rd_addr;

    //WB interface
    wire              wb_wrbk_req;
    wire  [4:0]       wb_wrbk_addr;
    wire  [`xWidth]   wb_wrbk_data;
    wire              wb_wcsr_req;
    wire  [11:0]      wb_wcsr_addr;
    wire  [`xWidth]   wb_wcsr_data;
    wire              wb_bjp_req;
    wire  [`xWidth]   wb_bjp_target;
    wire              wb_bjp_ret;
    wire              wb_flush_req;
    wire              wb_flush_type;
    wire  [2:0]       wb_flush_id;


`ifdef SIM_SOURCE
    wire    [`xWidth]   id_instr;
    wire    [`xWidth]   of_instr;
    wire    [`xWidth]   ex_instr;
    wire    [`xWidth]   ex_rs1;
    wire    [`xWidth]   ex_imm;
    wire    [`xWidth]   wb_instr_pc;
    wire    [`xWidth]   wb_instr;
    wire    [`xWidth]   wb_rs1;
    wire    [`xWidth]   wb_rs2;
    wire    [`xWidth]   wb_csr;
    wire    [`xWidth]   wb_imm;
`endif

    xpl_pipe_ctrl inst_xpl_pipe_ctrl
    (
        .i_sys_clk           (i_sys_clk),
        .i_sys_rst           (i_sys_rst),
        .i_if_stall_req      (if_stall_req),
        .i_of_stall_req      (of_stall_req),
        .i_wb_stall_req      (wb_stall_req),
        .i_wb_wrbk_req       (wb_wrbk_req),
        .o_pipe_if_stall     (pipe_if_stall),
        .o_pipe_id_stall     (pipe_id_stall),
        .o_pipe_of_stall     (pipe_of_stall),
        .o_pipe_ex_stall     (pipe_ex_stall),
        .o_pipe_wb_stall     (pipe_wb_stall),
        .i_wb_target         (wb_bjp_target),
        .i_wb_flush_pc_req   (wb_bjp_req),
        .i_wb_flush_req      (wb_flush_req),
        .i_wb_flush_type     (wb_flush_type),
        .i_wb_flush_id       (wb_flush_id),
        .o_pipe_flush        (pipe_flush),
        .o_pipe_flush_pc     (pipe_flush_pc),
        .o_pipe_flush_type   (pipe_flush_type),
        .o_pipe_flush_id     (pipe_flush_id),
        .o_pipe_flush_target (pipe_flush_target)
    );

    xpl_if inst_xpl_if
    (
        .i_sys_clk           (i_sys_clk),
        .i_sys_rst           (i_sys_rst),
        .o_fetch_addr        (o_fetch_addr),
        .o_fetch_req         (o_fetch_req),
        .i_fetch_grt         (i_fetch_grt),
        .i_fetch_data        (i_fetch_data),
        .i_fetch_vld         (i_fetch_vld),
        .i_pipe_if_stall     (pipe_if_stall),
        .i_pipe_flush        (pipe_flush),
        .i_pipe_flush_pc     (pipe_flush_pc),
        .i_pipe_flush_type   (pipe_flush_type),
        .i_pipe_flush_id     (pipe_flush_id),
        .i_pipe_flush_target (pipe_flush_target),
        .o_if_stall_req      (if_stall_req),
        .o_if_instr          (if_instr),
        .o_if_instr_pc       (if_instr_pc),
        .o_if_instr_skip     (if_instr_skip),
        .o_if_instr_id       (if_instr_id),
        .o_if_instr_vld      (if_instr_vld)
    );

    xpl_id inst_xpl_id
    (
        .i_sys_clk         (i_sys_clk),
        .i_sys_rst         (i_sys_rst),
        .i_pipe_id_stall   (pipe_id_stall),
        .i_pipe_flush      (pipe_flush),
        .i_pipe_flush_type (pipe_flush_type),
        .i_pipe_flush_id   (pipe_flush_id),
        .i_if_instr        (if_instr),
        .i_if_instr_pc     (if_instr_pc),
        .i_if_instr_skip   (if_instr_skip),
        .i_if_instr_id     (if_instr_id),
        .i_if_instr_vld    (if_instr_vld),
        .o_id_alu_req      (id_alu_req),
        .o_id_add_req      (id_add_req),
        .o_id_sub_req      (id_sub_req),
        .o_id_sll_req      (id_sll_req),
        .o_id_slt_req      (id_slt_req),
        .o_id_sltu_req     (id_sltu_req),
        .o_id_xor_req      (id_xor_req),
        .o_id_srl_req      (id_srl_req),
        .o_id_sra_req      (id_sra_req),
        .o_id_or_req       (id_or_req),
        .o_id_and_req      (id_and_req),
        .o_id_bjp_req      (id_bjp_req),
        .o_id_beq_req      (id_beq_req),
        .o_id_bne_req      (id_bne_req),
        .o_id_blt_req      (id_blt_req),
        .o_id_bge_req      (id_bge_req),
        .o_id_fencei_req   (id_fencei_req),
        .o_id_lsu_req      (id_lsu_req),
        .o_id_lb_req       (id_lb_req),
        .o_id_lh_req       (id_lh_req),
        .o_id_lw_req       (id_lw_req),
        .o_id_lu_req       (id_lu_req),
        .o_id_sb_req       (id_sb_req),
        .o_id_sh_req       (id_sh_req),
        .o_id_sw_req       (id_sw_req),
        .o_id_csr_req      (id_csr_req),
        .o_id_csrrc_req    (id_csrrc_req),
        .o_id_csrrw_req    (id_csrrw_req),
        .o_id_sys_req      (id_sys_req),
        .o_id_imm_req      (id_imm_req),
        .o_id_auipc_req    (id_auipc_req),
        .o_id_zimm_req     (id_zimm_req),
        .o_id_imm          (id_imm),
        .o_id_rd_addr      (id_rd_addr),
        .o_id_rs1_addr     (id_rs1_addr),
        .o_id_rs2_addr     (id_rs2_addr),
        .o_id_csr_addr     (id_csr_addr),
        .o_id_rd_wen       (id_rd_wen),
        .o_id_rs1_ren      (id_rs1_ren),
        .o_id_rs2_ren      (id_rs2_ren),
        .o_id_instr_pc     (id_instr_pc),
    `ifdef SIM_SOURCE
        .o_id_instr        (id_instr),
    `endif
        .o_id_instr_skip   (id_instr_skip),
        .o_id_instr_id     (id_instr_id),
        .o_id_instr_vld    (id_instr_vld)
    );

    xpl_of inst_xpl_of
    (
        .i_sys_clk         (i_sys_clk),
        .i_sys_rst         (i_sys_rst),
        .i_pipe_of_stall   (pipe_of_stall),
        .i_pipe_flush      (pipe_flush),
        .i_pipe_flush_type (pipe_flush_type),
        .i_pipe_flush_id   (pipe_flush_id),
        .i_wb_bjp_ret      (wb_bjp_ret),
        .o_of_stall_req    (of_stall_req),
        .i_wrbk_addr       (wb_wrbk_addr),
        .i_wrbk_wen        (wb_wrbk_req),
        .i_wrbk_data       (wb_wrbk_data),
        .i_wcsr_addr       (wb_wcsr_addr),
        .i_wcsr_wen        (wb_wcsr_req),
        .i_wcsr_data       (wb_wcsr_data),
        .i_id_alu_req      (id_alu_req),
        .i_id_add_req      (id_add_req),
        .i_id_sub_req      (id_sub_req),
        .i_id_sll_req      (id_sll_req),
        .i_id_slt_req      (id_slt_req),
        .i_id_sltu_req     (id_sltu_req),
        .i_id_xor_req      (id_xor_req),
        .i_id_srl_req      (id_srl_req),
        .i_id_sra_req      (id_sra_req),
        .i_id_or_req       (id_or_req),
        .i_id_and_req      (id_and_req),
        .i_id_bjp_req      (id_bjp_req),
        .i_id_beq_req      (id_beq_req),
        .i_id_bne_req      (id_bne_req),
        .i_id_blt_req      (id_blt_req),
        .i_id_bge_req      (id_bge_req),
        .i_id_fencei_req   (id_fencei_req),
        .i_id_lsu_req      (id_lsu_req),
        .i_id_lb_req       (id_lb_req),
        .i_id_lh_req       (id_lh_req),
        .i_id_lw_req       (id_lw_req),
        .i_id_lu_req       (id_lu_req),
        .i_id_sb_req       (id_sb_req),
        .i_id_sh_req       (id_sh_req),
        .i_id_sw_req       (id_sw_req),
        .i_id_csr_req      (id_csr_req),
        .i_id_csrrc_req    (id_csrrc_req),
        .i_id_csrrw_req    (id_csrrw_req),
        .i_id_sys_req      (id_sys_req),
        .i_id_imm_req      (id_imm_req),
        .i_id_auipc_req    (id_auipc_req),
        .i_id_zimm_req     (id_zimm_req),
        .i_id_imm          (id_imm),
        .i_id_rd_addr      (id_rd_addr),
        .i_id_rs1_addr     (id_rs1_addr),
        .i_id_rs2_addr     (id_rs2_addr),
        .i_id_csr_addr     (id_csr_addr),
        .i_id_rd_wen       (id_rd_wen),
        .i_id_rs1_ren      (id_rs1_ren),
        .i_id_rs2_ren      (id_rs2_ren),
        .i_id_instr_pc     (id_instr_pc),
    `ifdef SIM_SOURCE
        .i_id_instr        (id_instr),
    `endif
        .i_id_instr_skip   (id_instr_skip),
        .i_id_instr_id     (id_instr_id),
        .i_id_instr_vld    (id_instr_vld),
        .o_of_alu_req      (of_alu_req),
        .o_of_add_req      (of_add_req),
        .o_of_sub_req      (of_sub_req),
        .o_of_sll_req      (of_sll_req),
        .o_of_slt_req      (of_slt_req),
        .o_of_sltu_req     (of_sltu_req),
        .o_of_xor_req      (of_xor_req),
        .o_of_srl_req      (of_srl_req),
        .o_of_sra_req      (of_sra_req),
        .o_of_or_req       (of_or_req),
        .o_of_and_req      (of_and_req),
        .o_of_bjp_req      (of_bjp_req),
        .o_of_beq_req      (of_beq_req),
        .o_of_bne_req      (of_bne_req),
        .o_of_blt_req      (of_blt_req),
        .o_of_bge_req      (of_bge_req),
        .o_of_fencei_req   (of_fencei_req),
        .o_of_lsu_req      (of_lsu_req),
        .o_of_lb_req       (of_lb_req),
        .o_of_lh_req       (of_lh_req),
        .o_of_lw_req       (of_lw_req),
        .o_of_lu_req       (of_lu_req),
        .o_of_sb_req       (of_sb_req),
        .o_of_sh_req       (of_sh_req),
        .o_of_sw_req       (of_sw_req),
        .o_of_csr_req      (of_csr_req),
        .o_of_csrrc_req    (of_csrrc_req),
        .o_of_csrrw_req    (of_csrrw_req),
        .o_of_sys_req      (of_sys_req),
        .o_of_imm_req      (of_imm_req),
        .o_of_auipc_req    (of_auipc_req),
        .o_of_zimm_req     (of_zimm_req),
        .o_of_imm          (of_imm),
        .o_of_rs1          (of_rs1),
        .o_of_rs2          (of_rs2),
        .o_of_csr          (of_csr),
        .o_of_rd_addr      (of_rd_addr),
        .o_of_csr_addr     (of_csr_addr),
        .o_of_instr_pc     (of_instr_pc),
    `ifdef SIM_SOURCE
        .o_of_instr        (of_instr),
    `endif
        .o_of_instr_skip   (of_instr_skip),
        .o_of_instr_id     (of_instr_id),
        .o_of_instr_vld    (of_instr_vld)
    );


    xpl_ex inst_xpl_ex
    (
        .i_sys_clk         (i_sys_clk),
        .i_sys_rst         (i_sys_rst),
        .i_pipe_ex_stall   (pipe_ex_stall),
        .i_pipe_flush      (pipe_flush),
        .i_pipe_flush_type (pipe_flush_type),
        .i_pipe_flush_id   (pipe_flush_id),
        .i_of_alu_req      (of_alu_req),
        .i_of_add_req      (of_add_req),
        .i_of_sub_req      (of_sub_req),
        .i_of_sll_req      (of_sll_req),
        .i_of_slt_req      (of_slt_req),
        .i_of_sltu_req     (of_sltu_req),
        .i_of_xor_req      (of_xor_req),
        .i_of_srl_req      (of_srl_req),
        .i_of_sra_req      (of_sra_req),
        .i_of_or_req       (of_or_req),
        .i_of_and_req      (of_and_req),
        .i_of_bjp_req      (of_bjp_req),
        .i_of_beq_req      (of_beq_req),
        .i_of_bne_req      (of_bne_req),
        .i_of_blt_req      (of_blt_req),
        .i_of_bge_req      (of_bge_req),
        .i_of_fencei_req   (of_fencei_req),
        .i_of_lsu_req      (of_lsu_req),
        .i_of_lb_req       (of_lb_req),
        .i_of_lh_req       (of_lh_req),
        .i_of_lw_req       (of_lw_req),
        .i_of_lu_req       (of_lu_req),
        .i_of_sb_req       (of_sb_req),
        .i_of_sh_req       (of_sh_req),
        .i_of_sw_req       (of_sw_req),
        .i_of_csr_req      (of_csr_req),
        .i_of_csrrc_req    (of_csrrc_req),
        .i_of_csrrw_req    (of_csrrw_req),
        .i_of_sys_req      (of_sys_req),
        .i_of_imm_req      (of_imm_req),
        .i_of_auipc_req    (of_auipc_req),
        .i_of_zimm_req     (of_zimm_req),
        .i_of_imm          (of_imm),
        .i_of_rs1          (of_rs1),
        .i_of_rs2          (of_rs2),
        .i_of_csr          (of_csr),
        .i_of_rd_addr      (of_rd_addr),
        .i_of_csr_addr     (of_csr_addr),
        .i_of_instr_pc     (of_instr_pc),
    `ifdef SIM_SOURCE
        .i_of_instr        (of_instr),
    `endif
        .i_of_instr_skip   (of_instr_skip),
        .i_of_instr_id     (of_instr_id),
        .i_of_instr_vld    (of_instr_vld),
        .o_ex_instr_pc     (ex_instr_pc),
    `ifdef SIM_SOURCE
        .o_ex_instr        (ex_instr),
        .o_ex_imm          (ex_imm),
        .o_ex_rs1          (ex_rs1),
    `endif
        .o_ex_instr_skip   (ex_instr_skip),
        .o_ex_instr_id     (ex_instr_id),
        .o_ex_instr_vld    (ex_instr_vld),
        .o_ex_alu_req      (ex_alu_req),
        .o_ex_bjp_req      (ex_bjp_req),
        .o_ex_lsu_req      (ex_lsu_req),
        .o_ex_csr_req      (ex_csr_req),
        .o_ex_csrrw_req    (ex_csrrw_req),
        .o_ex_sys_req      (ex_sys_req),
        .o_ex_lb_req       (ex_lb_req),
        .o_ex_lh_req       (ex_lh_req),
        .o_ex_lw_req       (ex_lw_req),
        .o_ex_lu_req       (ex_lu_req),
        .o_ex_sb_req       (ex_sb_req),
        .o_ex_sh_req       (ex_sh_req),
        .o_ex_sw_req       (ex_sw_req),
        .o_ex_beq_req      (ex_beq_req),
        .o_ex_bne_req      (ex_bne_req),
        .o_ex_blt_req      (ex_blt_req),
        .o_ex_bge_req      (ex_bge_req),
        .o_ex_fencei_req   (ex_fencei_req),
        .o_ex_csr          (ex_csr),
        .o_ex_rs2          (ex_rs2),
        .o_ex_csrrw_d      (ex_csrrw_d),
        .o_ex_alu_res      (ex_alu_res),
        .o_ex_alu_res2     (ex_alu_res2),
        .o_ex_alu_cmp_res  (ex_alu_cmp_res),
        .o_ex_csr_addr     (ex_csr_addr),
        .o_ex_rd_addr      (ex_rd_addr)
    );

    xpl_wb inst_xpl_wb
    (
        .i_sys_clk         (i_sys_clk),
        .i_sys_rst         (i_sys_rst),
        .i_pipe_wb_stall   (pipe_wb_stall),
        .o_wb_stall_req    (wb_stall_req),
        .i_pipe_flush      (pipe_flush),
        .i_pipe_flush_type (pipe_flush_type),
        .i_pipe_flush_id   (pipe_flush_id),
        .i_ex_instr_pc     (ex_instr_pc),
    `ifdef SIM_SOURCE
        .i_ex_instr        (ex_instr),
        .i_ex_imm          (ex_imm),
        .i_ex_rs1          (ex_rs1),
    `endif
        .i_ex_instr_skip   (ex_instr_skip),
        .i_ex_instr_id     (ex_instr_id),
        .i_ex_instr_vld    (ex_instr_vld),
        .i_ex_alu_req      (ex_alu_req),
        .i_ex_bjp_req      (ex_bjp_req),
        .i_ex_lsu_req      (ex_lsu_req),
        .i_ex_csr_req      (ex_csr_req),
        .i_ex_csrrw_req    (ex_csrrw_req),
        .i_ex_sys_req      (ex_sys_req),
        .i_ex_lb_req       (ex_lb_req),
        .i_ex_lh_req       (ex_lh_req),
        .i_ex_lw_req       (ex_lw_req),
        .i_ex_lu_req       (ex_lu_req),
        .i_ex_sb_req       (ex_sb_req),
        .i_ex_sh_req       (ex_sh_req),
        .i_ex_sw_req       (ex_sw_req),
        .i_ex_beq_req      (ex_beq_req),
        .i_ex_bne_req      (ex_bne_req),
        .i_ex_blt_req      (ex_blt_req),
        .i_ex_bge_req      (ex_bge_req),
        .i_ex_fencei_req   (ex_fencei_req),
        .i_ex_csr          (ex_csr),
        .i_ex_rs2          (ex_rs2),
        .i_ex_csrrw_d      (ex_csrrw_d),
        .i_ex_alu_res      (ex_alu_res),
        .i_ex_alu_res2     (ex_alu_res2),
        .i_ex_alu_cmp_res  (ex_alu_cmp_res),
        .i_ex_csr_addr     (ex_csr_addr),
        .i_ex_rd_addr      (ex_rd_addr),
    `ifdef SIM_SOURCE
        .o_wb_instr        (wb_instr),
        .o_wb_instr_pc     (wb_instr_pc),
        .o_wb_csr          (wb_csr),
        .o_wb_imm          (wb_imm),
        .o_wb_rs1          (wb_rs1),
        .o_wb_rs2          (wb_rs2),
    `endif
        .o_wb_wrbk_req     (wb_wrbk_req),
        .o_wb_wrbk_addr    (wb_wrbk_addr),
        .o_wb_wrbk_data    (wb_wrbk_data),
        .o_wb_wcsr_req     (wb_wcsr_req),
        .o_wb_wcsr_addr    (wb_wcsr_addr),
        .o_wb_wcsr_data    (wb_wcsr_data),
        .o_wb_bjp_req      (wb_bjp_req),
        .o_wb_bjp_target   (wb_bjp_target),
        .o_wb_bjp_ret      (wb_bjp_ret),
        .o_wb_flush_req    (wb_flush_req),
        .o_wb_flush_type   (wb_flush_type),
        .o_wb_flush_id     (wb_flush_id),
        .o_lhb_req_taddr   (o_lhb_req_taddr),
        .o_lhb_req_wdata   (o_lhb_req_wdata),
        .o_lhb_req_tsize   (o_lhb_req_tsize),
        .o_lhb_req_write   (o_lhb_req_write),
        .o_lhb_req_valid   (o_lhb_req_valid),
        .i_lhb_req_ready   (i_lhb_req_ready),
        .i_lhb_rsp_rdata   (i_lhb_rsp_rdata),
        .i_lhb_rsp_error   (i_lhb_rsp_error),
        .i_lhb_rsp_valid   (i_lhb_rsp_valid),
        .o_lhb_rsp_ready   (o_lhb_rsp_ready)
    );


`ifdef SIM_SOURCE
`ifndef IVERILOG
// iverilog do not support system verilog
    tracer inst_tracer (
        .clk          (i_sys_clk),
        .rst_n        (~i_sys_rst),
        .inst_i       (wb_instr),
        .pc_i         (wb_instr_pc),
        .inst_valid_i (wb_wrbk_req),
        .branch_id_i  (wb_flush_id),
        .rd           (wb_wrbk_data),
        .rd_idx       (wb_wrbk_addr),
        .rs1          (wb_rs1),
        .rs2          (wb_rs2),
        .csr          (wb_csr),
        .imm          (wb_imm),
        .bjp_target   (wb_bjp_target),
        .bjp_res      ({wb_bjp_req,wb_flush_req,wb_flush_type})
    );
`endif
`endif
endmodule // xpl32f4_core